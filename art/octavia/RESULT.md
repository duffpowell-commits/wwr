# Octavia age ladder: four Meshy models at gameplay class

Branch `claude/octavia-ladder`, base wwr main `2b862b1`. Built by Claude, Dec 20, 2026 (CT). Not merged,
not wired into the game (integration is its own lane, after Duff sees the stills).

## What Duff approved (via Torque, Dec 20 ~12:14 AM CT)
- Four ages: baby, toddler, adolescent, teen. Source: Drive "WRR — Octavia" /
  "Octavia — Four-Age Reference Sheet v3.png" (Drive id 1bxvH5c0a9xOyBYIVW6K-ahKtXuGoF-XP,
  1344x756, SHA-256 `b15c152bc838050b31c8608f67aa039b47a0f076c403575a50b1d1b25a39cc63`).
- One Meshy task per age, no rigging, gameplay class 8–12k triangles (Amendment 1), hard cap 180 credits.
- Six-stage fold, for the integration lane: `kid` and `big_kid` use the adolescent model, `teen` covers the
  college credits shot (scripts/cal.gd has six stages; four models).

## Spend
| Age | Meshy task | Status | Credits |
|---|---|---|---|
| baby | 01a2922c-0be3-732c-a7e3-4b57ce2ff026 | SUCCEEDED | 30 |
| toddler | 01a2922c-20b3-754f-885c-304266d17d1c | SUCCEEDED | 30 |
| adolescent | 01a2922c-2cb0-7670-b87d-90a5d0547aaf | SUCCEEDED | 30 |
| teen | 01a2922c-3906-72dd-b07f-feff2299b7c6 | SUCCEEDED | 30 |
| **Total** | | | **120 of the 180 cap; no retries used** |

Before the first submit: CLI planner `meshy make crops/baby.png --dry-run` estimated 30 per task; balance 629.
After: balance 509 (`meshy balance`). Credits per task are each task's own `consumed_credits` (meshy/tasks.json).

## Settings (Meshy CLI 0.4.0, image-to-3d)
The sheet is front-view only, so single-image image-to-3d. `--model-type standard --should-texture true
--enable-pbr false --texture-resolution 2k --remove-lighting true --target-formats glb`, one shared
`--texture-prompt` (meshy/tasks.json), `--pose-mode a-pose` for toddler/adolescent/teen, `auto` for baby.
Inputs: crops/*.png, each figure cut from the sheet (paper and floor shadow flood-filled out from the
border; sneakers kept), padded square, 1024 px RGBA (tools/crop.py).

## Reduction to gameplay class (free, Blender 5.3.1 via bpy)
1. Weld the vertices Meshy splits along every UV seam (`remove_doubles` 0.00005). Without this the reduction
   tore the surface open along those seams; the first pass showed dark cracks on arms and jeans.
2. Split at the neck; collapse-decimate head to 3,500 and body to 6,500 triangles; rejoin (tools/lod.py).
3. Re-bake base colour from the full-detail master onto a fresh UV layout at 2048 px, JPEG in the GLB
   (tools/rebake.py). Without this the reduced UVs smeared the shirt stripes.

| Age | Master tris | Runtime tris (Blender) | Runtime tris (trimesh recount) | Runtime bytes |
|---|---|---|---|---|
| baby | 1,035,436 | 9,999 | 9,999 | 1,194,740 |
| toddler | 1,316,662 | 9,998 | 9,998 | 1,227,348 |
| adolescent | 1,033,236 | 10,000 | 10,000 | 1,193,304 |
| teen | 1,118,756 | 9,999 | 9,999 | 1,280,264 |

## Files
- `wrr/models/octavia/octavia_<age>.glb`: runtime models, one textured mesh each. No code references them yet.
- Masters (the untouched Meshy downloads, 33–42 MB each, ~145 MB total) are kept OUT of git by Duff's call
  (Dec 20, 2026): they would sit in every clone forever with no LFS. A copy is in the project's shared files
  (`wrr/octavia-masters/`). A task's assets may also be downloadable again from Meshy by its task id in the
  Spend table (unverified: how long Meshy keeps them). Their SHA-256s, to check a copy or a re-download:
  - `octavia_adolescent_meshy.glb` `4a43a81c7e121a7a3ca9191b70ccadae7979d2b6b9966199a3a4b2e7f6823e8f`
  - `octavia_baby_meshy.glb` `6758189ad8d96351d2f6d87346a9d40835955e24571c2811e31e9979b64d1b86`
  - `octavia_teen_meshy.glb` `9c1deb07d3389b1615d703e2256e3f8fd9cfcc10d71b2b1e85e1a0c69cb9d017`
  - `octavia_toddler_meshy.glb` `11bb11cc5668c9c7e7dd84d9d8250b50c73bfe33019606e35e5ee0b78977f77d`
- `art/octavia/renders/`: Cycles CPU stills of the runtime models: front, three-quarter, back (512x640),
  `phone390` (312x390), `octavia_ladder_contact.png` (all twelve), `octavia_ladder_phone390.png`.
- `art/octavia/crops/`, `art/octavia/tools/`, `art/octavia/meshy/` (task records without download URLs; LOD stats).
- `art/octavia/SHA256SUMS`: every committed file above, paths from the repo root (`sha256sum -c art/octavia/SHA256SUMS` from the root).

## Verified / not verified
- Verified: four SUCCEEDED tasks at 30 credits each (meshy/tasks.json); triangle counts by two independent
  counters (table above); SHA256SUMS; the renders are of the runtime GLBs, not the masters.
- Looked at by Claude: the reduced + re-baked adolescent matches a render of its full master
  (front and back); all four read cleanly front/three-quarter/back in renders/octavia_ladder_contact.png.
- NOT verified: Godot import (no Godot binary in this session); phone performance; Duff's visual approval.

## For the integration lane (not done here)
- Every model is normalised to ~1.9 units tall. Scale per stage to look.gd heights (toddler 0.8, kid 1.05,
  big_kid 1.3, teen/college 1.6); the baby needs its own scale for the crib.
- The sheet shows the baby STANDING, so the baby model stands. home.gd lays the placeholder baby in the crib
  (rotation). Options: stand her in the crib holding the rail, or a lying pose later (that needs rigging,
  which was out of scope tonight).
- art.json slot `octavia` + the six-stage fold above.
- No cut-in (25–35k) LOD was made tonight; it can be cut from the masters at no Meshy cost when needed.
