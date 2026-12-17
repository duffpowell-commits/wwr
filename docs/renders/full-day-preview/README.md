# Full-day preview render evidence

Actual Godot 4.7.2 engine captures supplied by Duff in the checksummed full-day review archive for local commit `ef9b53d`. The recovered source blob hashes matched that patch chain. These are not newly captured CI or physical-device screenshots.

- [Wake in the apartment](00-wake.png)
- [Kitchen station interaction](04-wash.png)
- [Next morning](15-next-morning.png)

The full-day prototype uses contextual fixed-grade station completions, not the earlier variable-scoring first-shift minigame. Known visual gaps: overlap between kitchen top signs and HUD, character occlusion, brighter-than-intended steel, apron clipping and untied hair. Software-rendered CI #1304 verified staged parsing, model, touch and rendered full-day save/resume parity; actual Android acceptance remains pending. The separate full-day APK was not included in the review archive. The older 2D `export_candidate.sh` remains a historical helper tied to its original branding assumptions; use the separate `prepare_full_day.sh` staged project for this candidate.

`dish-pit/`: dish-sink minigame (Nov 30), actual Godot 4.7.2 engine captures. Landscape 844×390, portrait 390×844 and 360×800, large text + high contrast, and a rotation mid-plate. Two human-paced gameplay recordings (video only). Details in `tools/after_work/full_day/README.md`.

`dish-pit-polish/`: dish-pit visual polish (Dec 1). Labelled BEFORE (`082f5c6b`) / AFTER engine renders, portrait 390×844 and landscape 844×390, for scrub, rinse, racked, high contrast and rotation mid-plate, plus after-footage (video only).
