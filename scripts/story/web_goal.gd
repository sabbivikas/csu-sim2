extends RefCounted
## Safari composites this stationary text over the game canvas. It only receives
## updates when the goal, viewport orientation, or a game modal changes.
var element: JavaScriptObject
var callback: JavaScriptObject

func mount(pressed: Callable) -> bool:
	var document = JavaScriptBridge.get_interface("document")
	if not document or not document.body: return false
	element = document.createElement("button")
	element.type = "button"
	element.id = "csu-today"
	element.setAttribute("aria-label","Open today's campus goal")
	element.style.cssText = "position:fixed;z-index:2;left:3%;width:94%;padding:7px 9px;min-height:36px;color:white;background:rgba(12,36,30,.92);border:0;border-radius:8px;font:600 14px system-ui;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;touch-action:manipulation;"
	callback = JavaScriptBridge.create_callback(func(_args): pressed.call())
	element.addEventListener("click",callback)
	document.body.appendChild(element)
	return true

func fit(portrait: bool) -> void:
	element.style.top = "27%" if portrait else "5%"
	element.style.left = "3%" if portrait else "22%"
	element.style.width = "94%" if portrait else "56%"

func remove() -> void:
	if element:
		element.removeEventListener("click",callback)
		element.remove()
	element = null
	callback = null
