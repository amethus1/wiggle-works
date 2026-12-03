extends TestBase
## 🎛️ The contraption kit (ToyKit): sensors (Laser Tripwire, Motion Sensor,
## Bullseye), logic (Delay Box, Inverter, Toggle Switch), the Wireless
## Remote and its Receivers, and the moving parts (Piston, Decoupler, Toy
## Dispenser, Circus Cannon, Portals, Wide Trampoline, Gravity Vortex,
## Grow/Shrink Gate). Wired chains, the old power toys driving the new ones,
## the caps, saves, undo and a friend's screen.
## godot --headless --path . -- --test=machines

var w: World
var events := {}
var _frame_warps := {}     # physics frame -> portal trips that step


## (frames() waits physics steps here: the playground's clock)
func _init() -> void:
	frames_are_steps = true


func fresh() -> void:
	w._clear_all()
	w.clear_placed()
	w.battle_on = false
	w.set_gravity("normal")
	events.clear()
	_frame_warps.clear()
	await frames(2)


func _count(name: String, a: Dictionary) -> void:
	events[name] = int(events.get(name, 0)) + 1
	if name == "kit":
		var k := "kit:" + String(a.get("k", ""))
		events[k] = int(events.get(k, 0)) + 1
		if String(a.get("k", "")) == "warp":
			var f := Engine.get_physics_frames()
			_frame_warps[f] = int(_frame_warps.get(f, 0)) + 1


func wait_for(cond: Callable, sec := 3.0) -> bool:
	return await wait_steps_for(cond, sec)


## Where the ground is under `x`.
func gy(x: float) -> float:
	return Builders._ground_y(w, Vector2(x, -900.0), 3000.0)


## A toy nailed right at `p` (in the air or on the ground).
func nailed(id: String, p: Vector2, rot := 0.0, facing := 1.0) -> Toy:
	var t := w.spawn_toy(id, p, rot)
	t.global_position = p
	if facing < 0.0:
		t.set_facing(-1.0)
	t.nailed = true
	t.update_freeze()
	return t


## A gate's IN plug (left) and OUT plug (right), as drawn.
func _in(g: Toy) -> Vector2:
	return g.global_position + Vector2.LEFT.rotated(g.rotation) * g.facing * g.w * 0.45 * g.size_scale


func _out(g: Toy) -> Vector2:
	return g.global_position + Vector2.RIGHT.rotated(g.rotation) * g.facing * g.w * 0.45 * g.size_scale


func wire(a: Toy, b: Toy, pa := Vector2.INF, pb := Vector2.INF) -> Link:
	return w.add_link("wire", a, b, a.global_position if pa == Vector2.INF else pa, b.global_position if pb == Vector2.INF else pb)


## A fighter that won't fight back (and a lot of health when `tough`).
func dummy(type: String, p: Vector2, team := "red", tough := true) -> Fighter:
	var f := w.spawn_fighter(type, p, team, "peaceful", 1.0, false)
	if tough:
		f.max_hp = 5000.0
		f.hp = 5000.0
	return f


func kit(t: Toy, kind: String, v: String) -> void:
	w.apply_command(0, {"cmd": "kit", "uid": t.uid, "kind": kind, "id": v})


func steps_until(cond: Callable, most: int) -> int:
	for i in most:
		if cond.call():
			return i
		await frames(1)
	return most


func _ready() -> void:
	seed(7)
	await get_tree().process_frame
	w = World.new()
	add_child(w)
	var fx := Effects.new()
	fx.world = w
	add_child(fx)
	w.fx.connect(fx.handle)
	w.fx.connect(_count)
	w.load_world("canvas", false)

	await _catalog()
	await _tripwire()
	await _motion()
	await _bullseye()
	await _gates()
	await _remote_chain()
	await _tripwire_chain()
	await _old_power()
	await _piston()
	await _punch_trap()
	await _decoupler()
	await _dispenser()
	await _circus()
	await _portals()
	await _trampoline()
	await _vortex()
	await _size_gate()
	await _commands()
	await _save_load()
	await _friends()
	await _art()
	check(w.blown == 0, "nothing was thrown miles out of the world in one step (%d)" % w.blown)
	finish()


# ------------------------------------------------------------------ catalog
func _catalog() -> void:
	print("🎛️ the toy box")
	await fresh()
	var bad: Array = []
	for id: String in ToyKit.KIT:
		var d := Catalog.toy(id)
		if d.is_empty() or String(d.get("emoji", "")) == "" or String(d.get("desc", "")) == "" or not (String(d.get("cat", "")) in ["Machines", "Gadgets"]):
			bad.append(id)
	check(bad.is_empty(), "every gadget has a toy-box card with an emoji, a name and a kid's line (bad: %s)" % [bad])
	check(HUD.TABS.has("Gadgets") and Catalog.CATEGORY_ORDER.has("Gadgets") and Catalog.CATEGORY_EMOJI.has("Gadgets"), "a 🎛️ Gadgets tab")
	check(Catalog.build_by_id.has("punch_trap") and Catalog.build_by_id.has("circus_show") and HUD.TRAPS.has("build:punch_trap"),
		"two new ready-made builds (a 🔌 Punch Trap and a Circus Show)")
	var x := -1500.0
	var made := 0
	for id: String in ToyKit.KIT:
		var before := w.toys().size()
		w.apply_command(0, {"cmd": "spawn", "id": id, "x": x, "y": gy(x) - 80.0})
		x += 190.0
		if w.toys().size() > before:
			made += 1
	check(made == ToyKit.KIT.size(), "each one can be put down (%d of %d)" % [made, ToyKit.KIT.size()])
	var portals := w.toys().filter(func(t: Toy) -> bool: return t.id == "portal")
	check(portals.size() == 2 and int((portals[0] as Toy).extra.get("pair", 0)) == (portals[1] as Toy).uid
		and bool((portals[1] as Toy).extra.get("orange", false)) != bool((portals[0] as Toy).extra.get("orange", false)),
		"🌀 Portals come as a blue and orange pair")
	var ps: Array = w.toys().filter(func(t: Toy) -> bool: return t.id == "piston")
	check(ps.size() == 1 and ToyKit.head_of(w, ps[0]) != null, "a 📏 Piston comes with its head")
	var tb := w.toys().filter(func(t: Toy) -> bool: return t.id == "tripwire")
	check(not tb.is_empty() and (tb[0] as Toy).display_name().begins_with("🔴"), "its name shows its emoji (\"%s\")" % ((tb[0] as Toy).display_name() if not tb.is_empty() else "?"))
	for t: Toy in w.toys().duplicate():
		if w.things.get(t.uid) == t:
			w.apply_command(0, {"cmd": "use", "uid": t.uid})
	await frames(60)
	check(w.toys().size() >= ToyKit.KIT.size(), "and used (nothing breaks)")
	var sw := w.spawn_toy("switch", Vector2(0, gy(0) - 20.0))
	check(ToyLogic.power_role(w.toys().filter(func(t: Toy) -> bool: return t.id == "tripwire")[0]) == "source"
		and ToyLogic.power_role(w.toys().filter(func(t: Toy) -> bool: return t.id == "piston")[0]) == "use"
		and ToyLogic.power_role(w.toys().filter(func(t: Toy) -> bool: return t.id == "delay_box")[0]) == "use"
		and sw != null, "the Wire tool shows sensors as power makers and machines and gates as power users")


# ------------------------------------------------------------------ sensors
func _tripwire() -> void:
	print("🔴 Laser Tripwire")
	await fresh()
	var x0 := -600.0
	var g := gy(x0)
	var tw := nailed("tripwire", Vector2(x0, g - 40.0))
	var wall := nailed("wood_block", Vector2(x0 + 400.0, g - 40.0))
	var lamp := w.spawn_toy("lamp", Vector2(x0 - 120.0, g - 30.0))
	wire(tw, lamp)
	await frames(10)
	var want := wall.global_position.x - 18.0 - (tw.global_position.x + tw.w * 0.5 + 1.0)
	var beam := float(tw.extra.get("beam", -1.0))
	check(absf(beam - want) < 8.0, "its beam reaches the first wall (%.0f px, the wall is %.0f px away)" % [beam, want])
	check(not bool(tw.extra.get("out", false)) and not lamp.powered, "something nailed down at the end of the beam doesn't set it off")
	var ball := w.spawn_toy("bouncy_ball", Vector2(x0 + 200.0, g - 240.0))
	check(await wait_for(func(): return lamp.powered, 2.0), "a ball falling through the beam sends power down its wire (the lamp lights)")
	check(int(events.get("kit:beep", 0)) >= 1, "with a beep-beep")
	ball.global_position = Vector2(x0 - 300.0, g - 300.0)
	check(await wait_for(func(): return not lamp.powered, 2.0), "and stops a moment after")
	var f := dummy("stick", Vector2(x0 + 260.0, g - 60.0))
	check(await wait_for(func(): return lamp.powered, 2.0), "someone standing in the beam sets it off too")
	w.remove(f.uid, false)


func _motion() -> void:
	print("👁️ Motion Sensor")
	await fresh()
	var x0 := 300.0
	var g := gy(x0)
	var ms := nailed("motion_sensor", Vector2(x0, g - 30.0))
	var lamp := w.spawn_toy("lamp", Vector2(x0 - 100.0, g - 30.0))
	wire(ms, lamp)
	await frames(20)
	check(not lamp.powered, "nobody in front: no power")
	kit(ms, "team", "blue")
	var red := dummy("stick", Vector2(x0 + 160.0, g - 60.0), "red")
	await frames(60)
	var seen_red := false
	for i in 60:
		seen_red = seen_red or lamp.powered
		await frames(1)
	check(not seen_red, "set to 🔵 Blue: a red fighter in front doesn't set it off")
	var blue := dummy("stick", Vector2(x0 + 220.0, g - 60.0), "blue")
	check(await wait_for(func(): return lamp.powered, 2.0), "a blue one does")
	w.remove(blue.uid, false)
	kit(ms, "team", "")
	check(await wait_for(func(): return lamp.powered, 2.0), "set to 👀 Anyone: the red one does too")
	w.remove(red.uid, false)
	await frames(80)
	check(not lamp.powered, "and when they're gone it stops")
	var behind := dummy("stick", Vector2(x0 - 200.0, g - 60.0), "red")
	await frames(60)
	check(not lamp.powered, "someone behind it isn't seen")
	w.remove(behind.uid, false)
	var wg := w.spawn_wiggly("bloop", Vector2(x0 + 150.0, g - 60.0))
	check(await wait_for(func(): return lamp.powered, 2.0), "a Wiggly in front is seen")
	w.remove(wg.uid, false)


func _bullseye() -> void:
	print("🎯 Bullseye")
	await fresh()
	var x0 := 0.0
	var g := gy(x0)
	var be := nailed("bullseye", Vector2(x0, g - 200.0))
	var lamp := w.spawn_toy("lamp", Vector2(x0 - 250.0, g - 30.0))
	wire(be, lamp)
	var ball := w.spawn_toy("bowling_ball", Vector2(x0 - 140.0, g - 205.0))
	ball.linear_velocity = Vector2(900, -60)
	check(await wait_for(func(): return int(be.extra.get("hits", 0)) >= 1, 2.0), "a ball thrown at it: DING (%d hit)" % int(be.extra.get("hits", 0)))
	check(await wait_for(func(): return lamp.powered, 1.0), "and a pulse of power down its wire")
	check(int(events.get("ding", 0)) >= 1, "it dings")
	await frames(90)
	check(not lamp.powered, "the power stops again after a moment")
	Combat.launch(w, null, "arrow", Vector2(x0 - 220.0, g - 215.0), 0.0, 1500.0)
	check(await wait_for(func(): return int(be.extra.get("hits", 0)) >= 2, 2.0), "an arrow hits it (%d hits)" % int(be.extra.get("hits", 0)))
	await frames(4)
	var stuck := w.toys().filter(func(t: Toy) -> bool: return t.id == "arrow" and String(t.extra.get("proj", "")) == "stuck")
	check(not stuck.is_empty(), "and sticks in it")
	for a: Toy in stuck:
		w.remove(a.uid, false)
	await frames(60)   # (its little "just hit" pause runs out)
	var f := dummy("stick", Vector2(x0 - 220.0, g - 240.0), "red", false)
	await frames(2)
	f.ragdoll(Vector2.ZERO, true)
	for b: RigidBody2D in f.all_bodies():
		b.linear_velocity = Vector2(1100, -80)
	check(await wait_for(func(): return int(be.extra.get("hits", 0)) >= 3, 2.0), "and a flung stick figure (%d hits)" % int(be.extra.get("hits", 0)))
	w.remove(f.uid, false)
	await frames(30)
	var soft := w.spawn_toy("beach_ball", Vector2(x0, g - 266.0))   # (set down right on top)
	soft.linear_velocity = Vector2(0, 30)
	var h := int(be.extra.get("hits", 0))
	await frames(60)
	check(int(be.extra.get("hits", 0)) == h, "something just plopping onto it doesn't count")


# --------------------------------------------------------------- logic gates
func _gates() -> void:
	print("⏱️🔄🔀 gates")
	await fresh()
	var g := gy(0.0)
	# ⏱️ Delay Box: switch -> delay -> lamp
	var sw := nailed("switch", Vector2(-700, g - 20.0))
	var dl := nailed("delay_box", Vector2(-550, g - 20.0))
	var lamp := nailed("lamp", Vector2(-400, g - 20.0))
	wire(sw, dl, sw.global_position, _in(dl))
	wire(dl, lamp, _out(dl), lamp.global_position)
	await frames(10)
	check(not lamp.powered, "⏱️ nothing in, nothing out")
	w.apply_command(0, {"cmd": "use", "uid": sw.uid})
	var n := await steps_until(func(): return lamp.powered, 400)
	check(n >= 110 and n <= 135, "⏱️ the Delay Box passes the power on after 1 second (%.2f s)" % (n / 120.0))
	w.apply_command(0, {"cmd": "use", "uid": sw.uid})
	n = await steps_until(func(): return not lamp.powered, 400)
	check(n >= 110 and n <= 135, "⏱️ and stops it 1 second after it stops (%.2f s)" % (n / 120.0))
	kit(dl, "delay", "2")
	w.apply_command(0, {"cmd": "use", "uid": sw.uid})
	n = await steps_until(func(): return lamp.powered, 400)
	check(n >= 230 and n <= 255, "⏱️ set to 2 s, it waits 2 seconds (%.2f s)" % (n / 120.0))
	w.apply_command(0, {"cmd": "use", "uid": sw.uid})
	# a wire drawn the other way (from the lamp into the box's middle) still goes out of it
	var lamp2 := nailed("lamp", Vector2(-550, g - 120.0))
	var into := w.add_link("wire", lamp2, dl, lamp2.global_position, dl.global_position)
	var lamp5 := nailed("lamp", Vector2(-450, g - 120.0))
	var outof := w.add_link("wire", dl, lamp5, dl.global_position, lamp5.global_position)
	check(ToyKit.port(w, dl, into) == ToyKit.IN and ToyKit.port(w, dl, outof) == ToyKit.OUT,
		"⏱️ a wire plugged into its middle goes the way it was drawn (into it: in, out of it: out)")
	# 🔄 Inverter: switch -> inverter -> lamp
	var sw2 := nailed("switch", Vector2(-100, g - 20.0))
	var inv := nailed("inverter", Vector2(50, g - 20.0))
	var lamp3 := nailed("lamp", Vector2(200, g - 20.0))
	wire(sw2, inv, sw2.global_position, _in(inv))
	wire(inv, lamp3, _out(inv), lamp3.global_position)
	await frames(5)
	check(lamp3.powered, "🔄 the Inverter: switch off, lamp on")
	w.apply_command(0, {"cmd": "use", "uid": sw2.uid})
	await frames(4)
	check(not lamp3.powered, "🔄 switch on, lamp off")
	# power doesn't go backwards through a gate
	var tg := nailed("toggle", Vector2(450, g - 20.0))
	var bat := nailed("battery", Vector2(650, g - 20.0))
	var lamp_out := nailed("lamp", Vector2(560, g - 90.0))
	var lamp_in := nailed("lamp", Vector2(330, g - 20.0))
	wire(lamp_out, tg, lamp_out.global_position, _out(tg))
	wire(bat, lamp_out)
	wire(lamp_in, tg, lamp_in.global_position, _in(tg))
	await frames(10)
	check(lamp_out.powered and not lamp_in.powered and not bool(tg.extra.get("out", false)), "power never goes backwards through a gate (in at OUT, nothing out of IN)")
	# 🔀 Toggle: each bit of power flips it
	var sw3 := nailed("switch", Vector2(250, g - 160.0))
	var tg2 := nailed("toggle", Vector2(400, g - 160.0))
	var lamp4 := nailed("lamp", Vector2(550, g - 160.0))
	wire(sw3, tg2, sw3.global_position, _in(tg2))
	wire(tg2, lamp4, _out(tg2), lamp4.global_position)
	await frames(4)
	var states: Array = []
	for i in 4:
		w.apply_command(0, {"cmd": "use", "uid": sw3.uid})
		await frames(4)
		states.append(lamp4.powered)
	check(states == [true, true, false, false], "🔀 the Toggle Switch flips on each time power arrives, and stays (%s)" % [states])
	w.apply_command(0, {"cmd": "use", "uid": tg2.uid})
	await frames(3)
	check(lamp4.powered, "🔀 ⚡ Flip flips it by hand")
	# two inverters wired in a ring: they blink, the game doesn't hang
	var a := nailed("inverter", Vector2(-300, g - 250.0))
	var b := nailed("inverter", Vector2(-100, g - 250.0))
	wire(a, b, _out(a), _in(b))
	wire(b, a, _out(b), _in(a))
	var flips := 0
	var last := bool(a.extra.get("out", false))
	for i in 30:
		await frames(1)
		if bool(a.extra.get("out", false)) != last:
			flips += 1
			last = not last
	check(flips >= 5, "two Inverters wired in a ring just blink (%d flips in 30 steps)" % flips)


# ------------------------------------------------------------------ chains
## 📡 Remote (blue) -> 📻 Receiver (blue) -> 🔀 Toggle -> 🎪 Circus Cannon.
func _remote_chain() -> void:
	print("📡 remote -> receiver -> toggle -> 🎪 cannon")
	await fresh()
	var g := gy(0.0)
	var rm := w.spawn_toy("remote", Vector2(-700, g - 30.0))
	var rx := nailed("receiver", Vector2(-450, g - 20.0))
	var tg := nailed("toggle", Vector2(-300, g - 20.0))
	var cc := nailed("circus_cannon", Vector2(0, g - 30.0))
	var rx_red := nailed("receiver", Vector2(-450, g - 140.0))
	var lamp := nailed("lamp", Vector2(-300, g - 140.0))
	wire(rx_red, lamp)
	kit(rm, "ch", "blue")
	kit(rx, "ch", "blue")
	wire(rx, tg, rx.global_position, _in(tg))
	wire(tg, cc, _out(tg), cc.global_position)
	var mouth := cc.global_position + Vector2(cc.w * 0.5, 0)
	var f := dummy("stick", Vector2(mouth.x + 20.0, g - 60.0), "red", false)
	var uid := f.uid
	check(await wait_for(func(): return ToyKit.inside_cannon(w, uid), 3.0), "🎪 a stick figure at the Circus Cannon's mouth gets gobbled up")
	check(not w.things.has(uid) and int(events.get("kit:gulp", 0)) >= 1, "🎪 (gulp: it's inside)")
	await frames(30)
	w.apply_command(0, {"cmd": "use", "uid": rm.uid})
	check(await wait_for(func(): return w.things.has(uid), 1.0), "📡 pressing the blue Remote: the blue Receiver -> Toggle -> cannon goes BOOM and out it flies")
	var nf: Variant = w.things.get(uid)
	check(nf is Fighter and (nf as Fighter).state != "stand" and ToyKit._vel_of(nf).x > 400.0,
		"🎪 flying out of the mouth, tumbling (%.0f px/s)" % (ToyKit._vel_of(nf).x if nf is Fighter else 0.0))
	check(bool(tg.extra.get("out", false)), "🔀 the Toggle flipped on")
	check(int(events.get("kit:cc_boom", 0)) == 1, "a comic BOOM")
	var seen_red := false
	for i in 60:
		seen_red = seen_red or lamp.powered
		await frames(1)
	check(not seen_red, "📻 the red Receiver didn't hear the blue Remote")
	await wait_for(func(): return nf is Fighter and is_instance_valid(nf) and (nf as Fighter).state != "ragdoll", 4.0)
	check(nf is Fighter and is_instance_valid(nf) and (nf as Fighter).alive() and (nf as Fighter).hp >= (nf as Fighter).max_hp * 0.85,
		"🎪 lands unhurt (or nearly: %.0f/%.0f ❤️)" % [(nf as Fighter).hp if nf is Fighter else 0.0, (nf as Fighter).max_hp if nf is Fighter else 0.0])


## 🔴 Tripwire -> ⏱️ Delay Box -> 📏 Piston.
func _tripwire_chain() -> void:
	print("🔴 tripwire -> ⏱️ delay -> 📏 piston")
	await fresh()
	var g := gy(0.0)
	var tw := nailed("tripwire", Vector2(-400, g - 40.0))
	nailed("wood_block", Vector2(0, g - 40.0))
	var dl := nailed("delay_box", Vector2(-550, g - 20.0))
	var ps := Builders.piston(w, Vector2(-750, g - 120.0), -PI * 0.5)
	ps.nailed = true
	ps.update_freeze()
	var head := ToyKit.head_of(w, ps)
	wire(tw, dl, tw.global_position, _in(dl))
	wire(dl, ps, _out(dl), ps.global_position)
	await frames(30)
	var rest := head.global_position
	w.spawn_toy("bouncy_ball", Vector2(-200, g - 240.0))
	var n := await steps_until(func(): return bool(tw.extra.get("out", false)), 240)
	check(n < 240, "the ball crosses the laser")
	var m := await steps_until(func(): return float(ps.extra.get("ext", 0.0)) > 1.0, 240)
	check(m >= 105 and m <= 140, "📏 a second later (%.2f s) the piston pushes out" % (m / 120.0))
	var most := 0.0
	var moved := 0.0
	for i in 60:
		most = maxf(most, float(ps.extra.get("ext", 0.0)))
		moved = maxf(moved, rest.distance_to(head.global_position))
		await frames(1)
	check(most >= ToyKit.STROKE * 0.9 and moved >= ToyKit.STROKE * 0.8, "📏 all the way (%.0f px, its head moved %.0f px)" % [most, moved])
	check(await wait_for(func(): return float(ps.extra.get("ext", 0.0)) < 1.0, 3.0), "📏 and back in when the power's gone")


## The old power toys drive the new ones: a battery, a switch, a pressure
## plate and Zappy's zap.
func _old_power() -> void:
	print("⚡ old power, new toys")
	await fresh()
	var g := gy(0.0)
	# 🔋 a battery wired to a piston pushes it out
	var bat := nailed("battery", Vector2(-700, g - 20.0))
	var ps := Builders.piston(w, Vector2(-550, g - 30.0))
	ps.nailed = true
	ps.update_freeze()
	wire(bat, ps)
	check(await wait_for(func(): return float(ps.extra.get("ext", 0.0)) >= ToyKit.STROKE * 0.9, 2.0), "🔋 a battery pushes a piston out")
	# 🔘 a pressure plate (Big Button) with a brick on it fires a dispenser
	var plate := nailed("button", Vector2(-250, g - 9.0))
	var disp := w.spawn_toy("dispenser", Vector2(-80, g - 30.0))
	disp.extra.rec = {"id": "marble", "paint": "", "s": 1.0, "letter": ""}
	wire(plate, disp)
	await frames(10)
	var before := w.toys().filter(func(t: Toy) -> bool: return t.id == "marble").size()
	w.spawn_toy("brick", Vector2(-250, g - 60.0))
	check(await wait_for(func(): return w.toys().filter(func(t: Toy) -> bool: return t.id == "marble").size() > before, 2.0),
		"🔘 stepping on a pressure plate makes the dispenser make one")
	# 🎚️ a switch lets a decoupler go
	var sw := nailed("switch", Vector2(150, g - 20.0))
	var dc := nailed("decoupler", Vector2(300, g - 150.0))
	var brick := w.spawn_toy("brick", Vector2(300, g - 122.0))
	w.add_link("glue", dc, brick, Vector2(300, g - 134.0), Vector2(300, g - 134.0))
	wire(sw, dc)
	await frames(30)
	var y0 := brick.global_position.y
	w.apply_command(0, {"cmd": "use", "uid": sw.uid})
	check(await wait_for(func(): return brick.global_position.y > y0 + 40.0, 2.0), "🎚️ a switch makes a decoupler let go (the brick falls)")
	# ⚡ Zappy's zap: a toggle flips and a vortex that's off swirls
	var tg := nailed("toggle", Vector2(600, g - 20.0))
	var vx := w.spawn_toy("vortex", Vector2(700, g - 100.0))
	w.apply_command(0, {"cmd": "use", "uid": vx.uid})   # (off)
	await frames(5)
	check(not vx.is_on(), "a vortex can be switched off")
	var zappy := w.spawn_wiggly("zappy", Vector2(650, g - 40.0))
	await frames(30)
	zappy.use_special()
	await frames(4)
	check(bool(tg.extra.get("out", false)), "⚡ Zappy's zap flips a toggle")
	check(vx.is_on() and bool(vx.extra.get("out", false)), "⚡ and starts a vortex")


# ------------------------------------------------------------ moving parts
func _piston() -> void:
	print("📏 Piston")
	await fresh()
	var g := gy(0.0)
	var ps := Builders.piston(w, Vector2(-300, g - 30.0))
	ps.nailed = true
	ps.update_freeze()
	var head := ToyKit.head_of(w, ps)
	await frames(20)
	var rest := head.global_position
	w.apply_command(0, {"cmd": "use", "uid": ps.uid})
	await frames(60)
	check(head.global_position.x - rest.x > ToyKit.STROKE * 0.85, "⚡ Push: the head goes out (%.0f px)" % (head.global_position.x - rest.x))
	w.apply_command(0, {"cmd": "use", "uid": ps.uid})
	await frames(90)
	check(head.global_position.distance_to(rest) < 12.0, "and back in (%.0f px off)" % head.global_position.distance_to(rest))
	# an elevator: pointing up, a block resting on its head goes up
	var up := Builders.piston(w, Vector2(200, g - 30.0), -PI * 0.5)
	up.nailed = true
	up.update_freeze()
	var uh := ToyKit.head_of(w, up)
	await frames(30)
	var block := w.spawn_toy("wood_block", uh.global_position + Vector2(0, -40.0))
	await frames(90)
	var y0 := block.global_position.y
	w.apply_command(0, {"cmd": "use", "uid": up.uid})
	await frames(90)
	check(y0 - block.global_position.y > ToyKit.STROKE * 0.8, "pointing up, it lifts a block like an elevator (%.0f px)" % (y0 - block.global_position.y))
	# a head knocked off the end goes back
	uh.global_position += Vector2(400, 0)
	await frames(5)
	var want := up.global_position + Vector2.UP * ((up.w + uh.w) * 0.5 + float(up.extra.get("ext", 0.0)))
	check(uh.global_position.distance_to(want) < 40.0, "a head knocked right off goes back on the rod")


func _punch_trap() -> void:
	print("🥊 Punch Trap")
	await fresh()
	var g := gy(0.0)
	w.apply_command(0, {"cmd": "spawn", "id": "build:punch_trap", "x": 0.0, "y": g})
	await frames(10)
	var plate: Toy = null
	for t: Toy in w.toys():
		if t.id == "button":
			plate = t
	var ps := w.toys().filter(func(t: Toy) -> bool: return t.id == "piston")
	check(plate != null and ps.size() == 1 and ToyKit.head_of(w, ps[0]) != null and ToyKit.head_of(w, ps[0]).id == "piston_glove"
		and w.links.any(func(l: Link) -> bool: return l.kind == "wire"), "the Punch Trap: a plate wired to a piston with a boxing glove")
	if plate == null:
		return
	var f := dummy("stick", Vector2(plate.global_position.x, g - 60.0), "red", false)
	check(await wait_for(func(): return f.state != "stand", 3.0), "🥊 stepping on the plate: POW! knocked over")
	check(int(events.get("kit:pow", 0)) >= 1, "(with a POW!)")
	await frames(120)
	check(f.alive() and f.hp >= f.max_hp * 0.7, "and only a little hurt (%.0f/%.0f ❤️)" % [f.hp, f.max_hp])


func _decoupler() -> void:
	print("🔓 Decoupler")
	await fresh()
	var g := gy(0.0)
	var dc := nailed("decoupler", Vector2(0, g - 200.0))
	var brick := w.spawn_toy("brick", Vector2(0, g - 172.0))
	w.add_link("glue", dc, brick, Vector2(0, g - 184.0), Vector2(0, g - 184.0))
	var bat := nailed("battery", Vector2(-200, g - 20.0))
	var sw := nailed("switch", Vector2(-100, g - 20.0))
	wire(bat, sw)
	wire(sw, dc)
	await frames(30)
	check(w.links_of(dc.uid).size() == 2, "glued to a brick, wired to a switch")
	w.apply_command(0, {"cmd": "use", "uid": sw.uid})
	await frames(5)
	var left := w.links_of(dc.uid)
	check(left.size() == 1 and (left[0] as Link).kind == "wire", "🔓 power: it lets go of the glue, and keeps its wire")
	check(await wait_for(func(): return brick.global_position.y > g - 100.0, 2.0), "the brick drops")
	check(int(events.get("kit:decouple", 0)) >= 1, "(CLUNK)")


func _dispenser() -> void:
	print("📦 Toy Dispenser")
	await fresh()
	var g := gy(0.0)
	var dp := w.spawn_toy("dispenser", Vector2(0, g - 30.0))
	await frames(20)
	w.apply_command(0, {"cmd": "use", "uid": dp.uid})
	await frames(2)
	check(int(events.get("kit:empty", 0)) == 1, "empty: ⚡ Make one says to drop a toy in")
	var ball := w.spawn_toy("beach_ball", dp.global_position + Vector2(0, -90.0), 0.0, 0.8)
	ball.paint = Color("ff4757")
	var bu := ball.uid
	check(await wait_for(func(): return not w.things.has(bu), 2.0), "a beach ball dropped in the top goes in")
	var rec: Dictionary = dp.extra.get("rec", {})
	check(String(rec.get("id", "")) == "beach_ball", "and is what it makes now")
	w.apply_command(0, {"cmd": "use", "uid": dp.uid})
	await frames(2)
	var balls := w.toys().filter(func(t: Toy) -> bool: return t.id == "beach_ball")
	check(balls.size() == 1 and (balls[0] as Toy).paint.is_equal_approx(Color("ff4757")) and absf((balls[0] as Toy).size_scale - 0.8) < 0.01,
		"⚡ Make one: out comes one just like it (same paint and size)")
	var timer := nailed("timer", Vector2(-200, g - 20.0))
	kit_setting(timer, "tempo", "fast")
	wire(timer, dp)
	await frames(120 * 9)
	balls = w.toys().filter(func(t: Toy) -> bool: return t.id == "beach_ball")
	check(balls.size() <= ToyKit.MAX_OUT and balls.size() >= ToyKit.MAX_OUT - 1,
		"wired to a fast timer it keeps making them, but never more than %d out (%d)" % [ToyKit.MAX_OUT, balls.size()])


func kit_setting(t: Toy, k: String, v: String) -> void:
	w.apply_command(0, {"cmd": "setting", "uid": t.uid, "k": k, "val": v})


func _circus() -> void:
	print("🎪 Circus Cannon")
	await fresh()
	var g := gy(0.0)
	var cc := nailed("circus_cannon", Vector2(-400, g - 30.0), -0.3)
	var mouth := cc.global_position + Vector2.RIGHT.rotated(cc.rotation) * cc.w * 0.45
	var fed: Array = []
	fed.append(w.spawn_toy("bouncy_ball", mouth + Vector2(10, -10)))
	fed.append(w.spawn_wiggly("bloop", mouth + Vector2(30, -30)))
	fed.append(dummy("stick", mouth + Vector2(30, -40), "blue", false))
	fed.append(dummy("knight", mouth + Vector2(40, -40), "blue", false))
	fed.append(w.spawn_toy("marble", mouth + Vector2(5, 0)))
	var uids: Array = fed.map(func(o: Variant) -> int: return int(o.uid))
	await wait_for(func(): return (cc.extra.get("belly", []) as Array).size() >= ToyKit.MAX_IN, 3.0)
	await frames(30)
	var belly: Array = cc.extra.get("belly", [])
	check(belly.size() == ToyKit.MAX_IN, "it holds %d at most (%d inside)" % [ToyKit.MAX_IN, belly.size()])
	var inside: Array = belly.map(func(e: Dictionary) -> int: return int(e.uid))
	w.apply_command(0, {"cmd": "use", "uid": cc.uid})
	await frames(2)
	var out_ok := true
	var dir := Vector2.RIGHT.rotated(cc.rotation)
	var speeds := ""
	for u: int in inside:
		var o: Variant = w.things.get(u)
		out_ok = out_ok and o != null and ToyKit._vel_of(o).dot(dir) > 500.0
		speeds += "%.0f " % (ToyKit._vel_of(o).dot(dir) if o != null else -1.0)
	check(out_ok, "⚡ BOOM!: everyone inside flies out of its mouth, under their own numbers (%s px/s)" % speeds)
	check(int(events.get("kit:cc_boom", 0)) == 1, "with a comic BOOM")
	await frames(6)
	check(not inside.any(func(u: int) -> bool: return ToyKit.inside_cannon(w, u)), "and they aren't gobbled straight back up")
	await frames(240)
	var lost := 0
	for u: int in uids:
		var o: Variant = w.things.get(u)
		if o != null and not w.bounds.has_point(w._pos_of(o)):
			lost += 1
	check(lost == 0 and w.blown == 0, "nobody is thrown out of the world")
	var ok := true
	var hps := ""
	for u: int in inside:
		var o: Variant = w.things.get(u)
		if o is Fighter:
			ok = ok and (o as Fighter).alive() and (o as Fighter).hp >= (o as Fighter).max_hp * 0.85
			hps += "%s %.0f/%.0f " % [(o as Fighter).type, (o as Fighter).hp, (o as Fighter).max_hp]
	check(ok, "the fighters land barely hurt (%s)" % hps)
	# taken away with someone inside: they tumble out
	w.spawn_toy("bouncy_ball", mouth + Vector2(10, -10))
	await wait_for(func(): return not (cc.extra.get("belly", []) as Array).is_empty(), 2.0)
	var held: Array = (cc.extra.get("belly", []) as Array).map(func(e: Dictionary) -> int: return int(e.uid))
	w.apply_command(0, {"cmd": "erase", "uid": cc.uid})
	await frames(2)
	check(not held.is_empty() and held.all(func(u: int) -> bool: return w.things.has(u)), "erasing a full cannon lets whoever was inside out (%d)" % held.size())


func _portals() -> void:
	print("🌀 Portals")
	await fresh()
	var g := gy(0.0)
	w.apply_command(0, {"cmd": "spawn", "id": "portal", "x": 0.0, "y": g - 220.0})
	await frames(10)
	var ps := w.toys().filter(func(t: Toy) -> bool: return t.id == "portal")
	var blue: Toy = ps[0] if not bool((ps[0] as Toy).extra.get("orange", false)) else ps[1]
	var orange: Toy = ps[1] if blue == ps[0] else ps[0]
	check(bool(blue.extra.get("linked", false)) and bool(orange.extra.get("linked", false)), "a linked pair, hanging in the air")
	var y_hang := blue.global_position.y
	var ball := w.spawn_toy("bowling_ball", blue.global_position + Vector2(-140, 0))
	ball.linear_velocity = Vector2(700, 0)
	var bu := ball.uid
	check(await wait_for(func(): return ball.global_position.x > orange.global_position.x + 10.0, 1.0), "a ball rolling into the blue one comes out of the orange one")
	check(ball.linear_velocity.x > 500.0, "still going the same way, as fast (%.0f px/s)" % ball.linear_velocity.x)
	check(absf(blue.global_position.y - y_hang) < 4.0, "the portals stay hanging where they were put")
	# a Wiggly and a flung fighter go through too
	w.remove(bu, false)
	var wg := w.spawn_wiggly("bloop", orange.global_position + Vector2(150, 0))
	wg.set_velocity(Vector2(-650, 0))
	await frames(2)
	var wu := wg.uid
	var wx0: float = w._pos_of(w.things.get(wu)).x
	check(await wait_for(func(): return w.things.has(wu) and w._pos_of(w.things.get(wu)).x < blue.global_position.x - 10.0, 1.5),
		"a Wiggly going into the orange one from behind pops out behind the blue one (from x %.0f)" % wx0)
	if w.things.has(wu):
		w.remove(wu, false)
	var f := dummy("stick", blue.global_position + Vector2(-200, 0), "red", false)
	await frames(2)
	f.ragdoll(Vector2.ZERO, true)
	for b: RigidBody2D in f.all_bodies():
		b.linear_velocity = Vector2(900, -40)
	check(await wait_for(func(): return f.center().x > orange.global_position.x + 10.0, 1.5), "and so does a flung stick figure")
	# the same thing doesn't bounce back and forth, and a crowd goes a few at a time
	_frame_warps.clear()
	for i in 20:
		var m := w.spawn_toy("marble", blue.global_position + Vector2(-30 + (i % 4) * 2.0, -40 + i * 4.0))
		m.linear_velocity = Vector2(200, 0)
	await frames(120)
	var most := 0
	for k: int in _frame_warps:
		most = maxi(most, int(_frame_warps[k]))
	check(most <= ToyKit.PORTAL_MOST * 2, "a crowd goes through a few at a time (at most %d in a step)" % most)
	var trips := int(events.get("kit:warp", 0))
	check(trips < 200, "nothing goes round and round for ever (%d trips)" % trips)
	# one of a pair taken away: the other waits for a new partner
	w.apply_command(0, {"cmd": "erase", "uid": orange.uid})
	await frames(40)
	check(not bool(blue.extra.get("linked", true)), "one taken away: the other goes grey")
	var lone := w.spawn_toy("portal", Vector2(400, g - 220.0))
	check(await wait_for(func(): return bool(blue.extra.get("linked", false)) and int(blue.extra.get("pair", 0)) == lone.uid, 1.0),
		"and pairs up with a new one")
	check(w.blown == 0, "nothing thrown miles out")


func _trampoline() -> void:
	print("🤸 Wide Trampoline")
	await fresh()
	var g := gy(0.0)
	var tr := w.spawn_toy("trampoline", Vector2(0, g - 14.0))
	await frames(30)
	var top := tr.global_position.y - tr.h * 0.5
	var block := w.spawn_toy("wood_block", Vector2(0, top - 300.0))
	await wait_for(func(): return block.linear_velocity.y < -100.0, 2.0)
	var highest := block.global_position.y
	for i in 120:
		highest = minf(highest, block.global_position.y)
		await frames(1)
	check(top - highest > 240.0, "a wooden block dropped on it bounces back up high (%.0f px of 300)" % (top - highest))
	var f := dummy("stick", Vector2(60, top - 60.0), "red", false)
	var up := false
	for i in 240:
		if f.state == "stand" and is_instance_valid(f.body) and f.body.linear_velocity.y < -400.0:
			up = true
			break
		await frames(1)
	check(up, "someone standing on it goes boing")


func _vortex() -> void:
	print("🕳️ Gravity Vortex")
	await fresh()
	var g := gy(0.0)
	var vx := w.spawn_toy("vortex", Vector2(0, g - 260.0))
	check(vx.is_on(), "it swirls as soon as it's put down")
	var ball := w.spawn_toy("beach_ball", Vector2(220, g - 260.0))
	var near := 9999.0
	for i in 360:
		near = minf(near, ball.global_position.distance_to(vx.global_position))
		await frames(1)
	check(near < 80.0, "it pulls a ball in (%.0f px from its middle)" % near)
	w.apply_command(0, {"cmd": "use", "uid": vx.uid})
	var away := 0.0
	for i in 120:
		away = maxf(away, ball.global_position.distance_to(vx.global_position))
		await frames(1)
	check(away > 150.0, "switched off, the ball falls away (%.0f px)" % away)
	var far := w.spawn_toy("beach_ball", Vector2(-600, g - 260.0))
	var bat := nailed("battery", Vector2(-200, g - 20.0))
	wire(bat, vx)
	await frames(60)
	check(vx.is_on(), "wired to a battery it's on again")
	check(far.global_position.distance_to(vx.global_position) > 400.0, "and leaves things far away alone")


func _size_gate() -> void:
	print("🔬 Grow/Shrink Gate")
	await fresh()
	var g := gy(0.0)
	var gate := w.spawn_toy("size_gate", Vector2(0, g - 62.0))
	await frames(30)
	var ball := w.spawn_toy("wood_block", Vector2(-150, g - 20.0))
	ball.linear_velocity = Vector2(500, 0)
	check(await wait_for(func(): return ball.size_scale > 1.1, 2.0), "a block sliding through comes out one size bigger (%.2f)" % ball.size_scale)
	await frames(60)
	check(absf(ball.size_scale - ToyKit.GROW) < 0.02, "just one size (%.2f)" % ball.size_scale)
	kit(gate, "mode", "shrink")
	var f := dummy("stick", Vector2(0, g - 60.0), "red", false)
	var uid := f.uid
	var s0 := f.size
	check(await wait_for(func(): return w.things.get(uid) is Fighter and (w.things.get(uid) as Fighter).size < s0 - 0.05, 2.0),
		"set to 🔽 Shrink: a stick figure walking in comes out smaller")
	var wg := w.spawn_wiggly("bloop", Vector2(0, g - 60.0), 1.0)
	var wu := wg.uid
	check(await wait_for(func(): return w.things.get(wu) is Wiggly and (w.things.get(wu) as Wiggly).size < 0.95, 2.0),
		"and a Wiggly, keeping its number")
	var big := w.spawn_toy("wood_block", Vector2(400, g - 60.0), 0.0, 3.0)
	kit(gate, "mode", "grow")
	big.global_position = gate.global_position
	await frames(30)
	check(absf(big.size_scale - 3.0) < 0.01, "already as big as it gets: stays that size")


# --------------------------------------------------- commands, Wi-Fi, saves
func _commands() -> void:
	print("💊 pills, undo, ⧉ copy")
	await fresh()
	var g := gy(0.0)
	var rx := w.spawn_toy("receiver", Vector2(0, g - 20.0))
	await frames(4)
	check(ToyKit.options(rx).size() == 1 and String(ToyKit.options(rx)[0][0]) == "ch", "a Receiver has color pills")
	w.push_undo()
	kit(rx, "ch", "green")
	check(String(rx.extra.ch) == "green", "a pill sets it (🟢 Green)")
	w.undo()
	await frames(2)
	var back: Variant = w.toys().filter(func(t: Toy) -> bool: return t.id == "receiver")[0]
	check(String((back as Toy).extra.get("ch", "")) == "red", "↩️ undo puts it back")
	kit(back, "ch", "blue")
	w.apply_command(0, {"cmd": "clone", "uid": (back as Toy).uid})
	var rxs := w.toys().filter(func(t: Toy) -> bool: return t.id == "receiver")
	check(rxs.size() == 2 and rxs.all(func(t: Toy) -> bool: return String(t.extra.get("ch", "")) == "blue"), "⧉ a copy has the same color")
	check(NetHost.cmd_ok({"cmd": "kit", "uid": 5, "kind": "ch", "id": "green"}) and not NetHost.cmd_ok({"cmd": "kit", "uid": 5, "kind": "ch", "id": "purple"})
		and not NetHost.cmd_ok({"cmd": "kit", "uid": 5, "kind": "speed", "id": "1"}), "Wi-Fi: friends can send a pill, but not a made-up one")
	kit(back, "ch", "purple")
	check(String((back as Toy).extra.get("ch", "")) == "blue", "a made-up color is ignored")


func _save_load() -> void:
	print("💾 saves")
	await fresh()
	var g := gy(0.0)
	var ms := w.spawn_toy("motion_sensor", Vector2(-900, g - 20.0))
	kit(ms, "team", "green")
	var dl := w.spawn_toy("delay_box", Vector2(-800, g - 20.0))
	kit(dl, "delay", "2")
	var rm := w.spawn_toy("remote", Vector2(-700, g - 30.0))
	kit(rm, "ch", "green")
	var sg := w.spawn_toy("size_gate", Vector2(-550, g - 62.0))
	kit(sg, "mode", "shrink")
	var tg := w.spawn_toy("toggle", Vector2(-400, g - 20.0))
	w.apply_command(0, {"cmd": "use", "uid": tg.uid})
	w.apply_command(0, {"cmd": "spawn", "id": "portal", "x": -150.0, "y": g - 220.0})
	var dp := w.spawn_toy("dispenser", Vector2(150, g - 30.0))
	dp.extra.rec = {"id": "bowling_ball", "paint": "", "s": 1.0, "letter": ""}
	var cc := nailed("circus_cannon", Vector2(450, g - 30.0))
	var f := dummy("viking", cc.global_position + Vector2(70, -30), "green", false)
	var fu := f.uid
	await wait_for(func(): return ToyKit.inside_cannon(w, fu), 3.0)
	var ps := Builders.piston(w, Vector2(750, g - 30.0))
	ps.nailed = true
	ps.update_freeze()
	ps.on = true
	await frames(90)
	check(ToyKit.inside_cannon(w, fu), "(a viking in the cannon)")
	var text := JSON.stringify(w.serialize())
	var d: Variant = JSON.parse_string(text)
	w.apply_command(0, {"cmd": "clear"})
	await frames(2)
	w.restore(d)
	await frames(3)
	var by := func(id: String) -> Toy:
		for t: Toy in w.toys():
			if t.id == id:
				return t
		return null
	check(String(by.call("motion_sensor").extra.get("team", "")) == "green", "a sensor's team is saved")
	check(float(by.call("delay_box").extra.get("dl", 0.0)) == 2.0, "a delay")
	check(String(by.call("remote").extra.get("ch", "")) == "green", "a remote's color")
	check(String(by.call("size_gate").extra.get("mode", "")) == "shrink", "grow or shrink")
	check(bool(by.call("toggle").extra.get("out", false)), "a toggle that's on")
	var pp := w.toys().filter(func(t: Toy) -> bool: return t.id == "portal")
	check(pp.size() == 2 and int((pp[0] as Toy).extra.get("pair", 0)) == (pp[1] as Toy).uid and bool((pp[0] as Toy).extra.get("orange", false)) != bool((pp[1] as Toy).extra.get("orange", false)),
		"a pair of portals")
	check(String((by.call("dispenser").extra.get("rec", {}) as Dictionary).get("id", "")) == "bowling_ball", "what a dispenser makes")
	check(ToyKit.inside_cannon(w, fu), "who's in a Circus Cannon")
	var nps: Toy = by.call("piston")
	check(nps != null and ToyKit.head_of(w, nps) != null and float(nps.extra.get("ext", 0.0)) > ToyKit.STROKE * 0.9, "a piston that's out, with its head")
	w.apply_command(0, {"cmd": "use", "uid": by.call("circus_cannon").uid})
	await frames(2)
	check(w.things.get(fu) is Fighter and (w.things.get(fu) as Fighter).type == "viking", "and the viking comes out of the loaded cannon")
	# a 📦 build put down again: its portals pair up with each other
	var b := w.serialize()
	var bp := {"toys": (b.toys as Array).filter(func(e: Dictionary) -> bool: return String(e.id) == "portal")}
	var made := WorldSave.add_things(w, bp, Vector2(0, -300), true)
	var np: Array = made.values()
	check(np.size() == 2 and int((np[0] as Toy).extra.get("pair", 0)) == (np[1] as Toy).uid, "📦 a copied build's portals pair with each other, not the old ones")


## A friend's screen: everything they need to draw the gadgets comes in the
## snapshots (through the real NetDelta packing).
func _friends() -> void:
	print("👥 a friend's screen")
	await fresh()
	var g := gy(0.0)
	var tw := nailed("tripwire", Vector2(-800, g - 40.0))
	nailed("wood_block", Vector2(-500, g - 40.0))
	var rm := w.spawn_toy("remote", Vector2(-400, g - 30.0))
	kit(rm, "ch", "blue")
	var ms := w.spawn_toy("motion_sensor", Vector2(-300, g - 20.0))
	kit(ms, "team", "yellow")
	w.apply_command(0, {"cmd": "spawn", "id": "portal", "x": 0.0, "y": g - 220.0})
	var dp := w.spawn_toy("dispenser", Vector2(250, g - 30.0))
	dp.extra.rec = {"id": "marble", "paint": "#ff0000", "s": 1.0, "letter": ""}
	var cc := nailed("circus_cannon", Vector2(500, g - 30.0))
	var f := dummy("stick", cc.global_position + Vector2(70, -30), "red", false)
	var fu := f.uid
	var ps := Builders.piston(w, Vector2(800, g - 30.0))
	ps.nailed = true
	ps.update_freeze()
	ps.on = true
	var sg := w.spawn_toy("size_gate", Vector2(-650, g - 62.0))
	kit(sg, "mode", "shrink")
	await wait_for(func(): return ToyKit.inside_cannon(w, fu), 3.0)
	await frames(60)
	var host := _Fake.new()
	host.world = w
	host.net = _FakeNet.new()
	var friend := _Fake.new()
	friend.world = World.new()
	friend.world.puppet = true
	add_child(friend.world)
	friend.world.load_world(w.world_id, false)
	var tx := NetDelta.Sender.new(NetCommon.TABLES)
	var rx := NetDelta.Receiver.new(NetCommon.TABLES)
	var send := func() -> void:
		var ds := NetCommon.delta_state(NetCommon.snapshot(host))
		tx.push(ds[0], ds[1])
		rx.take(NetCommon.decode(tx.packet(rx.last)))
		NetCommon.apply_snapshot(friend, NetCommon.from_delta(rx))
	send.call()
	var fw: World = friend.world
	var copy := func(t: Toy) -> Toy:
		return fw.things.get(t.uid) as Toy
	check(absf(float(copy.call(tw).extra.get("beam", 0.0)) - float(tw.extra.get("beam", -1.0))) < 1.0, "the laser beam's length")
	check(String(copy.call(rm).extra.get("ch", "")) == "blue", "a remote's color")
	check(String(copy.call(ms).extra.get("team", "")) == "yellow", "a sensor's team")
	check(String(copy.call(sg).extra.get("mode", "")) == "shrink", "grow or shrink")
	var fp := fw.toys().filter(func(t: Toy) -> bool: return t.id == "portal")
	check(fp.size() == 2 and fp.all(func(t: Toy) -> bool: return bool(t.extra.get("linked", false))) and fp.any(func(t: Toy) -> bool: return bool(t.extra.get("orange", false))),
		"the portals' colors, linked")
	check(String((copy.call(dp).extra.get("rec", {}) as Dictionary).get("id", "")) == "marble", "what a dispenser makes")
	check(ToyKit.inside_cannon(fw, fu), "who's in the Circus Cannon (so a friend playing as them keeps playing)")
	check(absf(float(copy.call(ps).extra.get("ext", 0.0)) - float(ps.extra.get("ext", -1.0))) < 1.0, "how far a piston is out")
	var art0 := String(copy.call(rm).extra.get("art", ""))
	w.apply_command(0, {"cmd": "use", "uid": rm.uid})
	await frames(2)
	send.call()
	check(bool(copy.call(rm).extra.get("out", false)) and String(copy.call(rm).extra.get("art", "")) != art0, "a remote being pressed lights up for them too")
	friend.world.queue_free()


# ---------------------------------------------------------------- pictures
## Every gadget draws (in the world, mid-action and as a toy-box picture)
## without an error.
func _art() -> void:
	print("🎨 pictures")
	await fresh()
	var pad := _Pad.new()
	add_child(pad)
	var x := -1500.0
	for id: String in ToyKit.KIT:
		w.spawn(id, Vector2(x, gy(x) - 80.0))
		x += 190.0
	await frames(30)
	for t: Toy in w.toys():
		pad.toys.append(t)
		var p := Toy.new()
		p.setup(t.id, Builders.part_def(t.id, t.r), Vector2.ZERO)
		pad.previews.append(p)
	pad.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	check(pad.drawn > 0 or DisplayServer.get_name() == "headless", "every gadget draws (%d drawn)" % pad.drawn)
	for p: Toy in pad.previews:
		p.free()
	pad.queue_free()


class _Pad extends Node2D:
	var toys: Array = []
	var previews: Array = []
	var drawn := 0

	func _draw() -> void:
		for t: Toy in toys:
			if is_instance_valid(t):
				Art.draw_toy(self, t, Vector2(0, 0), 1.0)
				drawn += 1
		for p: Toy in previews:
			Art.draw_toy(self, p, Vector2(0, 0), 1.0)
			drawn += 1


class _Fake extends RefCounted:
	var world: World
	var cam = null
	var hud = null
	var net = null


class _FakeNet extends RefCounted:
	func players_snapshot() -> Array:
		return []
