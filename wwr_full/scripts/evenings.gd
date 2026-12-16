extends RefCounted
## Evenings become available in sequence. No disappearing events as Octavia ages.
const NIGHTS := [
	{"at":3, "title":"Dinner for two, standing up",
	"prompt":"Madison has two clean forks. Every chair is covered in laundry. ‘What do you want to do with our glamorous evening?’",
	"plans":["Fold enough for two seats","Put a towel on the fire escape"],
	"reply":["Under the pile is a little paper chef’s hat. ‘You came home wearing this on our first date.’","She sits with her feet through the bars. ‘Can you hear that? Somebody else is doing dishes.’"],
	"answers":["Make up a fancy menu","Split the last dumpling"],
	"result":["She orders the chef’s selection. The chef selects the container with a lid.","Madison gives you the bigger half. You switch forks when she looks away."],
	"memory":"two clean forks"},
	{"at":8, "title":"A quarter in the jukebox",
	"prompt":"The laundromat jukebox takes the same coins as the dryer. Madison turns one over. ‘It’s the last one.’",
	"plans":["Play the song","Get nine minutes of heat"],
	"reply":["It plays the B-side. ‘That is absolutely not the one I remember.’","Madison taps a beat on the dryer. ‘All right, you’re the expensive entertainment.’"],
	"answers":["Sing along badly","Dance between the carts"],
	"result":["A man folding towels supplies the harmony. He knows the words. Neither of you does.","The wheel on the nearest cart squeaks in time. Madison dips you on the spin cycle."],
	"memory":"the laundromat song"},
	{"at":16, "title":"Open late",
	"prompt":"The diner’s sign blinks OPEN, then PEN. Madison has a napkin and one of Sonny’s pens. ‘What would you do with a whole free Tuesday?’",
	"plans":["Draw a map out of town","Write a breakfast menu"],
	"reply":["‘You drew a bus stop before you drew the ocean.’ She adds a little umbrella.","‘You’re off the clock and you’ve put yourself on eggs.’ She crosses out your name."],
	"answers":["Ask for her Tuesday","Leave the page blank together"],
	"result":["She draws a park bench and two terrible pigeons. You add a third.","You leave space for a day you don’t have to plan. Madison pockets the napkin."],
	"memory":"a diner napkin"}
]

const BOX := ["Pan with a crooked handle","Two clean forks","Bus map with coffee ring"]
const FOLLOW := ["Octavia has already claimed the pan for Sunday eggs.","One fork is for someone she hasn’t met yet.","She folds the map so home is on the outside."]
const STOPS := ["Bakery","Stadium","Campus library"]

static func ready(s: Dictionary) -> bool:
	var i: int = s.get("evenings",[]).size()
	return s.slot == 2 and s.district == "home" and i < NIGHTS.size() and s.relation >= NIGHTS[i].at

static func answer(c: RefCounted, pick: int) -> bool:
	if pick not in [0,1] or not ready(c.s) or not c.s.has("evening_plan"): return false
	if not c.s.has("evenings"): c.s.evenings = []
	var n: Dictionary = NIGHTS[c.s.evenings.size()]
	c.s.evenings.append([c.s.evening_plan,pick])
	c.s.erase("evening_plan")
	c.s.note = n.result[pick]
	c.s.relation += 2
	c.s.household_score += 1
	c.advance()
	return true

const DINNERS := [
	["Orchard pudding","Start the grain in water.","Fold in diced fruit.","Stir in warm milk."],
	["Apple noodles","Boil the ribbons.","Toss with sliced fruit.","Add a splash of milk to the pan sauce."],
	["Stuffed peppers","Steam the grain.","Fill the pepper halves.","Whisk milk into the gravy."],
	["Pink shells","Drain the shells.","Blend roasted peppers.","Loosen the sauce with milk."],
	["Breakfast for dinner","Toast the grain.","Grate the apples.","Spoon yogurt over the bowl."],
	["Bow tie salad","Cook the bow ties.","Add apple matchsticks.","Fold in cold yogurt."],
	["Street bowls","Break up the rice.","Char the peppers.","Spoon yogurt down the middle."],
	["Red curls","Cook the spirals.","Toss with pepper strips.","Finish off heat with yogurt."]]

const TABLE_TALK := [
	["Madison: “She stops crying when you read the tickets out loud.”","Read the grocery receipt","Call the dinner order","A pause after each item. Her eyelids sink at subtotal.","One table, three seats. She finally closes her eyes."],
	["Octavia: “I made it.” Madison covers her mouth with a towel.","Give her the credit","Ask what you did","She takes a bow and drops a sock in the sink.","“You reached.” Fair."],
	["Octavia needs a family recipe for school. It asks how many people it feeds.","Write ‘three’","Ask her to count","She draws three circles. Then one for Brittany.","She counts the empty chair. “She comes by after work.”"],
	["Octavia asks what this costs per person. She has a dorm budget drawn on her hand.","Do the math together","Teach her the half batch","She rounds up. She’s saving room for company.","She circles the part of the recipe that freezes."],
	["Octavia calls from a shared kitchen. ‘Can this feed six?’ Someone behind her says seven.","Double the recipe","Ask who’s there","A drawer opens. ‘Who brought a pot?’","You learn seven names and forget which one owns the pan."]]

static func dish(items:Array) -> Array:
	return DINNERS[int("Pasta" in items)+2*int("Peppers" in items)+4*int("Yogurt" in items)]

static func can_cook(s:Dictionary) -> bool:
	return s.district=="home" and s.slot in [2,3] and not s.get("pantry",[]).is_empty()

static func sit(ui:Node) -> void:
	if not can_cook(ui.c.s): return
	ui.c.s.supper={"step":0}
	ui.mode="supper"
	ui.save()
	ui.render()

static func table(ui:Node) -> void:
	var c=ui.c
	var s:Dictionary=c.s
	if ui.mode=="cookbook":
		ui.stage_title.text="Our cookbook"
		ui.hud.text="%d of 8 dinners · Pick one to remember" % s.recipes.size()
		for title in s.recipes:
			ui.btn(ui.rows,"meal_"+title,title,func(): ui.text.text=s.recipes[title])
		ui.btn(ui.rows,"back","Back to the fridge",func(): ui.mode="bank";ui.render())
		return
	var items:Array=s.pantry.front()
	var meal:Array=dish(items)
	var age:int=c.age()
	var step:int=s.supper.step
	ui.arena.family_print(age,age)
	ui.stage_title.text=meal[0]
	ui.hud.text="FAMILY DINNER   /   1 slot   /   %d baskets" % s.pantry.size()
	ui.btn(ui.rows,"later","Put it away · no time spent",func():
		s.erase("supper")
		ui.save()
		ui.to_city())
	if step<3:
		var sorted:Array=["Pasta" if "Pasta" in items else "Rice","Peppers" if "Peppers" in items else "Apples","Milk" if "Milk" in items else "Yogurt"]
		ui.text.text=meal[step+1]
		ui.work.text="Step %d of 3. Choose an ingredient." % (step+1)
		for j in 3:
			var i:int=(j+c.day_key(19))%3
			ui.btn(ui.rows,"use_"+str(i),sorted[i],func():
				if ui.mode!="supper" or not s.has("supper") or s.supper.step!=step: return
				if step!=i:
					ui.work.text="Save that for later. You need the "+["pantry item","produce","dairy"][step]+" first."
					return
				s.supper.step+=1
				ui.save()
				ui.render()).disabled=i<step
		return
	var talk:Array=TABLE_TALK[age]
	ui.text.text=talk[0]
	for i in 2:
		ui.btn(ui.rows,"answer_"+str(i),talk[1+i],func():
			if ui.mode!="supper" or not s.has("supper") or s.supper.step!=3: return
			s.pantry.pop_front()
			s.erase("supper")
			if not s.has("recipes"): s.recipes={}
			s.recipes[meal[0]]=", ".join(items)+"\n"+talk[0]+"\n"+talk[3+i]
			s.last_dish=meal[0]
			s.note=talk[3+i]
			s.relation+=1
			c.advance()
			ui.save()
			ui.to_city())
