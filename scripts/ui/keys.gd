extends RefCounted
## Key names: the old game saved KeyboardEvent.code strings ("KeyW", "ShiftLeft", "Space") in csu.settings.
## These convert between those codes and Godot physical keycodes, so old saves load and new saves stay readable
## by the three.js game. Labels match settings.js keyLabel (KeyW -> W, ShiftLeft -> L Shift).

const NAMED := {
	"Space": KEY_SPACE, "ShiftLeft": KEY_SHIFT, "ShiftRight": KEY_SHIFT, "ControlLeft": KEY_CTRL, "ControlRight": KEY_CTRL,
	"AltLeft": KEY_ALT, "AltRight": KEY_ALT, "MetaLeft": KEY_META, "MetaRight": KEY_META, "Enter": KEY_ENTER, "Tab": KEY_TAB,
	"Slash": KEY_SLASH, "Backquote": KEY_QUOTELEFT, "Comma": KEY_COMMA, "Period": KEY_PERIOD, "Semicolon": KEY_SEMICOLON,
	"Quote": KEY_APOSTROPHE, "Minus": KEY_MINUS, "Equal": KEY_EQUAL, "BracketLeft": KEY_BRACKETLEFT,
	"BracketRight": KEY_BRACKETRIGHT, "Backslash": KEY_BACKSLASH, "ArrowUp": KEY_UP, "ArrowDown": KEY_DOWN,
	"ArrowLeft": KEY_LEFT, "ArrowRight": KEY_RIGHT, "Backspace": KEY_BACKSPACE, "CapsLock": KEY_CAPSLOCK,
	"Delete": KEY_DELETE, "Insert": KEY_INSERT, "Home": KEY_HOME, "End": KEY_END, "PageUp": KEY_PAGEUP,
	"PageDown": KEY_PAGEDOWN, "NumpadEnter": KEY_KP_ENTER,
}
const LABELS := {
	"Space": "Space", "ShiftLeft": "L Shift", "ShiftRight": "R Shift", "ControlLeft": "L Ctrl", "ControlRight": "R Ctrl",
	"AltLeft": "L Alt", "AltRight": "R Alt", "Enter": "Enter", "Tab": "Tab", "Slash": "/", "Backquote": "`", "Comma": ",",
	"Period": ".", "Semicolon": ";", "Quote": "'", "Minus": "-", "Equal": "=", "BracketLeft": "[", "BracketRight": "]",
	"Backslash": "\\", "ArrowUp": "↑", "ArrowDown": "↓", "ArrowLeft": "←", "ArrowRight": "→", "Backspace": "Backspace",
}


## "KeyW" -> KEY_W; KEY_NONE if unknown.
static func to_key(code: String) -> Key:
	if NAMED.has(code):
		return NAMED[code]
	if code.begins_with("Key") and code.length() == 4:
		return OS.find_keycode_from_string(code.substr(3))
	if code.begins_with("Digit") and code.length() == 6:
		return OS.find_keycode_from_string(code.substr(5))
	if code.begins_with("Numpad") and code.length() == 7 and code[6].is_valid_int():
		return (KEY_KP_0 + int(code[6])) as Key
	if code.begins_with("F") and code.substr(1).is_valid_int():
		return OS.find_keycode_from_string(code)
	return KEY_NONE


## A Godot key event -> the browser's code string ("KeyW", "ShiftLeft"); "" if it has no equivalent here.
static func from_event(e: InputEventKey) -> String:
	var k := e.physical_keycode if e.physical_keycode != KEY_NONE else e.keycode
	var left := e.location != KEY_LOCATION_RIGHT
	match k:
		KEY_SHIFT: return "ShiftLeft" if left else "ShiftRight"
		KEY_CTRL: return "ControlLeft" if left else "ControlRight"
		KEY_ALT: return "AltLeft" if left else "AltRight"
		KEY_META: return "MetaLeft" if left else "MetaRight"
	for name in NAMED:
		if NAMED[name] == k:
			return name
	if k >= KEY_A and k <= KEY_Z:
		return "Key" + OS.get_keycode_string(k)
	if k >= KEY_0 and k <= KEY_9:
		return "Digit" + OS.get_keycode_string(k)
	if k >= KEY_KP_0 and k <= KEY_KP_9:
		return "Numpad%d" % (k - KEY_KP_0)
	if k >= KEY_F1 and k <= KEY_F12:
		return OS.get_keycode_string(k)
	return ""


static func label(code: String) -> String:
	if LABELS.has(code):
		return LABELS[code]
	return code.trim_prefix("Key").trim_prefix("Digit").replace("Numpad", "Num ")


## An InputEventKey for an action, matching the physical key; ShiftLeft/ShiftRight both map to Shift.
static func event(code: String) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = to_key(code)
	return e
