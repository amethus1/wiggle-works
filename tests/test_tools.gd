extends TestBase
## The 2D tools: machine setting pills, ✂️ snipping with the Eraser, the 🪄
## Magic Wand, the new platform brushes (🛝 🍬 🧊 ⬆️), hover rims, the drag
## tether, the ↻ / ⤡ handles, and all of it with a friend over Wi-Fi.
## godot --headless --path . -- --test=tools

var g: Game
var w: World
var fx_seen: Array = []


## (frames() waits physics steps here: the playground's clock)
func _init() -> void:
	frames_are_steps = true


func _ready() -> void:
	await get_tree().process_frame
	g = Game.new()
	add_child(g)
	g.begin({"world": "canvas", "mode": "solo"})
	w = g.world
	w.fx.connect(func(n: String, _a: Dictionary): fx_seen.append(n))
	await frames(2)
	await _settings()
	await _machines()
	await _snip()
	await _wand()
	await _platforms()
	await _hover()
	await _tether()
	await _handles()
	await _together()
	finish()


# ------------------------------------------------------------------ helpers
## A fresh empty canvas, the Grab tool in hand and nothing selected.
func _fresh() -> void:
	w.wands.clear()
	w.load_world("canvas", false)
	g.drag = {}
	g.select(-1)
	g.set_tool("grab")
	fx_seen.clear()
	await frames(2)


## Where world spot `wp` is on game `gm`'s screen.
func _scr(gm: Game, wp: Vector2) -> Vector2:
	return (wp - gm.cam.center()) * gm.cam.zoom.x + gm.cam.get_viewport_rect().size * 0.5


func _btn(gm: Game, wp: Vector2, down: bool, shift := false, which := MOUSE_BUTTON_LEFT) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = which
	e.pressed = down
	e.shift_pressed = shift
	e.position = _scr(gm, wp)
	return e


func _down(gm: Game, wp: Vector2, shift := false) -> void:
	gm._left_down(wp, _btn(gm, wp, true, shift))


func _move(gm: Game, wp: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = _scr(gm, wp)
	gm._mouse_motion(e)


func _up(gm: Game, wp: Vector2) -> void:
	gm._left_up(wp, _btn(gm, wp, false))


func _nail(t: Toy) -> void:
	w.apply_command(0, {"cmd": "nail", "uid": t.uid})


func _pill(gm: Game, k: String, val: String) -> Button:
	return gm.hud.pill_row.get_node_or_null("Pill_%s_%s" % [k, val]) as Button


func _lit(b: Button) -> bool:
	var sb := b.get_theme_stylebox("normal") as StyleBoxFlat if b else null
	return sb != null and sb.bg_color == UI.ACCENT


func _newest_shot() -> Toy:
	var best: Toy = null
	for t: Toy in w.toys():
		if t.extra.get("from_cannon", false) and (best == null or t.uid > best.uid):
			best = t
	return best


## Waits up to `secs` real seconds (for the Wi-Fi checks).
func _wait(cond: Callable, secs := 3.0) -> bool:
	return await wait_real_for(cond, secs)


# --------------------------------------------------------- setting pills
func _settings() -> void:
	print("machine setting pills")
	await _fresh()
	var cannon := w.spawn_toy("cannon", Vector2(-600, 260))
	var bat := w.spawn_toy("battery", Vector2(-760, 260))
	var block := w.spawn_toy("wood_block", Vector2(-900, 260))
	await frames(10)
	check(ToyLogic.settings_of(cannon) == ["ammo"] and ToyLogic.setting(cannon, "ammo") == "ball", "a new Ball Cannon fires bouncy balls")
	g.select(block.uid)
	await get_tree().process_frame
	check(not g.hud.pill_row.visible, "a plain block has no setting pills")
	g.select(cannon.uid)
	await get_tree().process_frame
	var bowl := _pill(g, "ammo", "bowling")
	check(g.hud.pill_row.visible and bowl != null and _pill(g, "ammo", "firework") != null and _lit(_pill(g, "ammo", "ball")),
		"selecting a Ball Cannon shows its ammo pills, ⚽ Bouncy lit")
	if bowl:
		bowl.pressed.emit()
	await get_tree().process_frame
	check(ToyLogic.setting(cannon, "ammo") == "bowling" and _lit(_pill(g, "ammo", "bowling")) and not _lit(_pill(g, "ammo", "ball")),
		"pressing 🎳 Bowling sets it, and that pill lights up")
	w.add_link("wire", bat, cannon, bat.global_position, cannon.global_position)
	check(await wait_steps_for(func(): return _newest_shot() != null, 2.0) and _newest_shot().id == "bowling_ball",
		"wired up, it fires bowling balls (%s)" % (_newest_shot().id if _newest_shot() else "nothing"))
	# ↩️ undo
	var uid := cannon.uid
	w.apply_command(0, {"cmd": "undo"})
	await frames(2)
	var back: Toy = w.things.get(uid)
	check(back != null and ToyLogic.setting(back, "ammo") == "ball", "↩️ undo puts the ammo back (%s)" % (ToyLogic.setting(back, "ammo") if back else "gone"))
	# every kind of ammo (a second cannon, pointing up)
	var up := w.spawn_toy("cannon", Vector2(600, 200), -PI * 0.5)
	_nail(up)
	var ok := true
	var made := []
	for ammo: String in ToyLogic.AMMO:
		w.apply_command(0, {"cmd": "setting", "uid": up.uid, "k": "ammo", "val": ammo})
		up.cooldown = 0.0
		ToyLogic._fire_cannon(w, up)
		var shot := _newest_shot()
		made.append(shot.id if shot else "?")
		if shot == null or shot.id != String(ToyLogic.AMMO_TOY[ammo]):
			ok = false
		elif ammo == "firework" and not (shot.gravity_scale == 0.0 and shot.extra.get("flying", false)):
			ok = false
		elif ammo in ["grenade", "bubble"] and shot.fuse <= 0.0:
			ok = false
	check(ok, "each ammo pill fires its own thing, lit and flying (%s)" % ", ".join(made))
	# save and load
	ToyLogic.set_setting(back, "ammo", "grenade")
	var timer := w.spawn_toy("timer", Vector2(-300, 260))
	var motor := w.spawn_toy("motor", Vector2(-200, 260))
	w.apply_command(0, {"cmd": "setting", "uid": timer.uid, "k": "tempo", "val": "slow"})
	w.apply_command(0, {"cmd": "setting", "uid": motor.uid, "k": "power", "val": "turbo"})
	w.apply_command(0, {"cmd": "setting", "uid": motor.uid, "k": "rev", "val": "on"})
	w.apply_command(0, {"cmd": "setting", "uid": motor.uid, "k": "ammo", "val": "bowling"})   # (a motor has no ammo)
	w.apply_command(0, {"cmd": "setting", "uid": timer.uid, "k": "tempo", "val": "warp"})     # (not a choice)
	check(not motor.extra.has("ammo") and ToyLogic.setting(timer, "tempo") == "slow", "settings a machine doesn't have, or odd ones, are ignored")
	var tuid := timer.uid
	var muid := motor.uid
	var saved: Variant = JSON.parse_string(JSON.stringify(WorldSave.serialize(w)))
	w.load_world("canvas", false)
	await frames(2)
	w.restore(saved)
	await frames(2)
	var c2: Toy = w.things.get(uid)
	var t2: Toy = w.things.get(tuid)
	var m2: Toy = w.things.get(muid)
	check(c2 != null and t2 != null and m2 != null and ToyLogic.setting(c2, "ammo") == "grenade" and ToyLogic.setting(t2, "tempo") == "slow"
		and ToyLogic.setting(m2, "power") == "turbo" and ToyLogic.setting(m2, "rev") == "on", "💾 settings are saved and loaded back")
	var plain := WorldSave.serialize(w)
	var plain_has := 0
	for e: Dictionary in plain.toys:
		if e.has("set"):
			plain_has += 1
	check(plain_has == 4, "only the 4 machines set differently save their settings (%d)" % plain_has)
	g.select(m2.uid)
	await get_tree().process_frame
	check(_pill(g, "power", "turbo") != null and _lit(_pill(g, "power", "turbo")) and _lit(_pill(g, "rev", "on")),
		"a Motor Wheel's pills show 🔥 Turbo and ↔ Reverse lit")
	_pill(g, "rev", "on").pressed.emit()
	await get_tree().process_frame
	check(ToyLogic.setting(m2, "rev") == "off" and not _lit(_pill(g, "rev", "on")), "pressing ↔ Reverse again turns it off")
	g.select(t2.uid)
	await get_tree().process_frame
	check(_pill(g, "tempo", "fast") != null and _lit(_pill(g, "tempo", "slow")), "a Blinky Timer shows ⚡ ⏱️ 🐢 pills")
	g.select(-1)
	# a copy keeps its settings
	var n := w.things.size()
	w.apply_command(0, {"cmd": "clone", "uid": m2.uid})
	await frames(2)
	var copy: Toy = null
	for t: Toy in w.toys():
		if t.id == "motor" and t.uid != m2.uid:
			copy = t
	check(w.things.size() == n + 1 and copy != null and ToyLogic.setting(copy, "power") == "turbo", "📋 a copy of a machine keeps its settings")
	# packed for a friend and back
	var bits := ToyLogic.pack_settings(m2)
	var other := w.spawn_toy("motor", Vector2(400, 200))
	ToyLogic.unpack_settings(other, bits)
	var plain_block := w.spawn_toy("wood_block", Vector2(500, 200))
	check(ToyLogic.save_settings(other) == ToyLogic.save_settings(m2) and ToyLogic.pack_settings(plain_block) == 0,
		"settings pack into a snapshot's bits and back")


func _machines() -> void:
	print("machine settings at work")
	await _fresh()
	# ⏱️ timers: fast blinks more than normal, normal more than slow
	var timers := {}
	for i in 3:
		var tm := w.spawn_toy("timer", Vector2(-400 + i * 120, 260))
		ToyLogic.set_setting(tm, "tempo", ToyLogic.TEMPOS[i])
		timers[ToyLogic.TEMPOS[i]] = tm
	var blinks := {"fast": 0, "normal": 0, "slow": 0}
	var was := {"fast": false, "normal": false, "slow": false}
	for s in int(3.0 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		for k: String in timers:
			var on := bool(timers[k].extra.get("blink", false))
			if on and not was[k]:
				blinks[k] += 1
			was[k] = on
	check(blinks.fast == 3 and blinks.normal == 2 and blinks.slow == 1,
		"in 3 seconds a ⚡ Fast timer blinks 3 times, ⏱️ Normal 2, 🐢 Slow 1 (%d, %d, %d)" % [blinks.fast, blinks.normal, blinks.slow])
	await _fresh()
	# ⚙️ motors spinning in the air
	var motors := {}
	var i := 0
	for k in ["gentle", "normal", "turbo", "rev"]:
		var m := w.spawn_toy("motor", Vector2(-600 + i * 150, -200))
		m.gravity_scale = 0.0
		m.on = true
		if k == "rev":
			ToyLogic.set_setting(m, "rev", "on")
		else:
			ToyLogic.set_setting(m, "power", k)
		motors[k] = m
		i += 1
	await frames(90)
	var av := {}
	for k: String in motors:
		av[k] = motors[k].angular_velocity
	check(absf(av.gentle - 4.5) < 0.8 and absf(av.normal - 9.0) < 1.0 and absf(av.turbo - 16.2) < 1.6 and absf(av.rev + 9.0) < 1.0,
		"a Motor Wheel spins 🐢 gently, ⚡ normally, 🔥 turbo, or ↔ backwards (%.1f, %.1f, %.1f, %.1f)" % [av.gentle, av.normal, av.turbo, av.rev])
	await _fresh()
	# 🌬️ fans: turbo blows harder than gentle; reversed, it sucks things in
	var balls := {}
	i = 0
	for k in ["gentle", "turbo", "rev"]:
		var x := -1300.0 + i * 800.0
		var fan := w.spawn_toy("fan", Vector2(x, 272))
		var ball := w.spawn_toy("beach_ball", Vector2(x + 170.0, 268))
		fan.on = true
		if k == "rev":
			ToyLogic.set_setting(fan, "rev", "on")
		else:
			ToyLogic.set_setting(fan, "power", k)
		balls[k] = [ball, ball.global_position.x]
		i += 1
	await frames(40)
	var moved := {}
	for k: String in balls:
		var b: Toy = balls[k][0]
		moved[k] = b.global_position.x - float(balls[k][1])
	check(moved.turbo > moved.gentle + 15.0 and moved.gentle > 5.0, "a 🔥 Turbo fan blows a ball further than a 🐢 Gentle one (%.0f vs %.0f px)" % [moved.turbo, moved.gentle])
	check(moved.rev < -15.0, "↔ a reversed fan sucks the ball in (%.0f px)" % moved.rev)
	await _fresh()
	# 🚚 a reversed conveyor carries things the other way
	var belts := []
	for k in ["off", "on"]:
		var x := -500.0 if k == "off" else 300.0
		var belt := w.spawn_toy("conveyor", Vector2(x, 285))
		_nail(belt)
		belt.on = true
		ToyLogic.set_setting(belt, "rev", k)
		var rider := w.spawn_toy("wood_block", Vector2(x, 250))
		belts.append([rider, x])
	await frames(90)
	var fwd: float = belts[0][0].global_position.x - belts[0][1]
	var bwd: float = belts[1][0].global_position.x - belts[1][1]
	check(fwd > 40.0 and bwd < -40.0, "a ↔ reversed Conveyor Belt carries things the other way (%.0f vs %.0f px)" % [fwd, bwd])
	# 🚀 a reversed rocket flies backwards
	var r1 := w.spawn_toy("rocket", Vector2(-300, -300))
	var r2 := w.spawn_toy("rocket", Vector2(300, -300))
	for r: Toy in [r1, r2]:
		r.gravity_scale = 0.0
		r.on = true
	ToyLogic.set_setting(r2, "rev", "on")
	await frames(30)
	check(r1.linear_velocity.x > 100.0 and r2.linear_velocity.x < -100.0, "a ↔ reversed Rocket Booster flies the other way (%.0f vs %.0f px/s)" % [r1.linear_velocity.x, r2.linear_velocity.x])


# ------------------------------------------------------------------ ✂️ snip
func _snip() -> void:
	print("snip")
	await _fresh()
	# two ropes side by side, each holding a block up in the air
	var hang := []
	var ropes := []
	for x in [-300.0, -200.0]:
		var top := w.spawn_toy("wood_block", Vector2(x, -250))
		_nail(top)
		var low := w.spawn_toy("wood_block", Vector2(x, -100))
		ropes.append(w.add_link("rope", top, low, top.global_position, low.global_position))
		hang.append(low)
	# a spring and a wire between nailed blocks
	var sa := w.spawn_toy("wood_block", Vector2(200, -250))
	var sb := w.spawn_toy("wood_block", Vector2(400, -250))
	var wa := w.spawn_toy("battery", Vector2(200, -60))
	var wb := w.spawn_toy("lamp", Vector2(400, -60))
	for t: Toy in [sa, sb, wa, wb]:
		_nail(t)
	var spring := w.add_link("spring", sa, sb, sa.global_position, sb.global_position)
	var wire := w.add_link("wire", wa, wb, wa.global_position, wb.global_position)
	await frames(60)
	var y0: float = hang[0].global_position.y
	var y1: float = hang[1].global_position.y
	check(y0 < -60.0 and y1 < -60.0, "two blocks hang on their ropes (%.0f, %.0f)" % [y0, y1])
	var n_things := w.things.size()
	# swipe the Eraser across the first rope only, up in the air
	g.set_tool("erase")
	var sy := (y0 - 250.0) * 0.5
	_down(g, Vector2(-345, sy))
	for x in [-330.0, -310.0, -290.0, -270.0, -255.0]:
		_move(g, Vector2(x, sy))
	_up(g, Vector2(-255, sy))
	await frames(2)
	check(not w.links.has(ropes[0]) and w.links.has(ropes[1]) and w.links.has(spring) and w.links.has(wire),
		"✂️ swiping the Eraser across a rope snips just that rope")
	check(w.things.size() == n_things and fx_seen.has("snip"), "nothing else is erased, and it goes SNIP!")
	await frames(40)
	check(hang[0].global_position.y > y0 + 60.0 and absf(hang[1].global_position.y - y1) < 15.0,
		"its block falls; the other one still hangs (%.0f, %.0f px)" % [hang[0].global_position.y - y0, hang[1].global_position.y - y1])
	# a click without a swipe on empty air snips nothing
	var n_links := w.links.size()
	_down(g, Vector2(-200, sy))
	_up(g, Vector2(-200, sy))
	check(w.links.size() == n_links, "a click on a rope without swiping doesn't snip it")
	# the spring, then the wire
	_down(g, Vector2(300, -290))
	for y in [-270.0, -240.0, -215.0, -190.0]:
		_move(g, Vector2(300, y))
	_up(g, Vector2(300, -190))
	check(not w.links.has(spring) and w.links.has(wire), "a swipe across a spring snips the spring, not the wire below")
	_down(g, Vector2(300, -110))
	for y in [-90.0, -70.0, -50.0, -30.0, -10.0]:
		_move(g, Vector2(300, y))
	_up(g, Vector2(300, -10))
	check(not w.links.has(wire), "and one across the wire snips the wire")
	# ↩️ undo
	var after := w.links.size()
	w.apply_command(0, {"cmd": "undo"})
	await frames(3)
	check(w.links.size() == after + 1, "↩️ undo puts a snipped link back (%d -> %d)" % [after, w.links.size()])
	# a plain click still erases
	var low1: Toy = null
	for t: Toy in w.toys():
		if absf(t.global_position.x + 200.0) < 20.0 and t.global_position.y > -200.0 and not t.freeze:
			low1 = t
	if low1:
		var lu := low1.uid
		_down(g, low1.global_position)
		_up(g, low1.global_position)
		await frames(2)
		check(not w.things.has(lu), "a plain click with the Eraser still erases a toy")
	else:
		check(false, "a plain click with the Eraser still erases a toy (the block wasn't there)")
	# a snip command from far away does nothing
	var n2 := w.links.size()
	w.apply_command(0, {"cmd": "snip", "x0": 1000, "y0": -500, "x1": 1100, "y1": -400})
	check(w.links.size() == n2, "a swipe nowhere near a link snips nothing")
	g.set_tool("grab")


# ------------------------------------------------------------------ 🪄 wand
func _avg_dist(things: Array, c: Vector2) -> float:
	var d := 0.0
	for t in things:
		d += (w._pos_of(t) as Vector2).distance_to(c)
	return d / maxf(1.0, things.size())


func _wand() -> void:
	print("magic wand")
	await _fresh()
	var c := Vector2(0, 80)
	var stuff: Array = []
	for i in 6:
		var a := TAU * i / 6.0
		stuff.append(w.spawn_toy("wood_block" if i % 2 == 0 else "beach_ball", Vector2(cos(a) * 200.0, 260.0 - 50.0 * (i % 3))))
	var jelly := w.spawn_wiggly("gummy", Vector2(-230, 240))
	stuff.append(jelly)
	var guy := w.spawn_fighter("soldier", Vector2(140, 240), "red", "peaceful")
	await frames(60)
	var before := _avg_dist(stuff, c)
	var jd0 := jelly.com.distance_to(c)
	check(guy.state == "stand", "a soldier stands near the wand")
	w.apply_command(0, {"cmd": "wand", "mode": "pull", "x": c.x, "y": c.y})
	var knocked := false
	for s in 180:
		await get_tree().physics_frame
		if guy.state != "stand":
			knocked = true
	var after := _avg_dist(stuff, c)
	check(after < before * 0.5, "🪄 holding the wand swirls things in (%.0f -> %.0f px away)" % [before, after])
	check(jelly.com.distance_to(c) < jd0 * 0.6, "a Wiggly gets pulled in too (%.0f -> %.0f px)" % [jd0, jelly.com.distance_to(c)])
	check(knocked, "a strong swirl sweeps a soldier off their feet")
	check(fx_seen.has("wand"), "it sparkles while it swirls")
	var pulled := _avg_dist(stuff, c)
	w.apply_command(0, {"cmd": "wand", "mode": "push", "x": c.x, "y": c.y})
	check(fx_seen.has("wand_blast"), "starting to blast goes WHOOSH")
	await frames(30)
	var pushed := _avg_dist(stuff, c)
	check(pushed > pulled + 100.0, "🪄 blasting throws everything away (%.0f -> %.0f px)" % [pulled, pushed])
	w.apply_command(0, {"cmd": "wand", "mode": "off"})
	check(w.wands.is_empty(), "letting go stops the wand")
	# just for fun: swirled round, blasted away and dropped, nobody gets hurt
	await _fresh()
	var kid := w.spawn_fighter("soldier", Vector2(120, 240), "red", "peaceful")
	await frames(30)
	w.apply_command(0, {"cmd": "wand", "mode": "pull", "x": c.x, "y": c.y})
	await frames(150)
	var swirled := kid.state != "stand"
	w.apply_command(0, {"cmd": "wand", "mode": "push", "x": c.x, "y": c.y})
	await frames(20)
	w.apply_command(0, {"cmd": "wand", "mode": "off"})
	await frames(240)
	check(swirled and kid.hp >= kid.max_hp - 0.01, "the wand itself never hurts anyone (%.0f/%.0f ❤️)" % [kid.hp, kid.max_hp])
	# a friend's wand that's gone quiet stops by itself
	w.apply_command(7, {"cmd": "wand", "mode": "pull", "x": 0, "y": 0})
	w.wands[7].seen = Time.get_ticks_msec() - WorldTools.WAND_LEFT_ON - 100
	await frames(2)
	check(not w.wands.has(7), "a friend's wand with no word from them for a while stops")
	# through the mouse: left pulls, Shift or the right button blasts
	g.set_tool("wand")
	_down(g, Vector2(0, 0))
	var m0 := String(w.wands.get(0, {}).get("mode", ""))
	_up(g, Vector2(0, 0))
	var gone := not w.wands.has(0)
	_down(g, Vector2(0, 0), true)
	var m1 := String(w.wands.get(0, {}).get("mode", ""))
	_up(g, Vector2(0, 0))
	g._mouse_button(_btn(g, Vector2(0, 0), true, false, MOUSE_BUTTON_RIGHT))
	var m2 := String(w.wands.get(0, {}).get("mode", ""))
	g._mouse_button(_btn(g, Vector2(0, 0), false, false, MOUSE_BUTTON_RIGHT))
	check(m0 == "pull" and gone and m1 == "push" and m2 == "push" and not w.wands.has(0),
		"the 🪄 tool: hold to pull, Shift or right-click to blast, let go to stop (%s, %s, %s)" % [m0, m1, m2])
	g.set_tool("grab")


# ------------------------------------------------------------ 🛝 🍬 🧊 ⬆️
func _platform(style: String, a: Vector2, b: Vector2) -> Dictionary:
	w.apply_command(0, {"cmd": "platform", "x0": a.x, "y0": a.y, "x1": b.x, "y1": b.y, "style": style})
	return w.platforms[w.platforms.size() - 1]


## How high each toy bounces back up after its first landing.
func _rebounds(ts: Array, secs := 1.4) -> Array:
	var low := []
	var top := []
	var hit := []
	for t in ts:
		low.append(-INF)
		top.append(INF)
		hit.append(false)
	for s in int(secs * 120.0):
		await get_tree().physics_frame
		for i in ts.size():
			var y: float = ts[i].global_position.y
			if not hit[i]:
				if y > low[i]:
					low[i] = y
				elif ts[i].linear_velocity.y < -5.0:
					hit[i] = true
					top[i] = y
			else:
				top[i] = minf(top[i], y)
	var out := []
	for i in ts.size():
		out.append(low[i] - top[i] if hit[i] else 0.0)
	return out


func _platforms() -> void:
	print("platform brushes")
	await _fresh()
	var tri := WorldTerrain.brush_poly(Vector2(-300, 280), Vector2(100, 100), "ramp")
	var one := WorldTerrain.brush_poly(Vector2(-100, 0), Vector2(100, 80), "oneway")
	var oneh := 0.0
	for v in one:
		oneh = maxf(oneh, v.y)
	check(tri.size() == 3 and one.size() == 4 and oneh <= 24.0 + 0.01, "🛝 a ramp is a slope, ⬆️ a one-way ledge is thin")
	# 🍬 candy bounces, wood doesn't
	var wood := _platform("wood", Vector2(-900, 100), Vector2(-700, 130))
	var candy := _platform("candy", Vector2(-500, 100), Vector2(-300, 130))
	check(wood.style == "wood" and candy.style == "candy", "platforms are built in the brush picked")
	var b1 := w.spawn_toy("wood_block", Vector2(-800, -150))
	var b2 := w.spawn_toy("wood_block", Vector2(-400, -150))
	var rb: Array = await _rebounds([b1, b2])
	var r_wood: float = rb[0]
	var r_candy: float = rb[1]
	check(r_candy > 40.0 and r_candy > r_wood * 3.0, "🍬 Bouncy Candy bounces a block up high (%.0f px vs %.0f on wood)" % [r_candy, r_wood])
	await _fresh()
	# 🧊 ice: a block slides far, on wood it stops
	_platform("wood", Vector2(-1500, 0), Vector2(-900, 20))
	_platform("ice", Vector2(-700, 0), Vector2(-100, 20))
	var s1 := w.spawn_toy("wood_block", Vector2(-1450, -25))
	var s2 := w.spawn_toy("wood_block", Vector2(-650, -25))
	await frames(40)
	var x1 := s1.global_position.x
	var x2 := s2.global_position.x
	s1.linear_velocity.x = 300.0
	s2.linear_velocity.x = 300.0
	await frames(120)
	var d_wood := s1.global_position.x - x1
	var d_ice := s2.global_position.x - x2
	check(d_ice > 200.0 and d_ice > d_wood * 3.0, "🧊 a block slides along Slippery Ice (%.0f px vs %.0f on wood)" % [d_ice, d_wood])
	# a soldier on ice slides when bumped
	await _fresh()
	_platform("wood", Vector2(-1500, 0), Vector2(-900, 20))
	_platform("ice", Vector2(-700, 0), Vector2(-100, 20))
	var f1 := w.spawn_fighter("soldier", Vector2(-1200, -60), "red", "peaceful")
	var f2 := w.spawn_fighter("soldier", Vector2(-400, -60), "red", "peaceful")
	await frames(90)
	var fx1 := f1.body.global_position.x
	var fx2 := f2.body.global_position.x
	for s in 6:
		f1.body.linear_velocity.x = 400.0
		f2.body.linear_velocity.x = 400.0
		await get_tree().physics_frame
	await frames(60)
	var fd_wood := f1.body.global_position.x - fx1
	var fd_ice := f2.body.global_position.x - fx2
	check(f2.state == "stand" and fd_ice > fd_wood * 2.0 and fd_ice > 20.0,
		"🧊 a soldier on ice slides along when pushed (%.0f px vs %.0f on wood)" % [fd_ice, fd_wood])
	# ⬆️ one-way: up through from below, land on top
	await _fresh()
	_platform("oneway", Vector2(-200, 0), Vector2(200, 20))
	var ball := w.spawn_toy("bouncy_ball", Vector2(170, 120))
	ball.linear_velocity = Vector2(0, -900)
	var top := INF
	for s in 60:
		await get_tree().physics_frame
		top = minf(top, ball.global_position.y)
	check(top < -10.0, "⬆️ a ball thrown up from below comes out on top of a One-Way ledge (up to y %.0f)" % top)
	var lander := w.spawn_toy("wood_block", Vector2(90, -150))
	var jelly := w.spawn_wiggly("gummy", Vector2(-120, -200))
	await frames(150)
	check(lander.global_position.y < 0.0 and lander.global_position.y > -40.0, "and something dropped on it lands on top (y %.0f)" % lander.global_position.y)
	check(jelly.com.y < 0.0, "a Wiggly lands on top too (y %.0f)" % jelly.com.y)
	# a soldier jumps up through a low one and stands on it
	_platform("oneway", Vector2(-700, 175), Vector2(-500, 195))
	var jumper := w.spawn_fighter("soldier", Vector2(-600, 250), "red", "peaceful")
	await frames(60)
	var feet0 := jumper.center().y + jumper.half_size().y
	jumper.want_jump = true
	var stood := false
	for s in 120:
		jumper.move = 0.0
		await get_tree().physics_frame
		if s > 30 and jumper.state == "stand" and jumper.grounded and jumper.center().y + jumper.half_size().y < 185.0:
			stood = true
	check(feet0 > 260.0 and stood, "a soldier jumps up through a low One-Way ledge and stands on it (feet at y %.0f)" % (jumper.center().y + jumper.half_size().y))
	# 🛝 ramp: a ball rolls down it
	var ramp := _platform("ramp", Vector2(-1200, 280), Vector2(-800, 100))
	check(ramp.poly.size() == 3, "🛝 a Ramp is built as a slope")
	var roll := w.spawn_toy("bowling_ball", Vector2(-840, 50))
	await frames(10)
	var rx := roll.global_position.x
	await frames(120)
	check(roll.global_position.x < rx - 100.0, "a ball rolls down the ramp (%.0f px)" % (rx - roll.global_position.x))
	# saved and loaded, still the same
	var saved: Variant = JSON.parse_string(JSON.stringify(WorldSave.serialize(w)))
	var styles := []
	for pl in w.platforms:
		styles.append(pl.style)
	w.load_world("canvas", false)
	await frames(2)
	w.restore(saved)
	await frames(2)
	var styles2 := []
	var oneway_ok := false
	for pl in w.platforms:
		styles2.append(pl.style)
		if pl.style == "oneway" and is_instance_valid(pl.node):
			for cs in pl.node.get_children():
				if cs is CollisionShape2D and cs.one_way_collision:
					oneway_ok = true
	check(styles2 == styles and oneway_ok, "💾 platforms keep their brush when saved and loaded (%s)" % ", ".join(styles2))
	# breakable like any you build
	await _fresh()
	var cp := _platform("candy", Vector2(-100, 100), Vector2(100, 130))
	var ip := _platform("ice", Vector2(300, 100), Vector2(500, 130))
	for s in 6:
		WorldTerrain.damage_platforms(w, Vector2(0, 115), 120.0, 200.0)
		WorldTerrain.damage_platforms(w, Vector2(400, 115), 120.0, 200.0)
	check(not w.platforms.has(cp) and not w.platforms.has(ip), "🍬 candy and 🧊 ice platforms break in big booms")
	# a friend can only send a real brush
	var n := w.platforms.size()
	w.apply_command(0, {"cmd": "platform", "x0": 0, "y0": 0, "x1": 50, "y1": 20, "style": "ice"})
	check(w.platforms.size() == n + 1 and HUD.BRUSHES.size() == 8, "the platform tool offers all 8 brushes")


# ----------------------------------------------------------------- hover
func _hover() -> void:
	print("hover rims")
	await _fresh()
	var block := w.spawn_toy("wood_block", Vector2(-300, 260))
	var bat := w.spawn_toy("battery", Vector2(-200, 260))
	var lamp := w.spawn_toy("lamp", Vector2(-100, 260))
	var pl := _platform("wood", Vector2(200, 0), Vector2(400, 30))
	var guy := w.spawn_fighter("soldier", Vector2(0, 240), "red", "peaceful")
	var sword := w.spawn_toy("sword", Vector2(-110, 285))
	await frames(60)
	var k: ToolKit = g.kit
	k.update_hover(block.global_position)
	check(k.hover == block and k.hover_color(block) == Highlight.HOVER, "the thing under the mouse gets a soft rim")
	g.set_tool("erase")
	k.update_hover(block.global_position + Vector2(1, 1) * 4.0)
	check(k.hover == block and k.hover_color(block) == Highlight.ERASE, "with the Eraser the rim is red")
	k.update_hover(Vector2(300, 15))
	check(k.hover == null and k.hover_group == int(pl.group), "the Eraser rims a platform too")
	g.set_tool("wire")
	k.update_hover(bat.global_position)
	var c1 := k.hover_color(bat)
	k.update_hover(lamp.global_position)
	var c2 := k.hover_color(lamp)
	check(c1 == Highlight.SOURCE and c2 == Highlight.TAKES and k.hover_color(block) == Highlight.HOVER,
		"with the Wire tool, power makers glow gold and power takers green")
	g.set_tool("platform")
	k.update_hover(block.global_position)
	check(k.hover == null, "no rims while drawing platforms")
	g.set_tool("grab")
	# drawn: each kind of rim, the tether, the handles and the swirl
	g.select(block.uid)
	k.update_hover(guy.center())
	g.queue_redraw()
	await get_tree().process_frame
	# 🤝 dragging a weapon onto someone
	_down(g, sword.global_position)
	check(String(g.drag.get("mode", "")) == "grab", "grabbing the sword")
	var from := sword.global_position
	for s in 100:
		# (gently: a sword swung hard into someone knocks them over)
		var to := from.lerp(guy.center(), minf(1.0, s / 80.0))
		w.apply_command(0, {"cmd": "drag", "x": to.x, "y": to.y})
		await get_tree().physics_frame
	var who := WorldTools.equip_target(w, sword)
	check(who == guy, "dragged onto a soldier, they're the one who'd take it (%s, %.0f px off, held %s)" % [guy.state, sword.global_position.distance_to(guy.center()), sword.extra.has("held_by")])
	g.queue_redraw()
	await get_tree().process_frame
	_up(g, guy.center())
	await frames(3)
	check(guy.weapon_id == "sword", "and letting go there gives it to them (%s)" % guy.weapon_id)
	var block2 := w.spawn_toy("wood_block", guy.center())
	check(WorldTools.equip_target(w, block2) == null, "a block isn't for equipping")


# ---------------------------------------------------------------- tether
func _tether() -> void:
	print("drag tether")
	await _fresh()
	var block := w.spawn_toy("wood_block", Vector2(0, 260))
	await frames(20)
	_down(g, block.global_position + Vector2(5, 5))
	var near := g.kit.tether_ends(block.global_position + Vector2(5, 5))
	var far := g.kit.tether_ends(block.global_position + Vector2(5, -300))
	check(not near.is_empty() and near.pull < 0.1 and far.pull > 0.9 and far.pop == 0.0, "dragging a toy: the tether pulls tighter the further the mouse")
	_up(g, block.global_position)
	var s := w.spawn_wiggly("gummy", Vector2(300, 200))
	await frames(60)
	_down(g, s.pts[0])
	check(String(g.drag.get("mode", "")) == "grab" and g.drag.has("idx"), "grabbing a Wiggly remembers which bit")
	var pop_before := 0.0
	var pull_max := 0.0
	var split := false
	for i in 120:
		if w.wigglies().size() > 1:
			split = true
			break
		var tgt := s.com + Vector2(500, -200)
		w.apply_command(0, {"cmd": "drag", "x": tgt.x, "y": tgt.y})
		var te := g.kit.tether_ends(tgt)
		if not te.is_empty():
			pop_before = maxf(pop_before, te.pop)
			pull_max = maxf(pull_max, te.pull)
		if i == 20:
			g.queue_redraw()
		await get_tree().physics_frame
	check(split, "pulling a Wiggly hard still pops it into two")
	check(pull_max > 0.8 and pop_before > 0.3, "and just before it pops, the tether goes dotted (pull %.2f, pop %.2f)" % [pull_max, pop_before])
	_up(g, Vector2(600, 0))
	await frames(2)


# --------------------------------------------------------------- handles
func _handles() -> void:
	print("turn and size handles")
	await _fresh()
	var plank := w.spawn_toy("wood_block", Vector2(0, 0))
	_nail(plank)
	await frames(2)
	var uid := plank.uid
	g.select(uid)
	var hg := g.kit.handle_geo()
	check(not hg.is_empty() and g.kit.handle_at(hg.rot) == "rot" and g.kit.handle_at(hg.size) == "size" and g.kit.handle_at(hg.c) == "",
		"the selected toy gets a ↻ turn knob and a ⤡ size knob")
	g.queue_redraw()
	await get_tree().process_frame
	# ↻ turn it 45°
	var a0 := plank.rotation
	_down(g, hg.rot)
	check(String(g.drag.get("mode", "")) == "handle" and w.grabs.is_empty(), "pressing the knob turns instead of grabbing")
	for k in [0.25, 0.5, 0.75, 1.0]:
		_move(g, hg.c + Vector2.from_angle(a0 - PI * 0.5 + PI * 0.25 * k) * hg.r)
	_up(g, hg.c + Vector2.from_angle(a0 - PI * 0.5 + PI * 0.25) * hg.r)
	await frames(2)
	plank = w.things.get(uid)
	check(absf(angle_difference(plank.rotation, a0 + PI * 0.25)) < 0.02, "dragging the ↻ knob round turns the toy (%.0f°)" % rad_to_deg(plank.rotation - a0))
	# Shift snaps to 15°
	hg = g.kit.handle_geo()
	_down(g, hg.rot)
	g.kit.move_handle(hg.c + Vector2.from_angle(plank.rotation - PI * 0.5 + deg_to_rad(17.0)) * hg.r, true, true)
	g.drag = {}
	check(absf(fmod(rad_to_deg(plank.rotation) + 3600.0, 15.0)) < 0.05 or absf(fmod(rad_to_deg(plank.rotation) + 3600.0, 15.0) - 15.0) < 0.05,
		"with Shift it snaps to 15° steps (%.1f°)" % rad_to_deg(plank.rotation))
	w.apply_command(0, {"cmd": "undo"})
	await frames(2)
	plank = w.things.get(uid)
	check(plank != null and absf(angle_difference(plank.rotation, a0)) < 0.02, "↩️ one undo turns it back (%.0f°)" % (rad_to_deg(plank.rotation - a0) if plank else 999.0))
	# ⤡ make it bigger
	await frames(30)
	hg = g.kit.handle_geo()
	var s0 := plank.size_scale
	_down(g, hg.size)
	var dir: Vector2 = (hg.size - hg.c).normalized()
	for k in [1.1, 1.25, 1.4, 1.5]:
		_move(g, hg.c + dir * hg.r * k)
	_up(g, hg.c + dir * hg.r * 1.5)
	await frames(2)
	plank = w.things.get(uid)
	check(absf(plank.size_scale - s0 * 1.5) < 0.05, "dragging the ⤡ knob out makes it bigger (×%.2f)" % (plank.size_scale / s0))
	w.apply_command(0, {"cmd": "undo"})
	await frames(2)
	plank = w.things.get(uid)
	check(plank != null and absf(plank.size_scale - s0) < 0.01, "↩️ and undo shrinks it back")
	# not shown for other tools, people or held toys
	g.set_tool("erase")
	check(g.kit.handle_geo().is_empty(), "no handles with other tools")
	g.set_tool("grab")
	var guy := w.spawn_fighter("soldier", Vector2(300, 240), "red", "peaceful")
	g.select(guy.uid)
	check(g.kit.handle_geo().is_empty(), "or on a person")
	g.select(-1)


# ----------------------------------------------------------- 👥 together
func _together() -> void:
	print("with a friend")
	await _fresh()
	var hosting := false
	for i in 60:
		if g.start_hosting():
			hosting = true
			break
		await _wait(func(): return false, 1.0)   # (another game hosting on this computer: wait for it)
	check(hosting, "hosting starts")
	if not hosting:
		return
	var cannon := w.spawn_toy("cannon", Vector2(-600, 260))
	var motor := w.spawn_toy("motor", Vector2(-450, 260))
	var plank := w.spawn_toy("wood_block", Vector2(-300, 0))
	_nail(plank)
	var top := w.spawn_toy("wood_block", Vector2(200, -250))
	_nail(top)
	var low := w.spawn_toy("wood_block", Vector2(200, -100))
	var rope := w.add_link("rope", top, low, top.global_position, low.global_position)
	var friend := Game.new()
	add_child(friend)
	friend.begin({"world": "meadow", "mode": "client", "ip": "127.0.0.1"})
	var joined := func(): return friend.net.connected and friend.net.my_id > 0 and friend.world.world_id == "canvas" and friend.world.things.has(cannon.uid) and friend.world.link_view.remote_links.size() == 1
	check(await _wait(joined, 8.0), "a friend joins")
	var fw := friend.world
	# ⚙️ settings both ways
	g.send({"cmd": "setting", "uid": cannon.uid, "k": "ammo", "val": "firework"})
	check(await _wait(func(): return fw.things.has(cannon.uid) and ToyLogic.setting(fw.things[cannon.uid], "ammo") == "firework", 3.0),
		"the host's 🎆 Firework pill shows on the friend's cannon")
	friend.select(motor.uid)
	friend.hud.refresh_selection()
	var turbo := _pill(friend, "power", "turbo")
	check(turbo != null, "the friend sees the motor's pills")
	if turbo:
		turbo.pressed.emit()
	check(await _wait(func(): return ToyLogic.setting(motor, "power") == "turbo", 3.0), "the friend's 🔥 Turbo pill sets the host's motor")
	check(await _wait(func(): return ToyLogic.setting(fw.things[motor.uid], "power") == "turbo" and _lit(_pill(friend, "power", "turbo")), 3.0),
		"and it lights up on the friend's screen")
	friend.send({"cmd": "setting", "uid": motor.uid, "k": "rev", "val": "on"})
	check(await _wait(func(): return ToyLogic.setting(motor, "rev") == "on" and ToyLogic.setting(fw.things[motor.uid], "rev") == "on", 3.0),
		"a friend's ↔ Reverse reaches the host and back")
	friend.send({"cmd": "setting", "uid": motor.uid, "k": "power", "val": "ludicrous"})
	await _wait(func(): return false, 0.3)
	check(ToyLogic.setting(motor, "power") == "turbo", "a made-up setting from a friend is ignored")
	friend.select(-1)
	# ✂️ the friend snips the rope
	var ry: float = (top.global_position.y + low.global_position.y) * 0.5
	friend.set_tool("erase")
	_down(friend, Vector2(165, ry))
	for x in [180.0, 195.0, 205.0, 220.0, 235.0]:
		_move(friend, Vector2(x, ry))
	_up(friend, Vector2(235, ry))
	check(await _wait(func(): return not w.links.has(rope), 3.0), "✂️ a friend's swipe snips the host's rope")
	check(await _wait(func(): return fw.link_view.remote_links.is_empty(), 3.0) and w.things.has(low.uid), "and it's gone on their screen too, the block still there")
	friend.set_tool("grab")
	# 🪄 the friend's wand
	var fid: int = friend.net.my_id
	friend.set_tool("wand")
	_down(friend, Vector2(-450, 150))
	check(await _wait(func(): return w.wands.has(fid) and String(w.wands[fid].mode) == "pull", 3.0), "🪄 a friend's wand swirls on the host")
	_up(friend, Vector2(-450, 150))
	check(await _wait(func(): return not w.wands.has(fid), 3.0), "and stops when they let go")
	friend.set_tool("grab")
	# ↻ the friend turns a toy with the handle
	check(NetClient.needs_reliable({"cmd": "rotate", "uid": 1, "to": 0.5}) and not NetClient.needs_reliable({"cmd": "rotate", "uid": 1, "d": 1.0}),
		"the ↻ handle's turns always reach the host (Q / E's little nudges needn't)")
	friend.select(plank.uid)
	var hg := friend.kit.handle_geo()
	check(not hg.is_empty(), "the friend gets handles on the toy they pick")
	if not hg.is_empty():
		var a0 := plank.rotation
		_down(friend, hg.rot)
		for k in [0.3, 0.6, 1.0]:
			_move(friend, hg.c + Vector2.from_angle(a0 - PI * 0.5 + PI * 0.5 * k) * hg.r)
		_up(friend, hg.c + Vector2.from_angle(a0 - PI * 0.5 + PI * 0.5) * hg.r)
		check(await _wait(func(): return absf(angle_difference(plank.rotation, a0 + PI * 0.5)) < 0.03, 3.0),
			"↻ a friend's turn handle turns the host's toy (%.0f°)" % rad_to_deg(plank.rotation - a0))
		hg = friend.kit.handle_geo()
		var s0 := plank.size_scale
		_down(friend, hg.size)
		var dir: Vector2 = (hg.size - hg.c).normalized()
		_move(friend, hg.c + dir * hg.r * 1.3)
		_up(friend, hg.c + dir * hg.r * 1.4)
		check(await _wait(func(): return absf(plank.size_scale - s0 * 1.4) < 0.06, 3.0), "⤡ and its size handle grows it (×%.2f)" % (plank.size_scale / s0))
	friend.select(-1)
	# 🧊 a friend builds an ice platform
	var np := w.platforms.size()
	friend.platform_style = "ice"
	friend.set_tool("platform")
	_down(friend, Vector2(400, 0))
	_up(friend, Vector2(600, 30))
	check(await _wait(func(): return w.platforms.size() == np + 1 and w.platforms[np].style == "ice", 3.0), "🧊 a friend can build Slippery Ice")
	check(await _wait(func(): return fw.platforms.size() == w.platforms.size(), 3.0), "and sees it")
	friend.set_tool("grab")
	friend.queue_free()
	await _wait(func(): return false, 0.3)
	g.stop_hosting()
