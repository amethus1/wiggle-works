extends TestBase
## 🎪 World toys and the living worlds: every 2D world's own moving toys do
## their thing (the floor piano plays, the whale spouts, the ski lift
## carries, eggs hatch...), the 🎪 switch, saves, undo and old saves, a
## friend's screen, Battle Valley staying mirror-fair, and the living touches
## (night fading in, plants bending in the wind, ripples, the little extras).
## godot --headless --path . -- --test=worlds

var w: World
var fx: Effects
var events: Array = []          # the "sp" events, [k, key, args]


func _init() -> void:
	frames_are_steps = true


func _ready() -> void:
	await get_tree().process_frame
	w = World.new()
	add_child(w)
	fx = Effects.new()
	fx.world = w
	add_child(fx)
	w.fx.connect(fx.handle)
	w.fx.connect(func(n: String, a: Dictionary) -> void:
		if n == "sp":
			events.append([String(a.get("k", "")), String(a.get("key", "")), a]))
	check(w.world_toys, "🎪 World toys are on to start with")

	await _every_world()
	await _toyroom()
	await _frosty()
	await _meadow()
	await _candy()
	await _lagoon()
	await _battle()
	await _factory()
	await _dino()
	await _clouds()
	await _moon_volcano()
	await _canvas()
	await _switch_and_saves()
	await _living()
	await _friend()
	finish()


# ---------------------------------------------------------------- helpers
func sp() -> Setpieces:
	return w.setpieces


func piece(k: String) -> SetPiece:
	return w.setpieces.piece(k) if w.setpieces else null


func saw(k: String, key := "") -> bool:
	for e: Array in events:
		if e[0] == k and (key == "" or e[1] == key):
			return true
	return false


func go(id: String) -> void:
	w.load_world(id, false)
	events.clear()
	await frames(3)


func ball(id: String, p: Vector2, v := Vector2.ZERO, s := 1.0) -> Toy:
	var t := w.spawn_toy(id, p, 0.0, s)
	if t:
		t.linear_velocity = v
	return t


## The lowest y (highest point) `t` reaches in `sec` seconds.
func peak(t: Node2D, sec: float) -> float:
	var top := INF
	for i in int(sec * 120.0):
		if is_instance_valid(t):
			top = minf(top, t.global_position.y)
		await get_tree().physics_frame
	return top


func count_id(id: String) -> int:
	return SetpieceKinds.count_toys(w, id)


# ------------------------------------------------------------ every world
func _every_world() -> void:
	print("every world has its world toys")
	var want := {"toyroom": ["piano", "jack"], "frosty": ["lift", "snow"], "meadow": ["mill", "apples"],
		"lagoon": ["board", "current", "whale"], "battle": ["bridge", "merlons", "cat_red", "cat_blue"],
		"factory": ["crane", "press", "chute"], "dino": ["nest_l", "nest_r", "tar"],
		"clouds": ["updraft", "wind", "slide", "poof_a", "poof_b"], "candy": ["gumballs", "pin_a", "pin_b"],
		"moon": ["crater_0", "crater_1", "crater_2", "rock_a", "rock_b"], "volcano": ["thermal", "vent_a", "vent_b", "obsidian"],
		"canvas": ["flags", "radar"]}
	check(want.size() == Catalog.WORLDS.size(), "all %d worlds have some (%d)" % [Catalog.WORLDS.size(), want.size()])
	for wd in Catalog.WORLDS:
		w.load_world(String(wd.id))
		await frames(240)
		var keys: Array = []
		if w.setpieces:
			for p: SetPiece in w.setpieces.pieces:
				keys.append(p.key)
		var ok: bool = keys == want.get(String(wd.id), [])
		var stray := 0
		for t in w.all_things():
			var pp := SetPiece.pos_of(t)
			if not pp.is_finite() or not w.bounds.has_point(pp):
				stray += 1
		check(ok and stray == 0 and w.setpieces != null and w.setpieces.clock > 1.5, "%s: %s (and nothing flung out: %d)" % [wd.id, ", ".join(keys), stray])


# -------------------------------------------------------------- 🧸 Toy Room
func _toyroom() -> void:
	print("🧸 Toy Room: floor piano and jack-in-the-box")
	await go("toyroom")
	var piano := piece("piano") as SetpieceKinds.Piano
	var x := SetpieceKinds.Piano.X0 + SetpieceKinds.Piano.KEY_W * 2.5
	ball("bouncy_ball", Vector2(x, 120))
	check(await wait_steps_for(func() -> bool: return saw("note"), 2.0), "🎹 a ball landing on the piano plays a note")
	var notes := events.filter(func(e: Array) -> bool: return e[0] == "note")
	check(not notes.is_empty() and int(notes[0][2].n) == 2, "the note of the key it landed on (key %s)" % (notes[0][2].n if not notes.is_empty() else "?"))
	events.clear()
	w.apply_command(0, {"cmd": "sp", "x": SetpieceKinds.Piano.X0 + 64.0 * 5.5, "y": 315.0})
	check(saw("note") and int(events[0][2].n) == 5 and piano._lit[5] > 0.5, "🎹 clicking a key plays it (and it lights up)")
	var walker := w.spawn_fighter("stick", Vector2(SetpieceKinds.Piano.X0 - 60, 250), "red", "peaceful")
	await frames(30)
	events.clear()
	if walker:
		walker.body.global_position = Vector2(SetpieceKinds.Piano.X0 + 100, walker.body.global_position.y)
	check(await wait_steps_for(func() -> bool: return saw("note"), 1.0), "someone standing on a key plays it too")

	var jack := piece("jack") as SetpieceKinds.JackBox
	var lid := SetpieceKinds.JackBox.AT + Vector2(0, -SetpieceKinds.JackBox.W - 20)
	var b := ball("bowling_ball", lid + Vector2(0, -10))
	await frames(60)
	events.clear()
	w.apply_command(0, {"cmd": "sp", "x": lid.x, "y": lid.y + 40})
	check(jack.state == 1 and saw("crank"), "🤡 clicking the box winds it up")
	check(await wait_steps_for(func() -> bool: return saw("pop"), 2.0), "and after a moment it POPS")
	await frames(3)
	check(is_instance_valid(b) and b.linear_velocity.y < -500.0, "throwing what's on the lid into the air (%.0f px/s)" % (b.linear_velocity.y if is_instance_valid(b) else 0.0))
	check(await wait_steps_for(func() -> bool: return jack.state == 0, 4.0), "then the clown goes back in")
	if is_instance_valid(b):
		w.remove(b.uid, false)       # (the first ball may have come back down onto the lid)
	await frames(2)
	events.clear()
	var lander := ball("bowling_ball", lid + Vector2(0, -300), Vector2(0, 600))
	check(await wait_steps_for(func() -> bool: return saw("pop"), 1.5), "landing hard on the lid pops it too")
	await frames(3)
	check(is_instance_valid(lander) and lander.linear_velocity.y < -500.0, "and throws whatever landed on it back up (%.0f px/s)" % (lander.linear_velocity.y if is_instance_valid(lander) else 0.0))


# ----------------------------------------------------------- ❄️ Frosty Peaks
func _frosty() -> void:
	print("❄️ Frosty Peaks: ski lift and snowballs")
	await go("frosty")
	var lift := piece("lift") as SetpieceKinds.Gondola
	sp().clock = 3.0
	await frames(2)
	var floor_y := lift.car.global_position.y - 6.0
	check(absf(floor_y - 300.0) < 4.0 and absf(lift.car.global_position.x - 1115.0) < 2.0, "🚡 the gondola waits at the bottom, its floor level with the snow (y %.0f)" % floor_y)
	var block := ball("wood_block", Vector2(1115, 270))
	await frames(60)
	var high: float = await peak(block, 9.0)
	check(high < -100.0 and is_instance_valid(block) and block.global_position.x < 400.0,
		"it carries what's in it up the mountain (up to y %.0f, x %.0f)" % [high, block.global_position.x if is_instance_valid(block) else 0.0])
	sp().clock = 18.5
	check(await wait_steps_for(func() -> bool: return lift.car.rotation > 0.5, 4.0), "at the top it tips out")
	await frames(120)
	check(is_instance_valid(block) and block.global_position.y > lift.car.global_position.y - 40.0 and block.global_position.x > lift.car.global_position.x + 40.0,
		"what was in it slides out onto the slope (block at %s, car at %s)" % [block.global_position if is_instance_valid(block) else Vector2.ZERO, lift.car.global_position])
	sp().clock = 30.0
	await frames(2)
	var mid := lift.car.global_position
	check(mid.x > -1350.0 and mid.x < 1115.0 and lift.car.rotation == 0.0, "and comes back down (at %s)" % mid)
	check(SetpieceKinds.Gondola.at_time(0.0)[0] == 0.0 and SetpieceKinds.Gondola.at_time(22.0)[0] == 1.0, "round and round every 36 seconds")

	var pile := piece("snow") as SetpieceKinds.SnowPile
	w.apply_command(0, {"cmd": "sp", "x": pile.at.x, "y": pile.at.y - 30})
	check(count_id("snowball") == 1 and saw("scoop"), "⛄ clicking the snow pile makes a snowball")
	var sb: Toy = w.toys().filter(func(t: Toy) -> bool: return t.id == "snowball")[0]
	var s0 := sb.size_scale
	await wait_steps_for(func() -> bool: return not is_instance_valid(sb) or sb.size_scale > s0 + 0.25, 8.0)
	var grew := sb.size_scale if is_instance_valid(sb) else (99.0 if saw("splat") else 0.0)
	check(grew > s0 + 0.2, "it grows as it rolls down the hill (%.1f → %.1f)" % [s0, grew])
	for i in 8:
		pile._cool = 0.0
		w.apply_command(0, {"cmd": "sp", "x": pile.at.x, "y": pile.at.y - 30})
	check(count_id("snowball") <= SetpieceKinds.SnowPile.MAX, "no more than %d snowballs at once (%d)" % [SetpieceKinds.SnowPile.MAX, count_id("snowball")])
	var fast := ball("snowball", Vector2(-200, -400), Vector2(900, 0), 1.5)
	fast.extra["sv"] = 900.0
	fast.linear_velocity = Vector2.ZERO
	events.clear()
	check(await wait_steps_for(func() -> bool: return saw("splat"), 0.5), "a fast snowball stopping dead goes SPLAT")


# ----------------------------------------------------------- 🌼 Sunny Meadow
func _meadow() -> void:
	print("🌼 Sunny Meadow: windmill and apple trees")
	await go("meadow")
	var mill := piece("mill") as SetpieceKinds.Windmill
	sp().clock = 0.0
	await frames(2)
	var r0 := mill.rotor.rotation
	await frames(60)
	check(absf(mill.rotor.rotation - r0 - 0.375) < 0.05, "🌬️ the windmill turns (%.2f rad in half a second)" % (mill.rotor.rotation - r0))
	var lifted := 0
	for i in 4:
		var a := mill.rotor.rotation + i * PI * 0.5
		var on: bool = not (mill.blades[i][0] as CollisionShape2D).disabled
		if on == SetpieceKinds.Windmill.solid_at(a):
			lifted += 1
	check(lifted >= 3, "only the sails sweeping the bottom and coming up on the left are solid (%d of 4 right)" % lifted)
	# a beach ball dropped onto a sail on its way up (130° round, partway out)
	var sail_a := deg_to_rad(130.0)
	sp().clock = sail_a / SetpieceKinds.Windmill.SPIN
	await frames(1)
	var sail_d := Vector2.from_angle(sail_a)
	var bb := ball("beach_ball", SetpieceKinds.Windmill.HUB + sail_d * 150.0 + Vector2(-sail_d.y, sail_d.x) * 42.0)
	var top: float = await peak(bb, 4.0)
	check(top < -20.0, "a ball landing on a sail coming up gets a ride up high (from y 120 to y %.0f)" % top)
	check(is_instance_valid(bb) and bb.global_position.x > SetpieceKinds.Windmill.HUB.x, "and tumbles off over the top")

	var apples := piece("apples") as SetpieceKinds.AppleTrees
	check(apples.trees.size() == 3 and (apples.trees[0] as Decor).extra.get("apples", 0) == 4, "🍎 three apple trees, four apples each")
	var n0 := count_id("apple")
	var c := apples._canopy(0)
	w.apply_command(0, {"cmd": "sp", "x": c.x, "y": c.y})
	check(count_id("apple") == n0 + 1 and apples.apples[0] == 3 and (apples.trees[0] as Decor).extra.apples == 3 and (apples.trees[0] as Decor).shake > 0.5,
		"clicking a tree shakes an apple down (%d on it now)" % apples.apples[0])
	w.damage_platforms((apples.trees[1] as Decor).position + Vector2(0, -60), 200.0, 50.0)
	check(apples.apples[1] == 2, "a boom next to a tree knocks two down")
	apples._grow = 14.99
	await frames(3)
	check(apples.apples[0] == 4, "and they grow back")


# ------------------------------------------------------------ 🍭 Candy Canyon
func _candy() -> void:
	print("🍭 Candy Canyon: gumball machine and pinwheels")
	await go("candy")
	var gm := piece("gumballs") as SetpieceKinds.Gumballs
	var n0 := count_id("bouncy_ball")
	w.apply_command(0, {"cmd": "sp", "x": gm.at.x, "y": gm.at.y - 150})
	check(count_id("bouncy_ball") == n0 + 1 and saw("gumball"), "🍬 clicking the gumball machine gives a gumball")
	for i in 30:
		gm._cool = 0.0
		w.apply_command(0, {"cmd": "sp", "x": gm.at.x, "y": gm.at.y - 150})
	check(count_id("bouncy_ball") <= SetpieceKinds.Gumballs.MAX, "but not too many (%d)" % count_id("bouncy_ball"))
	var pin := piece("pin_a") as SetpieceKinds.Pinwheel
	sp().clock = 1.0
	await frames(2)
	check(absf(pin.wheel.rotation - fmod(sp().clock * 2.2, TAU)) < 0.1, "🍥 the pinwheels spin")
	var drop := ball("bouncy_ball", pin.at + Vector2(10, -200))
	var moved := false
	for i in 240:
		await get_tree().physics_frame
		if is_instance_valid(drop) and absf(drop.global_position.x - pin.at.x) > 120.0:
			moved = true
			break
	check(moved, "and flick away what lands on them")


# ----------------------------------------------------------- 🏝️ Splash Lagoon
func _lagoon() -> void:
	print("🏝️ Splash Lagoon: diving board, current and whale")
	await go("lagoon")
	var board := piece("board") as SetpieceKinds.DivingBoard
	var b := ball("bowling_ball", SetpieceKinds.DivingBoard.PIVOT + Vector2(80, -200))
	var flew := false
	for i in 240:
		await get_tree().physics_frame
		if is_instance_valid(b) and b.linear_velocity.y < -500.0:
			flew = true
			break
	check(saw("boing") and flew, "🤸 landing on the diving board: BOING, up it goes")
	events.clear()
	board._t0 = -10.0
	w.apply_command(0, {"cmd": "sp", "x": SetpieceKinds.DivingBoard.PIVOT.x + 60, "y": SetpieceKinds.DivingBoard.PIVOT.y})
	check(saw("boing"), "clicking it boings it")

	var floater := ball("beach_ball", Vector2(560, 330))
	await frames(120)
	var x0 := floater.global_position.x
	await frames(240)
	check(is_instance_valid(floater) and floater.global_position.x > x0 + 40.0, "🌊 the current carries floating things out to sea (%.0f px)" % (floater.global_position.x - x0))

	var whale := piece("whale") as SetpieceKinds.Whale
	var rider := ball("wood_block", SetpieceKinds.Whale.HOLE + Vector2(0, -40))
	await frames(30)
	events.clear()
	sp().clock = ceilf(sp().clock / 12.0) * 12.0 - 0.05
	whale._t0 = -10.0
	var up := false
	for i in 120:
		await get_tree().physics_frame
		if is_instance_valid(rider) and rider.linear_velocity.y < -900.0:
			up = true
			break
	check(saw("spout") and up, "🐋 every so often the whale spouts, throwing what's on its blowhole sky-high")
	events.clear()
	whale._t0 = -10.0
	w.apply_command(0, {"cmd": "sp", "x": SetpieceKinds.Whale.C.x, "y": SetpieceKinds.Whale.C.y - 20})
	check(saw("spout"), "clicking the whale makes it spout")
	var boats := w.toys().filter(func(t: Toy) -> bool: return t.id == "boat")
	check(boats.is_empty() or absf((boats[0] as Toy).global_position.x - SetpieceKinds.Whale.C.x) > 300.0, "the boat starts out past the whale")


# ----------------------------------------------------------- 🏰 Battle Valley
func _battle() -> void:
	print("🏰 Battle Valley: drawbridge, battlements, catapults")
	await go("battle")
	var br := piece("bridge") as SetpieceKinds.Drawbridge
	check(w.platforms.all(func(pl: Dictionary) -> bool: return int(pl.group) != -5), "the drawbridge takes the plain bridge's place")
	var soldier := w.spawn_fighter("soldier", Vector2(-100, 220), "red", "peaceful")
	await frames(60)
	check(soldier != null and soldier.center().y < 290.0, "🌉 people can stand on the drawbridge while it's down (y %.0f)" % (soldier.center().y if soldier else 0.0))
	var lever := Vector2(250, br._lever_y[1] - 30)
	check(Setpieces.clickable(w, lever), "the levers can be clicked")
	w.apply_command(0, {"cmd": "sp", "x": lever.x, "y": lever.y})
	check(br.up and saw("lever"), "pulling a lever lifts it")
	check(await wait_steps_for(func() -> bool: return br.ang >= SetpieceKinds.Drawbridge.UP - 0.001, 3.5), "all the way up")
	var l0: AnimatableBody2D = br.leaves[0][0]
	var l1: AnimatableBody2D = br.leaves[1][0]
	check(is_equal_approx(l0.rotation, -l1.rotation) and absf(l0.position.x + l1.position.x) < 0.01, "both halves the same, mirrored (fair for both armies)")
	var off := func() -> bool: return soldier == null or soldier.center().x < -170.0 or soldier.center().y > 300.0
	var slid: bool = await wait_steps_for(off, 3.0)
	check(slid, "whoever was on it slides off it, back to the bank or into the river (at %s)" % (soldier.center() if soldier else Vector2.ZERO))
	w.apply_command(0, {"cmd": "sp", "x": -250.0, "y": lever.y})
	check(not br.up and await wait_steps_for(func() -> bool: return br.ang == 0.0, 3.5), "the other lever brings it down again")

	var bm := piece("merlons") as SetpieceKinds.Battlements
	var bricks := count_id("brick")
	w.damage_platforms(SetpieceKinds.Battlements.SPOTS[1] + Vector2(0, -11), 90.0, 400.0)
	check(bm.broken & 2 and count_id("brick") > bricks and saw("crumble"), "🧱 a boom knocks a battlement down (into a brick)")
	await frames(2)
	check((bm.shapes[1] as CollisionShape2D).disabled and not (bm.shapes[0] as CollisionShape2D).disabled, "and it's gone (the others aren't)")

	var red := piece("cat_red") as SetpieceKinds.Catapult
	var blue := piece("cat_blue") as SetpieceKinds.Catapult
	check(red.at.x == -blue.at.x and red.at.y == blue.at.y, "🪨 a catapult behind each fort, in the same place")
	var stones := count_id("bowling_ball")
	await frames(120)
	check(count_id("bowling_ball") == stones, "catapults never fire by themselves")
	w.apply_command(0, {"cmd": "sp", "x": red.at.x, "y": red.at.y - 40})
	var st: Toy = null
	for t: Toy in w.toys():
		if t.id == "bowling_ball":
			st = t
	check(st != null and st.linear_velocity.x > 500.0 and saw("fling"), "clicking one flings a stone at the other army")
	var landed := Vector2.ZERO
	for i in 600:
		await get_tree().physics_frame
		if not is_instance_valid(st):
			break
		landed = st.global_position
		if st.linear_velocity.length() < 60.0 and i > 60:
			break
	check(w.bounds.has_point(landed) and landed.x > 0.0 and landed.x < 1200.0, "it lands on the far side, inside the world (x %.0f)" % landed.x)
	await go("battle")
	check(bm != piece("merlons") and (piece("merlons") as SetpieceKinds.Battlements).broken == 0, "picking the world again puts the battlements back")

	print("🏰 Battle Valley stays mirror-fair with world toys")
	var worst := 0.0
	var found := 0
	var space := w.get_world_2d().direct_space_state
	for x: float in [300.0, 420.0, 600.0, 760.0, 1300.0, 1600.0, 1060.0, 1180.0, 200.0]:
		var hits: Array = []
		for side: float in [-1.0, 1.0]:
			var q := PhysicsRayQueryParameters2D.create(Vector2(side * x, -800), Vector2(side * x, 1400), 1)
			var hit := space.intersect_ray(q)
			hits.append(hit.position.y if not hit.is_empty() else INF)
		if hits[0] < INF and hits[1] < INF:
			found += 1
			worst = maxf(worst, absf(float(hits[0]) - float(hits[1])))
	check(found == 9 and worst < 3.0, "the ground (and the world toys) are the same on both sides (%d places, worst %.1f px)" % [found, worst])


# ------------------------------------------------------------ 🧪 Acid Factory
func _factory() -> void:
	print("🧪 Acid Factory: magnet crane, crusher, crate chute")
	await go("factory")
	var balls: Array = []
	for i in 2:
		balls.append(ball("steel_ball", Vector2(-1400 + i * 36, 290)))
	await frames(60)
	sp().clock = 2.5
	var got := false
	for i in int(8.0 * 120):
		await get_tree().physics_frame
		for b: Toy in balls:
			if is_instance_valid(b) and b.global_position.y < -100.0 and b.global_position.x > -1200.0:
				got = true
		if got:
			break
	check(got, "🧲 the crane picks up steel balls and carries them across")
	var crane := piece("crane") as SetpieceKinds.Crane
	check(SetpieceKinds.Crane.at_time(40.0 - 0.01)[0].x < -1300.0 and SetpieceKinds.Crane.at_time(19.9)[0].x > 1300.0, "end to end and back every 40 seconds")
	check(crane.held.size() <= SetpieceKinds.Crane.MOST, "holding no more than %d at once" % SetpieceKinds.Crane.MOST)

	var box := ball("wood_block", Vector2(SetpieceKinds.Crusher.X + 20, 290))
	await frames(30)
	sp().clock = ceilf(sp().clock / 7.0) * 7.0 + 5.3
	events.clear()
	check(await wait_steps_for(func() -> bool: return saw("slam"), 1.0), "🔨 the crusher slams down")
	await frames(3)
	check(is_instance_valid(box) and box.linear_velocity.x > 300.0, "and squishes whatever's under it out to the side (%.0f px/s)" % (box.linear_velocity.x if is_instance_valid(box) else 0.0))
	var crates := SetpieceKinds.count_toys(w, "wood_block", 1.25)
	sp().clock = ceilf(sp().clock / 9.0) * 9.0 - 0.05
	check(await wait_steps_for(func() -> bool: return SetpieceKinds.count_toys(w, "wood_block", 1.25) > crates, 0.5), "📦 a crate drops from the chute every 9 seconds")
	for i in 12:
		(piece("chute") as SetpieceKinds.Chute)._cool = 0.0
		w.apply_command(0, {"cmd": "sp", "x": SetpieceKinds.Chute.MOUTH.x, "y": 0.0})
	check(SetpieceKinds.count_toys(w, "wood_block", 1.25) <= SetpieceKinds.Chute.MOST, "(and clicking it, up to %d crates)" % SetpieceKinds.Chute.MOST)


# ------------------------------------------------------------- 🦕 Dino Valley
func _dino() -> void:
	print("🦕 Dino Valley: egg nests and tar pit")
	await go("dino")
	var nest := piece("nest_r") as SetpieceKinds.Nest
	var before := w.fighters().size()
	for i in 3:
		w.apply_command(0, {"cmd": "sp", "x": nest.at.x, "y": nest.at.y - 24})
	check(w.fighters().size() == before + 1 and nest.eggs == 2 and saw("hatch"), "🥚 tapping an egg three times hatches a baby dino")
	var baby: Fighter = w.fighters()[w.fighters().size() - 1]
	check(baby.size < 0.62 and baby.pers == "peaceful" and baby.def.get("cat", "") == "Dinos", "a little peaceful one (%s, size %.2f)" % [baby.type, baby.size])
	var left := piece("nest_l") as SetpieceKinds.Nest
	w.spawn_wiggly("blaze", left.at + Vector2(60, -60))
	check(await wait_steps_for(func() -> bool: return left.eggs < 3, 4.0), "🔥 keeping an egg warm (Blaze close by) hatches it too")
	for i in 8:
		w.spawn_fighter("raptor", Vector2(-200 + i * 40, 0), "wild", "peaceful", 0.6, false)
	var n := w.fighters().size()
	events.clear()
	nest.eggs = 3
	for i in 3:
		w.apply_command(0, {"cmd": "sp", "x": nest.at.x, "y": nest.at.y - 24})
	check(w.fighters().size() == n and saw("full"), "no more than %d babies at once" % SetpieceKinds.Nest.MOST_BABIES)
	nest.eggs = 0
	nest._regrow = 39.99
	await frames(3)
	check(nest.eggs == 1, "new eggs turn up after a while")

	var tar := piece("tar") as SetpieceKinds.TarPit
	var gy := tar.surface(-600.0)
	var roller := ball("bowling_ball", Vector2(-700, gy - 30), Vector2(500, 0))
	await frames(60)
	check(is_instance_valid(roller) and roller.linear_velocity.length() < 120.0 and roller.global_position.x < -480.0, "⚫ the tar pit stops things rolling through (%.0f px/s)" % (roller.linear_velocity.length() if is_instance_valid(roller) else -1.0))
	var stuck := w.spawn_fighter("soldier", Vector2(-600, gy - 60), "red", "peaceful")
	check(await wait_steps_for(func() -> bool: return stuck != null and stuck.goo_t > 0.0, 2.0), "and people get stuck in it")


# ----------------------------------------------------------- ☁️ Cloud Kingdom
func _clouds() -> void:
	print("☁️ Cloud Kingdom: updraft, wind lane, rainbow slide, poof clouds")
	await go("clouds")
	var b := ball("beach_ball", Vector2(-1120, 500))
	var top: float = await peak(b, 5.0)
	check(top < -300.0, "🌬️ the updraft past the left island lifts things way up (to y %.0f)" % top)
	var moved := false
	for i in 600:
		await get_tree().physics_frame
		if is_instance_valid(b) and b.global_position.x > -700.0:
			moved = true
			break
	check(moved, "and the wind up there blows them over to the rainbow slide")
	var slide := piece("slide") as SetpieceKinds.RainbowSlide
	var r2 := ball("bouncy_ball", slide.pts[2] + Vector2(0, -30))
	var down := false
	for i in 480:
		await get_tree().physics_frame
		if is_instance_valid(r2) and r2.global_position.x > -150.0 and r2.global_position.y < 80.0:
			down = true
			break
	check(down, "🌈 down the rainbow slide to the middle island")
	var poof := piece("poof_a") as SetpieceKinds.PoofCloud
	var p2 := ball("wood_block", poof.at + Vector2(0, -200))
	var flew := false
	for i in 240:
		await get_tree().physics_frame
		if is_instance_valid(p2) and p2.linear_velocity.y < -800.0:
			flew = true
			break
	check(flew and saw("poof"), "🫧 the poof clouds throw you high")
	var pb := piece("poof_b") as SetpieceKinds.PoofCloud
	var p3 := ball("wood_block", pb.at + Vector2(0, -200))
	var over := false
	for i in 240:
		await get_tree().physics_frame
		if is_instance_valid(p3) and p3.linear_velocity.y < -800.0 and p3.linear_velocity.x < -300.0:
			over = true
			break
	check(over, "the one on the right island throws you over towards the middle one")


# ------------------------------------------------------------ 🌙 🌋
func _moon_volcano() -> void:
	print("🌙 Moon Garden: crater updrafts and asteroids")
	await go("moon")
	var cr := piece("crater_1") as SetpieceKinds.Updraft
	sp().clock = 12.0 - cr.offset + 0.1     # just switched on
	var b := ball("beach_ball", Vector2(150, 300))
	var top: float = await peak(b, 3.0)
	check(cr.is_on(sp().clock - 3.0) and top < 100.0, "the crater updrafts lift things (to y %.0f)" % top)
	sp().clock = 12.0 - cr.offset + 6.0
	check(not cr.is_on(sp().clock), "and stop for a while")
	var rock := piece("rock_a") as SetpieceKinds.Asteroid
	var p0 := rock.rock.position
	await frames(240)
	check(rock.rock.position.distance_to(p0) > 30.0, "🪨 the asteroid pads drift round")

	print("🌋 Volcano: thermals and the obsidian stepping stones")
	await go("volcano")
	var ob := piece("obsidian") as SetpieceKinds.ObsidianBridge
	var stone := ob._slab(1)
	var walker := w.spawn_fighter("soldier", Vector2(stone.get_center().x, 200), "red", "peaceful")
	await frames(90)
	check(walker != null and walker.alive() and walker.center().y < 300.0, "🖤 the obsidian stepping stones hold people over the lava")
	var gap_x := (ob._slab(1).end.x + ob._slab(2).position.x) * 0.5
	var faller := w.spawn_fighter("soldier", Vector2(gap_x, 150), "red", "peaceful")
	check(await wait_steps_for(func() -> bool: return faller == null or faller.center().y > 330.0, 2.0), "with gaps to fall into the lava through (the lava's still there)")
	if is_instance_valid(faller):
		w.remove(faller.uid, false)
	w.remove(walker.uid, false)
	w.damage_platforms(Vector2(-650, 300), 120.0, 400.0)
	check(ob.broken != 0 and saw("crack"), "booms break it")
	for i in SetpieceKinds.ObsidianBridge.N:
		ob.regrow[i] = 0.0
	check(await wait_steps_for(func() -> bool: return ob.broken == 0, 1.0), "and it grows back")
	var t := ball("beach_ball", Vector2(900, -200))
	var tt: float = await peak(t, 2.0)
	check(tt < -260.0, "🔥 hot air over the crater holds things up (to y %.0f)" % tt)


# ------------------------------------------------------------ 📐 Blank Canvas
func _canvas() -> void:
	print("📐 Blank Canvas: distance flags and speed trap")
	await go("canvas")
	var trap := piece("radar") as SetpieceKinds.SpeedTrap
	ball("bowling_ball", Vector2(250, 270), Vector2(1000, 0))
	check(await wait_steps_for(func() -> bool: return saw("radar"), 2.0), "📡 something zooming past the radar sign gets measured")
	check(trap.shown > 15 and trap.shown < 45 and trap.best >= trap.shown, "in km/h, about right (%d)" % trap.shown)


# ----------------------------------------------------- the switch and saves
func _switch_and_saves() -> void:
	print("🎪 the World toys switch, saves and undo")
	await go("battle")
	w.apply_command(0, {"cmd": "world_toys", "on": false})
	await frames(2)
	check(w.setpieces == null and not w.world_toys, "switched off: no world toys")
	check(w.platforms.any(func(pl: Dictionary) -> bool: return int(pl.group) == -5), "and Battle Valley has its plain bridge back")
	w.load_world("battle", false)
	check(w.setpieces == null and w.platforms.any(func(pl: Dictionary) -> bool: return int(pl.group) == -5), "it stays off when the world is picked again")
	w.apply_command(0, {"cmd": "undo"})
	await frames(2)
	w.apply_command(0, {"cmd": "world_toys", "on": true})
	await frames(2)
	check(w.setpieces != null and w.platforms.all(func(pl: Dictionary) -> bool: return int(pl.group) != -5), "switched on again: the drawbridge is back (and no plain bridge under it)")

	# a raised drawbridge is saved, and comes back down when the world is reset
	var br := piece("bridge") as SetpieceKinds.Drawbridge
	w.apply_command(0, {"cmd": "sp", "x": 250.0, "y": br._lever_y[1] - 30})
	await wait_steps_for(func() -> bool: return br.ang >= SetpieceKinds.Drawbridge.UP - 0.001, 3.5)
	var bm := piece("merlons") as SetpieceKinds.Battlements
	w.damage_platforms(SetpieceKinds.Battlements.SPOTS[0] + Vector2(0, -11), 90.0, 400.0)
	sp().clock = 77.0
	var saved := JSON.parse_string(JSON.stringify(w.serialize())) as Dictionary
	check(saved.has("sp") and bool(saved.sp.on) and bool(saved.sp.p.bridge.up), "saves keep the world toys (the bridge is up)")
	w.load_world("battle", false)
	check(not (piece("bridge") as SetpieceKinds.Drawbridge).up and (piece("merlons") as SetpieceKinds.Battlements).broken == 0, "a reset brings back a fresh world")
	w.restore(saved)
	await frames(2)
	br = piece("bridge") as SetpieceKinds.Drawbridge
	check(br.up and br.ang >= SetpieceKinds.Drawbridge.UP - 0.001 and (piece("merlons") as SetpieceKinds.Battlements).broken == 1, "loading the save puts them back as they were")
	check(absf(sp().clock - 77.0) < 0.5, "clock and all")
	check(w.platforms.all(func(pl: Dictionary) -> bool: return int(pl.group) != -5), "(no plain bridge under the drawbridge)")

	# an old save (before world toys): its plain bridge doesn't come back under the drawbridge
	var old := saved.duplicate(true)
	old.erase("sp")
	(old.platforms as Array).append({"poly": [[-200, 280], [200, 280], [200, 294], [-200, 294]], "style": "wood", "group": -5})
	w.restore(old)
	await frames(2)
	check(w.setpieces != null and w.platforms.all(func(pl: Dictionary) -> bool: return int(pl.group) != -5), "an older save loads with the world toys (and no doubled bridge)")
	# a save made with them switched off
	w.apply_command(0, {"cmd": "world_toys", "on": false})
	var off := JSON.parse_string(JSON.stringify(w.serialize())) as Dictionary
	w.apply_command(0, {"cmd": "world_toys", "on": true})
	w.restore(off)
	await frames(2)
	check(w.setpieces == null and not w.world_toys and w.platforms.any(func(pl: Dictionary) -> bool: return int(pl.group) == -5), "a save with them off loads with them off")
	w.apply_command(0, {"cmd": "world_toys", "on": true})
	await frames(2)
	w.apply_command(0, {"cmd": "world_toys", "on": false})
	await frames(2)
	w.apply_command(0, {"cmd": "undo"})
	await frames(2)
	check(w.world_toys and w.setpieces != null, "↩️ switching them off can be undone")
	# undo a lever pull
	br = piece("bridge") as SetpieceKinds.Drawbridge
	var was := br.up
	w._undo_key = ""
	w.apply_command(0, {"cmd": "sp", "x": -250.0, "y": br._lever_y[0] - 30})
	check(br.up != was, "a lever pull...")
	w.apply_command(0, {"cmd": "undo"})
	await frames(2)
	check((piece("bridge") as SetpieceKinds.Drawbridge).up == was, "...can be undone")
	# the eraser and 🧹 Clear leave them be
	var keys := sp().pieces.size()
	w.apply_command(0, {"cmd": "clear"})
	await frames(2)
	check(w.setpieces != null and sp().pieces.size() == keys, "🧹 Clear leaves the world toys")
	check(w.thing_at(Vector2(-1180, -5)) == null, "and the eraser can't pick them (they aren't things)")
	w.world_toys = true


# ------------------------------------------------------------ living worlds
func _living() -> void:
	print("🌿 living worlds: night fade, bending plants, ripples, little extras")
	await go("meadow")
	await frames(5)
	w.set_night(true)
	await get_tree().process_frame
	await get_tree().process_frame
	var mid := w.night_tint.color
	check(mid != World.NIGHT_TINT and mid != Color.WHITE, "🌙 night fades in (not all at once)")
	check(await wait_real_for(func() -> bool: return w.night_tint.color.is_equal_approx(World.NIGHT_TINT), 2.0), "and is fully night in under a second or so")
	w.load_world("moon", false)
	await get_tree().process_frame
	await get_tree().process_frame
	check(w.night_tint.color.is_equal_approx(World.NIGHT_TINT), "a world that starts at night starts dark straight away")
	await go("meadow")
	w.set_night(false)
	await wait_real_for(func() -> bool: return w.backdrop.night_k == 0.0, 2.0)

	var tree: Decor = null
	for d in w.decor.get_children():
		if d is Decor and d.kind == "tree":
			tree = d
			break
	fx.handle("boom", {"p": tree.position + Vector2(-120, -60), "r": 200.0})
	await wait_real_for(func() -> bool: return absf(tree.bend) > 0.05, 1.0)
	check(tree.bend > 0.05, "🌳 a boom bends the trees away from it (%.2f)" % tree.bend)
	check(await wait_real_for(func() -> bool: return absf(tree.bend) < 0.01 and tree.bend == 0.0, 6.0), "then they spring back and rest")
	var fan := w.spawn_toy("fan", tree.position + Vector2(-250, -50))
	fan.on = true
	fan.facing = 1.0
	check(await wait_real_for(func() -> bool: return tree.bend > 0.05, 2.0), "🌬️ a fan blowing at a tree bends it (%.2f)" % tree.bend)
	w.remove(fan.uid, false)

	var water_p := Vector2(600, 330)
	fx.handle("splash", {"p": water_p, "s": 1.0})
	check(w.water_view.ripples.size() == 1, "💧 a splash makes ripples on the water")
	await wait_real_for(func() -> bool: return w.water_view.ripples.is_empty(), 2.0)
	check(w.water_view.ripples.is_empty(), "that fade away")
	for i in 40:
		fx.handle("splash", {"p": water_p, "s": 1.0})
	check(w.water_view.ripples.size() <= WaterView.MOST_RIPPLES, "(not too many at once)")

	fx.clear()
	w.set_night(true)
	fx.view_rect = w.view_rect
	await wait_real_for(func() -> bool: return false, 2.0)
	var n := fx.particle_count()
	check(n > 0 and n < 80, "✨ fireflies come out at night, just a few (%d)" % n)
	for i in 70:
		w.spawn_fighter("stick", Vector2(-600 + i * 15, 0), "red", "peaceful")
	fx.clear()
	await wait_real_for(func() -> bool: return false, 1.0)
	check(fx.particle_count() < 10, "and not in a big crowd (%d)" % fx.particle_count())
	w.set_night(false)


# ------------------------------------------------------------ a friend's screen
func _friend() -> void:
	print("📶 a friend sees the world toys")
	w.queue_free()
	fx.queue_free()
	await frames(2)
	var host := Game.new()
	add_child(host)
	host.begin({"world": "toyroom", "mode": "host"})
	var friend := Game.new()
	add_child(friend)
	friend.begin({"world": "meadow", "mode": "client", "ip": "127.0.0.1"})
	var ok: bool = await wait_real_for(func() -> bool: return friend.net.connected and friend.world.world_id == "toyroom", 8.0)
	check(ok, "a friend joins the Toy Room")
	if not ok:
		return
	check(await wait_real_for(func() -> bool: return friend.world.setpieces != null and friend.world.setpieces.pieces.size() == host.world.setpieces.pieces.size(), 3.0),
		"the friend has the same world toys")
	var fp := friend.world.setpieces.piece("piano") as SetpieceKinds.Piano
	host.world.apply_command(0, {"cmd": "sp", "x": SetpieceKinds.Piano.X0 + 32.0, "y": 315.0})
	check(await wait_real_for(func() -> bool: return fp._lit[0] > 0.0, 2.0), "🎹 a piano key played on the host lights up on the friend's screen")
	var fjack := friend.world.setpieces.piece("jack") as SetpieceKinds.JackBox
	friend.send({"cmd": "sp", "x": SetpieceKinds.JackBox.AT.x, "y": SetpieceKinds.JackBox.AT.y - 40})
	check(await wait_real_for(func() -> bool: return (host.world.setpieces.piece("jack") as SetpieceKinds.JackBox).state == 1 and fjack.state == 1, 2.0),
		"a friend can wind the jack-in-the-box (everyone sees it)")
	check(await wait_real_for(func() -> bool: return absf(friend.world.setpieces.clock - host.world.setpieces.clock) < 1.0, 3.0),
		"the friend's clock keeps in step with the host's (%.1f / %.1f)" % [friend.world.setpieces.clock, host.world.setpieces.clock])
	host.world.apply_command(0, {"cmd": "world", "id": "battle"})
	check(await wait_real_for(func() -> bool: return friend.world.world_id == "battle" and friend.world.setpieces != null and friend.world.setpieces.piece("bridge") != null, 5.0),
		"over to Battle Valley together")
	var hb := host.world.setpieces.piece("bridge") as SetpieceKinds.Drawbridge
	host.world.apply_command(0, {"cmd": "sp", "x": 250.0, "y": hb._lever_y[1] - 30})
	var fb := friend.world.setpieces.piece("bridge") as SetpieceKinds.Drawbridge
	check(await wait_real_for(func() -> bool: return fb.up and fb.ang > 1.0, 4.0), "🌉 the friend sees the drawbridge go up")
	check(await wait_real_for(func() -> bool: return friend.world.platforms.size() == host.world.platforms.size(), 2.0), "with the same platforms (no plain bridge)")
	host.world.apply_command(0, {"cmd": "world_toys", "on": false})
	check(await wait_real_for(func() -> bool: return friend.world.setpieces == null and not friend.world.world_toys, 3.0), "🎪 switched off on the host: off for the friend too")
	host.world.apply_command(0, {"cmd": "world_toys", "on": true})
	check(await wait_real_for(func() -> bool: return friend.world.setpieces != null, 3.0), "and back on")
	friend.queue_free()
	host.queue_free()
	await frames(5)
