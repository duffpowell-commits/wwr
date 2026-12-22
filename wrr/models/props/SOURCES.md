# Set props: sources, licences, hashes

Every binary under `models/props/` with where it came from. All are CC0; nothing here needs credit,
but credit is kind (Dec 21 art pass: the street, furniture and counter pieces were replaced by studio-made ones in
`scripts/places.gd`, `scripts/rooms.gd` and `models/props/wrr/`, and removed from the game): Kay Lousberg (KayKit), Kenney (kenney.nl), Quaternius, 3DAssets.dev.

Dec 21: Duff picked the KayKit Restaurant Bits kitchen over Kenney's. The kitchen W-rows (W1, W2, W5,
W9, W10) now come from `kaykit/`; Kenney keeps only what KayKit has no piece for (fries, knife block)
and the apartment, office and daycare rows. See `docs/ART_SET_PASS.md`, "Kitchen source".

## dojo/ — Martial Arts Dojo and Fight Stages (3DAssets.dev)

- Source: https://3dassets.dev/packs/martial-arts-dojo-and-fight-stages
- Licence: CC0 1.0 Universal (pack page and site FAQ, checked 2026-12-20)
- Pulled from: Drive 'WRR Install Packs' / wrr-dojo-gym-pack.zip, 52,915 B, sha256 1c8ca306f962abd4069ad70dc1740e55470b34436cee0d761324f8d16cdcc682
- Files renamed from martial-arts-dojo-and-fight-stages-<name>-<id>.glb to <name>.glb; bytes unchanged. They require KHR_mesh_quantization, which Godot 4.8 refuses; addons/wrr_gltf_quant (import-time only) lets the importer read them.

| File | Bytes | SHA-256 |
|---|---|---|
| `dojo/boxing-ring.glb` | 28,276 | `b23336e7f844696b3ed0c2178745158ecbc543b0fe002875c21ddd5e6dafe991` |
| `dojo/corner-stool.glb` | 8,964 | `c93cb282045fb5575e6ae20422fdcb8a852965345cc13acd442a80c682369f0c` |
| `dojo/dumbbell-set.glb` | 34,060 | `f52723e99d53c5a9ee7f26eb434f5af35632b28ecc0145f465b04bf5d71b32cb` |
| `dojo/flat-bench.glb` | 5,196 | `6de3e127b6d7be106999c04ee4a27e197f8081fa97d0e4ea76a32c8a0546a4d6` |
| `dojo/heavy-bag.glb` | 31,908 | `73993501f1914126dee5e04d68acaab748759e4c53ffc34aab970937b5dd5ed5` |
| `dojo/kettlebells.glb` | 28,728 | `04093312237704c1d74d1fa7d4b7407df50c8ac7eb856620812a1f5e4bd01f6a` |
| `dojo/mirror-wall.glb` | 6,292 | `000b6bf1956c40e769b298fb47bcf851e8be525f90b6ea3f70080501289a7c86` |
| `dojo/ring-bell.glb` | 17,940 | `4450a426312420cc3cc9c1119cf7357c1f1b17d47f4f7ce3b702e8b7ba892f84` |
| `dojo/weight-rack.glb` | 97,388 | `52c2ed88fe8bfaf0e2ad398e06d7e534d912246665087c3ae159b9ad16bd7c3c` |

## kaykit/ — KayKit Restaurant Bits 1.0 (Kay Lousberg)

- Source: https://github.com/KayKit-Game-Assets/KayKit-Restaurant-Bits-1.0 (www.kaylousberg.com)
- Licence: CC0 1.0 Universal (`kaykit/LICENSE.txt`, copied from the pack)
- Pulled from: Drive 'WRR Install Packs' / kaykit-restaurant-bits.zip, 3,130,929 B, sha256 83abc343a8bc5f275e5bec99e544a8fa2b66e9e49ee24af4fa446042fc321c07 (the zip the Dec 20 dispatch attached)
- Files copied unchanged from `addons/kaykit_restaurant_bits/Assets/gltf/` (each .gltf with its .bin and the shared texture). In game the gradient atlas is swapped for a flat WRR copy built in memory (`scripts/kaykit_look.gd`); the files on disk are not edited.

| File | Bytes | SHA-256 |
|---|---|---|
| `kaykit/LICENSE.txt` | 862 | `4da4ad3a3face68a71c11c8adc8e93017fdeb8fd67fcb0ca8286bd9c3dbbf674` |
| `kaykit/cuttingboard.bin` | 2,212 | `5b2e7f063f3ddea8ef54e9d248cd18966d11e4a5ce4e2aa2486fc1e4ed9efb26` |
| `kaykit/cuttingboard.gltf` | 2,966 | `8e21f1d8ed779beb58dc7e159adba88a0a0317b53ce3d75e380841ff393b0072` |
| `kaykit/food_burger.bin` | 62,308 | `449ac7849b4bfb2dac8858d8c54435bd452a6115b5c1393cb555357cc5b1c861` |
| `kaykit/food_burger.gltf` | 3,066 | `1d2f6b52ead42cb513f5ae7a71b56a98286c68035518b746857abd95ecdf28f6` |
| `kaykit/food_dinner.bin` | 44,744 | `cdab092747bd4cdafaf8966e0d510f227e7becd695d71d312a3055fdfa098e47` |
| `kaykit/food_dinner.gltf` | 3,065 | `d5882d178346c41305152ee9199d7fbee3fa8e34704292e906d13372f374a242` |
| `kaykit/food_ingredient_burger_cooked.bin` | 7,264 | `d3fd36b8ecda288ac50c04f95045df4cff8e71dbb96894cc3efbb7b0bbffa13e` |
| `kaykit/food_ingredient_burger_cooked.gltf` | 3,092 | `7efb5080c7cd9d21c03c39f1ba767554f186abb4fb1fcac95daaeaaf914ec2b7` |
| `kaykit/food_ingredient_burger_trash.bin` | 7,264 | `da1b40551869253f751dc01a6ef9a2b455924d3f75a765385ea120c13a8e519b` |
| `kaykit/food_ingredient_burger_trash.gltf` | 3,090 | `b1ded7414dad7c1e1337cd5c2e3644551e32b9bda8db1d8fa0ad7d020ab82a57` |
| `kaykit/food_ingredient_burger_uncooked.bin` | 6,688 | `00a3325a8e73fc285260809282762bee92ac7e07230e052415736a48054f538b` |
| `kaykit/food_ingredient_burger_uncooked.gltf` | 3,096 | `46f1e48ac0ca67a7c10dcdceae4d7c15db5e97cf2ce5a2e979996f59b43cda25` |
| `kaykit/knife.bin` | 4,560 | `6aedd2b31bb2162725ce1a58e3e7ee4d909fc9bebeeb28dc2447243e5f8bbc20` |
| `kaykit/knife.gltf` | 3,039 | `5e2b8210e96da58603f7a03460243d3eafe5123942a0a3feaf9730092bc43022` |
| `kaykit/restaurantbits_texture.png` | 21,070 | `1bfff8f880c5e5e1b793bc46fa1f91149b7f70766174a817b3d5962495c5e40f` |

## kenney/ — Kenney Furniture Kit 2.0 + Food Kit (via Foxboard library seed)

Kitchen pieces moved to KayKit on Dec 21; the Kenney kitchen files were removed. Still used: fries and the knife block (KayKit has neither), and the home, office and daycare rows.

- Source: https://github.com/duffpowell-commits/Foxboard/pull/25 (branch claude/library-seed-day0, head 8bb987bd817bf6172fff92732aaa62de98d85de9)
- Licence: CC0 1.0 (kenney/kenney-furniture-kit.txt, kenney/kenney-food-kit.txt, copied from Foxboard library/LICENSES/)
- Pulled from: Foxboard library/exports/3d/props/furniture/ and food/
- Files copied unchanged; each SHA-256 matches Foxboard library/manifest.json.

| File | Bytes | SHA-256 |
|---|---|---|
| `kenney/food/Textures/colormap.png` | 10,715 | `75baf74d9483a0fc56ac21ceba346fbe16fc24a2a1bf0524c53e6bbe802e1153` |
| `kenney/food/fries.glb` | 59,228 | `fa172a6333404a473db7b98a6c9a2b74adab1e1181d92bcd39625b89df55d377` |
| `kenney/food/frying-pan-lid.glb` | 13,856 | `0ef3b50b783fdd86fb75f141b194c70d8d98a7f97dd7fd00c5c31b643b3d7af2` |
| `kenney/food/frying-pan.glb` | 19,216 | `66cd36e3361d47f068cd1fc06df422b550058adde2017f306ed93dad7c3d2b9f` |
| `kenney/food/knife-block.glb` | 20,204 | `cef03be799fed3befbd09f44d883ea9b1c050f9dcb00fa1e5b9cd924a4c8517e` |

## quaternius/ — Quaternius House Interior (via Foxboard library seed)

- Source: https://github.com/duffpowell-commits/Foxboard/pull/25 (branch claude/library-seed-day0, head 8bb987bd817bf6172fff92732aaa62de98d85de9)
- Licence: CC0 1.0 (quaternius/quaternius-house-interior-39.txt, copied from Foxboard library/LICENSES/)
- Pulled from: Foxboard library/exports/3d/props/interior/
- Files copied unchanged; each SHA-256 matches Foxboard library/manifest.json.

| File | Bytes | SHA-256 |
|---|---|---|

## wrr/ — made in the studio

- Source: modelled in code by `tools/build_fryer.py` (Blender's `bpy` 5.3.1 Python module). No pack geometry, no paid tool.
- Licence: the studio's own work.
- 2,140 triangles, one material, one embedded 64 x 32 swatch texture. Rebuild it with the script; don't edit the GLB.

| File | Bytes | SHA-256 |
|---|---|---|
| `wrr/fryer.glb` | 56,924 | `3f58e42ae27d390a081e22158fb1929fa0bbd3d96bb90745f9b052442f3b7356` |
