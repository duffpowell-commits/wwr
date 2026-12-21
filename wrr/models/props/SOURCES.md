# Set props: sources, licences, hashes

Every binary under `models/props/` with where it came from. All are CC0; nothing here needs credit,
but credit is kind: Kenney (kenney.nl), Quaternius, 3DAssets.dev.

No KayKit files are installed. The KayKit Restaurant Bits zip came with the dispatch, but every kitchen
W-item it named is a Kenney file (see `docs/ART_SET_PASS.md`, "Kitchen source"), so KayKit isn't
credited here.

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
| `dojo/platform-stage.glb` | 5,168 | `e225289317fdef7b5977a48026cc6c1b2008e4dca4ab77b2ad01fcd3f15e555a` |
| `dojo/podium.glb` | 7,468 | `bfdca216b405fe278b449f97000b7bb1ab8883b2f60718d96664f140192ac9da` |
| `dojo/ring-bell.glb` | 17,940 | `4450a426312420cc3cc9c1119cf7357c1f1b17d47f4f7ce3b702e8b7ba892f84` |
| `dojo/weight-rack.glb` | 97,388 | `52c2ed88fe8bfaf0e2ad398e06d7e534d912246665087c3ae159b9ad16bd7c3c` |

## kenney/ — Kenney Furniture Kit 2.0 + Food Kit (via Foxboard library seed)

- Source: https://github.com/duffpowell-commits/Foxboard/pull/25 (branch claude/library-seed-day0, head 8bb987bd817bf6172fff92732aaa62de98d85de9)
- Licence: CC0 1.0 (kenney/kenney-furniture-kit.txt, kenney/kenney-food-kit.txt, copied from Foxboard library/LICENSES/)
- Pulled from: Foxboard library/exports/3d/props/furniture/ and food/
- Files copied unchanged; each SHA-256 matches Foxboard library/manifest.json.

| File | Bytes | SHA-256 |
|---|---|---|
| `kenney/food/Textures/colormap.png` | 10,715 | `75baf74d9483a0fc56ac21ceba346fbe16fc24a2a1bf0524c53e6bbe802e1153` |
| `kenney/food/burger.glb` | 34,536 | `b982f15d980ef49f3aa295fda03b1926b0b9a29d3d000d139e111d734474c99b` |
| `kenney/food/cooking-knife.glb` | 5,380 | `4bec734243cb3e8fa636e17a4ef27828bdaecfc8ac23bd847b9b86f6945cb4d2` |
| `kenney/food/fries.glb` | 59,228 | `fa172a6333404a473db7b98a6c9a2b74adab1e1181d92bcd39625b89df55d377` |
| `kenney/food/frying-pan-lid.glb` | 13,856 | `0ef3b50b783fdd86fb75f141b194c70d8d98a7f97dd7fd00c5c31b643b3d7af2` |
| `kenney/food/frying-pan.glb` | 19,216 | `66cd36e3361d47f068cd1fc06df422b550058adde2017f306ed93dad7c3d2b9f` |
| `kenney/food/knife-block.glb` | 20,204 | `cef03be799fed3befbd09f44d883ea9b1c050f9dcb00fa1e5b9cd924a4c8517e` |
| `kenney/food/meat-patty.glb` | 9,092 | `7f4e82eed617530fa0ff583f27aa68f19632124fd0160c81354680d928f662e3` |
| `kenney/food/plate-dinner.glb` | 27,908 | `f6085c9caae201e0d2f0e6ea816ba3ed38e22df0eb08b10c0b9356b0212ad18f` |
| `kenney/furniture/bear.glb` | 11,884 | `fd87c08f81dcd652b1f7f61afae9d1f040fa1322ac4ddda6f543ed423b954aed` |
| `kenney/furniture/bedDouble.glb` | 23,368 | `c49b33e7d797d2ba1111895587dba7ff63b17a712eb9b4ceeb40a598f73e476c` |
| `kenney/furniture/bookcaseOpen.glb` | 18,020 | `750702218d68c062b15dfef6ab06a4014d1cfa8bd05f02e57c53b7e13bec157c` |
| `kenney/furniture/books.glb` | 6,864 | `b8dc56e5d29f6fc1f4727fccb1b9642627fee9942c48060a00034e98df02701c` |
| `kenney/furniture/chair.glb` | 10,756 | `c8a11eec93e89e31250ba91afc1b8d56c3bec7ae86640fd1239f595ff4180883` |
| `kenney/furniture/chairRounded.glb` | 17,156 | `53f4933ec547179c499f04dbda1231cf44b83ec82c7f4ab981cdf680aee5c973` |
| `kenney/furniture/computerScreen.glb` | 6,404 | `5942cbad29a2d2b956619569926e81d50a4174403d592fece6556e57632dc643` |
| `kenney/furniture/desk.glb` | 15,048 | `0164fe828f028b321730fb8c74502e353583f751be74da1682d42fff7d3c5a42` |
| `kenney/furniture/dryer.glb` | 17,760 | `d8b727612fdfc141c0b56360f75b897f1b71d3420c8c0942b5ec626bd3c8303c` |
| `kenney/furniture/hoodLarge.glb` | 4,652 | `e9b60fa02bba74d99103e8ba9d7ca99fbd99299bc57c4f5f84b2add2a6a3afcc` |
| `kenney/furniture/kitchenBar.glb` | 6,004 | `792c3d31e60c8a8d8c7a28cf7d1efe004c5a601adc1b163a8799dde32c1b559d` |
| `kenney/furniture/kitchenCabinet.glb` | 10,444 | `7238c57778935ae25db5e57e9f7af3ba7068c71b005ff7cfbff3b6f3b1a13200` |
| `kenney/furniture/kitchenFridge.glb` | 20,116 | `8af4f4bbb1b5525ad8226e97926a5af60fa8fb20a3cb74dbda5328a9d320dbab` |
| `kenney/furniture/kitchenStove.glb` | 54,324 | `3239edb36295dfca9530a9b9a6ad0aff98ce62e7cf8d13ca2a5a1a6b2a904656` |
| `kenney/furniture/washer.glb` | 48,104 | `0c9704df1817d2699b72305b96cde097c9558bacabaef2fd5ab1ff4c03b81abf` |

## quaternius/ — Quaternius House Interior (via Foxboard library seed)

- Source: https://github.com/duffpowell-commits/Foxboard/pull/25 (branch claude/library-seed-day0, head 8bb987bd817bf6172fff92732aaa62de98d85de9)
- Licence: CC0 1.0 (quaternius/quaternius-house-interior-39.txt, copied from Foxboard library/LICENSES/)
- Pulled from: Foxboard library/exports/3d/props/interior/
- Files copied unchanged; each SHA-256 matches Foxboard library/manifest.json.

| File | Bytes | SHA-256 |
|---|---|---|
| `quaternius/Couch_Medium1.glb` | 22,112 | `35f1308a81582360d25de3f24b0b314f6b6c6c92f578819a98ebf84aedf7500c` |
| `quaternius/Shelf_1.glb` | 6,296 | `41194972b56f1a172cd4e1e76fad455f1e041d3ef88d0a4350983a9c95e5fe88` |
| `quaternius/Shelf_2.glb` | 7,568 | `e80686389a11e39db63344c65420e5eea0890541532dbfff7e82933bdacd63f6` |
