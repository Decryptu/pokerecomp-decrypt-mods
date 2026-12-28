extends RefCounted

## One past the LINKING CORD's, so both mods can be installed.
const NUMBER_OFFSET: int = 1

## From Generation III on items are drawn; the STAR PIECE stands for the charm.
const STAR_PIECE: Dictionary = {RomRegistry.GEN3: 109, RomRegistry.GEN4: 91, RomRegistry.GEN5: 91}

const SINNOH: Array[StringName] = [RomRegistry.DIAMOND, RomRegistry.PEARL, RomRegistry.PLATINUM]
const REGIONAL: int = 0

const ROLLS: int = 3

const VANILLA_ROLLS: int = 1

const DESCRIPTION: String = "Makes shiny POKé-\nMON appear more."


static func number(host: Gen2ModHost) -> int:
	return host.first_content_number() + NUMBER_OFFSET


## Whether a diploma is for Pokemon caught: Sinnoh's regional one is for those seen.
static func is_earned(host: Gen2ModHost, diploma: Dictionary) -> bool:
	return host.target_game() not in SINNOH or int(diploma.get("which", 0)) != REGIONAL


static func is_held(host: Gen2ModHost) -> bool:
	return int(host.inventory().get(number(host), 0)) > 0
