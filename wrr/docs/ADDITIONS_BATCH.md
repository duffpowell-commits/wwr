# WRR additions batch — build receipt

Torque dispatch, Dec 27 2026, 14:42 CT. Base main `44b8a0f2a2c46e0bea515d88d0b95dd9e397c612`, branch `gpt/wrr-additions-batch`. One draft PR, no merge/publication. #63/#64 are exempt never-merge jam drafts.

## Scope

- Items 1 and 2 already landed on the dispatched base in #70 (independent review and Vig's actual QA accepted it, Build 179 post-merge). No changes to grill, cook timing/labels, input, pause, combat windows, encounter rosters or approved art.
- Rotate the two existing after-shift encounters: odd days Bus Stop Brawl, even days Dine and Dash. Fixed Day 1 and Day 2 (three Dine and Dash foes) remain unchanged. Seeded morning fights, random doorstep and Full Moon doorstep fights still use the original draws. This prevents any consecutive fresh days from having the same walk-home/doorstep chain without new art, encounter IDs, or dialogue.
- Alternate home evening opening, spent, all three activities and age-specific family activity narration using saved day parity. The old lines are untouched; no new spoken Madison line or other dialogue edits.
- Wage floor remains $11/hour (6 hours); grade premium per hour F $0, D $0.20, C $0.40, B $0.60, A $0.80, A+ $1.00. A grade affects the wage shown on the existing pay row; tips, permanent quest raises, and capped time bonus to the jar still apply separately.
- From Day 2, supplies cycle through -$2, $0, -$1, -$3 relative to the applicable age bill before existing price scaling. Day 1 bills, age/ramp, rent, perks and twists stay as before. The cycle never raises an old day's bill, protecting a legacy save whose SPARE deposit already reserved the original amount. Actual carried debt is itemized on the existing bill card.
- Dollar-valued version-7 fields stay unchanged, with monetary transactions rounded at cent precision and the live jar using actual priced/modified bills. Continue recognizes old settled after-shift IDs; a pending, not-yet-completed walk-home fight follows the new rotation. No re-pay, no repeated fight reward, no new save field, and no changes to save serialization/loading, resume targets, or quest settlement.

## Verification before PR

- All 38 fetched source originals matched the exact base Git blob hashes; local checkout is intentionally partial (no full art import/build). Godot 4.8 stable ran the exact relevant rule scripts and data in an isolated project, with only a local Look.lite stub for the unrelated render setting. No screenshots or full rendered claim.
- Baseline regression: 100 seeds × 210 days had 1,213 consecutive identical two-fight chains; all six grade wages were $66; normal unscaled Days 1–4 bills were all $35.
- New `tests/additions_rules.gd` (registered in full `tests/run_tests.gd`): 36 checks pass, including 21,000 seeded day plans with zero repeated chains, untouched morning/porch draws, all grades + time bonus/raises, bill changes, even/odd lines, existing v7 file load, legacy completed fight marker, coin-to-$100 milestone, saved perk, cent-precise SPARE/payment, cold reload, carried debt.
- Existing `tests/batch1_rules.gd`: 47/47 pass; new + existing = 83 checks.
- 275 existing extracted rule checks pass (economy, kitchen, timing, game/day/save, family, quests, buffers, town ramp, debt, Glitch, full-run saver); no script errors. Six all-F 210-day simulations finish owing $0; one B-grade saver (random seed not captured) finished day 211 with $10,093.50. Godot reported an exit object-leak warning in the extracted suite (not a script error); no full-suite/asset claim.
- Exact JSON comparison: removing only the new evening_alt object leaves all original dialogue identical. Save version 7, to_dict/from_dict, save_game/load_game, _swap_in, save_again, resume_target are byte-identical to base. Separately loaded a v7 save actually written by the original base Game.save_game; every field matched, with after_shift resume and completed old encounter recognized. No Octavia, art, signing, export or workflow files are changed.
- Full repo rule suite and official signed APK/Web Actions outputs need confirmation at the exact pushed head. The old QA goal file is not mounted here; Torque's dispatch and recorded board summary supplied scope.

## Vig and independent reviewer handoff

Review at the pinned PR head including all rule checks with `cd wrr && tools/test.sh`. Actual Web play: use an existing install/profile and cold Continue after shift payroll and after an already-settled fight; verify no extra wage/fight or lost progress. Fresh Day 1–4 normal inputs: observe prior kitchen clarity and Day 2 three-foe on-ramp, Day 3 vs 4 encounter IDs, alternating evening open/activity, grade pay row and nightly bills, jar SPARE and $100 bus pass. Check 844×390 toast and bill card including carried-over line. Verify Android artifact/signing through existing Actions run before delivery. No gameplay acceptance or merge claimed by builder.
