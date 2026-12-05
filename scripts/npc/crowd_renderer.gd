extends "res://scripts/people/crowd_mm.gd"
## After the parent has cleared the last visible instance, an empty pool has no poses to upload.

func _process(delta: float) -> void:
	if _people.is_empty() and not _changed:
		return
	super._process(delta)
