# Blind continuation • PR #3 on hold

Base 141e28a6f9db6ffaf9b617a66db2e56d26e3cec9 matched both the branch and PR. Only the private install preset and its accompanying Android notes came from 52eb5c53a7cc00356fb29f8920015f9bc7453f4f. The profile is opt-in. Do not use the default Android export or generate a signing identity.

## Audit against WRR FULL SCOPE.md

Duff supplied the December 15 scope and all nineteen answers together. His answers govern this pass. The checkpoint run and code review exposed the following gaps.

| Milestone | What repeated at the checkpoint | What to verify now | Still open |
| --- | --- | --- | --- |
| M1 · core day | After the first three shifts, two recurring lunch menus fed the same dinner regardless of location. Identical letter grades could yield different tips. | Four slots, one wage, one aggregate grade. Test the ordinary lunch pairs, district orders and a missed service. Family requests can occupy the first three breakfast tickets. | Serving every meal perfectly still leaves many familiar menus. Observe a novice juggling three tickets. |
| M2 · brawler | Heavy and Finisher cleared most groups. Named leads had different tells but the same response worked. | Enemy reads, the + suggestion and the timed Counter change the exchange. Compare Sonny’s trained counter, props, Madison, crowd objectives, both enforcer orders and both manager orders. Losing changes no household money or time. | The controller can still win with a short rotation. Check two thumbs, camera and timing on a phone. |
| M3 · family | Inside each age, ordinary Family time gave the same line and point. Outings mainly left captions. | The age episodes, Madison’s nights, meals, recordings, bus book and five photo tables now connect to orders or move-in. Compare letting the box go with sharing it tonight. Each milestone grants its photo, perk entitlement and a table even with early district access. | Quiet nights without a pending event or a box still repeat. An already learned move brings no second copy. |
| M4 · first four stories | The League, Big Idea, Coupon Wars and Daycare could all finish. Brittany’s corner and schemes rarely affected her next shift. | Test her three jobs and the brunch callback. Win the birthday card and get home for cake. Stall and checkout can introduce bus routes. Daycare admission stays independent of the director’s spar. | Five meetings end well before the end of a busy run. Brittany needs more to do in later weeks. |
| M5 · ten more stories | The Inspector’s files ended in combat without changing later meals. Travel seldom changed work. | Compare each district’s bookings, four follow-ups and eight reopenings. Finish Grandma’s Recipe before the Rival cook-off. Follow Gentrified, Debt, No Sleep, Landlord, Garage Sale, Gig Night and Pageant through the story test. Three ending variants lead to the first college day and credits. | Some branches converge after one activity. Returning crews and repeat guests eventually exhaust their dialogue. |
| M6 · replay and polish | Continuing in one instance did not exercise a cold launch. A route using button signals passed quiet slots. | Run the two-process GUI route below. Check shuffled prices, encounters and calls, endless play, then retained moves and harder NG+. The fallback actors have outlined silhouettes and swappable scene slots. | Measure human play and Galaxy performance, sign privately, check coexistence and verify the two same-revision exports before review. |

### Defaults retained

The compressed calendar changes age on displayed days 1, 13, 31, 55 and 79. A recurring monthly visit in Debt or Big Idea opens three played days after the previous visit. Saving $1,000 and reaching college age are the main path. All 14 stories are elective. Some stories have prerequisites within their own arcs. No run modifiers or monetization. No extra slot costs or elongated waits were added to stretch the calendar.

The original all-story check reported 8,276.4 seconds summed from stepped kitchen and combat clocks over 78 shifts and 37 fights. That number excludes most other activities and has no human timing value. The current automated routes are also excluded from player time.

## From lunch to the family kitchen

Ordinary basket lunch rewards two consecutive fryer plates. At the market table, alternate slaw with a hot dish in either order. Each pair fills one pan up to three. During dinner, Use side replaces a ready ticket’s last station before Plate. The visiting regular’s request is protected. An unused pan can go home via Share box in the evening or at night, in the usual Family time slot. There are ten age and menu combinations, each with a return conversation and a dish for ticket three on the next ordinary shift. Check tests/check_staff_meal.gd for expiry, pause, abandoned shifts and settlement.

## Reading the ring

Named opponents recognize consecutive Jabs or Heavies until their next turn. A + on the opposite action suggests a change. Dodge during a nearby tell, then tap Counter during the opening. Extra momentum applies to a successful answer. Sonny’s training increases its effect. tests/check_reads.gd covers the window and finisher panel. tests/check_pairs.gd covers who leads each round, a loss in the second round and retrying without household costs.

## Local bookings

From day 4, take the bus before Work shift and select Local booking after breakfast. There are three rotations in each district. The familiar menus remain available. Serve hot pairs in the Ninth Ward, verify carbon copies at Market Rows, load skiffs in Riverside and translate tasting calls in Uptown. Targets earn an assist at dinner only, never an additional wage. The market clerk uses your Inspector choices for the evidence, board staffing and duplicate or clock flags. Dispatch can prep the first bag. Check tests/check_neighborhood.gd. Wall overrides use art/kitchen_wall_<district>.tscn.

## Off shift

Choose Octavia from the city list after the first day. Each age has one Kitchen Radio episode. Cut two clips in either order, choose the closing line and try to serve the resulting dish on a regular breakfast rail. A missed order stays in rotation. Room 204 can play the last recording. All five episodes and both clip orders are optional.

Brittany has five meetings starting on days 3, 10, 21, 37 and 56, at most one per day. Keep two promises together. Her own remaining job changes the next meeting, her current role and the dorm card. Check Family calendar for her role. A buyer changes grocery offers, a runner preps ticket two at breakfast and a coach reveals tasting finishes. Her returns desk remembers how you split brunch. Neither spending money nor winning a fight is required. Run tests/check_partners.gd for the two tracks.

## Input verification

From wwr_full run the following with Godot 4.8 and isolated user data. Use the exact order. The second launch reads a paused first ticket saved by the first process. It uses touch presses and finger drags with fixed frames. An earlier run used a wheel, which missed a Web problem scrolling directly over buttons. Test both drag directions in Chromium as well as in the engine. It reads rail state to plan taps. It never calls gameplay buttons directly or writes campaign progress. Measurements are disabled for the automation. The separate playthrough.gd run covers every story via button signals.

```sh
godot --headless --script tests/check_swipe.gd
godot --headless --script tests/check_two_thumbs.gd
godot --headless --fixed-fps 10 --script tests/touch_route.gd -- new
godot --headless --fixed-fps 10 --script tests/touch_route.gd -- continue
```

At f8bea9c a route alternating ordinary lunches and local bookings reached day 79 after 228 seatings across 78 shifts. That route first hit $1,000 on day 12, selected Pass time 128 times, and took Sunday supper 38 times and Double shift 37 times. Players can skip any of those selections. It used 56 sides at dinner and saw 27 breakfasts with a family special on ticket three. The test logs the first funded day, repeated menu titles and voluntary Pass time selections so the next session can compare routes. The controller takes predictable paths through family time and rest. It makes no attempt to measure how long a person spends discovering recipes or learning a fight.

## Reopening after an inspection

The first solved Inspector stage opens a Market Rows follow-up. The enforcer stage adds the Ninth Ward and Riverside. The final case adds Uptown. Off shift, trace a bad lot, fault, delivery or misprint to its destination. Park the evidence freely. Choose one of two ways to reopen, using one slot. Each route gets a different neighborhood dinner with paired tickets. Existing regulars keep their tables on booking nights. Half the dinner served is enough to get the crew to switch sides on later visits. Test both suppliers in all four districts with tests/check_reopening.gd.

## Octavia’s bus book

Look for a paper map in the city menu from day 31, then another page every four days of the kid and teen years. A player can take either detour, undo moves freely or choose quiet family time. Mark costs are distances on paper. No waits, money or mandatory trips. Read finished pages under College fund. Her last rehearsal determines whether the move-in transfer uses the bakery or the library and ferry. Without a rehearsal the original route remains available. tests/check_bus_book.gd covers 24 routes. The GUI run now takes the second detour on all twelve pages.

## Milestones and introductions

Grade now sets the tip once on the aggregate shift (A $14, B $10, C $6, D $0). The $72 base stays intact. The pause card explains thresholds. Story introductions after a successful stall, Coupon Wars checkout and completion of Grandma’s Recipe complement the $100/$500/$1,000 buses. No fight result is needed to open a route. Reaching a district early does not qualify the family for college.

All five fund thresholds now unlock an independent family table, even when the corresponding route or combat perk is already earned. Seat four guests from the clues. The two flexible seats determine who calls in a new breakfast order, its stations, and what the family remembers on the fridge. Ticket two leaves room for Kitchen Radio on ticket one. Requests made but missed remain available. Settled dishes return on rotation. See tests/check_scope.gd and tests/touch_route.gd.

## Resume here

Keep draft PR #3 out of the comparison. The 20-hour target is unverified and the remaining repetition makes it doubtful. In a fresh uncoached run, record the first $1,000, each age change, which stories were picked, voluntary skips and time to credits. Family calendar records local active time by district. It drops background and long idle time and freezes at credits. Record breaks separately. Observe the first night that turns into repeated Pass time, especially after reaching the fund target. Prioritize new reasons to revisit the late game over moving the money or age gates.

Godot 4.8 validates keystore configuration before Android export. The cloud session had no authorized studio signing identity bound to the private preset. No replacement key is permitted. Use the existing signer only, verify its certificate, package, launcher and backup policy, then install beside both old apps without clearing storage. Check pause, force-stop, Continue, independent saves and two-finger input on the Galaxy. The separate package supplies no migration. Verify Web and signed Android from one commit. Drive access was blocked by this cloud network. Only use owner-only storage for verified builds.
