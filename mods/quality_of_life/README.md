# Quality of Life

Small conveniences from later Pokemon games, fitted to all eleven cartridges.
Every feature has its own setting, and nothing is on until you turn it on.

## Features

- `FIELD MOVES` lets an owned HM and its badge stand in for a party member that
  knows the move, for every HM the cartridge has.
- `AUTO REPEL` offers the weakest Repel in the pack when the active one runs out.
- `CATCH EXP` gives normal wild-battle experience after a successful catch.
- `PC ACCESS` puts the Pokemon Center's PC in the start menu.
- `RUN SHOES` walks you at bike speed while B is held. On Generation III it is the
  running shoes, before your mother gives you hers and indoors too.
- `MOVE GUIDE` marks super-effective, resisted and ineffective moves once you
  have seen the opponent.
- `STAT STAGES` shows the active battle stat changes beside the Pokemon they
  affect.
- `WEATHER` shows sun, rain, sandstorm or hail in a corner of the battle screen. Red,
  Blue and Yellow have no weather, so the setting is not offered there.
- `MULTI EXP` pays every party member, not only the ones that fought: `HALF`
  is Generation VI's Exp. Share and `FULL` is Generation VIII's.
- `EXP RATE` multiplies every experience award: `x0.5`, `x1`, `x1.5`, `x2` or
  `x4`. `x1` is the cartridge's own and is what it ships at.

Running needs no item and no shoes to find: hold B on foot and a step takes the
bike's four frames instead of eight. It is a step either way, so nothing about
encounters, Repel or the map changes, and a follower keeps up. The bike is
already this fast and surfing is unaffected. Ruby, Sapphire, Emerald, FireRed and
LeafGreen have the shoes, so there the setting only lifts what they wait for: the
flag that says you own them, and the maps that ask you to walk. Long grass, sand
and thin ice still refuse a run.

`MULTI EXP` needs a living party member to be holding an EXP. SHARE, any of them,
fighting or not. The item is still what turns it on, so the setting is not a
switch with nothing behind it, and a party carrying no Share is the cartridge.

The cartridge splits a defeat two ways: the beaten Pokemon's block is halved if
anyone alive holds a Share, divided among whoever fought, and divided again among
the holders. `MULTI EXP` adds a third payment, whatever fraction the rung names,
to every living member neither of those two paid, and stops the halving, since
neither later generation halves. So `FULL` pays the fighter what it would have
earned with no Share in the party at all, and pays everyone else the same. Stat
experience is the fighters' own share unchanged, for the reason below.

The holder itself is paid by the cartridge's own second pass rather than as a
bystander, so at `HALF` it earns a fighter's full award while the rest of the
bench earns half. Carrying the Share is what that pass is for.

On Red, Blue and Yellow the item is the bag's EXP.ALL, which already pays the
whole party, halved. With it in the bag every member is a holder, so `HALF` and
`FULL` both do the one thing left to do: stop the halving, so the fighters keep
their full award. Without it the setting changes nothing, as on Gold.

Ruby, Sapphire, Emerald, FireRed and LeafGreen pay as Gold does, so all of the
above holds there. A Pokemon only ever earns EVs from its own share of the fight.

`EXP RATE` scales the award itself, so the participant split, the Exp. Share
halving, level ups, moves learned and evolutions all follow from it, and a
capture with `CATCH EXP` on scales too. Stat experience is left alone, since it
is the cartridge's own hidden EV gain rather than a rate.

The move guide uses the spare cell at the right of each move row. From pokerecomp
0.1.48 (API 43) a mark is what the move would actually deal: a status move is
marked only when the target is immune to it, and a move that ignores type, such
as a fixed-damage one, is never marked. An older game marks every move off the
type chart. Stat stages use
the empty lower-left command panel for the player and the space above the enemy
picture for the opponent, and they hide while the move list's type box needs that
panel. Red, Blue and Yellow stage one SPECIAL, shown as `SPC`, and Generation III's
wider screen reads `SPA`, `SPD` and `SPE` as its own summary does. The player's panel
holds five rows, so with more stat changes than that active at once the last of
them are not drawn. Enemy stages and weather get the same light background as
the battle's name cards so they stay readable over a 3D arena.

## What it does not change

The game already animates an EXP bar, records seen and caught Pokemon and shows
map names, so those are left alone. EXP. SHARE keeps its cartridge behaviour
until `MULTI EXP` is turned on, which is off by default.

Field moves still require the badge and the HM: Cut, Fly, Surf, Strength and Flash
on Red, Blue and Yellow, with Whirlpool and Waterfall on Gold, Silver and Crystal,
and with Rock Smash, Waterfall and, in Hoenn, Dive on Generation III. The PC
row opens the machine a Pokemon Center's PC opens, with the rows the cartridge
lists at that point in the story: the storage system, your own PC for items (and
mail from Gold on), PROF.OAK'S PC where there is one and the Hall of Fame. On Gold,
Silver and Crystal the row is hidden until you have your first Pokemon, since that
machine refuses to boot without one. Red, Blue and Yellow's machine refuses
nothing, so the row is always there. Battle hints use the current battle state
and what the Pokedex already knows, and never reveal an unseen opponent.

## Tools

`tools/quality_of_life_probe.gd` walks every policy against a cartridge cache,
and `tools/quality_of_life_shot.gd` photographs the battle marks at the main
menu and the move list:

```bash
Godot --path <pokerecomp> -s tools/quality_of_life_shot.gd -- \
	"user://rom_cache/<cache>" <out.png>
```

## What it needs

Every changed transaction stays in the host: field moves,
Repel use, catch experience, the step's own duration, the experience award and
PC storage and the share a bystander is paid all run through the game's existing
paths. The battle provider gets
read-only state and returns only text and 8x8 tiles on the cartridge grid, plus a
host-owned background where black text would otherwise be unreadable. The Repel
provider is handed the cartridge's own Repel table, so the mod names no item. It
needs `api_version` 61, the first host that reads all of these on Generation III
and says where on the move list a mark goes.
