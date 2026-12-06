extends Node
## Safari needs the file ready at the time of a native tap. Mirror only the visible
## part of a gallery button, and release its File as soon as the print scrolls away.
var button: Button
var clip: ScrollContainer
var path: String
var element: JavaScriptObject
var previous := Rect2(-1,-1,0,0)

static func supported() -> bool:
	return OS.has_feature("web") and bool(JavaScriptBridge.eval(
		"/iPad|iPhone|iPod/.test(navigator.userAgent)||(navigator.platform==='MacIntel' && navigator.maxTouchPoints>1)",true))

func _ready() -> void:
	button.visibility_changed.connect(_visibility)
	_visibility()

func _visibility() -> void:
	set_process(button.is_visible_in_tree())
	if not is_processing(): _unmount()

func _unmount() -> void:
	if element: element.remove()
	element = null
	previous = Rect2(-1,-1,0,0)

func _process(_dt: float) -> void:
	var rect := button.get_global_rect().intersection(clip.get_global_rect())
	if not rect.has_area():
		if element: _unmount()
		return
	var vp := get_viewport().get_visible_rect().size
	var normalized := Rect2(rect.position/vp,rect.size/vp)
	if normalized==previous: return
	previous = normalized
	if not element: _mount()
	if not element: return
	var canvas = JavaScriptBridge.get_interface("document").querySelector("canvas").getBoundingClientRect()
	element.style.left = "%fpx" % (canvas.left+normalized.position.x*canvas.width)
	element.style.top = "%fpx" % (canvas.top+normalized.position.y*canvas.height)
	element.style.width = "%fpx" % (normalized.size.x*canvas.width)
	element.style.height = "%fpx" % (normalized.size.y*canvas.height)

func _mount() -> void:
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.is_empty(): return
	var id := "csu-photo-%d" % get_instance_id()
	JavaScriptBridge.eval("""
	(() => {
		const data = Uint8Array.from(atob('%s'), c => c.charCodeAt(0));
		const file = new File([data], %s, {type:'image/png'});
		const button = document.createElement('button');
		button.type = 'button';
		button.id = '%s';
		button.textContent = 'Download PNG';
		button.setAttribute('aria-label','Download PNG');
		button.style.cssText = 'position:fixed;z-index:3;box-sizing:border-box;padding:0 8px;border:1px solid #658274;border-radius:8px;background:#102d26;color:#fff;font:600 14px system-ui;touch-action:manipulation;-webkit-user-select:none;-webkit-touch-callout:none';
		let sharing = false;
		button.onclick = async () => {
			if (sharing) return;
			sharing = true;
			try {
				if (navigator.canShare?.({files:[file]})) {
					await navigator.share({files:[file]});
				} else {
					const link = document.createElement('a');
					const url = URL.createObjectURL(file);
					link.href = url;
					link.download = file.name;
					link.click();
					setTimeout(() => URL.revokeObjectURL(url),60000);
				}
			} catch (error) {
				if (error.name !== "AbortError") console.warn("Photo sharing unavailable",error.name);
			} finally { sharing = false; }
		};
		document.body.appendChild(button);
	})()
	""" % [Marshalls.raw_to_base64(bytes),JSON.stringify(path.get_file()),id],true)
	element = JavaScriptBridge.get_interface("document").getElementById(id)

func _exit_tree() -> void:
	_unmount()
