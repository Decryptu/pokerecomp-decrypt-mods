extends RefCounted

## One past the LINKING CORD's, so both mods can be installed.
const NUMBER_OFFSET: int = 1

## Generation III draws its items; the STAR PIECE stands for the charm.
const STAR_PIECE: int = 109

const ROLLS: int = 3

const VANILLA_ROLLS: int = 1

const DESCRIPTION: String = "Makes shiny POKé-\nMON appear more."


static func number(host: Gen2ModHost) -> int:
	return host.first_content_number() + NUMBER_OFFSET


static func is_held(host: Gen2ModHost) -> bool:
	return int(host.inventory().get(number(host), 0)) > 0
