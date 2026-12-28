# pokerecomp mods

Mods for [pokerecomp](https://github.com/Decryptu/pokerecomp), the recompilation of
the first five generations of Pokemon. Each mod is GDScript under `mods/<id>/` and
installs as a `.zip` on every platform the game runs on.

## The mods

Every mod runs on eleven cartridges: Red, Blue, Yellow, Gold, Silver, Crystal, Ruby,
Sapphire, Emerald, FireRed and LeafGreen. Those marked "All twenty" also run on
Diamond, Pearl, Platinum, HeartGold, SoulSilver, Black, White, Black 2 and White 2.
`follower` stays off HeartGold and SoulSilver, whose own cartridge walks a Pokemon behind
you, `shiny_charm` off Black 2 and White 2, whose own cartridge gives one, and `voxel3d`
off all nine, which are in 3D already.

On Black, White, Black 2 and White 2, nobody has played a whole run by hand with the mods
on, finished a randomized game or bought the Linking Cord in a shop. These four games are
behind Settings > Advanced > Dev cartridges.

| Icon | Mod | Version | Cartridges | What it does |
| --- | --- | --- | --- | --- |
| <img src="docs/icons_4x/voxel3d.png" alt="" width="64" height="64"> | [`voxel3d`](mods/voxel3d/) | 0.18.1 | All eleven | Draws the overworld in 3D, built from the cartridge's own tiles, from Kanto to Hoenn. Sky colours follow the clock, water is animated, and you can move the camera. Battles happen on the map you were standing on. Menus stay 2D and pixel-perfect. |
| <img src="docs/icons_4x/randomizer.png" alt="" width="64" height="64"> | [`randomizer`](mods/randomizer/) | 0.9.0 | All twenty | Randomizes a playthrough from a four-digit seed: wild Pokemon, gifts, starters, trades, items, badges, shops, stats, types, movesets, evolutions, moves and trainer teams. Key items and badges are placed where the run can still reach them, and the seed and that placement are saved with the game. |
| <img src="docs/icons_4x/follower.png" alt="" width="64" height="64"> | [`follower`](mods/follower/) | 0.8.0 | Eighteen | One of your Pokemon walks behind you. Pick which one from its party menu, choose whether it stays out on a bike or on water, and put it away with one key. Face it and press A to pet it. It can also pick up hidden items. |
| <img src="docs/icons_4x/overworld_encounters.png" alt="" width="64" height="64"> | [`overworld_encounters`](mods/overworld_encounters/) | 0.9.0 | All twenty | Wild Pokemon walk around on the map instead of appearing during random steps. Up to sixteen per map, taken from that map's own encounter table. Each leaves after half a minute and another takes its place, so a route keeps rolling. Shinies never leave, and Pokemon with very high DVs or IVs glow gold. |
| <img src="docs/icons_4x/hidden_stats.png" alt="" width="64" height="64"> | [`hidden_stats`](mods/hidden_stats/) | 0.5.0 | All twenty | Adds a page to a Pokemon's stats screen showing its DVs and its stat experience, or its IVs and EVs from Generation III on. |
| <img src="docs/icons_4x/linking_cord.png" alt="" width="64" height="64"> | [`linking_cord`](mods/linking_cord/) | 0.5.0 | All twenty | An item that evolves trade-only Pokemon without trading. Sold on the second floor of Goldenrod Dept Store, the fourth floor of Celadon Dept Store and the third floor of Lilycove Dept Store, and beside the vitamins from Generation IV on. |
| <img src="docs/icons_4x/quality_of_life.png" alt="" width="64" height="64"> | [`quality_of_life`](mods/quality_of_life/) | 0.6.0 | All twenty | Ten conveniences, each with its own setting and none on until you turn it on: field moves without a Pokemon that knows them, Repel renewal, EXP from catches, PC in the start menu, running at bike speed while B is held, an EXP rate from x0.5 to x4, an Exp. Share that pays the whole party, type effectiveness hints, stat stages and a weather indicator. |
| <img src="docs/icons_4x/shiny_charm.png" alt="" width="64" height="64"> | [`shiny_charm`](mods/shiny_charm/) | 0.5.0 | Eighteen | Complete the Pokedex, get your diploma from the GAME designer in Celadon, Lilycove, Sinnoh or Castelia City, and he hands you a Shiny Charm. While it is in your bag, wild Pokemon are three times more likely to be shiny. |
| <img src="docs/icons_4x/catch_combo.png" alt="" width="64" height="64"> | [`catch_combo`](mods/catch_combo/) | 0.5.0 | All twenty | Catch the same species over and over and its wild Pokemon are drawn with more DV words, so a shiny comes sooner. The Let's Go games' Catch Combo, on the rungs they use, counting a catch from grass, water, a rod, a tree or a rock. A box after each catch says how long the combo is now. |
| <img src="docs/icons_4x/achievements.png" alt="" width="64" height="64"> | [`achievements`](mods/achievements/) | 0.6.0 | All twenty | Thirty achievements on Johto, nineteen on Kanto and up to twenty-three on Generation III: one for each badge, and the rest for the Pokedex, a shiny, a level 100 and the rest of what a run is remembered by. A banner over the map says which one you just got, drawn the way the game names a town you walk into, and a page in the start menu says which are left. Install it on a save you have already played and it reads what that save has and awards all of it under one line. |

## Installing

Two routes, both ending in the same installer.

**Follow this index.** In the launcher's mods page, add:

```
Decryptu/pokerecomp-decrypt-mods
```

The launcher accepts the feed URL too:

```
https://decryptu.github.io/pokerecomp-decrypt-mods/index.json
```

Either one lists everything above; picking a mod downloads and installs it.
Uninstalling a mod from an index leaves its row behind so you can reinstall it
in one press.

**Or install a `.zip` by hand.** Take an archive from
[Releases](https://github.com/Decryptu/pokerecomp-decrypt-mods/releases) and use
**Install** on the same page, or drop it on the window where the OS allows that.
A mod installed this way belongs to no index, so the launcher files it under
"Installed from a file" and removing it deletes it.

Following an index means trusting whoever publishes it, so the game follows none
until you add one. Nothing here asks for a permission a hand-picked `.zip` would
not.

## Building an archive

An archive holds one mod, at its root or in a single folder, and its manifest id
has to match the one the index advertised:

```sh
sh tools/package.sh voxel3d
```

The result lands in `dist/`, with `icon.png` and `thumbnail.webp` inside it if
the mod has them.

## Developing

See [`docs/CONTRIBUTING.md`](docs/CONTRIBUTING.md) for the local loop and for
what a mod is allowed to touch.

## License

MIT, in [`LICENSE`](LICENSE). No ROM, save file or extracted cartridge cache is
in this repository or in any mod it publishes, and no mod decodes a cartridge
itself: geometry, colour and text all come from what the host game decoded from
the player's own copy.

The exception is a mod's `icon.png` and `thumbnail.webp`, which are cartridge
pixels, painted and photographed by `tools/mod_icons.sh` from a cartridge you
supply, so that the launcher has a mod to show. Nothing else ships as art.
