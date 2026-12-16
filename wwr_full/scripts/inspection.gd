extends RefCounted
## A case can be put down between stations. Choices only lock at settlement.
const CASES := [
	{
		"room":"Market lunch counter","color":"#427478",
		"sites":["Till","Tip jar","Bakery"],
		"points":[Vector2(-3,-2),Vector2(1,-3.5),Vector2(3,1)],
		"notes":["City receipt 726: $18 paid. The cashier drew a little umbrella over the stamp.","Unsigned invoice 726: another $18 in cash for ‘rain cover.’ The paper smells of cinnamon.","The baker unfolds three paid slips. Every one has a second cash bill with the original number."],
		"question":"What can Sonny prove from these slips?",
		"claims":["The bakery skipped a payment","One city fee gets billed twice","The city raised its fee"],
		"why":["The stamped slips say PAID. Look at the numbers.","One inspection, one number, two hands out.","A rate change wouldn't issue two bills for one visit."],
		"answer":1
	},
	{
		"room":"Bakery · before sunrise","color":"#965a48",
		"sites":["Proofer","Clock","Order rail"],
		"points":[Vector2(3,-2),Vector2(-3,1),Vector2(-1,-3.5)],
		"notes":["The baker punches in at 04:40. The overnight proofer starts itself, which is more than I can say for me.","The clock resets to midnight in a power cut. Today the dial matches the bakery's only phone.","A violation for an unattended kitchen, signed at 05:10. The carbon below it bears the baker's 05:03 breakfast order for the inspector."],
		"question":"Which detail contradicts the violation?",
		"claims":["He ordered from the baker at 05:03","The proofer starts itself","An outage erased the hour"],
		"why":["Seven minutes before he claimed nobody was there.","Machines don't punch in or make breakfast orders.","The clock and phone agree."],
		"answer":0
	},
	{
		"room":"The Ninth Round · inspection","color":"#634a76",
		"sites":["Mop sink","Checklist","Pass"],
		"points":[Vector2(-3,0),Vector2(0,-3.4),Vector2(3,-.4)],
		"notes":["Sonny filled the mop bucket at 11:46. The lid was dry until then.","The report calls out standing water under the pass. His pen is still capped.","Brittany lifts the carbon copy under the pass. The fine was printed at 11:20. Nobody had unlocked the front door."],
		"question":"What do you put on record before they grab the file?",
		"claims":["The pass was always dry","A capped pen proves fraud","The fine predates the mopping"],
		"why":["Sonny's socks would like a word.","He could have borrowed a pen.","Twenty-six minutes early. Efficient, even for a crook."],
		"answer":2
	}
]

static func current(state: Dictionary) -> Dictionary:
	return CASES[int(state.progress.get("inspector",0))]

static func begin(state: Dictionary, option: int) -> void:
	var index := int(state.progress.get("inspector",0))
	if state.get("casework",{}).get("index",-1) != index:
		state.casework = {"index":index,"read":[],"at":-1,"solved":false}
	state.casework.active = true
	state.casework.option = option
