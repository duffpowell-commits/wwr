# Replaceable visuals

Place a PackedScene at `art/<slot>.tscn`; if absent, the game draws block-color placeholder meshes. The visual root is a Node3D at floor level, Y-up, actors about 1.5 m high. Colliders, input, damage, save IDs, and story triggers belong to game code, not those nodes.

Slots include `duff`, `street_opponent_0` through `street_opponent_4`, `home_facade`, `market_facade`, `river_facade`, `uptown_facade`, `pan`, `chair`, `baby_monitor`, and `prep_tray`. The title icon is `art/icon.svg`. The combat props are original placeholder geometry, not final character likeness or licensed art.
