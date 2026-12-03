extends TestBase
## 🎮 Playing a 2D fighter: the play bar (health, armor, weapon, ⏹ Stop and
## 💖 Revive), the aiming help (the reticle, the throw arc that matches where
## a real arrow or grenade lands in any gravity, the reach arc, hit ticks),
## the camera's look-ahead, a gamepad, tough spots (resized, frozen, carried,
## knocked out), no work at all when you aren't playing, and a friend over
## Wi-Fi getting all of it on their own screen.
## godot --headless --path . -- --test=playas

var g: Game


## (frames() waits physics steps here: the playground's clock)
func _init() -> void:
	frames_are_steps = true


func _ready() -> void:
	await get_tree().process_frame
	g = Game.new()
	add_child(g)
	g.begin({"world": "canvas", "mode": "solo"})
	await frames(10)
	await _bar()
	await _bar_sizes()
	await _arcs()
	await _gravities()
	await _reach_and_ticks()
	await _look_ahead()
	await _gamepad()
	await _tough_spots()
	await _asleep()
	g.leave()
	g.queue_free()
	await frames(5)
	await _wifi()
	finish()


# ------------------------------------------------------------------ helpers
func _ground_y(x: float, w: World = null) -> float:
	var ww := w if w else g.world
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, -1500), Vector2(x, 1500), Toy.LAYER_GROUND)
	var hit := ww.get_world_2d().direct_space_state.intersect_ray(q)
	return float(hit.position.y) if not hit.is_empty() else 300.0


func _fresh() -> void:
	g.stop_playing()
	g.select(-1)
	g._pad_aiming = false
	g.world._clear_all()
	g.world.battle_on = false
	g.world.set_gravity("normal")
	g.world.set_speed(1.0)
	await frames(2)


func _spawn(type: String, x: float, team: String) -> Fighter:
	return g.world.spawn_fighter(type, Vector2(x, _ground_y(x) - 70.0), team, "peaceful")


func _key_ev(k: Key) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.physical_keycode = k
	ev.pressed = true
	return ev


func _joy_axis(axis: JoyAxis, v: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.device = 0
	ev.axis = axis
	ev.axis_value = v
	Input.parse_input_event(ev)


func _joy_button(b: JoyButton, down: bool) -> void:
	var ev := InputEventJoypadButton.new()
	ev.device = 0
	ev.button_index = b
	ev.pressed = down
	Input.parse_input_event(ev)


## Moves the mouse to `p` on the game's canvas (the window may be scaled).
func _mouse(p: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = g.get_viewport().get_screen_transform() * p
	ev.global_position = ev.position
	ev.relative = Vector2(10, 0)
	Input.parse_input_event(ev)


## Waits `sec` real seconds (slow motion or not).
func _wait_real(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


## Aims the fighter you play at `target` the way the right stick does (from
## the fighter, so it stays put however the camera moves).
func _aim_at(f: Fighter, target: Vector2) -> void:
	g._pad_aiming = true
	g._pad_aim = target - PlayAim.eye(f)
	g.send(g._aim_fields({"cmd": "input", "move": 0.0}))


## The projectile `kind` (arrow, grenade) fighter `f` just launched.
func _shot_of(f: Fighter, kind: String) -> Toy:
	for t in g.world.toys():
		if String(t.extra.get("proj", "")) == kind and int(t.extra.get("owner", -1)) == f.uid:
			return t
	return null


# ---------------------------------------------------------------- play bar
func _bar() -> void:
	print("🎮 the play bar")
	await _fresh()
	var me := _spawn("soldier", -200, "red")
	_spawn("viking", 300, "blue")
	await frames(40)
	var bar: PlayBar = g.hud.play_bar
	check(bar != null and not bar.visible, "no play bar until you play a fighter")
	g.play_as(me.uid)
	await get_tree().process_frame
	await get_tree().process_frame
	var dock_panel: Control = g.hud.dock.get_parent()
	check(bar.visible and bar.stop_b.is_visible_in_tree() and not bar.revive_b.visible and bar.get_index() == dock_panel.get_index() - 1,
		"🎮 playing a fighter, the play bar shows just above the tool dock, with ⏹ Stop")
	check(bar.hp.frac > 0.99 and bar.hp.text.contains("%d" % int(me.hp)) and bar.gear.text.contains("⛑️") and bar.weapon_l.text == "🔫",
		"with full ❤️ health, the soldier's ⛑️ helmet and its 🔫 (%s · %s · %s)" % [bar.hp.text, bar.gear.text, bar.weapon_l.text])
	me.hurt(40.0)
	await get_tree().process_frame
	check(absf(bar.hp.frac - me.hp / me.max_hp) < 0.01 and bar.hp.text.contains("%d" % ceili(me.hp)),
		"the ❤️ bar goes down as it gets hurt (%s, %.2f)" % [bar.hp.text, bar.hp.frac])
	_aim_at(me, Vector2(300, me.center().y))
	g.send(g._aim_fields({"cmd": "input", "move": 0.0, "attack": true}))
	await frames(2)
	g.send({"cmd": "input", "move": 0.0, "attack": false})
	await get_tree().process_frame
	check(me.cool > 0.0 and bar.ready_m.frac < 0.95, "attacking empties the weapon meter (%.2f full)" % bar.ready_m.frac)
	await wait_steps_for(func(): return me.cool <= 0.0, 2.0)
	await get_tree().process_frame
	check(bar.ready_m.frac > 0.99 and bar.ready_m.text == "Ready!", "and it fills up again when the weapon's ready (%s)" % bar.ready_m.text)
	# a machine gun reloading
	var gun := _spawn("gunner", 0, "red")
	await frames(30)
	g.play_as(gun.uid)
	gun.ammo = 1
	_aim_at(gun, Vector2(300, gun.center().y))
	g.send(g._aim_fields({"cmd": "input", "move": 0.0, "attack": true}))
	await frames(2)
	g.send({"cmd": "input", "move": 0.0, "attack": false})
	await get_tree().process_frame
	check(gun.reload_t > 0.0 and bar.ready_m.text == "🔄" and bar.ready_m.frac < 0.5 and bar.weapon_l.text == "🔫",
		"a machine gun out of bullets shows 🔄 reloading (%s, %.2f)" % [bar.ready_m.text, bar.ready_m.frac])
	await wait_steps_for(func(): return gun.reload_t <= 0.0, 3.0)
	await get_tree().process_frame
	check(bar.ready_m.text == str(gun.ammo) and bar.ready_m.frac > 0.99, "then how many shots it has left (%s)" % bar.ready_m.text)
	g.play_as(me.uid)
	gun.queue_free()
	g.world.remove(gun.uid, false)
	await frames(2)
	# ⏹ Stop and Esc
	bar.stop_b.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	check(g.playing_uid < 0 and not bar.visible and me.player_id < 0,
		"⏹ Stop on the bar stops playing (and the bar goes) (%d, %s, %d)" % [g.playing_uid, bar.visible, me.player_id])
	g.play_as(me.uid)
	await get_tree().process_frame
	g._unhandled_input(_key_ev(KEY_ESCAPE))
	await get_tree().process_frame
	check(g.playing_uid < 0 and not bar.visible, "so does Esc")
	# 💖 knocked out with nobody to jump to: Revive [R]
	g.play_as(me.uid)
	await frames(2)
	me.hurt(99999.0)
	await frames(10)
	await get_tree().process_frame
	check(g.playing_uid == me.uid and bar.visible and bar.revive_b.visible and bar.stop_b.visible and bar.hp.frac == 0.0,
		"knocked out with nobody left on your team: the bar shows 💖 Revive (and ⏹ Stop)")
	g._unhandled_input(_key_ev(KEY_R))
	await frames(10)
	await get_tree().process_frame
	check(me.alive() and g._playing_fighter() and not bar.revive_b.visible and bar.hp.frac > 0.99, "R gets you back up")
	me.hurt(99999.0)
	await frames(10)
	await get_tree().process_frame
	bar.revive_b.pressed.emit()
	await frames(10)
	check(me.alive() and g._playing_fighter(), "and so does 💖 Revive on the bar")
	g.stop_playing()


## 🔍 Tidy at every size: on the screen, above the dock, and short words when tight.
func _bar_sizes() -> void:
	print("🔍 the play bar at every size")
	await _fresh()
	var me := _spawn("knight", 0, "red")
	await frames(30)
	g.play_as(me.uid)
	me.hurt(99999.0)     # (the widest bar: 💖 Revive too)
	await frames(10)
	var bar: PlayBar = g.hud.play_bar
	var dock_panel: Control = g.hud.dock.get_parent()
	var ok := true
	var says := ""
	for sc: Array in Settings.UI_SCALES + [[1.6, "Huger"]]:
		get_tree().root.content_scale_factor = float(sc[0])
		for i in 4:
			await get_tree().process_frame
		var room: float = g.hud.root.size.x
		var r := bar.get_global_rect()
		var d := dock_panel.get_global_rect()
		var fits := r.position.x >= 0.0 and r.end.x <= room + 0.5 and r.end.y <= d.position.y + 0.5 and bar.revive_b.is_visible_in_tree()
		says += " %s %.0f/%.0f%s" % [sc[1], r.size.x, room, " (short)" if bar._short else ""]
		ok = ok and fits
	get_tree().root.content_scale_factor = Settings.ui_scale
	for i in 3:
		await get_tree().process_frame
	check(ok, "the play bar fits the screen above the dock at every size (px wide / there:%s)" % says)
	check(not bar._short and bar.name_l.visible, "and at the usual size it has room for the name and key hints")
	g.stop_playing()


# ---------------------------------------------------------------- throw arcs
## Fires fighter `me`'s lobbed weapon at `target` and checks the dotted arc
## against the real shot: it leaves from the same spot at the same angle
## (give or take the weapon's wobble), flies along the same path, and lands
## where the arc says. `what` names the case.
func _shoot_and_compare(me: Fighter, target: Vector2, wt: String, what: String, on_target := true) -> void:
	await wait_steps_for(func(): return me.cool <= 0.0, 3.0)
	_aim_at(me, target)
	await frames(4)
	var gv: Vector2 = g.world.gravity_vec()
	var a := PlayAim.arc(me, target, wt)
	var land: Vector2 = a.hit
	# (the arc ends at the shot's middle as it touches down: its bottom's on the spot)
	var want := target - gv.normalized() * PlayAim.shot_r(wt)
	if on_target:
		check(land.is_finite() and land.distance_to(want) < 12.0,
			"%s: the dotted arc lands where you aim (%.1f px off)" % [what, land.distance_to(want) if land.is_finite() else INF])
	var from := PlayAim.launch_point(me, a.ang, wt)
	var kind := "arrow" if wt == "bow" else "grenade"
	var born: Array = []
	var on_new := func(n: Node) -> void:
		if n is Toy:
			born.append([n, (n as Toy).global_position])
	g.world.bodies.child_entered_tree.connect(on_new)
	g.send(g._aim_fields({"cmd": "input", "move": 0.0, "attack": true}))
	var t: Toy = null
	var p0 := Vector2.ZERO
	for i in 6:
		await get_tree().physics_frame
		for e: Array in born:
			var n: Node = e[0]
			if is_instance_valid(n) and String((n as Toy).extra.get("proj", "")) == kind and int((n as Toy).extra.get("owner", -1)) == me.uid:
				t = n
				p0 = e[1]
		if t:
			break
	g.world.bodies.child_entered_tree.disconnect(on_new)
	g.send({"cmd": "input", "move": 0.0, "attack": false})
	if t == null:
		check(false, "%s: the %s flies" % [what, kind])
		return
	# the angle it really set off at (the weapon's wobble and all), from its
	# speed after the first step (the air and gravity have had one go at it)
	var dt := 1.0 / Engine.physics_ticks_per_second
	var k := 1.0 - dt * (PlayAim.TOY_DAMP + float(ProjectSettings.get_setting("physics/2d/default_linear_damp", 0.1)))
	var v0 := (t.linear_velocity - gv * dt) / k
	var a0 := v0.angle()
	var wobble := float(me._wdef().get("spread", 0.03)) + 0.002
	check(p0.distance_to(from) < 0.5 and absf(angle_difference(a0, a.ang)) <= wobble and absf(v0.length() - PlayAim.lob_speed(wt)) < 1.0,
		"%s: it sets off from where the arc starts (%.2f px), at the arc's angle (%.3f, wobble %.3f) and speed (%.0f)"
		% [what, p0.distance_to(from), absf(angle_difference(a0, a.ang)), wobble, v0.length()])
	var pred := PlayAim.path(p0, a0, PlayAim.lob_speed(wt), gv, 3.0)
	var ghost := _arc_from(me, p0, a0, wt, t)
	var worst := 0.0
	var landed := Vector2.INF
	var stuck := Vector2.INF
	var prev := p0
	var steps := 0
	var space := g.world.get_world_2d().direct_space_state
	var skip: Array = Combat.bodies_of(me) + [t.get_rid()]
	var tips0 := _tips(t, p0)
	var after := 0
	for i in range(1, 400):
		if not is_instance_valid(t) or t.is_queued_for_deletion():
			break
		var tips := _tips(t, t.global_position)
		if kind == "arrow" and not landed.is_finite():
			# where it strikes: the first thing the front corners of its tip went into since the last step
			var best := INF
			for c in 2:
				var r := space.intersect_ray(PhysicsRayQueryParameters2D.create(tips0[c], tips[c], Combat.MASK_ALL, skip))
				if not r.is_empty() and tips0[c].distance_to(r.position) < best:
					best = tips0[c].distance_to(r.position)
					landed = r.position
		tips0 = tips
		if String(t.extra.get("proj", "")) == "stuck":
			stuck = tips[2]
			break
		if landed.is_finite():
			# (an arrow that's struck: wait for it to stick, or skid to a stop)
			after += 1
			if after > 90:
				break
			await get_tree().physics_frame
			continue
		var dev := t.global_position.distance_to(pred[i]) if i < pred.size() else INF
		if dev > 2.0 and kind == "grenade":
			landed = prev       # (it touched down between the steps)
			break
		if i < pred.size() and (not ghost.is_finite() or pred[i].distance_to(ghost) > 40.0):
			worst = maxf(worst, dev)     # (in the air: the last bit, as it touches down, is the landing)
			steps += 1
		prev = t.global_position
		await get_tree().physics_frame
	if on_target or steps > 10:
		check(steps > 10 and worst < 0.5, "%s: and flies right along the arc (%d steps, %.2f px off at most)" % [what, steps, worst])
	check(landed.is_finite() and ghost.is_finite() and landed.distance_to(ghost) < (8.0 if kind == "grenade" else 6.0),
		"%s: and lands where the arc says (%.1f px off)" % [what, landed.distance_to(ghost) if landed.is_finite() and ghost.is_finite() else INF])
	if kind == "arrow" and stuck.is_finite() and ghost.is_finite():
		# (it digs in and skids a little before it sticks; a shot that only grazes
		# the ground doesn't stick and skids on: ToyLogic.impact)
		check(stuck.distance_to(ghost) < 30.0, "%s: and sticks in close by (%.1f px on)" % [what, stuck.distance_to(ghost)])
	elif kind == "arrow":
		print("    (%s: it grazed the ground and skidded on)" % what)


## An arrow's two front corners (at `p`, the way it's pointing) and its tip.
func _tips(t: Toy, p: Vector2) -> Array:
	var d := Vector2.from_angle(t.rotation)
	var tip := p + d * 18.0
	var n := d.orthogonal() * PlayAim.ARROW_R
	return [tip + n, tip - n, tip]


## Where the arc says a shot thrown from `p0` at `ang` lands (PlayAim.arc's
## way: the same path, stopped where it touches something but `shot`).
func _arc_from(me: Fighter, p0: Vector2, ang: float, wt: String, shot: Toy) -> Vector2:
	var pts := PlayAim.path(p0, ang, PlayAim.lob_speed(wt), g.world.gravity_vec(), 3.0, 3)
	var space := g.world.get_world_2d().direct_space_state
	var skip: Array = Combat.bodies_of(me) + [shot.get_rid()]     # (not the shot itself, flying along it)
	for i in range(1, pts.size()):
		var hit: Vector2 = PlayAim.touch(space, pts[i - 1], pts[i], skip, wt)
		if hit.is_finite():
			return hit
	return Vector2.INF


func _arcs() -> void:
	print("🏹 💣 the throw arc")
	for c: Array in [["archer", "bow", 260.0], ["grenadier", "throw", 230.0]]:
		await _fresh()
		var me := _spawn(String(c[0]), -250, "red")
		await frames(60)
		g.play_as(me.uid)
		var tx := -250.0 + float(c[2])
		var target := Vector2(tx, _ground_y(tx))
		await _shoot_and_compare(me, target, String(c[1]), "%s, normal gravity" % c[0])
		# the overlay draws that arc (what last_arc holds) while you aim
		_aim_at(me, target)
		await frames(3)
		await get_tree().process_frame
		var la: Dictionary = g.aim.last_arc
		check(not la.is_empty() and (la.pts as PackedVector2Array).size() > 5, "%s: the dotted arc is drawn while you aim" % c[0])
		# 🌙 Moon gravity: further and floatier, still right
		g.world.set_gravity("moon")
		await frames(30)
		var mt := Vector2(tx + 150.0, _ground_y(tx + 150.0))
		await _shoot_and_compare(me, mt, String(c[1]), "%s, 🌙 Moon gravity" % c[0])
		g.world.set_gravity("normal")
	g.stop_playing()


## 🙃 Upside Down: things fall up. A fighter standing on the ceiling lobs up at it.
func _gravities() -> void:
	print("🙃 the throw arc upside down")
	await _fresh()
	var ceil_y := -300.0
	g.world.apply_command(0, {"cmd": "platform", "x0": -700, "y0": ceil_y - 40.0, "x1": 700, "y1": ceil_y, "style": "concrete"})
	g.world.set_gravity("flip")
	var me := g.world.spawn_fighter("archer", Vector2(-250, ceil_y + 80.0), "red", "peaceful")
	await frames(120)
	g.play_as(me.uid)
	await frames(5)
	check(me.state == "stand", "an archer stands on the ceiling upside down (%s)" % me.state)
	if me.state == "stand":
		await _shoot_and_compare(me, Vector2(20, ceil_y), "bow", "archer, 🙃 Upside Down")
	# a grenade too
	var gr := g.world.spawn_fighter("grenadier", Vector2(150, ceil_y + 80.0), "red", "peaceful")
	await frames(120)
	g.play_as(gr.uid)
	await frames(5)
	if gr.state == "stand":
		# (a fighter pressed against the ceiling has its throwing hand in it: World.spawn_toy
		# bumps the grenade out of the ceiling first, and the arc shows that too)
		await _shoot_and_compare(gr, Vector2(380, ceil_y), "throw", "grenadier, 🙃 Upside Down", false)
	# a grenade lobbed up at the ceiling from out in the open
	var gv := g.world.gravity_vec()
	# (well away from the two fighters up there, and the grenadier's own throw
	# goes past it: Combat.launch)
	var p0 := Vector2(-650, ceil_y + 260.0)
	# (aimed the way PlayAim.lob_angle does: then nudged for the air slowing it)
	var spot := Vector2(-420, ceil_y + PlayAim.GRENADE_R)
	var aim_pt := spot
	var lob := 0.0
	for i in 3:
		lob = PlayAim.ballistic(p0, aim_pt, PlayAim.lob_speed("throw"), gv)
		var cross := PlayAim.crossing(p0, lob, PlayAim.lob_speed("throw"), gv, spot)
		if not cross.is_finite():
			break
		aim_pt += spot - cross
	var pred := PlayAim.path(p0, lob, PlayAim.lob_speed("throw"), gv, 2.0)
	var space := g.world.get_world_2d().direct_space_state
	var ghost := Vector2.INF
	for i in range(1, pred.size()):
		ghost = PlayAim.touch(space, pred[i - 1], pred[i], Combat.bodies_of(gr), "throw")
		if ghost.is_finite():
			break
	Combat.launch(g.world, gr, "grenade", p0, lob, PlayAim.lob_speed("throw"))
	var t: Toy = null
	for o in g.world.toys():
		if o.id == "grenade" and o.global_position == p0:
			t = o
	var worst := 0.0
	var top := INF
	for i in range(1, 200):
		await get_tree().physics_frame
		if t == null or not is_instance_valid(t):
			break
		if pred[i].distance_to(ghost) > 40.0:
			worst = maxf(worst, t.global_position.distance_to(pred[i]))
		top = minf(top, t.global_position.distance_to(ghost))
		if i > 2 and t.global_position.distance_to(pred[i]) > 3.0:
			break
	check(t != null and worst < 0.5 and top < 6.0 and ghost.distance_to(spot) < 12.0,
		"💣 🙃 a grenade lobbed up at the ceiling flies along its arc (%.2f px) and lands on it (%.1f px), where it was aimed (%.1f px)" % [worst, top, ghost.distance_to(spot)])
	# 🌌 Zero-G: a straight line (only the air slows it)
	g.world.set_gravity("zero")
	var ang := PlayAim.lob_angle(gr, gr.center() + Vector2(300, -100), "throw")
	var lp := PlayAim.launch_point(gr, ang, "throw")
	check(absf(angle_difference(ang, (gr.center() + Vector2(300, -100) - lp).angle())) < 0.01, "🌌 in Zero-G it throws straight at where you aim")
	g.world.set_gravity("normal")
	g.stop_playing()


# ------------------------------------------------------ reach arc, hit ticks
func _reach_and_ticks() -> void:
	print("🗡️ the reach arc and ✨ hit ticks")
	await _fresh()
	var me := _spawn("knight", 0, "red")
	var near := _spawn("viking", 64.0 + 10.0, "blue")
	var far := _spawn("viking", -(64.0 + 75.0), "blue")
	await frames(60)
	g.play_as(me.uid)
	var r := PlayAim.reach(me)
	check(absf(r - 64.0 * me.size) < 0.01, "a sword reaches %.0f px (the arc shows it)" % r)
	g.aim.marks.clear()
	# swing at the one just inside the reach
	var hp_near := near.hp
	var hp_far := far.hp
	_aim_at(me, near.center())
	await frames(3)
	g.send(g._aim_fields({"cmd": "input", "move": 0.0, "attack": true}))
	await frames(int(me._swing_time() * 120.0) + 6)
	g.send({"cmd": "input", "move": 0.0, "attack": false})
	check(near.hp < hp_near, "a foe inside the reach arc gets hit (%.0f → %.0f)" % [hp_near, near.hp])
	check(not g.aim.marks.is_empty(), "✨ and a hit tick shows where it landed (%d)" % g.aim.marks.size())
	# and one outside it doesn't
	await wait_steps_for(func(): return me.cool <= 0.0, 2.0)
	_aim_at(me, far.center())
	await frames(3)
	g.send(g._aim_fields({"cmd": "input", "move": 0.0, "attack": true}))
	await frames(int(me._swing_time() * 120.0) + 6)
	g.send({"cmd": "input", "move": 0.0, "attack": false})
	check(far.hp == hp_far and me.facing < 0.0, "one past the end of the reach arc doesn't (%.0f px away)" % absf(far.center().x - me.center().x))
	# only your own hits tick
	g.aim.marks.clear()
	far.hurt(10.0, Vector2.ZERO, near)
	check(g.aim.marks.is_empty(), "somebody else's hit doesn't tick on your screen")
	near.hurt(10.0, Vector2.ZERO, me)
	check(g.aim.marks.size() == 1, "yours does (bullets, arrows and blows all go through here)")
	# your grenade's boom counts as yours too
	g.aim.marks.clear()
	var gren := g.world.spawn_toy("grenade", near.center() + Vector2(0, -30))
	gren.extra.owner = me.uid
	WorldBattle.boom_begin(g.world, gren)
	Combat.blast(g.world, near.center(), 120.0, 300.0, 10.0)
	check(g.aim.marks.size() >= 1, "and so does a boom from your grenade (%d)" % g.aim.marks.size())
	g.stop_playing()


# ------------------------------------------------------------- look-ahead
func _look_ahead() -> void:
	print("📷 the camera looks ahead")
	await _fresh()
	var me := _spawn("soldier", 0, "red")
	await frames(40)
	g.play_as(me.uid)
	var vp := g.get_viewport_rect().size
	var most := minf(vp.x, vp.y) * Game.LOOK_MOST / g.cam.zoom.x
	_mouse(Vector2(vp.x * 0.95, vp.y * 0.5))
	await _wait_real(1.6)
	var lk := g.cam.look()
	check(lk.x > 60.0 and absf(lk.y) < 10.0 and lk.length() <= most + 0.5,
		"🎮 the camera looks ahead toward the mouse (%.0f px, at most %.0f)" % [lk.x, most])
	await _wait_real(2.0)
	var a := g.cam.look()
	for i in 10:
		await get_tree().process_frame
	var b := g.cam.look()
	check(a.distance_to(b) < 0.05 and b == g.cam.look_ahead, "and once the mouse is still it settles (%.3f px in 10 frames)" % a.distance_to(b))
	# 🐢 slow motion: just as smooth (real time)
	g.send({"cmd": "speed", "v": 0.3})
	_mouse(Vector2(vp.x * 0.05, vp.y * 0.5))
	await _wait_real(1.6)
	var c := g.cam.look()
	check(c.x < -60.0, "in 🐢 slow motion it turns round just as quickly (real time: %.0f px)" % c.x)
	g.send({"cmd": "speed", "v": 1.0})
	_mouse(vp * 0.5)
	await _wait_real(2.5)
	check(g.cam.look().length() < 2.0, "the mouse back in the middle: it comes back (%.1f px)" % g.cam.look().length())
	# ⏹ Stop: the view stays exactly where it is
	_mouse(Vector2(vp.x * 0.95, vp.y * 0.5))
	await _wait_real(1.0)
	var before := g.cam.center()
	g.stop_playing()
	await get_tree().process_frame
	await get_tree().process_frame
	check(g.cam.center().distance_to(before) < 1.0 and g.cam.look() == Vector2.ZERO, "⏹ Stop keeps the view where it is (no jump: %.1f px, %s)" % [g.cam.center().distance_to(before), g.cam.look()])


# ------------------------------------------------------------------ gamepad
func _gamepad() -> void:
	print("🎮 a gamepad")
	await _fresh()
	var me := _spawn("soldier", -200, "red")
	_spawn("viking", 300, "blue")
	await frames(40)
	g.play_as(me.uid)
	var x0 := me.center().x
	_joy_axis(JOY_AXIS_LEFT_X, 1.0)
	await frames(60)
	check(g.hud.pad_move == 1.0 and me.move_input == 1.0 and me.center().x > x0 + 30.0,
		"the left stick walks (%.0f px)" % (me.center().x - x0))
	_joy_axis(JOY_AXIS_LEFT_X, 0.1)     # (a drifting stick)
	await frames(20)
	check(g.hud.pad_move == 0.0 and me.move_input == 0.0, "let go (or just drifting), it stops")
	_joy_axis(JOY_AXIS_RIGHT_X, -0.75)
	_joy_axis(JOY_AXIS_RIGHT_Y, -0.75)
	await frames(10)
	check(g._pad_aiming and me.has_meta("aim_rel") and absf(angle_difference(me.aim, Vector2(-1, -1).angle())) < 0.05 and me.facing < 0.0,
		"the right stick aims (up and back: %.2f rad)" % me.aim)
	check(g.aim_point().distance_to(PlayAim.eye(me) + g._pad_aim) < 0.01, "and the reticle's there")
	# (let go, a stick springs back to the middle the way it went)
	_joy_axis(JOY_AXIS_RIGHT_X, -0.3)
	_joy_axis(JOY_AXIS_RIGHT_Y, -0.3)
	_joy_axis(JOY_AXIS_RIGHT_X, -0.05)
	_joy_axis(JOY_AXIS_RIGHT_Y, -0.05)
	_joy_axis(JOY_AXIS_RIGHT_X, 0.0)
	_joy_axis(JOY_AXIS_RIGHT_Y, 0.0)
	await frames(10)
	check(absf(angle_difference(me.aim, Vector2(-1, -1).angle())) < 0.05, "let go, it stays aimed")
	_joy_axis(JOY_AXIS_RIGHT_X, 1.0)
	await frames(6)
	_joy_axis(JOY_AXIS_RIGHT_X, 0.0)
	await wait_steps_for(func(): return me.cool <= 0.0, 2.0)
	_joy_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await frames(3)
	check(me.want_attack and me.cool > 0.0 and me.facing > 0.0, "RT attacks")
	_joy_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await frames(3)
	check(not me.want_attack, "and let go, it stops")
	_joy_button(JOY_BUTTON_RIGHT_SHOULDER, true)
	await frames(3)
	var rb := me.want_attack
	_joy_button(JOY_BUTTON_RIGHT_SHOULDER, false)
	await frames(3)
	check(rb and not me.want_attack, "so does RB")
	await wait_steps_for(func(): return me.grounded, 2.0)
	var y0 := me.center().y
	_joy_button(JOY_BUTTON_A, true)
	await frames(10)
	_joy_button(JOY_BUTTON_A, false)
	check(me.center().y < y0 - 15.0, "A jumps (%.0f px up)" % (y0 - me.center().y))
	await frames(60)
	_mouse(Vector2(300, 300))
	await frames(10)
	check(not g._pad_aiming and not me.has_meta("aim_rel"), "move the mouse and it aims again")
	_joy_button(JOY_BUTTON_BACK, true)
	await frames(2)
	_joy_button(JOY_BUTTON_BACK, false)
	await frames(2)
	check(g.playing_uid < 0 and me.player_id < 0, "⧉ Back stops playing")
	g.select(me.uid)
	_joy_button(JOY_BUTTON_START, true)
	await frames(2)
	_joy_button(JOY_BUTTON_START, false)
	await frames(2)
	check(g.playing_uid == me.uid and me.player_id >= 0, "☰ Start plays the one you picked")
	me.hurt(99999.0)
	await frames(10)
	_joy_button(JOY_BUTTON_Y, true)
	await frames(10)
	_joy_button(JOY_BUTTON_Y, false)
	check(me.alive() and g._playing_fighter(), "knocked out, Y gets you back up 💖")
	# a pterodactyl flies up with the left stick
	var pt := g.world.spawn_fighter("ptero", Vector2(0, _ground_y(0) - 300.0), "red", "peaceful")
	await frames(20)
	if pt:
		g.play_as(pt.uid)
		await frames(20)
		var py := pt.center().y
		_joy_axis(JOY_AXIS_LEFT_Y, -1.0)
		await frames(60)
		check(pt.fly_input > 0.9 and pt.center().y < py - 40.0, "🦅 a pterodactyl flies up with the left stick (%.0f px)" % (py - pt.center().y))
		_joy_axis(JOY_AXIS_LEFT_Y, 0.0)
		await frames(5)
		check(pt.fly_input == 0.0, "and hovers when it's let go")
	g.stop_playing()


# -------------------------------------------------------------- tough spots
## Resized, frozen, carried off, knocked out: the bar and the aiming help
## keep going (or step aside) without a hitch.
func _tough_spots() -> void:
	print("🧊 resized, frozen, carried, knocked out")
	await _fresh()
	var me := _spawn("archer", -200, "red")
	_spawn("viking", 300, "blue")
	await frames(40)
	g.play_as(me.uid)
	var uid := me.uid
	var target := Vector2(50, _ground_y(50))
	_aim_at(me, target)
	await frames(3)
	g._resize(me, true)
	for i in 4:
		await get_tree().process_frame
	await frames(30)
	var big: Fighter = g.played_fighter()
	_aim_at(big, target)
	await frames(3)
	await get_tree().process_frame
	var la: Dictionary = g.aim.last_arc
	check(big != null and big.uid == uid and big != me and g.hud.play_bar.visible and not la.is_empty()
		and (la.pts as PackedVector2Array)[0].distance_to(PlayAim.launch_point(big, float(la.ang), "bow")) < 1.0,
		"🔍 made bigger, it's still yours: the bar stays and the arc starts from its new bow")
	big.set_frozen(1.0)
	await frames(3)
	await get_tree().process_frame
	g.send(g._aim_fields({"cmd": "input", "move": 0.0, "attack": true}))
	await frames(10)
	g.send({"cmd": "input", "move": 0.0, "attack": false})
	check(g.hud.play_bar.visible and g.aim.last_arc.is_empty() and _shot_of(big, "arrow") == null, "🧊 frozen: no arc and no shooting, the bar stays")
	await wait_steps_for(func(): return big.frozen_t <= 0.0, 3.0)
	await frames(60)
	var pt := g.world.spawn_fighter("ptero", big.center() + Vector2(0, -120), "wild", "peaceful")
	await frames(2)
	if pt:
		FighterAI.snatch(pt, big)
		await frames(20)
		await get_tree().process_frame
		check(g.hud.play_bar.visible and g.aim.last_arc.is_empty() and g.playing_uid == uid, "🦅 carried off by a pterodactyl: the bar stays, no arc")
		pt.queue_free()
		g.world.remove(pt.uid, false)
	await frames(120)
	big.hurt(99999.0)
	await frames(10)
	await get_tree().process_frame
	check(g.hud.play_bar.revive_b.visible and g.aim.last_arc.is_empty(), "💫 knocked out: no reticle or arc, 💖 Revive on the bar")
	g.revive_played()
	await frames(5)
	g.stop_playing()


## ⏹ Not playing: the aiming help sleeps, the bar's hidden, the camera's back to normal.
func _asleep() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	check(not g.aim.is_processing() and not g.aim.visible and not g.hud.play_bar.visible and g.cam.look_ahead == Vector2.ZERO and g.cam.look() == Vector2.ZERO,
		"not playing, the aiming help does no work at all and the bar's hidden")


# ------------------------------------------------------------------- Wi-Fi
func _wifi() -> void:
	print("👥 a friend plays a fighter")
	var host := Game.new()
	add_child(host)
	host.begin({"world": "canvas", "mode": "host"})
	if host.net == null:
		print("  (couldn't host: another game has the port right now; skipped)")
		host.queue_free()
		return
	var hw := host.world
	var me := hw.spawn_fighter("archer", Vector2(-250, _ground_y(-250, hw) - 70.0), "red", "peaceful")
	var foe := hw.spawn_fighter("viking", Vector2(250, _ground_y(250, hw) - 70.0), "blue", "peaceful")
	var friend := Game.new()
	add_child(friend)
	friend.begin({"world": "meadow", "mode": "client", "ip": "127.0.0.1"})
	var joined := await wait_real_for(func(): return friend.net.connected and friend.net.my_id > 0 and friend.world.things.has(me.uid), 6.0)
	check(joined, "a friend joins")
	if joined:
		friend.play_as(me.uid)
		var mine := await wait_real_for(func(): return me.player_id == friend.net.my_id, 3.0)
		await wait_real_for(func(): return false, 0.3)
		check(mine and friend.hud.play_bar.visible and friend.aim.visible and friend.aim.is_processing() and not host.hud.play_bar.visible,
			"the friend playing a fighter gets the play bar and the aiming help on their screen (not the host)")
		me.hp = 45.0
		check(await wait_real_for(func(): return absf(friend.hud.play_bar.hp.frac - 45.0 / me.max_hp) < 0.02, 2.0),
			"their ❤️ bar follows the fighter's health")
		# aiming with their gamepad goes through the input command
		var ev := InputEventJoypadMotion.new()
		ev.axis = JOY_AXIS_RIGHT_X
		ev.axis_value = 1.0
		friend._pad_event(ev)
		ev = InputEventJoypadMotion.new()
		ev.axis = JOY_AXIS_RIGHT_Y
		ev.axis_value = -0.3
		friend._pad_event(ev)
		check(await wait_real_for(func(): return me.has_meta("aim_rel") and me.facing > 0.0, 2.0), "their right stick aims the fighter on the host")
		await wait_real_for(func(): return false, 0.4)
		check(friend.cam.look().x > 30.0, "and their camera looks ahead that way (%.0f px)" % friend.cam.look().x)
		await get_tree().process_frame
		var la: Dictionary = friend.aim.last_arc
		check(not la.is_empty() and (la.pts as PackedVector2Array).size() > 5, "they see the dotted arc for their bow")
		ev = InputEventJoypadMotion.new()
		ev.axis = JOY_AXIS_TRIGGER_RIGHT
		ev.axis_value = 1.0
		friend._pad_event(ev)
		check(await wait_real_for(func(): return me.cool > 0.0, 2.0), "their RT shoots (through the input command)")
		ev.axis_value = 0.0
		friend._pad_event(ev)
		check(await wait_real_for(func(): return friend.hud.play_bar.ready_m.frac < 0.9, 2.0), "and their weapon meter empties, then...")
		check(await wait_real_for(func(): return friend.hud.play_bar.ready_m.frac > 0.99, 3.0), "...fills up again")
		host.aim.marks.clear()
		foe.hurt(5.0, Vector2.ZERO, me)
		check(await wait_real_for(func(): return friend.aim.marks.size() > 0, 2.0) and host.aim.marks.is_empty(),
			"their hit ticks show on their screen, not the host's")
		friend.stop_playing()
		check(await wait_real_for(func(): return me.player_id < 0 and not me.has_meta("aim_rel"), 2.0) and not friend.hud.play_bar.visible,
			"⏹ Stop hands it back")
	friend.leave()
	friend.queue_free()
	host.leave()
	host.queue_free()
	await frames(5)
