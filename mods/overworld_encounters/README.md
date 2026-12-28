# Overworld Encounters

Wild Pokemon walk around on the map instead of appearing during random steps.
Each map holds a limited population drawn from its own active grass, cave and
surf tables, each slot in the share the cartridge gives it. They only walk on
cells where their encounter method applies, they disappear on a map change, and
meeting one starts the normal wild battle. Runs on all twenty cartridges.

Each one walks at most one cell every 1.6 seconds, so you have time to walk
around them. It walks the way a map object does, sliding between the two cells
over the same sixteen passes an NPC spends, and you meet it on either cell while
it is in flight. The population does not step on one beat: each wild waits a
little behind the one before it.

The host owns the walk. The mod asks for one step, a direction, and it asks only
where the host would agree: a cell eligible for the same method the wild already
stands on, not the player's, not one the map's own objects hold, and not one
another wild holds or is walking into.

## The map keeps turning over

Every wild Pokemon leaves on its own, between thirty seconds and a minute after
it appears, and another takes its place. So a route is never the same route for
long: stand on one and its Pokemon, their DVs and their chances of being shiny
are rolled again and again without you leaving the map.

A Pokemon you fight or catch is a departure like any other. The slot it held is
freed and somebody else walks into it, rather than the map being one Pokemon
poorer until you come back.

**A shiny never leaves.** It has no countdown at all, so one that appears while
you are reading a sign is still there when you look up. Only a map change takes
one away, which is what it has always been: a warp, a Fly or a teleport clears
the map and rolls a new one.

The clock counts only while you are walking around. A battle, a menu, the pack
and a text box all stand still, so a long fight costs nobody their place.

On Gold, Silver and Crystal, times of day change what a route offers, and the
map turns over into them rather than snapping: enter a route in daylight and its
day Pokemon are replaced by night ones as each one's own time runs out, and so does
Generation IV. Generation V offers what the season has there. The other eight cartridges offer the same Pokemon at every hour.

## Where they stand

A population is spread over the whole map: each Pokemon is placed uniformly among
every eligible cell, so a route with grass at both ends holds Pokemon at both
ends.

Nobody stands on anybody. A wild Pokemon is never placed on, and never steps
onto, a cell held by the player, another wild Pokemon, or one of the map's own
objects (NPCs and item balls). The host says who is standing where and the mod
does the refusing, so people walking around change where a wild Pokemon may go.
One that an NPC walks onto is left alone rather than pushed or removed, and it
steps clear on its own.

## Shinies and the gold glow

A shiny is visible before the battle: its overworld icon uses the shiny palette,
and the cartridge's own shiny animation and sound play when it spawns and every
ten seconds after. Red, Blue and Yellow have no shiny of their own, so there it
wears the colours and the sound the host gives a shiny in battle on those
cartridges. The icons of Diamond, Pearl, Platinum and the games in Unova have no shiny
colours, so there the animation and the sound alone tell. HeartGold and SoulSilver show the sprite of
their own walking Pokemon, which has them.

**A mod worth extra shiny rolls counts here.** A wild standing on the map is
built by this mod rather than by a step, so it asks the host how many DV words
one is worth and keeps the first shiny one, exactly as the host does. The Shiny
Charm and a Catch Combo therefore reach a route's population as well as a
fishing rod. A Pokemon already on the map keeps the word it was drawn with; the
next one to take its place is drawn with what is true then.

A Pokemon whose four DVs total 50 or more out of 60 glows gold, so you can spot
one worth battling from across a route. About one in sixty-five has it. On
Generations III to V the same share of the six IVs is 155 out of 186, which about one in
four hundred and sixty has.

The glow is the Pokemon's own four colours walked toward a light and back over
0.8 seconds, not something drawn on top, so it can never be confused with the
shiny sparkle, and both the 2D view and a 3D renderer draw it through the same
palette path.

A shiny never glows. On the first two generations it could not: shininess pins
three DVs at 10 and caps ATTACK at 15, so 45 is the highest total a shiny can
have.

The glow changes nothing else. The DVs are the ones carried into the battle, and
a Pokemon caught without noticing its glow is the same Pokemon.

## Setting

`VISIBLE` caps a map at 2, 4, 6, 8, 12 or 16 Pokemon. Six is the default. The top
two rungs are for a screen that fills the window, where eight spread over a whole
route reads as empty.

## Cartridge rules

Species, levels, slot chances, time-of-day rows, swarms, collision eligibility,
DVs, palettes, animation and audio all come from the cartridge through the host.
This mod owns only the population cap, the roaming rules and which Pokemon is
worth a glow. Fishing, Headbutt, Rock Smash, the Bug Catching Contest, scripted
encounters and stationary Pokemon keep their own paths.

The same seed entering the same map produces the same population, given the same
map state: who is standing where is part of the answer, since a Pokemon is never
placed on an occupied cell. Changing `VISIBLE` while standing on a map rebuilds
against wherever people have walked to. What arrives afterwards is drawn from its
own stream, so how long you stood on a route does not change the map you walked
onto.

`tools/overworld_encounters_probe.gd` takes the context the host hands a provider
on a real cartridge map and prints two identical builds and a different seed,
walks a population through the map with a quarter of its cells occupied to prove
nothing spawns or steps onto one, counts two hundred populations by eighth of
the map to prove the placement is spread out, runs the map for a full despawn
span to prove it turns over inside its own limits, holds its cap, hands no id to
two Pokemon, refills the slot a battle freed and leaves a shiny standing, draws
six thousand Pokemon to prove each slot comes up in its own share, and stands a
shiny to prove the host announces it on that cartridge.
