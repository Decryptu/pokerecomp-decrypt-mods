extends RefCounted

const Charm := preload("charm.gd")

var _host: Gen2ModHost = null


func _init(host: Gen2ModHost) -> void:
	_host = host


func shiny_rolls(_context: Dictionary) -> int:
	return Charm.ROLLS if _host != null and Charm.is_held(_host) else Charm.VANILLA_ROLLS
