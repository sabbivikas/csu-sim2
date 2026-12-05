extends RefCounted
const Storage := preload("res://scripts/ui/common.gd")
const Look := preload("res://scripts/people/look.gd")


static func build(editor, page: Control) -> void:
	for i in range(1, 4):
		var key := "csu.wardrobe2.slot.%d" % i
		var row: Control = editor._row(page, "Outfit %d" % i)
		var save: Button = editor._button("Save")
		var wear: Button = editor._button("Wear")
		var stored = Storage.load_json(key)
		wear.disabled = not (stored is Dictionary and stored.has("top"))
		save.pressed.connect(
			func():
				Storage.save_json(key, editor.look)
				wear.disabled = false
		)
		wear.pressed.connect(
			func():
				var saved = Storage.load_json(key)
				if saved is Dictionary:
					var display_name: String = editor.look.name
					editor.look = Look.clean(saved)
					editor.look.name = display_name
					editor._commit()
		)
		row.add_child(save)
		row.add_child(wear)
