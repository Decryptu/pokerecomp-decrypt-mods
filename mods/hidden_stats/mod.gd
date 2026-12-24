extends RefCounted

const Page := preload("page.gd")
const Gen3Page := preload("gen3_page.gd")


func register(host: Gen2ModHost, manifest: PokeModManifest) -> void:
	var gen3: bool = host.generation() == RomRegistry.GEN3
	host.register_stats_page(manifest.id, {
		"title": "IVs AND EVs",
		"build": Gen3Page.build if gen3 else Page.build,
	})
