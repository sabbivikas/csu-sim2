extends RefCounted
## wardrobe2: the same compact indexed head is read from the native kit or the web stream.
static var levels := {}

static func install(file: String, data: PackedByteArray) -> bool:
	if data.size() < 5 or data.decode_u32(0) > 2000000:
		return false
	var bytes := data.slice(4).decompress(data.decode_u32(0), FileAccess.COMPRESSION_DEFLATE)
	var offset := 0
	var lods := []
	for lod in 2:
		if offset + 8 > bytes.size():
			return false
		var n := bytes.decode_u32(offset)
		var count := bytes.decode_u32(offset + 4)
		offset += 8
		if n == 0 or count % 3 != 0 or offset + 26 * n + 4 * count > bytes.size():
			return false
		var positions := bytes.slice(offset, offset + 12 * n).to_vector3_array()
		offset += 12 * n
		var normals := bytes.slice(offset, offset + 12 * n).to_vector3_array()
		offset += 12 * n
		var slots := bytes.slice(offset, offset + n)
		offset += n
		var shades := bytes.slice(offset, offset + n)
		offset += n
		var indices := bytes.slice(offset, offset + 4 * count).to_int32_array()
		offset += 4 * count
		lods.append([positions, normals, slots, indices, shades])
	if offset != bytes.size():
		return false
	levels[file] = lods
	return true
