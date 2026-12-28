# Linking Cord

Some Pokemon evolve only by being traded, which is impossible with nobody on
the other end of the cable. Use the cord on one of them and it evolves on the
spot. It runs on all twenty cartridges: four trade evolutions on Red, Blue and
Yellow, ten on Gold, Silver and Crystal, twelve on Ruby, Sapphire, Emerald, FireRed
and LeafGreen, seventeen on Diamond, Pearl, Platinum, HeartGold and SoulSilver, and
twenty-two on Black, White, Black 2 and White 2.

## Using it

An ordinary item in the ITEM pocket with an evolution stone's submenu: USE,
GIVE, TOSS, QUIT. USE opens the party list under `Use on which #MON?` and the
cord is spent on the Pokemon you pick. On anything else it says
`It won't have any effect.` and is not spent, exactly like a stone.

What it works on, and the held items some of them need, come from the
cartridge's own table. Generation I has the four that hold nothing, CLAMPERL comes
with Generation III, RHYDON to DUSCLOPS with Generation IV, and the last five of these
with Generation V:

| Evolves | Into | Holding |
| --- | --- | --- |
| POLIWHIRL | POLITOED | KING'S ROCK |
| SLOWPOKE | SLOWKING | KING'S ROCK |
| ONIX | STEELIX | METAL COAT |
| SCYTHER | SCIZOR | METAL COAT |
| SEADRA | KINGDRA | DRAGON SCALE |
| PORYGON | PORYGON2 | UP-GRADE |
| CLAMPERL | HUNTAIL | DEEPSEATOOTH |
| CLAMPERL | GOREBYSS | DEEPSEASCALE |
| KADABRA | ALAKAZAM | |
| MACHOKE | MACHAMP | |
| GRAVELER | GOLEM | |
| HAUNTER | GENGAR | |
| RHYDON | RHYPERIOR | PROTECTOR |
| ELECTABUZZ | ELECTIVIRE | ELECTIRIZER |
| MAGMAR | MAGMORTAR | MAGMARIZER |
| PORYGON2 | PORYGON-Z | DUBIOUS DISC |
| DUSCLOPS | DUSKNOIR | REAPER CLOTH |
| FEEBAS | MILOTIC | PRISM SCALE |
| BOLDORE | GIGALITH | |
| GURDURR | CONKELDURR | |
| KARRABLAST | ESCAVALIER | |
| SHELMET | ACCELGOR | |

KARRABLAST and SHELMET evolve when traded for each other; the cord stands for the other
one too.

The held item is consumed, the way a trade consumes it. An EVERSTONE blocks the
cord, the way it blocks a trade. The result is registered in the Pokedex, and a
Pokemon that was never nicknamed takes its new species name. Both message boxes
name it by what it was before, so an unnicknamed ALAKAZAM is congratulated as
KADABRA.

On Red, Blue and Yellow the submenu is the bag's own USE and TOSS, since that
bag has no GIVE and no SELECT.

## Buying it

For 2100, the price of every evolution stone and what the later games charge
for this item. One shelf on each cartridge:

- **Gold, Silver, Crystal:** Goldenrod Dept Store 2F, at the counter that sells
  the ESCAPE ROPE, the REPEL and the POKe DOLL.
- **Red, Blue, Yellow, FireRed, LeafGreen:** Celadon Dept Store 4F, the counter
  that sells the evolution stones, after the last of them.
- **Ruby, Sapphire, Emerald:** Lilycove Dept Store 3F, the counter that sells the
  vitamins, since no counter in Hoenn sells a stone.
- **Diamond, Pearl, Platinum:** Veilstone Dept Store 2F, with the vitamins.
- **HeartGold, SoulSilver:** with the vitamins as well, on Goldenrod Dept Store 4F and
  Celadon Dept Store 5F.
- **Black, White, Black 2, White 2:** with the vitamins again, on Shopping Mall Nine's
  shelves on Route 9.

## Its picture

The first two generations draw no item sprites. The pack is a list of names over
a picture of the pack itself, or a plain list on Red, Blue and Yellow. So the
cord is a name, a quantity and, on Generation II, a description line in the
cartridge's font, exactly like a MOON STONE. The later games draw every item, and
the cord wears the UP-GRADE's picture there: the mod names a cartridge row and
ships no art.

## What it needs

An item row that names an evolution method and whose picture it wears, and a mart
that says which map its counter stands on, which is how a shelf is found where
counters have no number of their own. It needs `api_version` 65, the first host
whose items reach Generation V. The mod draws nothing and writes nothing: it
names the method, and the host runs the same check a trade would, so the species,
the consumed held item, the EVERSTONE refusal, the HP carried across and the new
moves are all decided where the cartridge's own stones decide them.
