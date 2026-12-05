extends SceneTree
## Export the exact data and fingerprint used by the game into the isolated test worker.
const Shelf = preload("res://scripts/life/commerce/catalog.gd")
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		quit(2)
		return
	Shelf.load_catalog()
	var file := FileAccess.open(args[0], FileAccess.WRITE)
	if not file or Shelf.catalog.venues.size() != 4 or Shelf.catalog.museum.is_empty():
		quit(1)
		return
	file.store_string(JSON.stringify({"version": Shelf.version(), "data": Shelf.catalog}))
	print("Venue checkout catalog: ", Shelf.catalog.events.size(), " timed games, ", Shelf.catalog.presales.size(), " dated presales, ", Shelf.version())
	quit()
