extends SceneTree
const Campaign = preload("res://scripts/campaign.gd")
func _initialize() -> void:
	var c := Campaign.new()
	c.new_game(31)
	c.s.wallet = 1000
	c.deposit(498)
	var coupon: Dictionary = c.quests.filter(func(q): return q.id == "coupon_wars")[0]
	c.bus("market")
	var start: int = c.available_cents()
	assert(c.buy_groceries(1200,1350,["Milk","Apples","Rice"],true))
	assert(c.resolve_quest(coupon,1,"errand",true))
	if c.s.fund!=499 or c.s.get("fund_change",0)!=50 or c.available_cents()!=start-1350:
		push_error("Coupon savings did not move from cash to the jar at checkout")
		quit(1)
		return
	c.s.slot=2
	assert(c.resolve_quest(coupon,0,"fight",true))
	assert(c.resolve_quest(coupon,0,"family",true))
	assert(c.s.fund==499 and c.available_cents()==start-1350)
	var pageant: Dictionary = c.quests.filter(func(q): return q.id == "pageant")[0]
	c.s.slot=2
	assert(c.resolve_quest(pageant,0,"family",true))
	assert(c.resolve_quest(pageant,1,"fight",true))
	assert(c.resolve_quest(pageant,1,"family",true))
	assert(c.s.fund==529 and c.s.fund_change==50 and c.s.photos.has(500) and c.s.districts.has("river"))
	assert(c.available_cents()==start-1350)
	c.s.wallet = 13
	c.s.wallet_change = 49
	assert(not c.buy_groceries(1200,1350,["Milk","Apples","Rice"],true))
	assert(c.s.wallet == 13)
	print("PASS: coupon savings in cents, no duplicate payout, prize and ribbon fund the jar, grocery budget")
	quit()
