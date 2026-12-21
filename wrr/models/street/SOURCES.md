# Street set pieces: sources, licences, hashes

Kenney city kits, CC0 1.0 (each pack's own License.txt is next to it). Credit is not required, but
credit is kind: Kenney (www.kenney.nl). Used by `scripts/city_kit.gd` and `scripts/street_sets.gd`
for the street (bus stop), alley and doorstep fights. Only the pieces the sets place are copied in.

Pulled from Duff's Google Drive on 2026-12-21 (kenney.nl itself is not reachable from the build
sandbox). Files are copied unchanged from each zip's `Models/GLB format/` folder; the GLBs load
their pack's `Textures/colormap.png`, also unchanged.

| Pack | Version (License.txt) | Drive zip | Zip SHA-256 |
|---|---|---|---|
| `kenney_city_commercial/` | City Kit Commercial 2.1 | kenney_city-kit-commercial_2.1.zip | `f8b09b081c2bb88bcc126e2dec1cb40fd0dad7e7e591b6c26aaefe96fb35276b` |
| `kenney_city_suburban/` | City Kit Suburban 2.0 | kenney-city-kit-suburban.zip | `5869c35cf30b1c87bdb2d197b6d325eebadd2ef08ea27f04797e8e08d77a9a39` |
| `kenney_city_roads/` | City Kit Roads 2.2 | kenney-city-kit-roads.zip | `374a4552115cbd11b4ec5c930ee31a533562dc78a09af249a655d03f7ea3b959` |

`Textures/colormap_wrr.png` in each pack is ours, not Kenney's: the same atlas recoloured to the WRR
palette by `tools/recolor_city.py` (rerun it if a colormap.png changes). It is the only file here
that differs from the zips.

| File | Bytes | SHA-256 |
|---|---|---|
| `kenney_city_commercial/License.txt` | 708 | `c38cee408d022e57e44e49f1cd655c2fe0dc881a07b881276b795215cdc0de69` |
| `kenney_city_commercial/Textures/colormap.png` | 11002 | `191bec3889aaaca5018380038fecc129ebb5c2182879a099b7b538b3fa050b5d` |
| `kenney_city_commercial/Textures/colormap_wrr.png` | 4895 | `034a0839db222f2747001a85fb51496bb606251a2bf40c314bd903296910f686` |
| `kenney_city_commercial/building-a.glb` | 108936 | `5cf220f90ee3f21e7abe38055ca409a48aa8ef1d5ffab6e2deb99e5a5e1ed5e0` |
| `kenney_city_commercial/building-b.glb` | 106408 | `3b5d3ac0799c024781d92bb15971d42f4f8e380554dc5cf6a40c2f07d948947a` |
| `kenney_city_commercial/building-d.glb` | 95160 | `40605608e9aca0c98e294acff4af0f74afa417a51d589be490ca98f33ce4c2f5` |
| `kenney_city_commercial/building-g.glb` | 166356 | `9a28fa2fdfac07492ee95589882213cfd6eb32d6752cb3b2f5404604c676d27a` |
| `kenney_city_commercial/building-h.glb` | 127384 | `6881613ce218bb33a0f56137d4d33b00d307c47e518fbb21ccba1083efbea896` |
| `kenney_city_roads/License.txt` | 703 | `d23f51360ca2cd81711bc5b09ddfb28ac94da96d7ca2dbdef12c50f33f35c353` |
| `kenney_city_roads/Textures/colormap.png` | 11428 | `a48e2962661ae44368ffddf3054f80ed8491d082b757dcc3011184cd9a98b185` |
| `kenney_city_roads/Textures/colormap_wrr.png` | 5013 | `281433fe0e342e7ce77c7a3d898d163f9a7f0bef3151d414acfe5fd844a9f4fe` |
| `kenney_city_roads/construction-cone.glb` | 7056 | `50ceae45cd1d71f738a8f7c40f8b6b46f360063c2754bf717aae54013d6f2ee4` |
| `kenney_city_roads/dumpster.glb` | 24400 | `d87d4a812567d0e8b91c545387d758aa18f7652eb8fc0aed2513a83abb988dd6` |
| `kenney_city_roads/light-curved.glb` | 9492 | `154dcce9d58ec2cd165e26c91a89c97bdd2838cf06d255099b3570df84f82ec6` |
| `kenney_city_roads/light-square.glb` | 6996 | `6230d136c8883d7f9bc1b86f0309077e452e26e5e1e587ef1b77abef3c5f047c` |
| `kenney_city_roads/road-sign-stop.glb` | 10720 | `0991181f37171daf8d2501e436a688e46ea2bcebb5e27aa451640fcbaab107ef` |
| `kenney_city_roads/traffic-light.glb` | 20344 | `6c9ee253b7370e1043168493b2e662b349484a0cdd02100cff04d9d8d1bd9abb` |
| `kenney_city_suburban/License.txt` | 706 | `d778fa769a89a7d9f167bc337fdf8fc2144e47d9abb0c35eb6ad897c0ee24d0a` |
| `kenney_city_suburban/Textures/colormap.png` | 11784 | `9b5de86078c25ef02351a80d35ff3c978693a1044565b73eedd9ae9b5b80665d` |
| `kenney_city_suburban/Textures/colormap_wrr.png` | 19422 | `3ff8cafa665c7e1a624f48a9cc2fdbf62bce1929f83021f5b06cefe03554db72` |
| `kenney_city_suburban/fence.glb` | 9672 | `073bd2000ac51879516d49f835d5156dac4d5038085380b1232858fc3f562d02` |
| `kenney_city_suburban/planter.glb` | 20368 | `a876e87d908f0397dcaf94b7705835447825c4c5b39195319535415386542c17` |
| `kenney_city_suburban/tree-large.glb` | 5812 | `16d1f95c149bc727a953a473cf20bf21de9bf1a88747c4f9d2eeb4ac7d43e291` |
