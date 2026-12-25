extends "res://tools/check.gd"
## Lets both of them live for some hours with somebody who walks around and talks now and then, and tells what they did, made, built,
## played, wished for and said. For finding what never happens, what happens too often and what sounds odd:
##   godot --headless --path . --script tools/live_through.gd -- <seed> <hours> <seconds it may take>
const SAY := ["hi", "how are you?", "what are you doing?", "i like that", "can you make me a teapot?", "what's your favorite thing?", "let's play tag", "come here", "good job", "i had a bad day", "what did you read?", "do you like owls", "why?", "i'm bored", "can i help?", "where are you going?", "tell me a story", "good night", "what do you want to do?", "what did you make today?",
	"build me a library", "make me a windmill", "make me a small red dragon", "build a tower for owls", "can you make a lamp for me", "let's play hide and seek", "that's cool", "do you like the raccoon?", "what is a tulip?", "look up capybaras", "i went to school today", "my favorite color is blue", "what's my favorite color?", "make it bigger", "thank you", "what should we do?", "what's your favorite animal?", "are you happy?", "i don't know", "yes", "no", "really?", "that's funny"]
## A small web of its own: things people do, build, play and keep, written like pages out there.
const OUT_THERE := {
	"juggling": ["Skill of keeping things in the air", "Juggling is a skill in which a person throws balls and catches them again. Jugglers throw one ball, then the next, and catch them with the other hand. Beginners start with two balls. It feels great when the balls stay in the air."],
	"skateboarding": ["Action sport", "Skateboarding is an action sport in which people ride and perform tricks on a skateboard. A skateboard has four wheels. Riders push with one foot and roll down the street. Many people love it because it feels like flying."],
	"kite": ["Toy on a string", "A kite is a light toy that flies on a string. People fly kites in the wind. To make a kite you need paper, two sticks and glue. You fold the paper, glue it to the sticks and tie the string. Flying a kite makes people happy."],
	"campfire": ["Fire people sit around", "A campfire is a small fire outside. People gather wood, light it and sit around it. They roast marshmallows and tell stories. Sitting by a campfire is calm and warm."],
	"tango": ["Partner dance", "Tango is a dance for two. Partners walk together in a close hold. People dance the tango at night in big halls. The steps follow the music."],
	"trampoline": ["Thing to jump on", "A trampoline is a strong cloth held by springs. People jump on it and bounce high into the air. Children do flips on trampolines. A trampoline is about 4 metres wide."],
	"hot air balloon": ["Balloon that carries people", "A hot air balloon is a big balloon that carries people in a basket. Hot air lifts it up. People ride in hot air balloons to look at the land from above. A hot air balloon is about 20 metres tall. It has stripes in red and yellow."],
	"capybara": ["Largest rodent", "The capybara is the largest rodent in the world. It lives near water and swims very well. Capybaras sit in warm water for hours. Other animals like to sit on them. A capybara is about 60 centimetres tall."],
	"axolotl": ["Salamander that stays young", "The axolotl is a pink salamander. It lives in a lake and never grows up. An axolotl can grow back a lost leg. Axolotls are about 25 centimetres long."],
	"lava lamp": ["Lamp with slow bubbles", "A lava lamp is a lamp with colored wax in it. The wax gets warm, rises and sinks again. A lava lamp is about 40 centimetres tall. It glows in orange and pink."],
	"typewriter": ["Machine that writes", "A typewriter is a machine with keys that writes letters on paper. Each key moves a small hammer. People typed letters and books on typewriters. A bell rings at the end of the line."],
	"lighthouse": ["Tower that shows ships the way", "A lighthouse is a tower with a lamp on top. A lighthouse shows ships the way at night. Most lighthouses are about 20 metres tall. They are painted in red and white stripes."],
	"pagoda": ["Tower with many roofs", "A pagoda is a tower with many roofs, one above the other. Each roof curves up at the corners. The walls are red and the roofs are dark green. Old pagodas are built of wood and have five floors."],
	"colosseum": ["Round building for shows", "The Colosseum is a huge oval building in Rome. Its outer wall has four floors. The lower three floors have eighty arches each, one next to the other. The seats go down in steps to an oval floor in the middle. It is made of light stone."],
	"greenhouse": ["House for plants", "A greenhouse is a house made of glass. Plants grow in it all winter. The sun warms the air inside. It has a long roof of glass and a door at the end."],
	"sandcastle": ["Castle made of sand", "A sandcastle is a small castle made of wet sand. Children fill a bucket with sand, turn it over and lift it off. They build towers and walls and dig a ditch around it. The sea takes it away in the evening."],
	"christmas": ["Yearly holiday", "Christmas is a festival celebrated on December 25. People give each other presents, sing songs and decorate a tree with lights. They bake cookies and eat a big dinner together."],
	"origami": ["Art of folding paper", "Origami is the art of folding paper. You fold a square sheet again and again until it is a bird or a frog. No glue is needed. Folding paper cranes makes people calm."],
	"stargazing": ["Looking at the stars", "Stargazing is looking at the stars at night. People lie on their backs in the grass and look for pictures in the sky. They use a telescope to see the moon up close. It is best far away from the city."],
	"musical statues": ["Children's game", "Musical statues is a popular children's game. Music plays and the players dance. When the music stops, players must freeze and stand still like statues. Whoever moves is out. The last player wins the game."],
	"sardines (game)": ["Hiding game", "Sardines is a children's game in which one player hides and the others seek. The players look for the hidden player in all places. The game ends when everybody is found."],
	"bakery": ["Shop that bakes bread", "A bakery is a shop that makes bread and cakes. Bakers mix flour, water and salt, knead the dough and bake it in a hot oven. The bread smells good in the morning."],
	"trebuchet": ["Machine that throws stones", "A trebuchet is a machine that throws heavy stones. A big weight falls down and swings a long arm up. The arm throws the stone over a wall. It is about 15 metres tall and made of wood."],
	"gramophone": ["Machine that plays records", "A gramophone is a machine that plays music from a flat record. It has a big golden horn. People turn a crank and the record begins to spin. A gramophone is about 60 centimetres tall."],
	"mushroom hunting": ["Looking for mushrooms", "Mushroom hunting is walking through the forest and looking for mushrooms. People pick mushrooms, put them into a basket and cook them at home. It is quiet in the forest. Some mushrooms glow at night."],
}
func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var number := int(a[0]); var hours := float(a[1])
	World.folder = "user://audit" + str(number)
	Services.pretend = true
	World.lives_on = false
	World.alone = false
	Web.stand_in = func() -> Control: return StandInBrowser.new()
	Roller.pretend = StandInBrowser.rolled
	StandInBrowser.more = OUT_THERE
	_clear_folder()
	seed(number)
	var main := _open_world()
	await process_frame
	var world: World = main.world
	main.mind.with_pictures = false
	var you := RandomNumberGenerator.new(); you.seed = number
	var time := {}; var n := {}; var was := {}; var talk := []; var perhour := {}
	var goal := Vector2(4, 9); var t0 := Time.get_ticks_msec()
	var steps := int(hours * 3600.0 / CatMind.STEP); var heard := {}
	var speaks := {}; var diary := {}; var asked := {}
	for i in steps:
		var minds := [main.mind, world.friend].filter(func(m): return m != null)
		for who: CatMind in minds:
			who.set_process(false); who.with_pictures = false
			who.tick(CatMind.STEP)
			var k: String = who.whose
			if not time.has(k): time[k] = {}; n[k] = {}; was[k] = ""; heard[k] = 0; speaks[k] = {}; perhour[k] = {}
			var d: String = who.doing.trim_suffix("_go")
			time[k][d] = time[k].get(d, 0.0) + CatMind.STEP
			if d != was[k]:
				n[k][d] = n[k].get(d, 0) + 1; was[k] = d
				var h := int(i * CatMind.STEP / 3600.0)
				if not perhour[k].has(h): perhour[k][h] = {}
				perhour[k][h][d] = 1
			var ls: Array = who.talking.lines
			if not ls.is_empty():
				var key: String = str(ls[-1])
				if speaks[k].get("last", "") != key:
					speaks[k].last = key
					talk.append("%5.0f %s %s: %s" % [i * CatMind.STEP / 60.0, k, ls[-1][0], ls[-1][1]])
		if world.web.is_busy(): world.web._process(CatMind.STEP)
		world.buildings.ways.live(CatMind.STEP)
		world.buildings.machines.live(CatMind.STEP)
		if i % 40 == 0: # you walk
			var p := Vector2(main.player.position.x, main.player.position.z)
			if p.distance_to(goal) < 2.5:
				if you.randf() < 0.05:
					var m: CatMind = minds[you.randi() % minds.size()]
					goal = m._here() + Vector2(2, 0) if you.randf() < 0.6 else world.ground.random_place(Vector2.ZERO, 30.0, you)
			else:
				var q := p.move_toward(goal, 5.0)
				main.player.position = Vector3(q.x, 0, q.y)
		if i % 4800 == 4700: # every four minutes you say something to the nearer one
			var near: Array = minds.duplicate(); near.sort_custom(func(x, y): return x._here().distance_to(Vector2(main.player.position.x, main.player.position.z)) < y._here().distance_to(Vector2(main.player.position.x, main.player.position.z)))
			main.chat.to = near[0]; main.chat.say(SAY[you.randi() % SAY.size()])
			asked = {"who": near[0], "at": i, "says": str(near[0].talking.lines[-1]) if not near[0].talking.lines.is_empty() else "", "doing": near[0].doing}
		if not asked.is_empty() and i - int(asked.at) == 900: # nobody said anything for 45 seconds
			var ls: Array = asked.who.talking.lines
			if not ls.is_empty() and ls[-1][0] == "you" and not asked.who.feelings.asleep:
				talk.append("%5.0f SILENT %s was at %s, now %s, thinks: %s" % [i * CatMind.STEP / 60.0, asked.who.whose, asked.doing, asked.who.doing, asked.who.talking.get("_next")])
			asked = {}
		if Time.get_ticks_msec() - t0 > 1000 * float(a[2]): print("CUT at hour ", i * CatMind.STEP / 3600.0); steps = i; break
	print("== hours ", steps * CatMind.STEP / 3600.0, " in s ", (Time.get_ticks_msec() - t0) / 1000.0)
	for k in time:
		var all: Array = time[k].keys(); all.sort_custom(func(x, y): return time[k][x] > time[k][y])
		print("TIME ", k, " ", ", ".join(PackedStringArray(all.map(func(x): return "%s %.1f%%/%d" % [x, 100.0 * time[k][x] / (steps * CatMind.STEP), n[k].get(x, 0)]))))
		print("KINDS/H ", k, " ", perhour[k].values().map(func(x): return x.size()))
	for m: CatMind in [main.mind, world.friend]:
		print("== ", m.whose, " made ", m.mine().size(), " subjects ", m.feelings.subjects.size(), " balance ", m.balance.get("days") if "days" in m.balance else "", " curious ", m.curious.cards.values().map(func(c): return "%s %s %.1f" % [c.doing, c.state, c.pull]))
		print("SUBJ ", m.feelings.subjects.keys().map(func(s): return "%s %.1f/%.1f m%d" % [s, m.feelings.subjects[s].interest, m.feelings.subjects[s].fondness, m.feelings.subjects[s].made]))
	var kinds := {}
	for it in world.items: var w: String = World.maker_of(it) + ":" + it.type + ":" + World.name_of(it); kinds[w] = kinds.get(w, 0) + 1
	print("ITEMS ", kinds)
	print("BUILDINGS ", world.buildings.list.map(func(b): return "%s(%s,%s,%s)" % [b.name, Buildings.plan_of(b).get("kind", ""), b.phase, b.get("wished", "")]))
	print("PASTIMES ", Pastime.known.keys(), " GAMES ", Game.known.keys(), " FEASTS ", Feast.known.keys(), [main.mind, world.friend].map(func(m): return m._feasting.counts))
	print("ASKS ", world.creator.asks.map(func(w): return "%s (%s)" % [w.doing, w.from]))
	for l in talk: print("SAY ", l)
	if OS.has_environment("MEWCID_KEEP"): # to look at it afterwards: tools/capture.gd with MEWCID_WORLD=user://audit<seed>
		World.lives_on = true
		world.save()
	quit()
