#!/usr/bin/env python3
"""Carries Johto's paintings of Kanto's buildings to Generation I's drawings.

    tools/house_carry.py [--write]

Both cartridges draw Kanto from one sheet: `KANTO` and `OVERWORLD` keep every
house tile in the same slot with the same outline, so a block painted for one is
the painting of the other. `SLOT` names the slots that moved. A tile the later
sheet never places keeps the paint it has.
"""

import json
import pathlib
import re
import sys

from house_learn import apply, learn, predict

SHAPES = pathlib.Path(__file__).resolve().parent.parent / "mods/voxel3d/shape"
KANTO = "KANTO"
OVERWORLD = "OVERWORLD"
SLOT = {78: 29, 79: 60}
ENTRY = re.compile(r'\t\t"tileset": &"(\w+)",\n\t\t"tiles": \[\n(.*?)\t\t\],\n'
                   r'\t\t"paint": \[\n(.*?)\t\t\],\n', re.S)


def read(generation, tileset, slots):
    source = (SHAPES / generation / "houses.gd").read_text()
    houses = []
    for found in ENTRY.finditer(source):
        if found.group(1) != tileset:
            continue
        tiles = json.loads("[%s]" % found.group(2).strip().rstrip(","))
        houses.append({
            "tileset": KANTO, "span": found.span(3),
            "tiles": [[slots.get(tile, tile) for tile in row] for row in tiles],
            "paint": re.findall(r'"([^"]+)"', found.group(3)),
        })
    return source, houses


def main():
    painted = read("gen2", KANTO, {})[1]
    source, houses = read("gen1", OVERWORLD, SLOT)
    tables = learn(painted)
    carried = 0
    for house in reversed(houses):
        filled = predict(house, painted, tables)
        carried += len(filled)
        lines = "".join('\t\t\t"%s",\n' % row for row in apply(house, filled))
        source = source[:house["span"][0]] + lines + source[house["span"][1]:]
        missing = {tile for row, line in enumerate(house["tiles"])
                   for column, tile in enumerate(line) if (row, column) not in filled}
        if missing:
            print("%dx%d keeps its own paint on tiles %s" % (
                len(house["tiles"][0]), len(house["tiles"]), sorted(missing)))
    print("%d tiles carried into %d drawings" % (carried, len(houses)))
    if "--write" in sys.argv:
        (SHAPES / "gen1" / "houses.gd").write_text(source)


if __name__ == "__main__":
    main()
