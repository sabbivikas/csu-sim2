extends RefCounted
## Immutable Blender meshes in bind space. Each request contains both LODs of one item.
const Catalog := preload("res://scripts/wardrobe2/inventory.gd")
const Fit := preload("res://scripts/wardrobe/fit.gd")
const HEMS := {"sari":.23,"slip":.54,"thobe":.22,"aodai":.34,"gown":.43,"kameez":.62,"kurta":.71,"puffer":1.00,"jeogori":1.14,"longpuffer":.51,"longcoat":.58,"coat":.78,"flannel":.85,"shirt":.89,"blazer":.86}
static var meshes := {}
static var needed := {}
static var atlas: ImageTexture
static var thumbs: ImageTexture
static var icons := {}
static var editor_open := false


static func textile() -> ImageTexture:
	if atlas == null:
		var img := Image.create_empty(224,32,false,Image.FORMAT_RGB8)
		img.fill(Color.WHITE)
		atlas = ImageTexture.create_from_image(img)
		if not OS.has_feature("web"):
			install("textiles.png",FileAccess.get_file_as_bytes("res://assets/wardrobe2/textiles.png"))
	return atlas


static func thumbnail(key: String) -> Texture2D:
	if not Catalog.INDEX.has(key):
		return null
	if thumbs == null:
		var img := Image.create_empty(768,64*ceili(Catalog.INDEX.size()/12.0),false,Image.FORMAT_RGBA8)
		img.fill(Color.TRANSPARENT)
		thumbs = ImageTexture.create_from_image(img)
		if not OS.has_feature("web"):
			install("thumbnails.png",FileAccess.get_file_as_bytes("res://assets/wardrobe2/thumbnails.png"))
	if not icons.has(key):
		var icon := AtlasTexture.new()
		icon.atlas = thumbs
		var i: int = Catalog.INDEX[key]
		icon.region = Rect2(i%12*64, floori(i/12.0)*64,64,64)
		icons[key] = icon
	return icons[key]


static func install(file: String, data: PackedByteArray) -> bool:
	if file.ends_with(".png"):
		var img := Image.new()
		if img.load_png_from_buffer(data) != OK:
			return false
		if file == "textiles.png":
			textile().set_image(img)
		else:
			thumbs.set_image(img)
		return true
	if data.size() < 6 or data.decode_u32(0) > 2000000:
		return false
	var bytes := data.slice(4).decompress(data.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
	var levels := []
	var p := 0
	for lod in 2:
		if p+8 > bytes.size():
			return false
		var n := bytes.decode_u32(p)
		var count := bytes.decode_u32(p+4)
		p += 8
		if n < 1 or n > 20000 or count%3 != 0 or p+n*48+count*4 > bytes.size():
			return false
		var pos := bytes.slice(p,p+12*n).to_vector3_array()
		p += 12*n
		var normals := bytes.slice(p,p+12*n).to_vector3_array()
		p += 12*n
		var codes := bytes.slice(p,p+4*n)
		p += 4*n
		var joints := PackedInt32Array(Array(bytes.slice(p,p+4*n)))
		p += 4*n
		var weights := bytes.slice(p,p+16*n).to_float32_array()
		p += 16*n
		var idx := bytes.slice(p,p+4*count).to_int32_array()
		p += 4*count
		var slots := PackedInt32Array()
		var regions := PackedInt32Array()
		var fabric := PackedFloat32Array()
		var spring := PackedByteArray()
		for i in n:
			slots.append(codes[4*i])
			regions.append(codes[4*i+1])
			fabric.append(codes[4*i+2]+1 if codes[4*i] not in [0,1] else 0)
			spring.append(codes[4*i+3])
		levels.append({"pos":pos,"nrm":normals,"slot":slots,"reg":regions,"fabric":fabric,"spring":spring,"bi":joints,"bw":weights,"idx":idx})
	if p != bytes.size():
		return false
	meshes[file.get_basename()] = levels
	return true


static func fetch(key: String) -> bool:
	if meshes.has(key):
		return true
	if not Catalog.INDEX.has(key):
		return false
	var file := key+".wmesh"
	if OS.has_feature("web"):
		needed[file] = true
		return false
	return install(file,FileAccess.get_file_as_bytes("res://assets/wardrobe2/"+file))


static func append(b, look: Dictionary, group: String, override_id := "") -> bool:
	var id: String = look.get(group,"none") if override_id.is_empty() else override_id
	var key := group+"-"+id
	if not fetch(key):
		return false
	var r: Dictionary = meshes[key][b.lod]
	var base: int = b.pos.size()
	b.pos.append_array(r.pos)
	b.nrm.append_array(r.nrm)
	b.slot.append_array(r.slot)
	b.region.append_array(r.reg)
	b.bi.append_array(r.bi)
	b.bw.append_array(r.bw)
	b.props.resize(b.pos.size())
	b.detail.resize(b.pos.size())
	b.fabric.resize(base)
	b.fabric.append_array(r.fabric)
	b.spring.resize(base)
	b.spring.append_array(r.spring)
	var indices: PackedInt32Array = r.idx.duplicate()
	for i in indices.size():
		indices[i] += base
	var hem: float = HEMS.get(look.top,.94)
	var inner: String = look.get("innerTop","")
	var mask_y := INF
	if group == "bottom":
		mask_y = minf(hem,HEMS.get(inner,.94)) if inner != "" else hem
	elif group == "top" and not override_id.is_empty():
		mask_y = hem
	# Only the portion below an opaque hem is visible. Tuck its top boundary
	# inside the outer shell so sitting and high knee lifts cannot split the seam.
	if mask_y < 1.1:
		var visible := PackedInt32Array()
		for j in range(0,indices.size(),3):
			var a := indices[j]
			var c := indices[j+1]
			var d := indices[j+2]
			if override_id != "" and (r.reg[a-base] != 11 or r.slot[a-base] != 2):
				continue
			if minf(b.pos[a].y,minf(b.pos[c].y,b.pos[d].y)) < mask_y+.015:
				visible.append(a)
				visible.append(c)
				visible.append(d)
		indices = visible
		for j in range(base,b.pos.size()):
			var t := smoothstep(mask_y-.038,mask_y+.015,b.pos[j].y)
			b.pos[j].x *= 1.0-.30*t
			b.pos[j].z *= 1.0-.33*t
			if override_id != "":
				b.slot[j] = 24
	b.idx.append_array(indices)
	if group == "top" and id == "flannel" and look.get("textile","plain") == "plain":
		for i in range(base,b.slot.size()):
			if b.slot[i] == 2:
				b.slot[i] = 26
	if group == "neckwear" and id == "keffiyeh":
		var dye: int = [0x1e2024,0x006747,0xf2efe7,0x9c2b2b,0x27406b,0xd7a739,0x70757d,0xb08a5e].find(look.get("neckwearColor",-1))
		for i in range(base,b.slot.size()):
			if i%6 < 3:
				b.slot[i] = 28 if dye < 0 else 29+dye
	if group in ["audio","bag","neckwear","wrist","gloves","glasses","earring","hearing","nose","forehead","scarf","lanyard"]:
		Fit.dye(b,base,look,group,[0x1e2024,0x006747,0xf2efe7,0x9c2b2b,0x27406b,0xd7a739,0x70757d,0xb08a5e],[3,6,7,8,9])
	if group == "bottom" and look.get("tights") == "yes":
		for i in range(base,b.slot.size()):
			if b.slot[i] == 0:
				b.slot[i] = 4
	if group == "hat" and id == "kippah":
		var lift := Fit.crown_lift(look)
		for i in range(base,b.pos.size()):
			b.pos[i].y += lift
	return true
