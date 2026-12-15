# Town preview (T-063): engine captures and software-GL measurements

Godot 4.8 stable, Compatibility renderer, Mesa llvmpipe under Xvfb. Real touch-input walk-through (`test_town.gd`), source `4ed9b150`.
Matched 844x390 and 390x844 captures. Frame times are software-rendered and probably capped near 60 Hz: they say nothing about a phone's GPU.
Primitives and draw calls per zone are in `bench-*.txt` (all zones 20k to 37k primitives, 38 to 61 draws).
Procedural stand-ins, not final art: see `docs/art/town_hero_gaps.md`.
