extends TestBase
## Headless checks for the fighters' cartoon charm (FighterCharm, CharmArt):
## blinking, eyes that look at things, cheering after a win, shivering, panic
## sweat and a determined squint, squash and stretch, speed trails, 🎩 Style
## (saved, undone, kept by builds, sent to a friend, the Style pills), that
## big fights and off-screen fighters skip the extras, and that none of it
## redraws fighters lying still or frozen.
## godot --headless --path . -- --test=charm

var g: Game
var w: World


## (frames() waits physics steps here: the playground's clock)
func _init() -> void:
	frames_are_steps = true


func _ready() -> void:
	seed(7)
	await get_tree().process_frame
	g = Game.new()
	add_child(g)
	g.begin({"world": "canvas", "mode": "solo"})
	w = g.world
	CharmArt.counting = true
	await frames(2)
	await _eyes()
	await _gaze()
	await _cheer()
	await _cold()
	await _feelings()
	await _squash()
	await _trail()
	await _style()
	await _friend()
	await _hud()
	await _still()
	await _big()
	finish()


func _fresh(world_id := "canvas") -> void:
	w.set_paused(false)
	w.set_gravity("normal")
	if w.night:
		w.set_night(false)
	w.load_world(world_id, false)
	w.battle_on = false
	g.select(-1)
	CharmArt.tally.clear()
	await frames(2)


func _spawn(at: Vector2, kind := "soldier", team := "red", pers := "peaceful", armed := true) -> Fighter:
	var f := w.spawn_fighter(kind, at, team, pers, 1.0, armed)
	await frames(60)
	return f


## Waits `n` drawn frames (the charm is worked out once a drawn frame).
func _drawn(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _eye(f: Fighter) -> Vector2:
	return f.center() + Vector2(0.0, -36.0 * f.size)


# ------------------------------------------------------------------ checks
func _eyes() -> void:
	print("👀 blinking")
	await _fresh()
	var a := await _spawn(Vector2(-100, 150))
	var b := await _spawn(Vector2(100, 150))
	var shut := 0
	var both := 0
	var n := 0
	for i in 960:
		var sa := FighterCharm.blinking(a)
		shut += 1 if sa else 0
		both += 1 if sa and FighterCharm.blinking(b) else 0
		n += 1
		await frames(1)
	check(shut > 0 and shut < n * 0.15, "a fighter blinks every few seconds (eyes shut %d of %d steps)" % [shut, n])
	check(both < shut, "and not all at the same time (%d steps both shut)" % both)
	check(a.is_inside_tree() and w.charm.view.has_point(a.center()), "(the fighters are on the screen: %s)" % str(w.charm.view))


func _gaze() -> void:
	print("👀 looking at things")
	await _fresh()
	w.battle_on = true
	var a := await _spawn(Vector2(-350, 150), "knight", "red", "defend")
	var b := await _spawn(Vector2(350, 150), "knight", "blue", "defend")
	var got := await wait_steps_for(func(): return a.target == b, 3.0)
	await _drawn(20)
	var to: Vector2 = (b.center() - _eye(a)).normalized()
	check(got and a._look.normalized().dot(to) > 0.85, "a fighter looks at whoever it's fighting (%.2f)" % a._look.normalized().dot(to))
	# a boom nearby catches its eye
	w.fx_event("boom", {"p": _eye(a) + Vector2(-60, -300), "r": 50.0})
	await _drawn(15)
	var up: Vector2 = (Vector2(-60, -300)).normalized()
	check(a._look.normalized().dot(up) > 0.8, "a boom close by makes it look (%.2f)" % a._look.normalized().dot(up))
	w.battle_on = false
	# 🎮 played: it looks at the mouse (the same "input" command the mouse sends)
	await _fresh()
	var p := await _spawn(Vector2(0, 150))
	g.play_as(p.uid)
	await frames(2)
	var spot := _eye(p) + Vector2(-320, -200)
	for i in 20:
		w.apply_command(0, {"cmd": "input", "move": 0.0, "ax": spot.x, "ay": spot.y})
		await get_tree().process_frame
	var want: Vector2 = (spot - _eye(p)).normalized()
	check(p.player_id >= 0 and p._look.normalized().dot(want) > 0.85, "🎮 playing a fighter, its eyes follow the mouse (%.2f)" % p._look.normalized().dot(want))
	spot = _eye(p) + Vector2(300, 120)
	for i in 20:
		w.apply_command(0, {"cmd": "input", "move": 0.0, "ax": spot.x, "ay": spot.y})
		await get_tree().process_frame
	want = (spot - _eye(p)).normalized()
	check(p._look.normalized().dot(want) > 0.85, "wherever the mouse goes (%.2f)" % p._look.normalized().dot(want))
	g.stop_playing()


func _cheer() -> void:
	print("🎉 cheering")
	await _fresh()
	w.battle_on = true
	var reds: Array = [await _spawn(Vector2(-260, 150), "stick", "red", "defend", false), await _spawn(Vector2(-180, 150), "knight", "red", "defend")]
	var blue := await _spawn(Vector2(260, 150), "soldier", "blue", "peaceful")
	check(not reds.any(func(f): return f._cheer), "nobody cheers while the fight's on")
	blue.hurt(9999.0)
	var cheering := await wait_steps_for(func(): return reds.all(func(f): return f._cheer), 3.0)
	check(cheering and w.charm.cheer_team == "red", "when their team wins, the winners cheer")
	var f: Fighter = reds[0]
	var k: Fighter = reds[1]
	var o := f.pose()
	FighterCharm.cheer_pose(f, o)
	check((o.hand_f as Vector2).y < (o.shoulder as Vector2).y - 10.0 and (o.hand_b as Vector2).y < (o.shoulder as Vector2).y - 10.0, "with both arms up, waving")
	var ok := k.pose()
	var hand0: Vector2 = ok.hand_f
	FighterCharm.cheer_pose(k, ok)
	check(k.weapon_id != "" and ok.hand_f == hand0 and (ok.hand_b as Vector2).y < (ok.shoulder as Vector2).y - 10.0, "(a knight waves its free arm, keeping hold of its sword)")
	check(f.pose().hand_f.y > (f.pose().shoulder as Vector2).y, "(only drawn so: the arms it really has stay down, the fight's not changed)")
	var top := 0.0
	var ktop := 0.0
	var waves := {}
	for i in 60:
		await get_tree().process_frame
		top = maxf(top, f._hop)
		ktop = maxf(ktop, k._hop)
		var po := f.pose()
		FighterCharm.cheer_pose(f, po)
		waves[snappedf((po.hand_f as Vector2).x, 1.0)] = true
	check(top > 8.0 and waves.size() > 3, "hopping up and down (%.0f px) and waving (%d places)" % [top, waves.size()])
	check(ktop > 1.0 and ktop < 6.0, "(the knight just bobs, %.0f px: its sword stays in its hand)" % ktop)
	check(int(CharmArt.tally.get("cheer", 0)) > 0, "with a big happy smile")
	w.charm.on_fx("rematch", {})
	await get_tree().process_frame
	await get_tree().process_frame
	check(not reds.any(func(f2): return f2._cheer), "⏮ a rematch (or a new fight) stops the cheering")
	w.charm.on_fx("victory", {"team": "red"})
	await wait_steps_for(func(): return reds.any(func(f2): return f2._cheer), 1.0)
	var stopped := await wait_steps_for(func(): return not reds.any(func(f2): return f2._cheer), FighterCharm.CHEER_FOR + 2.0)
	check(stopped and f._hop == 0.0, "and after a while they stop")
	w.battle_on = false


func _cold() -> void:
	print("🥶 shivering")
	await _fresh()
	var f := await _spawn(Vector2(0, 150), "knight")
	f.set_frozen(4.0)
	await get_tree().process_frame
	var draws := [0]
	f.draw.connect(func() -> void: draws[0] += 1)
	var moved := {}
	var t0 := w.charm.now
	var n := 0
	while w.charm.now - t0 < 1.5 and n < 5000:
		await get_tree().process_frame
		moved[snappedf(f.position.x, 0.1)] = true
		n += 1
	check(moved.size() > 3, "frozen in an ice block, it shivers (%d places)" % moved.size())
	check(draws[0] <= 2, "without being drawn all over again (%d redraws in %d frames)" % [draws[0], n])
	f.thaw()
	await _drawn(3)
	check(f.position == Vector2.ZERO, "out of the ice, it's back where it belongs")
	# a snowy night
	await _fresh("frosty")
	var s := await _spawn(Vector2(-700, -260))
	var shook := false
	for i in 240:
		await get_tree().process_frame
		shook = shook or s._shake != 0.0
	check(not shook, "in the snow by day nobody shivers")
	w.set_night(true)
	for i in 400:
		await get_tree().process_frame
		shook = shook or s._shake != 0.0
	check(shook and s.state == "stand", "on a snowy night, brrr: they shiver now and then")
	w.set_night(false)


func _feelings() -> void:
	print("💦 sweat and a squint")
	await _fresh()
	var f := await _spawn(Vector2(0, 150))
	f.mood = "scared"
	await _drawn(10)
	check(int(CharmArt.tally.get("sweat", 0)) > 3, "a scared fighter breaks out in a panic sweat (%d)" % int(CharmArt.tally.get("sweat", 0)))
	f.mood = "angry"
	CharmArt.tally.clear()
	await _drawn(10)
	check(int(CharmArt.tally.get("squint", 0)) > 3 and int(CharmArt.tally.get("sweat", 0)) == 0, "an angry one squints, determined (and stops sweating)")
	f.mood = "calm"


func _squash() -> void:
	print("🦘 squash and stretch")
	await _fresh()
	var f := w.spawn_fighter("soldier", Vector2(0, -260), "red", "peaceful")
	var most := 0.0
	var flat := 1.0
	var off := -1.0
	for i in 240:
		await get_tree().process_frame
		if f._sq > most:
			most = f._sq
			flat = FighterCharm.body_xf(f).get_scale().y
			if f.weapon_toy != null and is_instance_valid(f.weapon_toy):
				off = f.weapon_toy.global_position.distance_to(f._hand_world())
	check(most > 0.06 and flat < 0.95, "landing from a drop, it squashes (%.2f, drawn %.2f tall)" % [most, flat])
	check(off >= 0.0 and off < 0.5, "(only the picture: the gun in its hand stays where it really is, %.1f px)" % off)
	check(f._sq == 0.0 and not f._charm_on, "and springs back")
	var y0 := f.body.global_position.y
	var top := y0
	f.want_jump = true
	var least := 0.0
	for i in 240:
		await frames(1)
		least = minf(least, f._sq)
		top = minf(top, f.body.global_position.y)
	check(least < -0.04, "jumping, it stretches (%.2f)" % least)
	check(top < y0 - 60.0 and absf(f.body.global_position.y - y0) < 3.0 and f.grounded, "(only drawn: the body jumps %.0f px and lands as before)" % (y0 - top))


func _trail() -> void:
	print("💨 speed trails")
	await _fresh()
	var f := await _spawn(Vector2(-400, 100))
	var slow := await _spawn(Vector2(300, 150))
	f.ragdoll(Vector2.ZERO, true)
	for b in f.all_bodies():
		b.linear_velocity = Vector2(1500, -1000)
	slow.ragdoll(Vector2(40, 0), true)
	var most := 0
	var most_slow := 0
	for i in 30:
		await get_tree().process_frame
		most = maxi(most, f._ghost_n)
		most_slow = maxi(most_slow, slow._ghost_n)
	check(most >= 2 and int(CharmArt.tally.get("trail", 0)) > 0, "a ragdoll flying fast leaves a speed trail (%d copies)" % most)
	check(most <= FighterCharm.GHOSTS, "of a few fading copies (%d)" % most)
	check(most_slow == 0, "one that just falls over doesn't")
	var gone := await wait_steps_for(func(): return f._ghost_n == 0, 6.0)
	check(gone, "and once it slows down the trail fades away")


func _style() -> void:
	print("🎩 style")
	await _fresh()
	var k := await _spawn(Vector2(0, 150), "knight")
	var uid := k.uid
	var helm0 := k.helmet
	var toys0 := w.toys().size()
	w.apply_command(0, {"cmd": "dress", "uid": k.uid, "k": "hat", "id": "crown"})
	check(k.style_hat == "crown" and helm0 != "" and k.helmet == "", "👑 a crown goes on (the knight's helmet pops off to make room)")
	check(w.toys().size() == toys0 + 1 and w.toys().any(func(t): return t.id == "helmet"), "and lies there to put back on")
	w.apply_command(0, {"cmd": "dress", "uid": k.uid, "k": "wrap", "id": "cape"})
	w.apply_command(0, {"cmd": "dress", "uid": k.uid, "k": "hat", "id": "sombrero"})
	w.apply_command(0, {"cmd": "dress", "uid": k.uid, "k": "boots", "id": "cape"})
	check(k.style_hat == "crown" and k.style_wrap == "cape", "🦸 a cape goes on too (and made-up ones don't)")
	check(not NetHost.cmd_ok({"cmd": "dress", "uid": k.uid, "k": "hat", "id": "sombrero"}) and NetHost.cmd_ok({"cmd": "dress", "uid": k.uid, "k": "wrap", "id": "scarf"}),
		"(a friend can only ask for real ones)")
	await _drawn(30)
	var r: PackedVector2Array = k._rope
	check(r.size() == 5 and int(CharmArt.tally.get("hat", 0)) > 0 and int(CharmArt.tally.get("wrap", 0)) > 0, "they're drawn: the crown, and the cape on a few points")
	check(r.size() == 5 and r[4].y > r[0].y + 10.0, "standing still, the cape hangs down")
	for i in 40:
		k.body.linear_velocity.x = 420.0
		await get_tree().process_frame
	r = k._rope
	check(r[4].x < r[0].x - 15.0, "running, it flows out behind (%.0f px)" % (r[0].x - r[4].x))
	# ↩️ undo
	w.apply_command(0, {"cmd": "dress", "uid": k.uid, "k": "wrap", "id": "scarf"})
	check(k.style_wrap == "scarf", "🧣 swapped for a scarf")
	w.undo()
	await frames(2)
	var k2: Fighter = w.things.get(uid)
	check(k2 != null and k2.style_wrap == "cape" and k2.style_hat == "crown", "↩️ Undo puts the cape back")
	# 💾 saved and loaded
	var d := w.serialize()
	w.restore(d)
	await frames(3)
	var k3: Fighter = w.things.get(uid)
	check(k3 != null and k3.style_hat == "crown" and k3.style_wrap == "cape", "💾 saved and loaded, still dressed up")
	# copied, resized
	w.apply_command(0, {"cmd": "clone", "uid": k3.uid})
	await frames(2)
	var copies := w.fighters().filter(func(f): return f != k3 and f.style_hat == "crown" and f.style_wrap == "cape")
	check(copies.size() == 1, "⧉ a copy is dressed the same")
	w.apply_command(0, {"cmd": "resize", "uid": k3.uid, "s": 1.6})
	await frames(2)
	var k4: Fighter = w.things.get(uid)
	check(k4 != null and k4.style_hat == "crown" and k4.size > 1.2, "➕ and bigger, still in a crown")
	# 📦 builds keep it
	var bp := Blueprints.capture(w, [k4.uid])
	var fe: Dictionary = (bp.get("fighters", []) as Array)[0] if not (bp.get("fighters", []) as Array).is_empty() else {}
	check(String(fe.get("hat", "")) == "crown" and String(fe.get("wrap", "")) == "cape" and Blueprints.validate(bp) == "", "📦 a build keeps the crown and cape")
	var bad := bp.duplicate(true)
	(bad.fighters[0] as Dictionary).hat = 42
	check(Blueprints.validate(bad) == "fighter style", "(and a broken one is turned away)")
	var n0 := w.fighters().size()
	w.apply_command(0, {"cmd": "blueprint", "x": 400.0, "y": 150.0, "bp": bp})
	await frames(3)
	var built := w.fighters().filter(func(f): return f.center().x > 250.0 and f.style_hat == "crown" and f.style_wrap == "cape")
	check(w.fighters().size() == n0 + 1 and built.size() == 1, "and put down, there it is in its crown and cape")
	# a helmet put back on goes over the hat
	var helm: Toy = null
	for t in w.toys():
		if t.id == "helmet":
			helm = t
	if helm:
		k4.equip(helm)
	check(helm != null and k4.helmet != "" and k4.style_hat == "crown" and not FighterCharm.hat_shows(k4), "🪖 a helmet put back on goes over the crown (still there underneath)")
	# a beast in a top hat and scarf
	var dog := await _spawn(Vector2(-300, 150), "dog")
	w.apply_command(0, {"cmd": "dress", "uid": dog.uid, "k": "hat", "id": "top"})
	w.apply_command(0, {"cmd": "dress", "uid": dog.uid, "k": "wrap", "id": "scarf"})
	CharmArt.tally.clear()
	await _drawn(10)
	check(dog.style_hat == "top" and dog._rope.size() == 4 and int(CharmArt.tally.get("hat", 0)) > 0 and int(CharmArt.tally.get("wrap", 0)) > 0,
		"🐕 a dog can wear a top hat and a scarf too")
	dog.ragdoll(Vector2(0, -200), true)
	await _drawn(10)
	check(int(CharmArt.tally.get("hat", 0)) > 10, "(even tumbling over)")


func _friend() -> void:
	print("👥 on a friend's screen")
	await _fresh()
	var k := await _spawn(Vector2(0, 150), "stick")
	w.apply_command(0, {"cmd": "dress", "uid": k.uid, "k": "hat", "id": "party"})
	w.apply_command(0, {"cmd": "dress", "uid": k.uid, "k": "wrap", "id": "scarf"})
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
	for i in 3:
		send.call()
		await frames(1)
	var fw: World = friend.world
	var pf = fw.things.get(k.uid)
	check(pf is Fighter and pf.style_hat == "party" and pf.style_wrap == "scarf", "a friend sees the 🥳 party hat and 🧣 scarf")
	for i in 20:
		send.call()
		await get_tree().process_frame
	check(pf is Fighter and (pf._rope as PackedVector2Array).size() == 6, "and the scarf flaps about there too")
	w.apply_command(0, {"cmd": "dress", "uid": k.uid, "k": "hat", "id": ""})
	send.call()
	check(pf is Fighter and pf.style_hat == "" and pf.style_wrap == "scarf", "taking the hat off, it's gone for them too")
	# the friend's fighters cheer when the host says who won
	fw.charm.on_fx("victory", {"team": k.team})
	for i in 5:
		send.call()
		await get_tree().process_frame
	check(pf is Fighter and pf._cheer, "🎉 and cheer when their team wins")
	friend.world.queue_free()


func _hud() -> void:
	print("🎩 the Style pills")
	await _fresh()
	var f := await _spawn(Vector2(0, 150), "stick")
	g.select(f.uid)
	g.hud.refresh_selection()
	await get_tree().process_frame
	check(texts(g.hud.sel_box).contains("🎩 Style"), "a fighter's bar has 🎩 Style")
	_press("🎩")
	g.hud.refresh_selection()
	await get_tree().process_frame
	var pills: Array = g.hud.pill_row.get_children().filter(func(b): return b is Button and String(b.name).begins_with("Style_"))
	check(g.hud.style_open and g.hud.pill_row.visible and pills.size() == 7, "which shows the hats, the scarf and the cape (%d pills)" % pills.size())
	var crown: Button = g.hud.pill_row.get_node_or_null("Style_hat_crown")
	if crown:
		crown.pressed.emit()
	await frames(1)
	check(f.style_hat == "crown", "tapping 👑 Crown puts it on")
	g.hud.refresh_selection()
	await get_tree().process_frame
	crown = g.hud.pill_row.get_node_or_null("Style_hat_crown")
	if crown:
		crown.pressed.emit()
	await frames(1)
	check(f.style_hat == "", "tapping it again takes it off")
	_press("🎩")
	g.hud.refresh_selection()
	await get_tree().process_frame
	check(not g.hud.style_open and not g.hud.pill_row.visible, "and 🎩 again puts the pills away")
	g.select(-1)


## Knocked-out fighters lying still (and frozen ones), dressed up, still
## aren't drawn all over again every frame.
func _still() -> void:
	print("💤 lying still")
	await _fresh()
	var heap: Array = []
	for i in 5:
		var f := w.spawn_fighter("soldier", Vector2(-200 + i * 90, 150), "red", "peaceful")
		f.style_hat = FighterCharm.HATS[i]
		f.style_wrap = FighterCharm.WRAPS[i % 2]
		heap.append(f)
	var ice := w.spawn_fighter("knight", Vector2(400, 150), "red", "peaceful")
	ice.style_wrap = "scarf"
	ice.mood = "scared"
	await frames(30)
	for f in heap:
		f.hurt(9999.0)
	var still: bool = await wait_steps_for(func(): return heap.all(func(f): return f.is_resting()), 10.0)
	ice.set_frozen(4.0)
	await get_tree().process_frame
	var draws := [0]
	for f in heap:
		f.draw.connect(func() -> void: draws[0] += 1)
	ice.draw.connect(func() -> void: draws[0] += 1)
	for i in 30:
		await get_tree().process_frame
	check(still and draws[0] <= 2, "dressed-up fighters lying still and a frozen one aren't redrawn every frame (%d redraws in 30 frames)" % draws[0])
	w.apply_command(0, {"cmd": "dress", "uid": heap[0].uid, "k": "hat", "id": "cap"})
	draws[0] = 0
	for i in 3:
		await get_tree().process_frame
	check(draws[0] >= 1 and heap[0].is_resting(), "but one given a new hat is drawn in it (still lying still)")


func _big() -> void:
	print("🏟️ big fights")
	await _fresh()
	w.max_fighters = maxi(w.max_fighters, 80)
	for i in 70:
		w.spawn_fighter("stick", Vector2(-700 + (i % 35) * 40, 100 - (i / 35) * 120), "red", "peaceful")
	await frames(60)
	await _drawn(2)
	check(w.charm.big, "with %d fighters it's a big fight" % w.fighters().size())
	var f: Fighter = w.fighters()[0]
	f.ragdoll(Vector2.ZERO, true)
	for b in f.all_bodies():
		b.linear_velocity = Vector2(1500, -1000)
	var most := 0
	for i in 20:
		await get_tree().process_frame
		most = maxi(most, f._ghost_n)
	check(most == 0, "where nobody leaves a speed trail (no time for extras)")
	var tallied := int(CharmArt.tally.get("trail", 0))
	check(tallied == 0, "(none drawn)")
	# off the screen: nothing worked out
	await _fresh()
	var v := w.charm.view
	var far := await _spawn(Vector2(v.end.x + 300.0, 0.0), "stick")
	far.style_wrap = "cape"
	await _drawn(10)
	check(not w.charm.view.has_point(far.center()) and far._rope.is_empty(), "off the screen its cape isn't worked out (it's not seen)")


func _press(label: String) -> bool:
	for b in g.hud.sel_box.get_children():
		if b is Button and not b.is_queued_for_deletion() and (b as Button).text.begins_with(label):
			(b as Button).pressed.emit()
			return true
	return false


class _Fake extends RefCounted:
	var world: World
	var cam = null
	var hud = null
	var net = null


class _FakeNet extends RefCounted:
	func players_snapshot() -> Array:
		return []
