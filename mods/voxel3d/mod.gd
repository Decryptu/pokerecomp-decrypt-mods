extends RefCounted


func register(host: Gen2ModHost, manifest: PokeModManifest) -> void:
	var is_gba: bool = host.generation() == RomRegistry.GEN3
	var world: String = "gen3/renderer.gd" if is_gba else "world/renderer.gd"
	var battle: String = "gen3/battle.gd" if is_gba else "battle/renderer.gd"
	host.register_world_renderer(manifest.id, load(manifest.directory.path_join(world)), "Voxel 3D")
	host.register_battle_renderer(manifest.id, load(manifest.directory.path_join(battle)), "Voxel 3D")
	(load(manifest.directory.path_join("options.gd")) as GDScript).register(host, manifest.id)
