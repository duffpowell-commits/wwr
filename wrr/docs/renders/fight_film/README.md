# Two whole fights at 60 frames a second

`two_fights_60fps.mp4` is DINE AND DASH (five men), then THE ROOF (the Landlord and one man), start to finish.

- Made by `tools/fight_film.sh`: every frame is drawn, then the next, so it plays at full speed however slow the machine is.
- Duff is on day 30 with his own 100 health, and so is everybody else with theirs. The bot plays like a good player: it reacts
  late, misses dodges and fumbles. The takes are seeded (`seg_film` in `tools/autoplay.gd`), so the same code films the same fights.
- It shows how the fights look and move. It says nothing about how fast a phone draws them.
