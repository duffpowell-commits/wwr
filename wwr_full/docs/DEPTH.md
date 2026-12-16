# Blind continuation • PR #3 on hold

Base 141e28a6f9db6ffaf9b617a66db2e56d26e3cec9 matched both the branch and PR. Only the private install preset and its accompanying Android notes came from 52eb5c53a7cc00356fb29f8920015f9bc7453f4f. The profile is opt-in. Do not use the default Android export or generate a signing identity.

## Provisional audit at that checkpoint

The linked brief and interview were inaccessible from this environment. This audit uses PLAN, SCENE-LEDGER, CAMPAIGN-PRODUCTION, the game code and a fresh run of tests/playthrough.gd. Verify against the originals before review. Duff’s answers take precedence.

* M1. Slots, one paycheck and a free street loop work. After day three most ordinary workdays offer identical lunch and dinner forks regardless of bus stop. Changing the order of two courses rarely changes the next shift.
* M2. The controller wins nearly every ordinary bout with heavy attacks and a finisher. Named leaders and ring objectives add some variation. Check defensive play and actual multitouch on hardware before tuning difficulty.
* M3. Regulars remember a dish. Groceries lead to supper. In contrast, repeated Family time taps within an age yield one line and a generic relationship point. Outings mainly leave captions. Brittany’s ledger and the title corner do little for her life outside those stories.
* M4. All four early arcs are traversable. Retain the separate stall, deposit and family rules. Carry what happened at brunch into a later decision with Brittany.
* M5. The ten other arcs and all buses are reachable. Three Inspector deductions lead to records and combat but resolving the case leaves the lunch rail unaffected. Give each neighborhood work of its own and let the evidence change how the cooks handle a later inspection.
* M6. The ending, endless and NG+ work via signals. The baseline test called Continue in the same scene, walked a predetermined route and skipped quiet slots. Its 8,276.4 seconds sum simulated kitchens and combat only (78 shifts and 37 fights). This is neither a measured run nor evidence of 20 hours. Use separate processes and actual input for the route check. Keep an unassisted human run and Galaxy checks outstanding.

Keep the 78-day age curve, optional side stories and $1,000 threshold intact. A full workweek of duplicated selections or an idle clock cannot close the gap.

## Local bookings

From day 4, take the bus before Work shift and select Local booking after breakfast. There are three rotations in each district. The familiar menus remain available. Serve hot pairs in the Ninth Ward, verify carbon copies at Market Rows, load skiffs in Riverside and translate tasting calls in Uptown. Targets earn an assist at dinner only, never an additional wage. The market clerk uses your Inspector choices for the evidence, board staffing and duplicate or clock flags. Dispatch can prep the first bag. Check tests/check_neighborhood.gd. Wall overrides use art/kitchen_wall_<district>.tscn.

## Off shift

Choose Octavia from the city list after the first day. Each age has one Kitchen Radio episode. Cut two clips in either order, choose the closing line and try to serve the resulting dish on a regular breakfast rail. A missed order stays in rotation. Room 204 can play the last recording. All five episodes and both clip orders are optional.

Brittany has five meetings starting on days 3, 10, 21, 37 and 56, at most one per day. Keep two promises together. Her own remaining job changes the next meeting, her current role and the dorm card. Check Family calendar for her role. A buyer changes grocery offers, a runner preps ticket two at breakfast and a coach reveals tasting finishes. Her returns desk remembers how you split brunch. Neither spending money nor winning a fight is required. Run tests/check_partners.gd for the two tracks.

## Input verification

From wwr_full run the following with Godot 4.8 and isolated user data. Use the exact order. The second launch reads a paused first ticket saved by the first process. It uses touch events, wheel input for scrolling and fixed frames. It reads rail state to plan taps. It never calls gameplay buttons directly or writes campaign progress. Measurements are disabled for the automation. The separate playthrough.gd run covers every story via button signals.

```sh
godot --headless --script tests/check_two_thumbs.gd
godot --headless --fixed-fps 10 --script tests/touch_route.gd -- new
godot --headless --fixed-fps 10 --script tests/touch_route.gd -- continue
```

The working-parent route served 228 seatings over 78 shifts, saved $6,600 and reached the first college day on day 79. The controller takes the quickest paths through recurring family time and rest. The last two life stages still lean heavily on familiar nights. Even a perfect run says little about players discovering recipes or learning a fight.

## Reopening after an inspection

The first solved Inspector stage opens a Market Rows follow-up. The enforcer stage adds the Ninth Ward and Riverside. The final case adds Uptown. Off shift, trace a bad lot, fault, delivery or misprint to its destination. Park the evidence freely. Choose one of two ways to reopen, using one slot. Each route gets a different neighborhood dinner with paired tickets. Existing regulars keep their tables on booking nights. Half the dinner served is enough to get the crew to switch sides on later visits. Test both suppliers in all four districts with tests/check_reopening.gd.

## Octavia’s bus book

Look for a paper map in the city menu from day 31, then another page every four days of the kid and teen years. A player can take either detour, undo moves freely or choose quiet family time. Mark costs are distances on paper. No waits, money or mandatory trips. Read finished pages under College fund. Her last rehearsal determines whether the move-in transfer uses the bakery or the library and ferry. Without a rehearsal the original route remains available. tests/check_bus_book.gd covers 24 routes. The GUI run now takes the second detour on all twelve pages.

## Resume here

The bus map now fills the gap between the header and controls. Tap the next stop directly or use the equivalent buttons. The map test exercises actual touch events. Inspect at 390×844 as well as 450×800.

Keep PR #3 a draft. The first independent pass should time an uncoached game, especially what players choose after saving $1,000 and which stretches become automatic. The opening, ordinary dinners outside the new menus, routine evenings and late combat still need pacing evidence. Compare the supplied originals to this provisional audit as soon as they are available. The cloud machine could not reach the documents or owner-only Drive. Godot 4.8's Android preset validation requires a configured keystore even in an unsigned rehearsal. No authorized studio signer was available. Never provision a replacement key. Run separate physical-device and coexistence checks before a handoff.

## Scope attachment pass

The owner supplied WRR FULL SCOPE.md with all nineteen December 15 answers. It supersedes the earlier note about missing documents. Grade now sets the tip once on the aggregate shift (A $14, B $10, C $6, D $0). The $72 base stays intact. The pause card explains thresholds. Story introductions after a successful stall, Coupon Wars checkout and completion of Grandma’s Recipe complement the $100/$500/$1,000 buses. No fight result is needed to open a route. Reaching a district early does not qualify the family for college.

All five fund thresholds now unlock an independent family table, even when the corresponding route or combat perk is already earned. Seat four guests from the clues. The two flexible seats determine who calls in a new breakfast order, its stations, and what the family remembers on the fridge. Ticket two leaves room for Kitchen Radio on ticket one. Requests made but missed remain available. Settled dishes return on rotation. See tests/check_scope.gd and tests/touch_route.gd.
