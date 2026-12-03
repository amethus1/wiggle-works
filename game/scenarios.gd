class_name Scenarios
## Ready-made scenes. Test setups for screenshots and checks (main.gd
## --scenario=name: run), and the ⚡ Play Ideas a kid can load into the world
## they're in (the Toy Box's ⚡ tab: idea). A Play Idea is the same scene made
## ready to play: set up on dry ground wherever you are (Stage), with no
## screenshot tricks (no fighters that can't be knocked out, nobody walked
## along by hand), and the fights waiting for ⚔️.

## ⚡ Play Ideas, in the order the picker shows them. `fight`: it's a battle
## that waits for ⚔️. `w`: how far it reaches either side of its middle (px),
## and `min_k` how much it may be squeezed to fit a small stage (toys need
## their room; fighters walk through each other). Not ideas: "battle" (only
## turns fighting on), "ui" (picks a tool), "night" (three lamps), "people"
## (Army Clash has them all) and "boom" (Boom Row is better).
const IDEAS := [
	{"id": "army", "emoji": "⚔️", "name": "Army Clash", "desc": "Eight kinds of fighters on each side. Who wins?", "fight": true, "w": 740.0, "min_k": 0.3},
	{"id": "dinos", "emoji": "🦖", "name": "Dino Attack", "desc": "Soldiers against a T-Rex, a Triceratops, a Raptor and a Pterodactyl!", "fight": true, "w": 840.0, "min_k": 0.3},
	{"id": "juice", "emoji": "🗡️", "name": "Sword Brawl", "desc": "Vikings, knights and ninjas, nose to nose. Swish, clang!", "fight": true, "w": 280.0, "min_k": 0.5},
	{"id": "trap_builds", "emoji": "🔌", "name": "Trap Alley", "desc": "A Minefield, a Disarm Gate and a UFO Abductor between two armies.", "fight": true, "w": 940.0, "min_k": 0.55},
	{"id": "vs_traps", "emoji": "💣", "name": "Boom Traps", "desc": "A button wired to C4 under the knights, a monster truck and dynamite.", "fight": true, "w": 720.0, "min_k": 0.5},
	{"id": "vs_machines", "emoji": "🛸", "name": "Machine Mayhem", "desc": "A saucer beam, a magnet and a fan get in the way of a battle.", "fight": true, "w": 740.0, "min_k": 0.5},
	{"id": "glow", "emoji": "🌙", "name": "Laser Night", "desc": "Laser swords, lava and glowing Wigglies in the dark.", "fight": true, "w": 580.0, "min_k": 0.6},
	{"id": "nukeit", "emoji": "☢️", "name": "Nuke Party", "desc": "Two armies and a nuke. Double-click the nuke… then run!", "fight": true, "w": 640.0, "min_k": 0.3},
	{"id": "vs_powers", "emoji": "❄️", "name": "Wiggly Power Show", "desc": "Watch Frosty, a bubble burst and Zappy put on a show.", "w": 720.0, "min_k": 0.5},
	{"id": "combos", "emoji": "⚡", "name": "Zap Combos", "desc": "A zap runs through a pool and along metal. Plus a Bloop and a truck!", "w": 920.0, "min_k": 0.7},
	{"id": "breaking", "emoji": "🧱", "name": "Crumbly Platforms", "desc": "Wood, stone and concrete get blasted. Which one breaks?", "w": 640.0, "min_k": 0.7},
	{"id": "dino_tricks", "emoji": "🦕", "name": "Dino Tricks", "desc": "A Pterodactyl grabs a snack and a Brachiosaurus gets grumpy.", "w": 740.0, "min_k": 0.5},
	{"id": "builds", "emoji": "🛠️", "name": "Contraption Park", "desc": "A see-saw, a catapult, a spinny wheel, a rocket cart and lights.", "w": 1020.0, "min_k": 0.8},
	{"id": "rides", "emoji": "🚗", "name": "Ride Garage", "desc": "A go-kart, a monster truck, a hot air balloon and a saucer.", "w": 680.0, "min_k": 0.75},
	{"id": "booms", "emoji": "💥", "name": "Boom Row", "desc": "Confetti, fireworks, paint, bubble, glue and freeze bombs. Set them off!", "w": 540.0, "min_k": 0.75},
	{"id": "showcase", "emoji": "🧸", "name": "Toy Parade", "desc": "Balls, blocks, machines and every Wiggly.", "w": 1020.0, "min_k": 0.75},
	{"id": "zoo", "emoji": "🦁", "name": "Zoo Day", "desc": "Every animal and dinosaur, all of them friendly.", "w": 1170.0, "min_k": 0.3},
	{"id": "fireworks", "emoji": "🎆", "name": "Firework Night", "desc": "It's night, and the fireworks are already lit!", "w": 340.0, "min_k": 0.6},
]

## Where a Play Idea goes in each world: [middle x, how far either way there's
## dry, flat-ish ground (no lava, sea or falling off a cloud), its floor's y].
const STAGES := {
	"meadow": [-430.0, 800.0, 300.0], "toyroom": [0.0, 1150.0, 320.0], "candy": [0.0, 1200.0, 300.0],
	"frosty": [910.0, 420.0, 300.0], "lagoon": [-620.0, 700.0, 300.0], "moon": [0.0, 1200.0, 300.0],
	"clouds": [-320.0, 650.0, 200.0], "battle": [0.0, 850.0, 290.0], "factory": [0.0, 1350.0, 320.0],
	"volcano": [50.0, 340.0, 300.0], "dino": [-735.0, 900.0, 300.0], "canvas": [0.0, 1450.0, 300.0],
}


## Where a scene's things go. A screenshot's scene is set up right where it
## was made to be (`real` off: on the Blank Canvas or the Meadow). A ⚡ Play
## Idea is moved to the world's stage (STAGES), squeezed together if the stage
## is small (`k`), with everything kept as high above the ground under it as
## it was above the Blank Canvas's floor (y 300).
class Stage extends RefCounted:
	var w: World
	var real := false
	var cx := 0.0
	var k := 1.0
	var g := 300.0
	var cam := Callable()      # fits the camera to a rect (screenshots)
	var mine := 0              # the playground it was set up in (World._cleared): later() stops if it's gone

	func at(x: float, y: float) -> Vector2:
		if not real:
			return Vector2(x, y)
		var nx := cx + x * k
		return Vector2(nx, floor_y(nx) + y - 300.0)

	## The ground's top under `nx` (looking down from just above the stage's
	## floor, so shelves and catwalks overhead don't count).
	func floor_y(nx: float) -> float:
		var q := PhysicsRayQueryParameters2D.create(Vector2(nx, g - 240.0), Vector2(nx, g + 700.0), Toy.LAYER_GROUND)
		var hit := w.get_world_2d().direct_space_state.intersect_ray(q)
		return float(hit.position.y) if not hit.is_empty() else g

	## A platform or a pool: squeezed like everything else, its height kept.
	func rect(r: Rect2) -> Rect2:
		if not real:
			return r
		var fy := floor_y(cx + r.get_center().x * k) - 300.0
		return Rect2(cx + r.position.x * k, r.position.y + fy, r.size.x * k, r.size.y)

	## (Screenshots only: fits the camera to `r`.)
	func view(r: Rect2) -> void:
		if cam.is_valid():
			later(0.05, cam.bind(r))

	## Runs `fn` in `sec` seconds, unless the playground has been emptied or
	## swapped in the meantime (undo, a load, another Play Idea). `fn` should
	## hold on to things by their instance id (see Scenarios.obj).
	func later(sec: float, fn: Callable) -> void:
		var wid := w.get_instance_id()
		var m := mine
		w.get_tree().create_timer(sec).timeout.connect(func() -> void:
			var ww = instance_from_id(wid)
			if is_instance_valid(ww) and (ww as World)._cleared == m:
				fn.call())


## A screenshot or test scene (main.gd --scenario=name).
static func run(game: Game, name: String) -> void:
	if name == "ui":
		var ws := game.world.wigglies()
		if not ws.is_empty():
			game.select(ws[0].uid)
		game.set_tool("paint")
		return
	var st := Stage.new()
	st.w = game.world
	st.cam = func(r: Rect2) -> void: game.cam.fit(r, game.get_viewport_rect().size)
	st.mine = game.world._cleared
	setup(st, name)


static func idea_def(id: String) -> Dictionary:
	for d in IDEAS:
		if d.id == id:
			return d
	return {}


## The stage a Play Idea gets in world `w` (see STAGES).
static func stage(w: World, id: String) -> Stage:
	var st := Stage.new()
	st.w = w
	st.real = true
	var sg: Array = STAGES.get(w.world_id, [0.0, 1200.0, 300.0])
	var d := idea_def(id)
	st.cx = float(sg[0])
	st.g = float(sg[2])
	st.k = clampf(float(sg[1]) / maxf(1.0, float(d.get("w", 900.0))), float(d.get("min_k", 0.3)), 1.0)
	return st


## Does Play Idea `id` fit world `wid`'s stage, squeezed as much as it may be?
## (A whole Contraption Park doesn't fit between the Volcano's lava and its
## slope: the ⚡ picker says it needs a bigger world.)
static func fits(wid: String, id: String) -> bool:
	var d := idea_def(id)
	if d.is_empty():
		return false
	var sg: Array = STAGES.get(wid, [0.0, 1200.0, 300.0])
	return float(d.get("w", 900.0)) * float(d.get("min_k", 0.3)) <= float(sg[1]) + 15.0


## ⚡ Loads Play Idea `id` into the world: the playground is emptied first
## (one step for ↶ Undo brings it all back). False if there's no such idea,
## or it doesn't fit this world.
static func idea(w: World, id: String) -> bool:
	var d := idea_def(id)
	if d.is_empty() or w.puppet or not fits(w.world_id, id):
		return false
	WorldSave.push_undo(w)
	w._clear_all()
	w.clear_placed()
	WorldBattle.forget(w)      # (⏮ Rematch was for the playground before)
	var st := stage(w, id)
	st.mine = w._cleared
	setup(st, id)
	if d.get("fight", false):
		w.battle_on = false     # (press ⚔️ when you're ready)
	w.world_changed.emit(true)
	return true


## Where to look after loading Play Idea `id` in world `w`.
static func idea_view(w: World, id: String) -> Rect2:
	var st := stage(w, id)
	var half := float(idea_def(id).get("w", 900.0)) * st.k + 140.0
	half = maxf(half, 560.0)
	return Rect2(st.cx - half, st.g - 560.0, half * 2.0, 760.0)


## The things in it, a node at a time: a fighter or toy you got from it a
## moment ago (or null if it's gone). Timers hold on to instance ids, not
## nodes, so nothing breaks when the node goes first.
static func obj(id: int) -> Node:
	var o = instance_from_id(id) if id != 0 else null
	return o if is_instance_valid(o) and not (o as Node).is_queued_for_deletion() else null


static func idof(o: Object) -> int:
	return o.get_instance_id() if o != null else 0


static func setup(st: Stage, name: String) -> void:
	var w := st.w
	match name:
		"showcase":
			var x := -900.0
			for id in ["beach_ball", "bouncy_ball", "soccer_ball", "bowling_ball", "marble", "steel_ball"]:
				w.spawn_toy(id, st.at(x, -150))
				x += 70.0
			x = -900.0
			for id in ["wood_block", "brick", "abc_block", "ice_cube", "glass_pane", "pillow", "metal_beam"]:
				w.spawn_toy(id, st.at(x, -350))
				x += 90.0
			x = 100.0
			for id in ["battery", "switch", "button", "timer", "lamp", "bell", "fan", "magnet", "motor", "rocket", "propeller", "cannon", "bubbler"]:
				var t := w.spawn_toy(id, st.at(x, -420))
				if t:
					t.nailed = true
					t.update_freeze()
					t.on = id in ["lamp", "fan", "motor", "rocket", "propeller"]
				x += 75.0
			x = -500.0
			for k in Catalog.WIGGLY_ORDER:
				w.spawn_wiggly(k, st.at(x, -40))
				x += 90.0
		"booms":
			x_row(st, ["confetti", "firework", "paint_bomb", "bubble_bomb", "glue_bomb", "freeze_bomb", "boom_barrel", "mega_boom"], -500.0, 0.0)
		"rides":
			Builders.ride(w, "go_kart", st.at(-600, 100))
			Builders.ride(w, "monster_truck", st.at(-300, 60))
			Builders.ride(w, "hot_air", st.at(100, 0))
			w.spawn_toy("saucer", st.at(400, -200))
			w.spawn_toy("balloon", st.at(600, 0))
		"builds":
			for b in [["seesaw", -800.0], ["catapult", -450.0], ["ferris", 0.0], ["rocket_cart", 450.0], ["lamp_show", 850.0]]:
				Builders.build(w, b[0], st.at(b[1], 50))
		"boom":
			var at := st.at(0, 250)
			st.later(1.5, func() -> void: ToyLogic.boom(w, at, 300.0, 1600.0, false))
			for k in Catalog.WIGGLY_ORDER:
				w.spawn_wiggly(k, st.at(randf_range(-300, 300), randf_range(-100, 100)))
		"fireworks":
			w.set_night(true)
			for i in 4:
				var f := w.spawn_toy("firework", st.at(-300 + i * 200, 250))
				if f:
					ToyLogic.light_fuse(w, f)
		"battle":
			w.battle_on = true
		"army":
			var ids := ["soldier", "knight", "viking", "archer", "gunner", "ninja", "giant", "medic"]
			for i in ids.size():
				w.spawn_fighter(ids[i], st.at(-700 + i * 55, 150), "red", "")
				w.spawn_fighter(ids[i], st.at(700 - i * 55, 150), "blue", "")
		"dinos":
			for i in 6:
				w.spawn_fighter(["soldier", "gunner", "rocketeer", "soldier", "knight", "sniper"][i], st.at(-800 + i * 60, 150), "blue", "")
			w.spawn_fighter("trex", st.at(500, 100), "wild", "")
			w.spawn_fighter("triceratops", st.at(800, 100), "wild", "")
			w.spawn_fighter("raptor", st.at(300, 100), "wild", "")
			w.spawn_fighter("ptero", st.at(200, -250), "wild", "")
		"zoo":
			var x := -900.0
			for k in ["dog", "wolf", "bear", "bull", "elephant", "chicken", "trex", "raptor", "triceratops", "stego", "brachio", "ptero"]:
				w.spawn_fighter(k, st.at(x, 100), "wild", "peaceful")
				x += float(Catalog.fighter(k).body.x) + 60.0
			w.battle_on = false
		"people":
			var x2 := -700.0
			for k in ["stick", "soldier", "knight", "viking", "archer", "sniper", "rocketeer", "grenadier", "gunner", "medic", "ninja", "giant"]:
				w.spawn_fighter(k, st.at(x2, 150), ["red", "blue", "green", "yellow"][int(x2) % 4 if x2 >= 0 else 0], "peaceful")
				x2 += 120.0
			w.battle_on = false
		"nukeit":
			for i in 6:
				w.spawn_fighter("soldier", st.at(-600 + i * 50, 150), "red", "")
				w.spawn_fighter("knight", st.at(300 + i * 50, 150), "blue", "")
			var n := w.spawn_toy("nuke", st.at(0, 200))
			if n and not st.real:
				n.fuse = 1.2     # (a Play Idea's nuke waits for you to light it)
		"vs_powers", "vs_machines", "vs_traps":
			_toyfight(st, name)
		"trap_builds", "combos", "glow", "juice", "ropes", "breaking", "dino_tricks":
			_juice(st, name)
		"night":
			w.set_night(true)
			var bat := w.spawn_toy("battery", st.at(-200, 200))
			for i in 3:
				var l := w.spawn_toy("lamp", st.at(-100 + i * 80, 200))
				if bat and l:
					w.add_link("wire", bat, l, bat.global_position, l.global_position)


static func x_row(st: Stage, ids: Array, x0: float, y: float) -> void:
	var x := x0
	for id in ids:
		st.w.spawn_toy(id, st.at(x, y))
		x += 110.0


## Toys and Wiggly powers against fighters: vs_powers (ice, bubbles, a zap
## through wet soldiers, goo; shoot at about 4 s), vs_machines (saucer beam,
## magnet, fan, Gummy; about 3 s) and vs_traps (a pressure plate wired to C4,
## a monster truck, wired dynamite; about 2 s). As Play Ideas, vs_machines and
## vs_traps are battles (everyone fights as they usually do, the truck is
## parked and the dynamite isn't wired yet); vs_powers is still a show.
static func _toyfight(st: Stage, name: String) -> void:
	var w := st.w
	var calm := "" if st.real else "peaceful"     # (a Play Idea's fighters fight)
	w.battle_on = false
	match name:
		"vs_powers":
			st.view(Rect2(-660, -260, 1420, 620))
			var bull := w.spawn_fighter("bull", st.at(-560, 150), "wild", "attack")
			var stick := w.spawn_fighter("stick", st.at(-120, 150), "red", "peaceful")
			for i in 2:
				w.spawn_fighter("knight", st.at(-330 + i * 50, 150), "red", "peaceful")
			for i in 3:
				w.spawn_fighter("soldier", st.at(40 + i * 45, 150), "blue", "peaceful")
			for i in 4:
				w.spawn_fighter("soldier", st.at(450 + i * 55, 150), "green", "peaceful")
			var rex := w.spawn_fighter("raptor", st.at(-200, 150), "wild", "peaceful")
			w.battle_on = true
			if stick and not st.real:
				stick.max_hp = 9999.0
				stick.hp = 9999.0
			var bull_id := idof(bull)
			var rex_id := idof(rex)
			var ice_at := st.at(-330, 220)
			var zap_at := st.at(700, 200)
			st.later(1.6, func() -> void:
				w.freeze_area(ice_at, 260.0, 4.0)
				var b := obj(bull_id) as Fighter
				if b:
					b.set_frozen(4.0))
			st.later(2.4, func() -> void:
				for f in w.fighters():
					if f.team == "blue":
						f.set_bubble(5.0))
			st.later(2.6, func() -> void:
				for f in w.fighters():
					if f.team == "green":
						f.wet = 1.0
				var r := obj(rex_id) as Fighter
				if r:
					r.stick(8.0)
				var z_id := idof(w.spawn_wiggly("zappy", zap_at))
				st.later(1.2, func() -> void:
					var z := obj(z_id) as Wiggly
					if z:
						z.use_special()))
		"vs_machines":
			st.view(Rect2(-760, -330, 1520, 680))
			var saucer := w.spawn_toy("saucer", st.at(-520, -200))
			w.spawn_fighter("raptor", st.at(-520, 150), "wild", calm)
			if saucer:
				saucer.on = true
			var mag := w.spawn_toy("magnet", st.at(-120, 270))
			if mag:
				mag.nailed = true
				mag.update_freeze()
			w.spawn_fighter("knight", st.at(60, 150), "red", calm)
			w.spawn_fighter("soldier", st.at(-260, 150), "blue", calm)
			w.spawn_fighter("gunner", st.at(-330, 150), "blue", calm)
			var fan := w.spawn_toy("fan", st.at(220, 262))
			if fan:
				fan.nailed = true
				fan.update_freeze()
			for i in 3:
				w.spawn_fighter("chicken", st.at(300 + i * 40, 150), "wild", "peaceful")
			w.spawn_fighter("soldier", st.at(430, 150), "yellow", calm)
			var gum := w.spawn_wiggly("gummy", st.at(610, 200))
			var trex := w.spawn_fighter("trex", st.at(680, 100), "wild", calm)
			var ids := [idof(mag), idof(fan), idof(gum), idof(trex)]
			st.later(1.0, func() -> void:
				for i in 2:
					var t := obj(ids[i]) as Toy
					if t:
						t.on = true
				var g := obj(ids[2]) as Wiggly
				if g:
					g.use_special()
				var tr := obj(ids[3]) as Fighter
				if tr:
					tr.stick(8.0))
		"vs_traps":
			st.view(Rect2(-700, -260, 1400, 620))
			# a pressure plate wired to C4 under some knights, a soldier walking onto it,
			# a monster truck driving into vikings, and dynamite a battery sets off later
			var plate := w.spawn_toy("button", st.at(-60, 290))
			var c4 := w.spawn_toy("c4", st.at(120, 285))
			if plate:
				plate.nailed = true
				plate.update_freeze()
			if plate and c4:
				w.add_link("wire", plate, c4, plate.global_position, c4.global_position)
			for i in 5:
				w.spawn_fighter("knight", st.at(60 + i * 45, 150), "blue", calm)
			var walker := w.spawn_fighter("soldier", st.at(-260, 150), "red", calm)
			for i in 3:
				w.spawn_fighter("viking", st.at(-420 + i * 50, 150), "green", calm)
			var truck := Builders.ride(w, "monster_truck", st.at(-640, 200))
			var bat := w.spawn_toy("battery", st.at(470, 270))
			var dyn := w.spawn_toy("dynamite", st.at(540, 270))
			for i in 3:
				w.spawn_fighter("gunner", st.at(580 + i * 45, 150), "yellow", calm)
			if st.real:
				return       # (you drive the truck and wire the dynamite)
			var ids := [idof(truck), idof(walker), idof(bat), idof(dyn)]
			st.later(0.3, func() -> void:
				var tr := obj(ids[0]) as Toy
				if tr:
					tr.on = true
				var wk := obj(ids[1]) as Fighter
				if wk:
					wk.player_id = 0   # walk it right, onto the plate
					wk.move_input = 1.0)
			st.later(2.0, func() -> void:
				var wk := obj(ids[1]) as Fighter
				if wk:
					wk.player_id = -1
				var b := obj(ids[2]) as Toy
				var d := obj(ids[3]) as Toy
				if b and d:
					w.add_link("wire", b, d, b.global_position, d.global_position))


## For screenshots of the new bits (with --world=canvas): trap_builds (the three
## 🔌 Battle Trap Builds going off, about 3 s), combos (a zap through a pool and
## along metal beams, a Bloop trampoline, Twinkle's warp, a monster truck
## smashing ice; about 2.5 s), glow (night lights: lava, fire, glowing Wigglies,
## laser swords; about 1.5 s), juice (sword swooshes in a close-up melee;
## about 2 s), ropes (sagging ropes; about 1.5 s), breaking (platforms cracked
## and broken by booms; about 2 s) and dino_tricks (a pterodactyl carrying a
## stick figure off, an angry Brachiosaurus; about 3.5 s). As Play Ideas,
## trap_builds has two armies to march over the traps, and glow and juice are
## battles; the rest are still shows.
static func _juice(st: Stage, name: String) -> void:
	var w := st.w
	if not st.real:
		w._clear_all()   # (no starter Wigglies getting in the way)
		st.mine = w._cleared
	w.battle_on = false
	match name:
		"trap_builds":
			st.view(Rect2(-860, -300, 1720, 640))
			w.spawn("build:trap_minefield", st.at(-560, 200))
			w.spawn("build:disarm_gate", st.at(40, 200))
			w.spawn("build:ufo_abductor", st.at(560, 200))
			if st.real:
				# an army at each end, to march over the traps
				for i in 4:
					w.spawn_fighter(["knight", "viking", "stick", "knight"][i], st.at(-900 + i * 40, 150), "red", "attack")
					w.spawn_fighter(["viking", "knight", "stick", "viking"][i], st.at(900 - i * 40, 150), "blue", "attack")
				return
			var walker := w.spawn_fighter("soldier", st.at(-820, 150), "red", "peaceful")
			var knight := w.spawn_fighter("knight", st.at(-160, 150), "blue", "peaceful")
			var rider := w.spawn_fighter("stick", st.at(400, 150), "green", "peaceful")
			for f in [walker, knight, rider]:
				if f:
					f.max_hp = 9999.0
					f.hp = 9999.0
			var ids := [idof(walker), idof(knight), idof(rider)]
			st.later(0.3, func() -> void:
				for i in ids:
					var f := obj(i) as Fighter
					if f:
						f.player_id = 0
						f.move_input = 1.0)
			st.later(1.6, func() -> void:
				var r := obj(ids[2]) as Fighter
				if r:
					r.move_input = 0.0)
		"combos":
			st.view(Rect2(-900, -380, 1800, 760))
			# a pool of soldiers and a Zappy at its edge
			for r in [Rect2(-880, 280, 560, 20), Rect2(-880, 150, 20, 130), Rect2(-340, 150, 20, 130)]:
				WorldTerrain.add_platform(w, WorldTerrain.rect_poly(st.rect(r)), "stone")
			w.add_liquid(st.rect(Rect2(-860, 170, 520, 110)), "water", w.next_group)
			w._cut_water()
			for i in 4:
				w.spawn_fighter("soldier", st.at(-800 + i * 130, 120), "red", "peaceful")
			var z := w.spawn_wiggly("zappy", st.at(-300, 60))
			# metal beams in a row, a knight on the far one
			for i in 3:
				var b := w.spawn_toy("metal_beam", st.at(-160 + i * 160, 285))
				if b:
					b.nailed = true
					b.update_freeze()
			w.spawn_fighter("knight", st.at(160, 150), "blue", "peaceful")
			var z2 := w.spawn_wiggly("zappy", st.at(-250, 200))
			# a Bloop trampoline
			var bl := w.spawn_wiggly("bloop", st.at(420, 230))
			if bl and not st.real:
				bl.player_id = 99
			w.spawn_fighter("ninja", st.at(420, -150), "green", "peaceful")
			# a monster truck and a frozen soldier
			var truck := Builders.ride(w, "monster_truck", st.at(560, 220))
			var ice := w.spawn_fighter("soldier", st.at(820, 150), "yellow", "peaceful")
			var ids := [idof(ice), idof(truck), idof(z), idof(z2)]
			st.later(0.6, func() -> void:
				var f := obj(ids[0]) as Fighter
				if f:
					f.set_frozen(4.0)
				var tr := obj(ids[1]) as Toy
				if tr:
					tr.on = true)
			st.later(1.9, func() -> void:
				for i in [2, 3]:
					var zz := obj(ids[i]) as Wiggly
					if zz:
						zz.use_special())
		"glow":
			st.view(Rect2(-760, -300, 1520, 640))
			w.set_night(true)
			Builders.tub(w, "lava_tub", st.at(-480, 300))
			var fire_at := st.at(80, 285)
			w.fires.append({"p": fire_at, "r": 90.0, "t": 30.0})
			for k in ["zappy", "blaze", "twinkle"]:
				var g := w.spawn_wiggly(k, st.at(-180 + ["zappy", "blaze", "twinkle"].find(k) * 90, 220))
				if g and not st.real:
					g.player_id = 99
			for i in 2:
				var jedi := w.spawn_fighter("knight", st.at(330 + i * 160, 150), ["red", "blue"][i], "attack" if st.real else "peaceful")
				var ls := w.spawn_toy("laser_sword", st.at(330 + i * 160, 150))
				if jedi and ls:
					jedi.equip(ls)
					jedi.facing = 1.0 if i == 0 else -1.0
			if st.real:
				return
			var torch := w.spawn_fighter("soldier", st.at(160, 150), "green", "peaceful")
			if torch:
				torch.max_hp = 9999.0
				torch.hp = 9999.0
				torch.burning = 30.0
		"juice":
			st.view(Rect2(-420, -120, 840, 400))
			for i in 3:
				w.spawn_fighter(["viking", "knight", "ninja"][i], st.at(-200 + i * 40, 150), "red", "berserk")
				w.spawn_fighter(["giant", "knight", "viking"][i], st.at(200 - i * 40, 150), "blue", "berserk")
			var jedi := w.spawn_fighter("knight", st.at(-60, 150), "red", "berserk")
			var ls := w.spawn_toy("laser_sword", st.at(-60, 150))
			if jedi and ls:
				jedi.equip(ls)
			if st.real:
				return       # (a Play Idea's brawl waits for ⚔️)
			for f in w.fighters():
				f.max_hp = 9999.0
				f.hp = 9999.0
			w.battle_on = true
		"ropes":
			st.view(Rect2(-600, -320, 1200, 600))
			var posts: Array = []
			for x in [-450.0, -150.0, 150.0, 450.0]:
				var b := w.spawn_toy("wood_block", st.at(x, -150))
				if b:
					b.nailed = true
					b.update_freeze()
					posts.append(b)
			for i in posts.size() - 1:
				var l := w.add_link("rope", posts[i], posts[i + 1], posts[i].global_position, posts[i + 1].global_position)
				if l:
					l.rest = (300.0 + i * 120.0) * st.k
			var bal := w.spawn_toy("balloon", st.at(-300, 0))
			var box := w.spawn_toy("wood_block", st.at(-300, 200))
			if bal and box:
				w.add_link("rope", bal, box, bal.global_position, box.global_position)
			var gw := w.spawn_wiggly("gummy", st.at(300, 200))
			if gw and not st.real:
				gw.mood = "strain"
				gw.grabbed_by[7] = true
				gw.stretch = 2.2
		"breaking":
			st.view(Rect2(-700, -320, 1400, 640))
			for pl in [[Rect2(-600, 60, 280, 24), "wood"], [Rect2(-140, 60, 280, 24), "stone"], [Rect2(320, 60, 280, 24), "concrete"]]:
				WorldTerrain.add_platform(w, WorldTerrain.rect_poly(st.rect(pl[0])), String(pl[1]))
			for x in [-460.0, 0.0, 460.0]:
				w.spawn_fighter("soldier", st.at(x, 0), "red", "peaceful")
			var at: Array = [st.at(-460, 100), st.at(0, 100), st.at(460, 100)]
			st.later(0.8, func() -> void:
				for p: Vector2 in at:
					ToyLogic.boom(w, p, 230.0, 1500.0, false, 65.0))
			st.later(1.1, func() -> void:
				ToyLogic.boom(w, at[0], 230.0, 1500.0, false, 65.0))
		"dino_tricks":
			st.view(Rect2(-800, -420, 1600, 760))
			w.spawn_fighter("ptero", st.at(-700, -150), "wild", "attack")
			var lunch := w.spawn_fighter("stick", st.at(-350, 150), "red", "peaceful")
			var brach := w.spawn_fighter("brachio", st.at(380, 50), "wild", "")
			var pest := w.spawn_fighter("soldier", st.at(80, 150), "blue", "attack")
			if not st.real:
				for f in [lunch, pest]:
					if f:
						f.max_hp = 9999.0
						f.hp = 9999.0
			w.battle_on = true
			var ids := [idof(brach), idof(pest)]
			st.later(0.5, func() -> void:
				var b := obj(ids[0]) as Fighter
				var p := obj(ids[1]) as Fighter
				if b and p:
					b.hurt(20.0, Vector2.ZERO, p))
