# WRR: full-length campaign production

Duff's Dec 15 clarification sets the gate: playable credits are necessary, but the blind comparison waits for a substantive roughly 20-hour game and a measured run. The existing demo artifact is frozen. No competition inspection, no new publishing route, no placeholder duration claims.

| Playable block | Target time (not measured) | What has to carry that time |
| --- | ---: | --- |
| Ninth Ward | 3h | Home life before the first rush, Sonny tutorial bouts, three Brittany schemes, two apprenticeship services, neighbors and league qualifying stories. |
| Market Rows | 4h | Between shifts and childcare, make smart shopping choices, compare a weekly receipt, and stage the Inspector storyline across distinct restaurant layouts. |
| Riverside | 4h | Recurring arrivals, several real delivery routes, rotating debt collectors, Grandma's recipe scavenger route, and a family visit distinct from work. |
| Uptown | 5h | Consequential rival/labor choices, new station and menu combinations, landlord climb with varied floor objectives, corporate opening shift and walk-in finale. |
| College runway | 4h | Playable age changes, family elective scenes, fund decisions, optional late-game rematches and Octavia's first day. Credits and NG+ remain available without grinding activities that no longer reveal anything. |

Do not make these numbers hard time locks, repeated busywork or quotas. Prototype evidence only verifies route and rules. Record unassisted checkpoint times, failures, and optional activities completed. If too short, add distinct interactions that matter. If too long or repetitive, cut filler. Confirm on a real Android phone before a “finished” handoff. A browser launch cannot substitute for Android acceptance.

## Set-piece pass under construction

- The League's porch can require a clear zone and the birthday match spawns a second wave.
- Coupon Wars now has a real basket, changing prices, offer policy and receipt. The aisle fight has a separate space-holding objective. The story route now has a walkable three-aisle room and checkout.
- Brittany's portable service needs sanitation, has different capacities and ticket rates, and pays sales rather than the restaurant wage. The pancake scene sends the player through distinct pickup markers; the player allocates a pancake, then uses that paper trail to challenge the next month’s pitch.
- Daycare's interview has multiple rounds. The household form now controls admission independently of the optional spar. The final family action has two physical pickup routes, a pause screen, retry or equal untimed access. Sonny offers optional combo courses outside qualification.
- Other encounter configurations are first-pass objective variation, not finished bespoke sets. No age-duration or studio review claim.

## Ninth Ward production slice

- Five distinct age-specific apartment episodes are staged in a walkable apartment. Walk to the two household tasks and then choose at the kitchen table. Partial tasks persist through Continue; committing spends one time slot and records the option exactly once. Fund milestone photos appear on the staged fridge.
- Sonny's sparring corner teaches reacting to a tell, dodging, and countering in its open timing window. Pass three reads to finish. Practice versions and the qualifying story use the same controls. Errors restart the rep, never cost household money or time.
- The title card is held until Octavia's birthday gate. The first round is one-on-one without props; the second adds the other fighters. Brittany’s two corner choices change recovery and opposition. Cake is still a separate family beat rather than a payout for combat.
- Point the exact project at Game → apartment walk → partial save → reload → table choice → Sonny's timed controls and the birthday card. Swappable stand-ins mark the unpolished environment. This is the Ninth Ward expansion’s first slice, not a finished chapter duration claim or an export.

## Market Rows • Inspector

Three distinct locations (lunch counter, bakery, Ninth Round). Move by stick or tap a station to walk, read three pieces of evidence per kitchen, and infer what the slips and times prove. A mistaken inference gives a reason without consuming money or time. The initial report uses one errand slot. The later two confrontations remain brawls and leave household time alone. Continue restores the last examined station, collected evidence and chosen approach. Leaving voluntarily keeps clues without trapping the save inside the investigation.

Run tests/check_inspection.gd and tests/playthrough.gd. Review touch controls on a phone. Neutral props are replaceable case_<station> slots. No claim of chapter length. Next: household receipts and Riverside.

## Market receipts and Riverside dispatch

The fridge now compares this week's checkouts with last week's, including spending, trips and discounts. The last three-category basket can be repriced without paying or using a slot. Current and prior week totals use cents and the same calendar as bills.

Gig Night adds a six-stop route card. Three authored runs cover meal delivery, a fare that starts a separate brawl and a soup run carrying a marked college tip. Detours can cost a punctuality bonus but never the base fare. No real waiting. A parked route survives and an active one cold-loads at the same stop. Tests: check_routes, check_dispatch_scene and the full playthrough. More Riverside production needed: Grandma's scavenger trail and recurring debt collector situations. No new Android or duration claim.

## The borrowed tin

The Riverside church sale has three clues and a lid deduction, saved independently from Inspector notes. Grandma’s test batches, the rival cook-off and opening night now use composed tickets with multiple timed stations, including the family specials on regular shifts after the arc. The rail shows when each step is ready. Check both paths using tests/check_specials.gd, tests/check_tin.gd and the campaign playthrough. Work remains on debt collectors, recurring services and later-life content.

## Riverside • The Debt

The velvet envelope now opens a payment slip. Preview what remains after an installment, protect the weekly $90 or settle in full after the two collectors. Payment uses one slot, leaving costs nothing. The magician's receipt counter requires holding a clear area, the bus papers require a relay. Neither brawl pays a cent or costs time. Check tests/check_debt.gd and the campaign playthrough. The ledger and three-day story calendar carry across Continue. Remaining work includes later household visits, Uptown and a measured first run.

## Madison and first day

On evenings in the Ninth Ward, relationship 3/8/16 opens three two-part events in order. Each saves the first answer before commitment and uses a single evening on completion. On move-in day choose an earned photo, pack two objects, follow Octavia’s route clues, and say goodbye. The room reflects the box contents and evenings. Credits, endless play and NG+ remain separate; test check_evening and playthrough. This is not yet a measured twenty-hour campaign.

## The working week

After the basic first shift, the regular rail rotates seven services with 14 dishes, shared board days, one fryer basket and one grill. Alternating prep with active cooking matters. Family specials still take priority when available. Station actions move Duff and place swappable trays over the counters. Check check_weekday plus playthrough. Phone legibility, pacing and first-run duration remain open.

## Uptown • Walk-up

The landlord's middle stage now has four individual playable landings. Hold the fire door, retrieve the lease copies, clear the laundry queue and handle two management shifts. Retry the same floor without life penalties, or come back from the street with the same route choice, then go to the mint garden. Check check_climb for saved-state boundaries and playthrough for all four real bouts. The roof and corporate cooler use separate swappable props.

## Jar audit

Coupon Wars now transfers the actual till savings into the jar, in cents, instead of creating a flat $14 reward later. The combined charge is disclosed before checkout. Both pageant choices deposit the prize. Existing integer balances remain compatible. Check check_savings, receipt controls, and the edge where change crosses a photo boundary.

## Later fund milestones

Rush extends a dodge. At $2,500 the Ninth Ward offers Sonny’s three harder cards and records independent wins. At $5,000 Second Wind gives one recovery per bout, and a player can earmark a three-envelope college plan without spending the jar twice. The final priority returns in the dorm. Check check_fund and a real late-card victory. No realistic first-play duration proven.

## Streets

Walk the block now connects all fourteen stories via twelve neighborhood venues plus four bus stops. Use the stick or the destination shortcuts; doors require physically reaching the marked mats. The city shortcuts remain for quick replay. Check check_doors, then check sign occlusion and station text on phone.

### Phone interaction pass
A 450×800 Chromium touch run exposed cropped feet behind the action panel. Reframe action, reset long menu scroll on view changes, shorten the cramped destination shortcut, and replace Leave with the result button when a shift or fight ends. New game now asks before replacing an existing save. Check via tests/check_touch.gd; this is not a physical phone result.

### Moving cast
Swappable actor fallback built from batched comic blocks: sleeves, ear studs, dark nape mark, apron, different hair and expressions. The stick drives opposing leg and arm strides. The incoming cue temporarily shows a high-contrast exclamation point; the player arm reaches and releases on the existing move cooldown. No imported character art or motion capture. Test check_stage and check_touch.

### Garage Sale Gauntlet
Single items and bundled lots have ten distinct budgets between them. Accept, counter from the clue, or park the sale. Price someone out and the item stays on the table. A single closing receipt transfers actual sales to the jar rather than paying twice. Legacy saves past the first stage without a receipt retain the old ending payout. Verify via check_sale and playthrough.

### The last person on the card
The walk-in, roof, inspection, cook-off, sleepless night and daycare bouts have specific leaders. Two-round leads arrive with the second crowd. Different windups and recoveries, faster second beats, momentum and spacing changes all stay inside the combat state. The player turns toward the closest target on a successful hit. Check check_leads and playthrough. Phone portrait nameplate visibility remains to verify.

### Through the dinner rush
Three onboarding days lead into regular three-seating shifts. Lunch and dinner have choices: fryer pressure vs. shared-board prep, double stacks vs. a quieter Sunday or family menu. The whole rail contributes to one grade and one paycheck. Story services remain self-contained. Mid-service pause snapshots tickets, burns and selection; automatic checkpoint every five seconds and on focus loss. Re-entry always pauses first. Test check_service and the full campaign; check reload in a physical Web/Android run before claiming device persistence.

### Touch rail
The private touch run showed a missing glyph and the cook clipped on Prep. Use a simple ASCII marker on both selected ticket and ticket text. Reframe all stations and use batched swappable props for the distinct stations, dishes and wall. Check check_galley and confirm pace and readability on device.

### Walks with Octavia
Twenty two-stop outings, one per district and life stage. Follow each clue to a physical doorstep; mistakes cost no time. A cold return remembers the second clue. Finish to spend a single non-shift slot and pin a unique caption in the college fund scrapbook. Exit early without pay or penalties. Read check_outings. More kitchen special glyphs swapped after Web touch validation.

### Walk the offers
Coupon Wars uses physical aisles with stick or destination buttons. Pick from each shelf, inspect the till, and choose whether to pay. An incomplete basket, missing offer or unaffordable total cannot settle. Continue restores your chosen matching policy, shelf position and basket; quick grocery runs still support the original receipt/reprice workflow. Test check_aisle and playthrough.

### Measure an actual first run
Use Family Calendar from the city menu or the credits card. This is local save data only: no tracking service, timestamps, identifiers, or uploads. Godot frame delta accrues to the current district until 30 seconds after the last interaction; pauses, title, help, calendar, unfocused windows, automated controllers and post-credits play do not count. Normal saves include totals. A pre-existing save reading as partial cannot prove a full run. New Game+ starts fresh. Compare player notes and the card; do not treat it as exact wall time or proof that the game has reached the target.

### District rankings
Brittany keeps a three-card ladder per neighborhood after the first porch win. Twelve optional bouts carry their own crews and conditions; the third and eighth wins unlock longer dodge coverage and extra jab momentum. No money, time or household stakes. Replay any completed card without changing rank. Test check_ladder for state isolation and playthrough for actual combat.

## No Sleep · monitor watches
The hall fight now unfolds through three captioned sound clues and three rooms (guard, relay, two rounds). Each has a distinct lead and a progressively stranger distortion. A wrong guess adds a clue; a failed watch retries that dream rather than restarting the story. Leave/Continue preserves the watch and the chosen corner. Household state is unaffected by combat. No extra slot on a retry. The Empty Monitor still closes the story.

## Brittany’s Big Idea · napkin ledger
Refund or share determines who gets which third, the route and the evidence needed at the meeting. The ledger remembers the split across a loss and cold Continue. The startup pitch has three deductions; correct them with Brittany or challenge the pitch in public. Her last stall-profit share goes straight into the fund as a life event, not fight pay. Existing saves that completed the relay use the recorded branch.

## Daycare · The Spare Shirt
The final choice selects a three-stop collection: lost and found → allergy card → cubby or meet Madison → shirt → sign out. Street controls and physical mats are used. Each stop is saved; loss of focus pauses, Continue starts paused, expiry offers a free retry. Untimed and timed runs receive identical household credit. No penalty to cash or admission.

## Sonny · practice before prep
Train with Sonny → Choose another lesson opens three courses. Each has three pairs of moves. The player can read both before the cue; wrong moves reset the current pair. Completion spends a single slot and records the skill, with a real effect on heavy hits, dodge distance or finishers. No wage, title progress or win is awarded. The League’s required qualification still uses the standard defensive drill; classes never gate the household.

## The Rival · crew call and three judged rounds
A day job offer changes the opening roster. Give Nell a morning-only place or cover with Sonny. Assign one person each to open, lunch and close; undo a conflict or Continue later. The schedule carries into the cook-off. Course one uses the rival menu, the second uses the recipe tin and the finale returns to the rivals. Lou needs a shared board. Pip spaces the opening orders. Menus are playable, pause-safe and scored in aggregate; only one shift paycheck, never one per course. Saves from before the roster use a default crew.

## Story staging
Every quest stage now frames a data-selected guest with Duff instead of showing his idle portrait alone. A brief gesture and delayed listener response leave choices available immediately. Individual actor, backdrop and window slots can be replaced in art/. Distinct silhouettes for Brittany, Madison and Sonny are still placeholder block art, not finished portraits. Head and waist framing are checked against the portrait phone controls.

## Phone story journal
City stories → Story journal lists all fourteen arcs with actual completion and Ready/Later/Done. Pages recall the prior decision and explain the next gate without exposing future choices. The same gate checks both the board and journal. A ready story links directly by bus at no time cost. The college button rises to the top on eligibility rather than hiding behind the long activity list.

## City calls · next-day consequences
Twelve seeded invitations mix across days, never during work. One reply takes one non-work slot, with a next-day message reflecting the choice and an archive for old messages. No payouts, no penalties for ignoring them, and no repeats within a run. The deck and archive reset with NG+.

## Madison · contextual tag
The tag lights up in range. Check is her crowd hit; at 35 HP or less Cover trades damage for a brief escape window, never healing or changing the household. Her entrance now tracks the nearest target rather than always running up-screen. Tag and finisher no longer consume held prop charges. One assist per encounter. No Madison player control.

## Fridge prints and Room 204
Each deposit threshold records Octavia’s actual age for a three-character family picture. Older saves without ages are explicitly marked as such and use the picture index for the fallback figure. Photos and mementos are replaceable art slots. Pick one of two permanent, optional notes on the back of each print. The selected picture and its note reappear in the dorm room. No payment, time or special ending is tied to signing.

## Uptown: The block meeting
Match three records to requests and decide which two the chain signs. The deferred protection affects management turnout, opening-night board sanitation or the walk-in group, and follows the player to a distinct epilogue. Cold Continue restores evidence and the pending rider. No additional time gate.

## Opening night: call the pass
Listen to three guest requests on actual plated tickets. Match them to tables; wrong calls get fresh clues. Other orders cannot burn during reading. Preserves the runner’s current tray on Continue and records handoffs without paying twice. Multi-course story shift tips now use the whole service, not the last round.

## Contestant number six
The rehearsal now uses a live camera. Frame three moments following Octavia’s ribbon or bear, then keep one image on the fridge. Cold Continue restores the lens. The stage-parent fight stays separate; the $30 comes only at the envelope.

## Phone first run
The first morning explains spending a slot to open Work shift. Family time names its cost before the tap, and the shift warns of foregone wages. Day-one evening points at the first affordable milestone. No extra confirmations, forced scene skips or later-story hints.

### Brittany’s first service · independent Web play follow-up
Both choices preview ticket counts, price per plate, story threshold and slot cost. Cold and Plate keep their places. Leaving without pay keeps the slot and clears the old paycheck; finishing below threshold pays only sales, consumes time and leaves the story available. Check with `tests/check_guest.gd`.

### Neighborhood delivery
Ordinary delivery now takes place on foot. Collect two bags from a local kitchen and choose a route. Listen at each stop and hand over the right order. Twelve local customers, daily shuffling, no real-time limit. Same one-slot tip paid only on second drop. Parked Gig Night fares remain separate. Run `tests/check_bags.gd`.

### Groceries come home
New grocery baskets queue in purchase order. In the Ninth Ward, evenings or nights, turn a basket into one of eight home meals with three ingredient steps and a family decision tailored to Octavia’s age. Cookbook under the college fund; last dish comes back at the dorm. Each meal uses the purchased basket and a single family slot, never another cash charge. Older purchase ledgers remain ledgers. `tests/check_supper.gd`.

### Enforcers and the regional office
Clean Hands now fields both inspection enforcers as distinct bosses over two rounds. The regional office puts the area and district managers on separate rounds before opening night. Story choice changes who steps up first. Each lead has a distinct tell and recovery; the contract still adjusts turnout. No household change on loss. `tests/check_pairs.gd`.

### Who called you out?
Twelve named local regulars start street encounters. A daily seed chooses their swappable model, palette, cue and pace, separate from crowd size. Reloading does not reroll the group. Named story leaders remain separate. `tests/check_challengers.gd` compares the same seed at base difficulty and NG+.
