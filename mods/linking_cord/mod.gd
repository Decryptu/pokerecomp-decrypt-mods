extends RefCounted

const PRICE: int = 2100

## From Generation III on items are drawn; the UP-GRADE's chip stands for the cord.
const UP_GRADE: Dictionary = {RomRegistry.GEN3: 218, RomRegistry.GEN4: 252, RomRegistry.GEN5: 252}

const Shelves := preload("shelves.gd")

var _host: Gen2ModHost = null
var _number: int = 0


func register(host: Gen2ModHost, manifest: PokeModManifest) -> void:
	_host = host
	_number = host.first_content_number()
	host.register_content(Gen2ContentOverlay.KIND_ITEM, manifest.id, _number, {
		"name": "LINKING CORD",
		"description": "Evolves POKéMON\nthat need a trade.",
		"price": PRICE,
		"pocket": &"items",
		"field_menu": Gen2WorldPack.ITEMMENU_PARTY,
		"permissions": Gen2WorldPack.CANT_SELECT,
		"evolution": {"method": Gen2Layout.EVOLVE_TRADE},
		"icon": int(UP_GRADE.get(host.generation(), 0)),
	})
	host.register_menu_entry(Gen2ModHost.MENU_MART, manifest.id, {
		"label": "LINKING CORD",
		"item": _number,
		"available": _sells_it,
	})


func _sells_it(mart: Dictionary) -> bool:
	return Shelves.sells(_host.target_game(), mart)
