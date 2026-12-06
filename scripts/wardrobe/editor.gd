extends RefCounted
const Catalog := preload("res://scripts/wardrobe/catalog.gd")
const Look := preload("res://scripts/people/look.gd")


static func build(editor, rows: VBoxContainer, outer: VBoxContainer, scroll: ScrollContainer) -> void:
	var selector := OptionButton.new()
	selector.add_theme_font_size_override("font_size", int(17 * editor.ui_scale))
	selector.get_popup().add_theme_font_size_override("font_size", int(17 * editor.ui_scale))
	selector.get_popup().add_theme_constant_override("v_separation", int(32 * editor.ui_scale))
	selector.custom_minimum_size.y = 50 * editor.ui_scale
	selector.tooltip_text = "Character section"
	selector.get_popup().max_size.y = 420
	outer.add_child(selector)
	outer.move_child(selector, scroll.get_index())
	var pages: Array[VBoxContainer] = []
	for title in ["Body", "Hair", "Headwear", "Tops", "Bottoms", "Outerwear", "Shoes", "Accessories", "Outfits"]:
		selector.add_item(title)
		var page := VBoxContainer.new()
		rows.add_child(page)
		pages.append(page)
		page.visible = pages.size() == 1
		match title:
			"Body":
				editor._name_row(page)
				for pair in [["Build", "body"], ["Height", "height"], ["Face", "face"]]:
					editor._choice(page, pair[0], pair[1])
				editor._numbers(page, "Face details", "features", Look.N_FEATURES)
				editor._swatches(page, "Eye colour", "eyes", Look.EYES, true)
				editor._swatches(page, "Skin", "skin", Look.OPTIONS.skin)
				editor._choice(page, "Makeup", "makeup") # wardrobe2
			"Hair":
				editor._choice(page, "Hair", "hair")
				editor._choice(page, "Texture", "texture")
				editor._choice(page,"Hair clip","hatclip") # wardrobe2
				editor._swatches(page, "Hair colour", "hairColor", Look.OPTIONS.hairColor)
				editor._choice(page, "Facial hair", "facialHair")
			"Headwear":
				editor._choice(page, "Head covering", "hat")
				editor._choice(page, "Academic cap", "ceremony")
				editor._swatches(page, "Headwear and accent colour", "hatColor", Look.OPTIONS.hatColor)
			"Tops":
				editor._choice(page, "Top", "top")
				editor._choice(page, "Silhouette", "cut")
				editor._choice(page, "Fabric", "textile")
				editor._swatches(page, "Top colour", "topColor", Look.OPTIONS.topColor)
			"Bottoms":
				editor._choice(page, "Bottoms", "bottom")
				editor._swatches(page, "Bottoms colour", "pants", Look.OPTIONS.pants)
			"Outerwear":
				editor._choice(page, "Outerwear", "outerwear")
				editor._swatches(page, "Coat colour", "outerColor", Look.OPTIONS.topColor)
				editor._choice(page, "Scarf", "scarf")
				editor._swatches(page, "Scarf colour", "scarfColor", Look.OPTIONS.hatColor)
				editor._choice(page, "Neckwear", "neckwear")
				editor._swatches(page, "Neckwear colour", "neckwearColor", Look.OPTIONS.hatColor)
			"Shoes":
				editor._choice(page, "Shoes", "shoes")
				editor._swatches(page, "Shoe colour", "shoeColor", Look.OPTIONS.shoeColor)
			"Accessories":
				for pair in [
					["Bag", "bag"],
					["Eyewear", "glasses"],
					["Lanyard", "lanyard"],
					["Audio", "audio"],
					["Hearing aids", "hearing"],
					["Gloves", "gloves"],
					["Wrist", "wrist"],
					["Earrings", "earring"],
					["Nose jewellery", "nose"],
					["Forehead", "forehead"]
				]:
					editor._choice(page, pair[0], pair[1])
					editor._swatches(page, pair[0] + " colour", pair[1] + "Color", Look.OPTIONS.hatColor)
			"Outfits":
				preload("res://scripts/wardrobe2/slots.gd").build(editor,page) # wardrobe2
				var flow: HFlowContainer = editor._row(page, "Quick starts")
				for label in Catalog.PRESETS:
					var button: Button = editor._button(label)
					button.pressed.connect(
						func():
							editor.look = Catalog.preset(label, editor.look)
							editor._commit()
					)
					flow.add_child(button)
	selector.item_selected.connect(
		func(index):
			for i in pages.size():
				pages[i].visible = i == index
			scroll.scroll_vertical = 0
	)
