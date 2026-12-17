# Balance notes (M6)

## About 20 hours to the credits
- One played day = one month of Octavia's life; college (the credits) is day 211 (`Cal.college_day()`).
- A day: morning ~40 s, bus card ~10 s, shift 150 s, walk-home fight ~40-60 s, evening ~60 s (an activity,
  the jar, sometimes a family event), night + bills ~20 s: about 5.5 minutes.
- 211 days x 5.5 min = ~19.3 h, plus ~45 quest steps at ~2 min = ~1.5 h, plus training and extra fights:
  about 20-21 hours on a first run. `Tune.SHIFT_SECONDS` is the biggest single lever.

## Money
- A steady B-grade cook who saves what's spare reaches college with about $12,000 (tested in
  `test_m6`): the "MOST OF IT" tier. A full ride ($25,000) needs good grades plus quest payouts.
- Each run shuffles prices by up to 12% (`Tune.PRICE_SWING`) and draws its own random days.

## Fights
- Foes get up to twice as tough over the calendar (`Tune.CALENDAR_HARDER`) and +35% per New Game+.
- Strength still unlocks moves without limit, but its damage stops at Strength 30 (`Tune.STRENGTH_CAP`).
- M6 made punches single-target (HEAVY, SWEEP and weapons still hit the crowd) and a jab no longer
  stops a foe's swing that's already coming: you have to dodge it.
- Measured with a bot that misses some dodges: at day 150 a built-up Duff beats the five
  dine-and-dashers 8/8 with ~95 HP left; a fresh Duff wins with ~60 HP left.
