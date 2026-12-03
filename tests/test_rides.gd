extends TestBase
## 🪑 Ride Seats and driving the rides: a Wiggly and a fighter buckle in
## (dropped by a seat, or put down there) and stay in through bumps and a
## flip; ⏏️ Hop off, a big crash and a knock-out let them out; every ride
## drives with A/D and boosts with W; H honks; F fires a wired cannon; a
## fighter on its own drives at its enemy; saving, loading and undo keep who's
## in which seat; a 📦 build keeps its seat (and its rider); and a friend
## over Wi-Fi drives too.
## godot --headless --path . -- --test=rides

var g: Game
var fxs: Array = []


## (frames() waits physics steps here: the playground's clock)
func _init() -> void:
	frames_are_steps = true


func _ready() -> void:
	await get_tree().process_frame
	g = Game.new()
	add_child(g)
	g.begin({"world": "canvas", "mode": "solo"})
	g.world.fx.connect(func(n: String, a: Dictionary) -> void: fxs.append([n, String(a.get("k", ""))]))
	await frames(10)
	await _buckle()
	await _flip()
	await _out()
	await _drive_each()
	await _honk_and_fire()
	await _ai_driver()
	await _save_undo()
	await _builds()
	await _no_cost()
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
	g.world._clear_all()
	g.world.battle_on = false
	g.world.set_gravity("normal")
	g.world.set_speed(1.0)
	fxs.clear()
	await frames(2)


func _key_ev(k: Key, down := true) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.physical_keycode = k
	ev.pressed = down
	return ev


## Holds key `k` down (or lets go): the game hears it, and Input knows it's held.
func _hold(k: Key, down: bool) -> void:
	Input.parse_input_event(_key_ev(k, down))
	await get_tree().process_frame
	await frames(1)


func _seated(r, s) -> bool:
	return Seats.seat_of(g.world, r) == s and s != null


func _fighter_at(type: String, x: float, team := "red", pers := "peaceful") -> Fighter:
	return g.world.spawn_fighter(type, Vector2(x, _ground_y(x) - 70.0), team, pers)


func _ride(id: String, x: float, dy := -60.0) -> Toy:
	return g.world.spawn(id, Vector2(x, _ground_y(x) + dy)) as Toy


func _saw(k: String) -> bool:
	return fxs.any(func(e: Array) -> bool: return e[0] == "ride" and e[1] == k)


# ------------------------------------------------------------------ in
func _buckle() -> void:
	print("🪑 buckling in")
	await _fresh()
	var w := g.world
	var seat := w.spawn_toy("seat", Vector2(-300, _ground_y(-300) - 20.0))
	var wg := w.spawn_wiggly("bloop", Vector2(-200, _ground_y(-200) - 60.0))
	await frames(30)
	# drop the Wiggly by the seat
	wg.teleport(Seats.rider_at(seat, wg) + Vector2(14, -20))
	w.apply_command(0, {"cmd": "grab", "uid": wg.uid, "x": wg.com.x, "y": wg.com.y})
	await frames(2)
	w.apply_command(0, {"cmd": "release"})
	check(_seated(wg, seat) and int(seat.extra.get("rider", 0)) == wg.uid, "a Wiggly dropped by a 🪑 Ride Seat buckles in")
	check(wg.points.all(func(p): return p.collision_layer == 0 and p.collision_mask == 0), "(its jelly bumps into nothing while it rides)")
	check(_saw("buckle"), "Click! (the buckle effect)")
	# a fighter put down right by a go-kart's seat
	var kart := _ride("go_kart", 200.0)
	await frames(60)
	var at := Seats.spot(kart) + Seats.up_of(kart) * 9.0   # (where a person's middle goes in its seat)
	w.apply_command(0, {"cmd": "spawn", "id": "f:viking", "x": at.x + 10.0, "y": at.y - 10.0, "team": "red"})
	var f: Fighter = null
	for o in w.fighters():
		if o.type == "viking":
			f = o
	check(f != null and f.ride_seat == kart.uid and _seated(f, kart), "a fighter put down by a go-kart sits in its seat")
	await frames(120)
	check(f != null and _seated(f, kart) and f.state == "stand" and f.center().distance_to(Seats.rider_at(kart, f)) < 20.0,
		"they stay in it (%.0f px from the seat)" % (f.center().distance_to(Seats.rider_at(kart, f)) if f else -1.0))
	check(f != null and f.body.collision_mask == 0, "(their body doesn't bump into the ground or the kart)")
	check(_seated(wg, seat) and wg.com.distance_to(Seats.rider_at(seat, wg)) < 25.0, "the Wiggly stays in its seat too")
	# bumps don't knock them out of it (a cartoon seat belt)
	f.hurt(5.0, Vector2(900, -300))
	await frames(10)
	check(_seated(f, kart) and f.state == "stand", "a big bump doesn't knock them out of the seat")
	var o: Dictionary = f.pose()
	check((o.knee_f as Vector2).y < (o.hip as Vector2).y + 6.0 * f.size, "they're drawn sitting (knees up), hands on the wheel")
	# only people: a beast doesn't buckle in
	var rex := w.spawn_fighter("trex", Vector2(600, _ground_y(600) - 120.0), "wild", "peaceful")
	var kart2 := _ride("go_kart", 600.0)
	await frames(5)
	if rex:
		Seats.dropped(w, rex)
		check(rex.ride_seat == 0 and Seats.rider_uid(kart2) == 0, "a T-Rex doesn't fit in a go-kart")


func _flip() -> void:
	print("🔄 a flip")
	await _fresh()
	var w := g.world
	var kart := _ride("go_kart", -200.0)
	var seat := w.spawn_toy("seat", Vector2(200, _ground_y(200) - 20.0))
	await frames(40)
	var f := _fighter_at("knight", -200.0)
	var wg := w.spawn_wiggly("gummy", Vector2(200, _ground_y(200) - 80.0))
	await frames(2)
	check(Seats.buckle(w, kart, f) and Seats.buckle(w, seat, wg), "a knight and a Wiggly buckle in")
	# up into the air with no gravity, spinning round and round
	w.set_gravity("zero")
	var grp: Array = Blueprints.gather(w, [kart.uid, seat.uid])
	Blueprints.move_things(w, grp, Vector2(0, -400))
	await frames(2)
	for b in [kart, seat]:
		b.angular_velocity = 6.0
		b.linear_velocity = Vector2.ZERO
	var stayed := true
	var far := 0.0
	var upside := false
	var tilt_ok := false
	for i in 200:
		await frames(1)
		if not (_seated(f, kart) and _seated(wg, seat) and f.state == "stand"):
			stayed = false
			break
		far = maxf(far, f.center().distance_to(Seats.rider_at(kart, f)))
		far = maxf(far, wg.com.distance_to(Seats.rider_at(seat, wg)) - 10.0)
		if absf(wrapf(kart.rotation, -PI, PI)) > 2.6:
			upside = true
			tilt_ok = absf(angle_difference(f.transform.get_rotation(), kart.rotation)) < 0.05
	check(upside, "the kart goes all the way over")
	check(stayed and far < 40.0, "both stay in their seats through the flip (at most %.0f px out)" % far)
	check(tilt_ok, "the knight is drawn upside down with the kart")
	w.set_gravity("normal")
	await frames(240)
	check(f.alive() and wg.points.size() == Wiggly.N, "and land safe and sound")


# ------------------------------------------------------------------ out
func _out() -> void:
	print("⏏️ getting out")
	await _fresh()
	var w := g.world
	var kart := _ride("go_kart", 0.0)
	var seat := w.spawn_toy("seat", Vector2(-350, _ground_y(-350) - 20.0))
	await frames(40)
	var f := _fighter_at("viking", 0.0)
	var wg := w.spawn_wiggly("bloop", Vector2(-350, _ground_y(-350) - 80.0))
	await frames(2)
	Seats.buckle(w, kart, f)
	Seats.buckle(w, seat, wg)
	await frames(20)
	# the selection bar: 🎮 Play its rider, ⏏️ Hop off
	g.select(kart.uid)
	g.hud.refresh_selection()
	var bar := texts(g.hud.selbar)
	check(bar.contains("🎮 Play") and bar.contains("⏏️ Hop off"), "a kart with someone in it: 🎮 Play and ⏏️ Hop off in its bar")
	var hop: Button = null
	for c in g.hud.sel_box.get_children():
		if c is Button and (c as Button).text == "⏏️ Hop off":
			hop = c
	if hop:
		hop.pressed.emit()
	await frames(3)
	check(f.ride_seat == 0 and Seats.rider_uid(kart) == 0 and f.state == "stand", "⏏️ Hop off: out they get")
	check(f.body.collision_mask == (Toy.LAYER_GROUND | Toy.LAYER_TOYS) and f.transform == Transform2D.IDENTITY, "(bumping into things again)")
	check(f.center().y < kart.global_position.y - 30.0, "(up out of the seat)")
	check(_saw("off"), "Hop! (the hop off effect)")
	await frames(120)
	check(f.state == "stand" and f.alive() and not w.in_ground(f.center()), "and land on their feet")
	# a Wiggly: ⏏️ Hop off by its seat
	w.apply_command(0, {"cmd": "seat", "k": "off", "uid": seat.uid})
	await frames(2)
	check(not _seated(wg, seat) and wg.points.all(func(p): return p.collision_layer == Toy.LAYER_WIGGLIES), "a Wiggly hops off too (and bumps into things again)")
	# undo puts them back in
	var wu := wg.uid
	var su := seat.uid
	w.undo()
	await frames(3)
	var wg2 = w.things.get(wu)
	check(wg2 is Wiggly and _seated(wg2, w.things.get(su)), "↩️ undo: the Wiggly's back in its seat")
	# a big crash throws them out
	await _fresh()
	kart = _ride("go_kart", 0.0)
	await frames(40)
	f = _fighter_at("viking", 0.0)
	await frames(1)
	Seats.buckle(w, kart, f)
	await frames(10)
	for o in w.toys():
		o.linear_velocity += Vector2(-2400, -600)
	await frames(3)
	check(f.ride_seat == 0 and Seats.rider_uid(kart) == 0, "a big crash throws them out")
	check(_saw("crash"), "Whoa! (the crash effect)")
	# knocked out: they fall out
	await _fresh()
	kart = _ride("go_kart", 0.0)
	await frames(40)
	f = _fighter_at("viking", 0.0)
	await frames(1)
	Seats.buckle(w, kart, f)
	await frames(10)
	f.hurt(9999.0)
	await frames(3)
	check(f.ride_seat == 0 and Seats.rider_uid(kart) == 0 and f.state == "dead", "knocked out: they fall out of the seat")
	# grabbed: out of the seat
	f = _fighter_at("stick", 0.0)
	await frames(1)
	Seats.buckle(w, kart, f)
	await frames(5)
	w.apply_command(0, {"cmd": "grab", "uid": f.uid, "x": f.center().x, "y": f.center().y})
	await frames(3)
	check(f.ride_seat == 0 and Seats.rider_uid(kart) == 0, "picked up: out of the seat")
	w.apply_command(0, {"cmd": "release"})
	await frames(3)
	# the seat goes: out they get
	var sw := w.spawn_wiggly("bloop", Vector2(300, _ground_y(300) - 80.0))
	var s2 := w.spawn_toy("seat", Vector2(300, _ground_y(300) - 20.0))
	await frames(2)
	Seats.buckle(w, s2, sw)
	await frames(3)
	w.remove(s2.uid)
	await frames(2)
	check(not sw.has_meta("ride_seat") and sw.points.all(func(p): return p.collision_mask != 0), "the seat deleted: the Wiggly's free")


# ------------------------------------------------------------------ driving
## Plays the one in `ride`'s seat; holds D for `sec`: how far right it got.
func _drive_right(ride: Toy, sec: float, boost := false) -> float:
	var x0 := ride.global_position.x
	await _hold(KEY_D, true)
	if boost:
		await _hold(KEY_W, true)
	await frames(int(sec * 120.0))
	if boost:
		await _hold(KEY_W, false)
	await _hold(KEY_D, false)
	return ride.global_position.x - x0


## Holds W for `sec`: how far up it went (and the highest it got).
func _boost_up(ride: Toy, sec: float) -> float:
	var y0 := ride.global_position.y
	var top := y0
	await _hold(KEY_W, true)
	for i in int(sec * 120.0):
		await frames(1)
		top = minf(top, ride.global_position.y)
	await _hold(KEY_W, false)
	return y0 - top


func _drive_each() -> void:
	print("🎮 driving every ride")
	for id in ["go_kart", "monster_truck", "seat", "boat", "saucer", "hot_air", "balloon"]:
		await _fresh()
		var w := g.world
		var gy := _ground_y(0.0)
		var ride: Toy
		match id:
			"boat":
				w.add_liquid(Rect2(-900, gy - 180.0, 1800, 180), "water")
				ride = _ride("boat", 0.0, -260.0)
			"saucer":
				ride = _ride("saucer", 0.0, -260.0)
			"hot_air":
				ride = _ride("hot_air", 0.0, -60.0)
			"balloon":
				ride = _ride("balloon", 0.0, -220.0)
			_:
				ride = _ride(id, 0.0, -60.0 if id != "seat" else -20.0)
		await frames(90 if id == "boat" else 40)
		var f := _fighter_at("stick", 0.0)
		await frames(1)
		var inn := Seats.buckle(w, ride, f)
		g.play_as(ride.uid)
		await frames(2)
		check(inn and g.playing_uid == f.uid and f.player_id == 0, "%s: 🎮 Play on the ride plays the one in its seat" % id)
		check(g.hud.play_bar.visible and g.hud.play_bar.ride_l.visible and g.hud.play_bar.hop_b.visible, "%s: the play bar shows the ride and ⏏️ Hop off" % id)
		var dx := await _drive_right(ride, 1.5)
		check(dx > 60.0 and _seated(f, ride), "%s: D drives it right (%.0f px), the driver still in" % [id, dx])
		# (it may roll on a bit first: from the furthest right it gets)
		var bx := ride.global_position.x
		await _hold(KEY_A, true)
		for i in 180:
			await frames(1)
			bx = maxf(bx, ride.global_position.x)
		await _hold(KEY_A, false)
		check(ride.global_position.x < bx - 30.0, "%s: A drives it back left (%.0f px)" % [id, ride.global_position.x - bx])
		await frames(60)
		match id:
			"go_kart", "monster_truck":
				var up := await _boost_up(ride, 0.5)
				check(up > 12.0 and _saw("hop"), "%s: W hops it (%.0f px up)" % [id, up])
			"seat":
				# a rocket sled: W burns the rocket glued on behind
				var rk := w.spawn_toy("rocket", ride.global_position + Vector2(-50, -4))
				w.add_link("glue", ride, rk, ride.global_position + Vector2(-25, 0), ride.global_position + Vector2(-25, 0))
				await frames(GROUP_WAIT)
				var x0 := ride.global_position.x
				var up2 := await _boost_up(ride, 0.4)
				check(ride.global_position.x - x0 > 60.0 or up2 > 60.0, "seat: W burns a rocket glued to it (%.0f px)" % (ride.global_position.x - x0))
			"boat":
				await frames(120)
				var d1 := await _drive_right(ride, 1.0)
				await _hold(KEY_A, true)
				await frames(120)
				await _hold(KEY_A, false)
				await frames(120)
				var d2 := await _drive_right(ride, 1.0, true)
				check(d2 > d1 * 1.15 and d2 > 40.0, "boat: W runs its motor, faster (%.0f px, not %.0f)" % [d2, d1])
			_:
				var up3 := await _boost_up(ride, 1.0)
				check(up3 > 40.0, "%s: W goes up (%.0f px)" % [id, up3])
		check(_seated(f, ride) and f.alive(), "%s: and the driver's still in at the end" % id)
	g.stop_playing()

const GROUP_WAIT := 40


func _honk_and_fire() -> void:
	print("📯 honk and fire")
	await _fresh()
	var w := g.world
	var kart := _ride("go_kart", -200.0)
	await frames(40)
	var cannon := w.spawn_toy("cannon", Vector2(-40, _ground_y(-40) - 30.0))
	await frames(20)
	w.add_link("wire", kart, cannon, kart.global_position, cannon.global_position)
	var f := _fighter_at("stick", -200.0)
	await frames(1)
	Seats.buckle(w, kart, f)
	g.play_as(f.uid)
	await frames(3)
	g._unhandled_input(_key_ev(KEY_H))
	await frames(2)
	check(_saw("honk"), "H honks")
	var balls := func() -> int: return w.toys().filter(func(t: Toy) -> bool: return t.extra.get("from_cannon", false)).size()
	check(balls.call() == 0, "(no cannon balls yet)")
	g._unhandled_input(_key_ev(KEY_F))
	await frames(10)
	check(balls.call() == 1, "F fires the cannon wired to the kart (once)")
	await frames(120)
	check(balls.call() == 1, "(just once: it was a blip of power)")
	# a Wiggly in a seat with a cannon glued on
	var seat := w.spawn_toy("seat", Vector2(300, _ground_y(300) - 20.0))
	var c2 := w.spawn_toy("cannon", Vector2(340, _ground_y(340) - 60.0))
	await frames(30)
	w.add_link("glue", seat, c2, c2.global_position, c2.global_position)
	var wg := w.spawn_wiggly("bloop", Vector2(300, _ground_y(300) - 90.0))
	await frames(2)
	Seats.buckle(w, seat, wg)
	g.play_as(wg.uid)
	await frames(GROUP_WAIT)
	check(g.hud.play_bar.visible and not g.hud.play_bar.hp.visible and g.hud.play_bar.hop_b.visible, "a Wiggly driving gets the play bar (the ride, ⏏️ Hop off)")
	g._unhandled_input(_key_ev(KEY_F))
	await frames(5)
	check(balls.call() == 2, "a Wiggly's F fires the cannon glued to its seat")
	g.stop_playing()


func _ai_driver() -> void:
	print("🤖 a fighter drives at its enemy")
	await _fresh()
	var w := g.world
	w.battle_on = true
	var kart := _ride("go_kart", -500.0)
	await frames(40)
	var f := _fighter_at("viking", -500.0, "red", "attack")
	var foe := _fighter_at("knight", 300.0, "blue", "peaceful")
	await frames(1)
	Seats.buckle(w, kart, f)
	var d0 := absf(foe.center().x - kart.global_position.x)
	var x0 := kart.global_position.x
	var d1 := d0
	for i in 300:
		await frames(1)
		if is_instance_valid(foe):
			d1 = minf(d1, absf(foe.center().x - kart.global_position.x))
	check(kart.global_position.x - x0 > 150.0 and d1 < d0 - 300.0, "a viking in a go-kart drives at the knight (%.0f px closer)" % (d0 - d1))
	# a Wiggly on its own just rides along
	await _fresh()
	var k2 := _ride("go_kart", 0.0)
	await frames(40)
	var wg := w.spawn_wiggly("bloop", Vector2(0, _ground_y(0) - 90.0))
	await frames(1)
	Seats.buckle(w, k2, wg)
	var kx := k2.global_position.x
	await frames(180)
	check(_seated(wg, k2) and absf(k2.global_position.x - kx) < 20.0, "a Wiggly on its own just sits in the kart")


func _save_undo() -> void:
	print("💾 saving, loading, undo")
	await _fresh()
	var w := g.world
	var kart := _ride("go_kart", -200.0)
	var seat := w.spawn_toy("seat", Vector2(250, _ground_y(250) - 20.0))
	await frames(40)
	var f := _fighter_at("knight", -200.0)
	var wg := w.spawn_wiggly("bloop", Vector2(250, _ground_y(250) - 90.0))
	await frames(1)
	Seats.buckle(w, kart, f)
	Seats.buckle(w, seat, wg)
	await frames(10)
	var d := w.serialize()
	var saved := (d.toys as Array).filter(func(e: Dictionary) -> bool: return e.has("rider"))
	check(saved.size() == 2, "a save keeps who's in which seat")
	var ku := kart.uid
	var su := seat.uid
	var fu := f.uid
	var wu := wg.uid
	w.restore(d)
	await frames(3)
	check(_seated(w.things.get(fu), w.things.get(ku)) and _seated(w.things.get(wu), w.things.get(su)), "loaded: both back in their seats")
	await frames(60)
	check(_seated(w.things.get(fu), w.things.get(ku)) and w.things.get(fu).state == "stand", "(and they stay in)")
	# ⏏️ hop off, then ↩️ undo
	w.apply_command(0, {"cmd": "seat", "k": "off", "uid": fu})
	await frames(2)
	check(not _seated(w.things.get(fu), w.things.get(ku)), "⏏️ hopped off...")
	w.undo()
	await frames(3)
	check(_seated(w.things.get(fu), w.things.get(ku)), "...↩️ undo: back in the kart")


func _builds() -> void:
	print("📦 builds with seats")
	await _fresh()
	var w := g.world
	var kart := _ride("go_kart", -300.0)
	await frames(40)
	var f := _fighter_at("viking", -300.0)
	await frames(1)
	Seats.buckle(w, kart, f)
	await frames(10)
	var uids := Blueprints.gather(w, [kart.uid])
	check(uids.has(f.uid), "box-picking the kart picks up its driver too")
	var bp := Blueprints.capture(w, uids)
	var tk: Array = (bp.get("toys", []) as Array).filter(func(e: Dictionary) -> bool: return e.id == "go_kart")
	check(tk.size() == 1 and int(tk[0].get("rider", 0)) > 0 and Blueprints.validate(bp) == "", "a 📦 build of it keeps its seat and its driver")
	var before := w.fighters().size()
	w.apply_command(0, {"cmd": "blueprint", "bp": bp, "x": 300.0, "y": _ground_y(300.0)})
	await frames(5)
	var nk: Toy = null
	for t in w.toys():
		if t.id == "go_kart" and t != kart:
			nk = t
	var nr = Seats.rider_of(w, nk) if nk else null
	check(nk != null and nr is Fighter and nr != f and w.fighters().size() == before + 1, "put down again: a new kart with a new viking in its seat")
	# a seat glued on a plank, nobody in it
	var plank := w.spawn_toy("plank", Vector2(-50, _ground_y(-50) - 30.0))
	var seat := w.spawn_toy("seat", Vector2(-50, _ground_y(-50) - 60.0))
	await frames(20)
	w.add_link("glue", plank, seat, seat.global_position, seat.global_position)
	var bp2 := Blueprints.capture(w, Blueprints.gather(w, [plank.uid]))
	check(Blueprints.validate(bp2) == "" and (bp2.toys as Array).any(func(e: Dictionary) -> bool: return e.id == "seat"), "a build with an empty seat saves too")
	var stamped := Blueprints.stamp(w, bp2, Vector2(-500, _ground_y(-500)))
	check(stamped.any(func(t) -> bool: return t is Toy and t.id == "seat"), "and is put down with its seat")
	# a bad rider number is turned away
	var bad := bp.duplicate(true)
	for e in bad.toys:
		if e.has("rider"):
			e.rider = "lots"
	check(Blueprints.validate(bad) != "", "(a build with a strange rider number is refused)")


func _no_cost() -> void:
	print("⚡ empty seats cost nothing")
	await _fresh()
	var w := g.world
	for i in 12:
		_ride("go_kart", -900.0 + i * 150.0)
	await frames(60)
	check(Seats.pairs(w).is_empty() and w.toys().all(func(t: Toy) -> bool: return Seats.rider_uid(t) == 0), "nobody in any of 12 karts: no seat work each step")
	check(w.toys().all(func(t: Toy) -> bool: return not t.extra.has("rider") and not t.extra.has("drv")), "(nothing marked on them)")


# ------------------------------------------------------------------ Wi-Fi
func _wifi() -> void:
	print("👥 a friend drives")
	var host := Game.new()
	add_child(host)
	host.begin({"world": "canvas", "mode": "host"})
	if host.net == null:
		print("  (couldn't host: another game has the port right now; skipped)")
		host.queue_free()
		return
	var hw := host.world
	var hfx: Array = []
	hw.fx.connect(func(n: String, a: Dictionary) -> void: hfx.append([n, String(a.get("k", ""))]))
	var kart: Toy = hw.spawn("go_kart", Vector2(-300, _ground_y(-300, hw) - 60.0))
	await wait_real_for(func(): return false, 0.5)
	var me := hw.spawn_fighter("stick", Vector2(-300, _ground_y(-300, hw) - 70.0), "red", "peaceful")
	Seats.buckle(hw, kart, me)
	var friend := Game.new()
	add_child(friend)
	friend.begin({"world": "meadow", "mode": "client", "ip": "127.0.0.1"})
	var joined := await wait_real_for(func(): return friend.net.connected and friend.net.my_id > 0 and friend.world.things.has(me.uid) and friend.world.things.has(kart.uid), 6.0)
	check(joined, "a friend joins")
	if joined:
		var fme = friend.world.things.get(me.uid)
		check(await wait_real_for(func(): return fme.ride_seat == kart.uid, 2.0), "their screen shows the stick figure in the kart's seat")
		friend.play_as(kart.uid)
		check(await wait_real_for(func(): return me.player_id == friend.net.my_id, 3.0), "🎮 Play on the kart: they play its driver")
		await wait_real_for(func(): return false, 0.2)
		check(friend.hud.play_bar.visible and friend.hud.play_bar.ride_l.visible, "their play bar shows the ride")
		var x0 := kart.global_position.x
		friend.hud.pad_move = 1.0     # (as if they held the stick right: it goes in their input commands)
		var went := await wait_real_for(func(): return kart.global_position.x - x0 > 80.0, 3.0)
		friend.hud.pad_move = 0.0
		check(went, "they drive it (%.0f px)" % (kart.global_position.x - x0))
		friend.send({"cmd": "input", "move": 0.0, "honk": true})
		check(await wait_real_for(func(): return hfx.any(func(e: Array) -> bool: return e[1] == "honk"), 2.0), "their H honks")
		friend.send({"cmd": "seat", "k": "off", "uid": me.uid})
		check(await wait_real_for(func(): return me.ride_seat == 0, 2.0), "their ⏏️ Hop off lets the driver out")
		check(await wait_real_for(func(): return fme.ride_seat == 0 and Seats.rider_uid(friend.world.things.get(kart.uid)) == 0, 2.0), "(and their screen shows it)")
		friend.stop_playing()
	friend.leave()
	friend.queue_free()
	host.leave()
	host.queue_free()
	await frames(5)
