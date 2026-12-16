# ART PASS ONLY — NOT THE BAKE-OFF BUILD

## Ninth Round base kitchen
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

Considered Kenney's CC0 Food Kit and Furniture Kit. Neither was imported. The on-counter equipment now reads with original geometry; a specific fries or burger asset in a station slot would look wrong on other orders. No Meshy/account/share change, paid assets, private reference imports, gameplay patch, release, or merge.
