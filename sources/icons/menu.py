#!/usr/bin/env python3
"""The app menus' icons (the categories, Favorites, Places), for KDE's own menu and Dot Menu alike: an 11x11 dot grid each.
   sources/icons/menu.py     writes them into both icon themes"""
import os
G = {
 "applications-development": """
...........
...#...#...
..#....#...
.#....#..#.
#.....#...#
#....#....#
#....#....#
.#..#....#.
..#.#...#..
...#...#...
...........""",
 "applications-education": """
.....#.....
...##.##...
.##.....##.
#.........#
.##.....##.
...##.##..#
..#..#..#.#
..#.....#.#
..#.....#.#
...#####..#
...........""",
 "applications-games": """
...........
...........
..#######..
.#.......#.
#..#....#.#
#.###.....#
#..#...#..#
#...###...#
#..#...#..#
.##.....##.
...........""",
 "applications-graphics": """
...........
###########
#.........#
#.......#.#
#.........#
#..#......#
#.###...#.#
######.####
###########
###########
...........""",
 "applications-internet": """
...#####...
..#..#..#..
.#..#.#..#.
#...#.#...#
#..#...#..#
###########
#..#...#..#
#...#.#...#
.#..#.#..#.
..#..#..#..
...#####...""",
 "applications-multimedia": """
###########
#.........#
#...#.....#
#...##....#
#...###...#
#...##....#
#...#.....#
#.........#
###########
...........
..#######..""",
 "applications-office": """
.#######...
.#.....##..
.#.....###.
.#.......#.
.#.#####.#.
.#.......#.
.#.#####.#.
.#.......#.
.#.###...#.
.#.......#.
.#########.""",
 "applications-science": """
...#####...
....#.#....
....#.#....
....#.#....
...#...#...
...#...#...
..#.....#..
..#######..
.#########.
.#########.
..#######..""",
 "applications-system": """
....###....
.##.###.##.
.#########.
..##...##..
###.....###
###.....###
###.....###
..##...##..
.#########.
.##.###.##.
....###....""",
 "applications-utilities": """
...........
...#####...
...#...#...
###########
#.........#
#..#...#..#
####...####
#..#####..#
#.........#
###########
...........""",
 "applications-other": """
###.....###
#.#.....#.#
###.....###
...........
.....#.....
....###....
.....#.....
...........
###.....###
#.#.....#.#
###.....###""",
 "applications-toys": """
.....#.....
.....#.....
...#####...
..#.....#..
.#..#.#..#.
.#.......#.
.#..###..#.
..#.....#..
...#####...
..#.....#..
.##.....##.""",
 "bookmarks": """
..#######..
..#.....#..
..#.....#..
..#.....#..
..#.....#..
..#.....#..
..#..#..#..
..#.#.#.#..
..##...##..
..#.....#..
...........""",
 "compass": """
...#####...
..#.....#..
.#.....#.#.
#....###..#
#...#.##..#
#...#.#...#
#..##.#...#
#..###....#
.#.#.....#.
..#.....#..
...#####...""",
 "view-history": """
...#####...
..#.....#..
.#...#...#.
#....#....#
#....#....#
#....###..#
#.........#
#.........#
.#.......#.
..#.....#..
...#####...""",
}
ALSO = {"applications-network": "applications-internet", "preferences-system": "applications-system"}      # the same picture under a second name
HEAD = ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 22 22" width="22" height="22"><defs><style id="current-color-scheme" type="text/css">'
        '.ColorScheme-Text{color:#fcfcfc;}</style></defs><g class="ColorScheme-Text" fill="currentColor">')
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../icons"))
for theme in ("nothing-dots", "nothing-dots-light"):
    for name in [*G, *ALSO]:
        rows = G[ALSO.get(name, name)].split()
        assert len(rows) == 11 and all(len(r) == 11 for r in rows), name
        dots = "".join('<circle cx="%d" cy="%d" r=".85"/>' % (2 * x + 1, 2 * y + 1) for y, r in enumerate(rows) for x, c in enumerate(r) if c == "#")
        # System Settings' own icon is preferences-system, so only the symbolic one is ours
        for n in (name, name + "-symbolic")[name == "preferences-system":]:
            with open("%s/settings/%s.svg" % (theme, n), "w") as f: f.write(HEAD + dots + "</g></svg>\n")
    # KDE's menu asks for this one by its symbolic name only
    with open(theme + "/settings/system-log-out.svg") as f, open(theme + "/settings/system-log-out-symbolic.svg", "w") as g: g.write(f.read())
