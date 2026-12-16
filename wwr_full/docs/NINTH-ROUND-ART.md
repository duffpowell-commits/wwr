# ART PASS ONLY — NOT THE BAKE-OFF BUILD

## Ninth Round base kitchen (first pass)
Source geometry created in this repository; only the six presentation slots are replaced. No character assets, owned legacy build source, purchased content, clocks, tickets, cameras, line spots, controls or UI modified. Regional kitchens that reuse the equipment slots inherit the props, but custom wall slot names are distinct and do not carry the Ninth Round sign.

The stove silhouette, board/knife, fryer baskets, ingredient wells and off-center white plate stack all sit within the existing slot footprints. Centers at the counters remain available for live dishes. The wall sign is stock 3D text, not the HUD. KHR_materials_unlit vertex shading and dark face boundaries give the comic treatment without runtime light/shadow or textures.

| Workpiece | Triangles | Vertices | Packed geometry bytes |
|-----------|-----------|----------|-----------------------|
| kitchen_wall | 600 | 1200 | 22800 |
| kitchen_prep | 252 | 504 | 9576 |
| kitchen_grill | 348 | 696 | 13224 |
| kitchen_fryer | 276 | 552 | 10488 |
| kitchen_cold | 348 | 696 | 13224 |
| kitchen_plate | 288 | 576 | 10944 |

Total **2,112 triangles on 6 unlit geometry surfaces**, plus 2 text labels and their font atlas. No extra texture downloads. This is source topology/draw submission design, not native-device measurements. The original editable dimensions and reproducible generation are in `tools/ninth_round_art.cjs`. Run `node tools/ninth_round_art.cjs` in the project to regenerate the GLTF. TSCN adapters are hand-maintained.

### Rendered proof
Godot 4.8.0 Compatibility; Chrome for Testing 159 local WebGL software renderer. Baseline 8a6d0944a3e0ee559d4123379d0ac1502c46744b. Both exports use the same scripts, project, export settings, live Day 1 ticket seed and camera. Blank saves at 360×780 and 450×800. Real touch: New Game → Family time → Work shift → Prep on griddled onion melt → Pause. Same selected ticket advances to Grill; visually confirms moving cook/dish and all five labels visible; standard portrait sign is readable under the HUD. This is local browser evidence, not mobile GPU or APK acceptance. Runner aim is visual review only. Web pack 286,064 → 343,948 bytes (+57,884); same 32,012,415 byte WASM.

## Pack pass: use the saved copies

- [Kenney Food Kit 2.0](https://kenney.nl/assets/food-kit) original saved archive SHA-256 `cdad90853682499b94c9fda2f87678b24bfd8f3264e0ed323f6b6a27fd7c6f6f`; extracted `Models/OBJ format/plate.obj` SHA-256 `b2f7b04e7cee5cf8328d3bb1cd04249cbbc157ae8f3941967ab1a21c6b10da38`. Two neutral cream plates replace the original square stack without changing a live dish.
- [Kenney Furniture Kit 2.0](https://kenney.nl/assets/furniture-kit) original saved archive SHA-256 `e67652d0932cee41683f74711c03d3e192a2af9979ef8e6b237711f5482d46b0`; extracted `Models/OBJ format/kitchenCabinetUpperLow.obj` SHA-256 `0b64129a485f9fc297c5a49b46c0174bc6dca07840d1dc481bd1a1a3743588b8`. Small right wall cabinet replaces one spice shelf; turned, resized and recolored teal and brass. An original thin non-collision floor runner grounds the equipment. Regional kitchens share the plates; cabinet and runner remain Ninth Round wall art.

Own extraction kept exact editable meshes and both included CC0 notices in `tools/kenney-src`. `.obj.source` avoids importing source dependencies. The generator uses vertex colors instead of using or redistributing the Food texture atlas and Furniture MTL. No new pack downloads, Meshy, permission, purchase, or gameplay changes. Keep comparisons private.

New source geometry **2,596 triangles** (+484), still 6 unlit mesh surfaces plus 2 labels. In the rendered pass, Web pack 343,948 → 354,076 bytes (+10,128) on the same Godot runtime. Chromium 159 actual touch with empty saves: 360×780 griddled onion melt Prep → Grill → Plate, 450×800 market salad Prep → Cold → Plate, both 1/7 served and successful Pause. Sign, controls and next-ticket selection intact. Cloud reset after draw; reconstructed meshes from the same pinned source files, geometry settings and generator and matched byte sizes (wall 32,607 and plate 52,940). Not an Android or pacing test. No merge or publish.
