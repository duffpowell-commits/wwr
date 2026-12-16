extends RefCounted
## An invitation uses one non-shift slot. Reading the outcome never does.
## Heading, invitation, two replies, two messages the next morning, guest story ID/step.
const DECK := [
	["Four feet of counter","Brittany needs a measuring tape. The folding table has to fit between a mailbox and a man who sells encyclopedias.","Measure it with menus","Ask the bookseller for help","Five menus wide. The sixth is now a shim. She has level soup.","He moved his table six inches. In return, you own the letter P.", "big_idea",0],
	["The good pen","Sonny’s pen has vanished. Three regulars deny everything. One has written his denial in purple ink.","Stage an amnesty","Leave out a decoy","Eleven pens came back. One is from a bank that closed before you started.","He took the decoy. The tip reads ‘For the pen.’ Sonny’s ahead a dollar.","league",1],
	["Dryer seven","Madison’s quarter is stuck. The laundry owner knows a trick but won’t perform it in front of customers.","Fold clothes facing the wall","Offer a trade for the secret","You hear a spoon hit the machine. He swears it’s a licensed tool.","He wants your potatoes. Madison says no quarter is worth that recipe.","no_sleep",0],
	["Last bus","Your delivery driver sees a regular on the wrong side of the road, still in his kitchen whites.","Walk him to the right stop","Call his old crew","He was waiting for his sister. You end up carrying her groceries too.","Three people arrived in three cars. All four of them missed each other.","gig_night",1],
	["One empty frame","The bakery has an empty frame between two Best Of awards. The baker is sick of winning.","Frame the first bad review","Frame the first receipt","‘Bread too crusty.’ It sold out by eight. People are asking for extra crust.","Two loaves and a cup of tea. The kid who rang it up owns the place now.","inspector",1],
	["A box marked free","A neighbor leaves a box of lids on the stoop. Madison wants a container that will actually close.","Host a lid exchange","Try every one at home","A woman hugged a blue lid. Said it was the last thing missing from her mother’s kitchen.","None fit. Madison labeled the box WHEELS and put it with the toys.","garage_sale",0],
	["The long receipt","The coupon lady has a receipt taller than she is. She needs a flat surface before the bus gets here.","Hold it against the wall","Clear off the folding table","The driver thought it was a petition. Now there’s a bus stop meeting on Friday.","Brittany found two cents and a date for Thursday. Both were surprises.","coupon_wars",1],
	["A tiny coat","The daycare registrar has a coat with no name. The pockets contain two raisins and a motel key.","Put up a drawing","Ask the morning crew","A parent recognized the raisins. Nobody claimed the key.","The morning cook borrowed it for a puppet show. His daughter wants royalties.","daycare",0],
	["An extra chair","Nell has one chair too many. The only person who needs one lives upstairs and works nights.","Carry it up very quietly","Leave the neighbor a note","You made it up three flights. The chair squeaked when you sat down to celebrate.","The neighbor wrote back: ‘Yes. Also, any chance you have a table?’","rival",0],
	["Two signatures","The clerk has a card for a retiring cashier. There’s just enough space beside the fold for one sentence.","Write about the soup","Draw the old register","She kept the card. Nobody else remembered who brought lunch the day the heat went out.","She recognized the missing seven key. ‘We ran that place on sixes and eights.’","debt",3],
	["Wrong side up","At the church sale, somebody has donated a cake stand without the glass dome. Your relative thinks it’s a lampshade.","Try it in the window","Carry a pie around on it","At noon it threw a ring of light on the wall. A kid bought it as a moon machine.","The pie was gone before anyone could decide. Nobody wants to vote on an empty stomach.","grandmas_recipe",0],
	["Open sign","The tenant downstairs asks for help with a sign. The only working letters are P and E.","Borrow two letters","Make it a guessing game","The florist wants her O back by Sunday. She’s got a wedding.","A little girl guessed PIE. They put it on the menu. Now they need an I.","landlord",0]
]

func today(c: RefCounted) -> int:
	var s: Dictionary=c.s
	if s.day<1 or s.slot==1 or s.has("voicemail"): return -1
	for j in DECK.size():
		var idx:=posmod(c.day_key(71)+j,DECK.size())
		if idx not in s.events_seen: return idx
	return -1

func answer(c: RefCounted, index: int, option: int) -> bool:
	if index<0 or index!=today(c) or option not in [0,1]: return false
	c.s.events_seen.append(index)
	c.s.voicemail={"id":index,"reply":option,"day":c.s.day}
	c.s.relation+=1
	c.s.note=DECK[index][2+option]+". You’ll hear how it went tomorrow."
	c.advance()
	return true

func arrived(s: Dictionary) -> bool:
	return s.has("voicemail") and s.day>s.voicemail.day

func archive(s: Dictionary) -> void:
	if not arrived(s): return
	if not s.has("messages"): s.messages=[]
	s.messages.append(s.voicemail)
	s.erase("voicemail")
