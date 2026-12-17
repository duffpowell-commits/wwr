# WRR apartment — S26 Ultra debug preview, 0.3.0

Base: isolated `preview/after-work-loop` commit `6b2041e`. Scope: visual consistency, interaction readability, mobile rendering/startup cost, separate debug packaging. Consequence model `evening.gd`, production `Shift`, `Life`, `Daily`, `SaveGame`, production scenes, and Duff's canonical GLB/texture/animation files are byte-identical to the base. No merge or publication.

## Visual audit

Compared actual 915×412 engine captures against the existing painted living-room artwork (`assets/art/bg_living_night.png`) and the owner's approved porch illustration. They share muted olive/rust textiles, warm practical lighting, darker wood and cool evening exterior tones; the old 3D render was conspicuously bright orange, with a teal couch and white window.

| Before | Preview improvement |
|---|---|
| Saturated brick, floor and window | Neutralized, darkened existing kit material instances; warmer local lamps and cool night-window crop from the existing apartment painting. Morning changes to the original blinds/daylight material. |
| Flat teal couch and orange rug | Muted olive couch, rust striped throw, simple dark rug edging. No source art replaced. |
| Flat cutaway and real-time shadows | Slightly lower camera, soft batched static contact shadows and Duff foot shadow; no real-time shadow map. |
| Large HUD strip and context only at bottom | Compact charcoal/gold status strip, large gold nearby label/ring, responsive joystick thumb. No new actions, costs, HUD meters or interaction positions. |

The scene is still a stylized low-poly preview, not a faithful painting reconstruction. No new family dialogue, new wardrobe, or production art approval inferred. The staging helper skips only the family rig construction call in its disposable copy (the original preview loaded them and immediately removed them). Canonical production builder unchanged.

## Measured evidence

Matched same host/window, Godot 4.7.2 Compatibility llvmpipe, 915×412, same idle arrival fixture and 100 timed frames after warm-up. Actual individual before/after frames show the apartment, fridge prompt and morning journal.

| Metric | Before | After |
|---|---:|---:|
| Mean frame time | 30.67 ms | 16.52 ms |
| Median frame time | 30.13 ms | 16.24 ms |
| p95 frame time | 38.67 ms | 21.29 ms |
| Draw calls | 60 | 39 |
| Primitives | 52,980 | 27,573 |

Mean time improved ~46%, draw calls ~35%, primitives ~48%. Ready timing was 4.84 s before vs 1.09 s after in this run, not a controlled cold-start benchmark. In the after graphical touch suite, 844×390 frame sample averaged 15.30 ms, 44 draws while a contextual label was visible. No S26 FPS or thermal claim from software rendering.

Verification: 36 consequence/persistence assertions (including uninterrupted/resumed parity); 79 graphical/touch assertions (all six locations, label, thumb, collisions, time/affordability, three outcomes, replay, resume, 844×390 and 915×412); root 609 PASS; porch 159 PASS. All commands exited zero; existing shutdown resource warnings remain. Final same-source Linux embedded-pack export started in graphics mode and exited normally. Android device startup remains unverified: no USB device or emulator available in cloud, ADB daemon cannot create its default home directory in sandbox.

## Android package

- `WRR After Work 3D Preview`, `com.duffpowell.duffquest.afterwork3dpreview`, version 3 / 0.3.0-debug, arm64-v8a, min SDK 24 / target 36, debuggable.
- Dedicated app package and `user://after_work_preview.json` in `WRR After Work 3D Preview` custom data directory. No existing game package or save path touched.
- Separate local debug certificate `CN=WRR Apartment Debug, O=Local Preview, C=US`; SHA-256 `62c928782837612e1e7ba27d864d22886c2d1a9088a94dac66e42dd0c4cd430a`. APK v2 and v3 signatures verified; 16 KiB native library alignment check and ZIP integrity passed. Main/Launcher alias and packaged apartment scene/custom data name verified. This is not the production keystone.
- Godot direct export produced duplicate provider authorities. Preview-only `repair_preview_manifest.py` corrects AndroidX startup authority to `.androidx-startup` before alignment/signing; manifest diff confirms precisely one attribute changed, 1,454 nonmanifest entries byte-identical. Repair tests verify exact output, idempotence and refusal of other app IDs. Both providers now distinct, launcher points to GodotApp. This is static verification, not a device install claim.
- Reproduce from fresh staged project (`prepare_3d.sh`), import, `godot --headless --path <staged> --export-debug Android <unsigned.apk>`; then `WRR_PREVIEW_DEBUG_PASSWORD` environment variable supplied separately to `tools/after_work/sign_preview.sh <sdk-build-tools> <unsigned.apk> <dedicated-debug-keystore> <new-signed.apk>`. The helper refuses any other app ID or nondebug APK. Keep the same dedicated debug key for later preview updates; the private key remains outside the repository and review archive, never use it for production.

See `S26-CHECKLIST.md` for physical test gate. Keep the preview isolated until owner acceptance; no publication or production signing.
