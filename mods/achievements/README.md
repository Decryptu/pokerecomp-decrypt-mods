# Achievements

The things a run is remembered by, awarded as you reach them: nineteen on Red,
Blue and Yellow, thirty on Gold, Silver and Crystal, twenty-one on Ruby, Sapphire,
FireRed and LeafGreen, twenty-three on Emerald, twenty-one again on Diamond, Pearl
and Platinum, thirty-one on HeartGold and SoulSilver, and twenty on Black, White,
Black 2 and White 2. A banner over the map says which one you just got, and a page in
the start menu says which are left.

## The thirty, on Johto

Sixteen are badges, one for each gym in Johto and Kanto. The other fourteen are
the rest of what a playthrough is.

| | |
| --- | --- |
| ZEPHYRBADGE to RISINGBADGE | The eight JOHTO gyms |
| BOULDERBADGE to EARTHBADGE | The eight KANTO gyms |
| JOHTO CLEARED | All eight JOHTO badges |
| CHAMPION | The ELITE FOUR and LANCE |
| KANTO CLEARED | All sixteen badges |
| MT.SILVER | RED, at the top |
| FIRST CATCH | One POKéMON caught |
| 100 CAUGHT | A hundred species |
| POKéDEX | All 251 |
| UNOWN | All 26 letters |
| FULL PARTY | Six carried at once |
| LEVEL 100 | One raised the whole way |
| SHINY | One owned |
| RICH | A hundred thousand in cash |
| HIGH ROLLER | A thousand Game Corner coins |
| ONE DAY | Twenty-four hours played |

Each wears cartridge art. A Johto badge wears its own drawing off the trainer
card, which is the only place the game ever draws one. The Kanto eight have no
drawing on these cartridges: the card's Kanto page is unreachable and reuses the
Johto pictures, so those wear the gym's own type instead, and the rest wear a
Pokemon that belongs to what they are about.

## The nineteen, on Kanto

The same rules on the cartridge they were written for. Eight are the badges,
BOULDERBADGE to EARTHBADGE, BROCK to GIOVANNI, and each wears its own drawing
off the trainer card. The rest:

| | |
| --- | --- |
| KANTO CLEARED | All eight badges |
| CHAMPION | The ELITE FOUR and your rival |
| FIRST CATCH | One POKéMON caught |
| 100 CAUGHT | A hundred species |
| POKéDEX | 150, which is the diploma |
| FULL PARTY | Six carried at once |
| LEVEL 100 | One raised the whole way |
| SHINY | One owned |
| RICH | A hundred thousand in cash |
| HIGH ROLLER | A thousand Game Corner coins |
| ONE DAY | Twenty-four hours played |

There is no Johto to clear, no RED at the top of MT.SILVER and no UNOWN, so
those eleven are not offered. A shiny is what the game draws as one: a Kanto
Pokemon whose DVs are shiny the day it is traded to Gold.

## The twenty-one, on Generation III

Eight badges of the region and one for all eight, each wearing its own drawing
off the trainer card: STONE BADGE to RAIN BADGE in Hoenn, BOULDERBADGE to
EARTHBADGE in Kanto. CHAMPION, FIRST CATCH, 100 CAUGHT, FULL PARTY, LEVEL 100,
SHINY, RICH, HIGH ROLLER and ONE DAY ask what they ask everywhere else. The rest:

| | |
| --- | --- |
| HOENN DEX, KANTO DEX | The region's own Pokedex as its diploma counts it: 200, or 150 |
| NATIONAL DEX | The Pokedex that lists every region, given to you |
| POKéDEX | All 386 |
| SILVER SYMBOLS | Emerald: a symbol from each of the seven Frontier Brains |
| GOLD SYMBOLS | Emerald: all fourteen |

## On Generation IV

Sinnoh has the twenty-one of the generation before it, COAL BADGE to BEACON BADGE,
SINNOH DEX at 150 or Platinum's 210, and a POKéDEX of all 493. HeartGold and SoulSilver
keep Johto's list, both regions' badges and RED at the top of MT.SILVER, without
UNOWN, and count the Pokedex as Sinnoh does: JOHTO DEX at 254, NATIONAL DEX and 493.

## On Generation V

Unova has the same list without HIGH ROLLER, since it has no Game Corner. Black and
White go from TRIO BADGE to LEGEND BADGE, DRAYDEN's on one and IRIS's on the other,
Black 2 and White 2 from BASIC BADGE to WAVE BADGE. UNOVA DEX is what the GAME FREAK
diploma asks for, 152 on the first two and 297 on the later ones, and the POKéDEX all
649.

## Every one is a state, not a moment

An achievement asks what a save has, never what just happened: "eight badges",
not "a badge was awarded". That is the whole of why installing the mod on a save
you have already played works. A state a run reached is still there to read; a
moment is gone.

So a save that was at the Elite Four before the mod existed is awarded everything
it had earned under **one line**, not one each. From then on each new one is
announced as you reach it.

The set lives in the save rather than in the installation, so two slots are two
runs and neither can see the other's. Closing the game and opening it again finds
the same set and says nothing about it a second time. Turning the notice off
still awards them, so a player who wanted quiet does not come back to an empty
list.

A version of this mod that adds achievements to a save that already earned them
summarises rather than firing one notice each, by the same rule.

## The notice

A banner over the map, drawn the way the cartridge draws the sign that names a
town you have just walked into, which is the only thing this game ever puts over
a live map. It carries the achievement's own icon, `ACHIEVEMENT`, and its name.

A badge rings with the fanfare a badge rings with. The POKéDEX and UNOWN ring
like a key item. Everything else takes the jingle a found item plays. None of
them borrows the shiny sparkle: that sound means a shiny Pokemon and nothing
else, and a mod firing it for something ordinary teaches you to distrust it.

The banner waits for a moment it can be read in. A battle, a menu, a text box, a
warp or a running script all hold it until they are done, so it never lands on
top of something you were reading.

Gold, Silver, Red, Blue and Yellow ship neither that sign nor its frame, so the
notice wears the ordinary text box there. Generation III has a sign of its own for
that, and the notice wears it.

## The page

**ACHIEVEMENTS** in the start menu. The count is the first row, then the rest,
eight at a time, scrolled with the d-pad and left with B.

Every row names itself and what it asks, earned or not, so the page can be read
as a list of what to go and do. The icon is the mark: an earned row wears its
badge, item or species, and an unearned one leaves that column blank.

## Settings

In the start menu's MODS entry, and on the mod's launcher page.

| | |
| --- | --- |
| NOTICE | Whether an unlock raises the banner. ON by default |
| NOTICE SOUND | Whether the banner makes a sound. ON by default |

## What it needs

A host that answers what the run has achieved and says when a
field of it moves, raises a mod's banner over the map, keeps a mod's page
behind a start-menu row and says which generation is being played. The mod draws
none of that itself. It reads no world and no battle state, holds no scene node
and composes no pixel.
