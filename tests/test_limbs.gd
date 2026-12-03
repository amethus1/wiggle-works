extends TestBase
## Fighters' limbs (an awake ragdoll, see FighterRig): grabbed by a limb they
## dangle and kick (a Knight digs in and tugs back first), they get back up,
## ⇧ Shift-drag carries someone whole, links and 📌 nails go on one limb
## (and stay on it standing, falling, getting up, saved and loaded, and on a
## friend's screen), balloons float someone off by a foot, tied to
## themselves they stand there, ⏸ posing, 🤸 Flop / 🧍 Stand and ✂️ on the
## fighter bar, getting up on the ceiling under Upside-Down gravity, and 40
## fighters yanked about, tied together and dropped in a heap without
## anything flying apart. 🧩 Cartoon limb tricks (FighterTricks): pulled hard an
## arm stretches like rubber, then pops off, POP! (a real toy, which floats
## back and clicks in; 🧩 Pop-off limbs off: it only stretches), hopping on
## one leg, a Medic puts it back, a War Hammer knocks it off; a real grip on a
## weapon tripped over or dangling (it knocks blocks away, swords CLANG,
## grabbing it YOINKs it); helmets and shields come off and go on someone
## else (a T-Rex); hits on the head (BONK! dizzy), the weapon arm and the
## legs, band-aids and heart plasters; catching a ledge or a rope falling
## past; 🚀 jetpack, 🪂 parachute, 🟢 bouncy boots; all of it on a friend's
## screen; and limbs yanked off 20 fighters, 20 Knights' swords clashing
## and helmets flying without anything flying apart.
## godot --headless --path . -- --test=limbs

var g: Game
var w: World
var fx_seen: Array = []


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
	w.fx.connect(func(n: String, _a: Dictionary): fx_seen.append(n))
	await frames(2)
	await _which_limb()
	await _dangle()
	await _brace()
	await _whole()
	await _rope_on_foot()
	await _tied_up()
	await _balloons()
	await _nails()
	await _pose()
	await _bar()
	await _friend()
	await _ceiling()
	await _cap()
	await _stress()
	await _stretchy()
	await _pop_off()
	await _pop_more()
	await _grip()
	await _helmets()
	await _limb_hits()
	await _catching()
	await _wearables()
	await _tricks_friend()
	await _tricks_stress()
	Settings.pop_limbs = true
	finish()


# ------------------------------------------------------------------ helpers
func _fresh() -> void:
	w.set_paused(false)
	w.set_gravity("normal")
	w.load_world("canvas", false)
	w.battle_on = true
	g.drag = {}
	g.select(-1)
	g.set_tool("grab")
	fx_seen.clear()
	Settings.pop_limbs = true
	await frames(2)


func _soldier(at: Vector2, kind := "soldier", team := "red", pers := "peaceful") -> Fighter:
	var f := w.spawn_fighter(kind, at, team, pers)
	await frames(90)
	return f


func _torso_tilt(f: Fighter) -> float:
	var tor = f.parts.get("torso")
	if tor == null or not is_instance_valid(tor):
		return 0.0
	return absf(wrapf(tor.rotation, -PI, PI))


## Drags grab `pid` to `to` over `n` steps (from `from`).
func _drag(from: Vector2, to: Vector2, n: int, pid := 0) -> void:
	for i in n:
		var p := from.lerp(to, float(i + 1) / n)
		w.apply_command(pid, {"cmd": "drag", "x": p.x, "y": p.y})
		await frames(1)


func _hold(at: Vector2, n: int, pid := 0) -> void:
	for i in n:
		w.apply_command(pid, {"cmd": "drag", "x": at.x, "y": at.y})
		await frames(1)


func _scr(wp: Vector2) -> Vector2:
	return (wp - g.cam.center()) * g.cam.zoom.x + g.cam.get_viewport_rect().size * 0.5


func _btn(wp: Vector2, down: bool, shift := false) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.shift_pressed = shift
	e.position = _scr(wp)
	return e


func _press(label: String) -> bool:
	for b in g.hud.sel_box.get_children():
		if b is Button and not b.is_queued_for_deletion() and (b as Button).text.begins_with(label):
			(b as Button).pressed.emit()
			return true
	return false


# ------------------------------------------------------------------ checks
func _which_limb() -> void:
	print("which limb")
	await _fresh()
	var s := await _soldier(Vector2(0, 150))
	var ok := true
	for k in ["head", "torso", "larm_f"]:
		var got := FighterArt.hit_limb(s, s.limb_point(k, Vector2.ZERO))
		if got != k:
			ok = false
			print("    %s -> %s" % [k, got])
	check(ok, "the limb under the mouse is found on someone standing (head, body, gun arm)")
	s.ragdoll(Vector2.ZERO, true)
	await frames(2)
	ok = true
	for k in ["head", "shin_f", "uarm_b"]:
		var p = s.parts.get(k)
		if p and FighterArt.hit_limb(s, p.global_position) != k:
			ok = false
	check(ok, "and on a ragdoll")
	check(FighterArt.limb_segs(s).has("larm_f") and FighterArt.limb_segs(s).size() >= 10, "every limb can glow under the mouse (%d)" % FighterArt.limb_segs(s).size())


func _dangle() -> void:
	print("grabbed by a hand")
	await _fresh()
	var s := await _soldier(Vector2(0, 150), "soldier", "red", "ranged")
	var en := w.spawn_fighter("stick", Vector2(420, 150), "blue", "peaceful")
	await frames(30)
	var hand := s.limb_point("larm_b", Vector2.ZERO)
	w.apply_command(0, {"cmd": "grab", "uid": s.uid, "x": hand.x, "y": hand.y, "part": "larm_b"})
	await frames(1)
	check(s.state == "ragdoll" and s.rig and s.held_part == "larm_b", "grabbing someone standing by a hand makes them an awake ragdoll held by that hand")
	await _drag(hand, hand + Vector2(0, -260), 60)
	var dangled := await wait_steps_for(func(): return s.rig_mode == "dangle", 1.0)
	check(dangled and s.mood == "scared", "lifted up, they dangle from it, scared (%s, %s)" % [s.rig_mode, s.mood])
	var tor: FighterPart = s.parts.get("torso")
	var shin: FighterPart = s.parts.get("shin_f")
	var swing := 0.0
	var last := wrapf(shin.rotation - tor.rotation, -PI, PI)
	var hp0 := en.hp
	for i in 240:
		w.apply_command(0, {"cmd": "drag", "x": hand.x, "y": hand.y - 260.0})
		await frames(1)
		if is_instance_valid(shin) and is_instance_valid(tor):
			var now := wrapf(shin.rotation - tor.rotation, -PI, PI)
			swing += absf(now - last)
			last = now
	check(swing > 3.0, "their legs kick (%.1f rad of knee and hip swinging in 2 s)" % swing)
	check(s.weapon_id == "rifle" and is_instance_valid(s.weapon_toy), "they keep hold of their rifle")
	check(en.hp < hp0, "and a gunner keeps shooting while dangling (enemy %.0f -> %.0f)" % [hp0, en.hp])
	check(hand.distance_to(s.parts.larm_b.global_position + Vector2(0, 260)) < 60.0, "the hand stays with the grab")
	w.apply_command(0, {"cmd": "release"})
	var up := await wait_steps_for(func(): return s.state == "stand", 4.0)
	check(up and not s.rig and s.held_part == "", "let go, they land and get back up as one standing body again")
	check(s.weapon_id == "rifle", "still armed")
	check(w.blown == 0, "nothing thrown miles away")


func _brace() -> void:
	print("a Knight pulled by the sword arm")
	await _fresh()
	var k := await _soldier(Vector2(0, 150), "knight")
	var hand := k.limb_point("larm_f", Vector2.ZERO)
	w.apply_command(0, {"cmd": "grab", "uid": k.uid, "x": hand.x, "y": hand.y, "part": "larm_f"})
	await frames(1)
	check(k.rig and k.rig_mode == "brace" and k.mood == "angry", "grabbed by an arm on their feet, they dig in (%s)" % k.rig_mode)
	var to := hand + Vector2(120, 0)
	await _drag(hand, to, 30)
	var lean := 0.0
	var feet := 0
	for i in 60:
		w.apply_command(0, {"cmd": "drag", "x": to.x, "y": to.y})
		await frames(1)
		if k.rig_mode == "brace":
			lean = minf(lean, wrapf(k.parts.torso.rotation, -PI, PI))
			feet = maxi(feet, k._feet_hit)
	check(lean < -0.12 and feet > 0, "and lean back away from the pull, feet on the ground (lean %.2f)" % lean)
	var off := await wait_steps_for(func():
		w.apply_command(0, {"cmd": "drag", "x": to.x, "y": to.y})
		return k.rig_mode == "dangle", FighterRig.brace_time(k) + 1.5)
	check(off, "pulled long enough, they tumble off their feet (after %.1f s of digging in)" % FighterRig.brace_time(k))
	w.apply_command(0, {"cmd": "release"})
	var up := await wait_steps_for(func(): return k.state == "stand", 4.0)
	check(up and k.weapon_id == "sword", "let go, they get back up, sword in hand")


func _whole() -> void:
	print("⇧ Shift-drag")
	await _fresh()
	var s := await _soldier(Vector2(0, 150))
	var c0 := s.center()
	g._left_down(c0, _btn(c0, true, true))
	check(g.drag.get("mode", "") == "grab" and w.grabs.has(0) and bool(w.grabs[0].get("fwhole", false)), "⇧ Shift-pressing on a fighter takes hold of them whole (not a 📦 box)")
	var to := c0 + Vector2(260, -200)
	var stayed := true
	for i in 90:
		var p := c0.lerp(to, minf(1.0, (i + 1) / 60.0))
		w.apply_command(0, {"cmd": "drag", "x": p.x, "y": p.y, "whole": true})
		await frames(1)
		stayed = stayed and s.state == "stand"
	check(stayed and s.center().distance_to(to) < 40.0, "they're carried along standing (%.0f px from the mouse)" % s.center().distance_to(to))
	check(s.weapon_id == "rifle", "weapon still in hand")
	g._left_up(to, _btn(to, false))
	await frames(180)
	check(s.state == "stand" and s.weapon_id == "rifle", "dropped, they land on their feet")


func _rope_on_foot() -> void:
	print("a rope on a foot")
	await _fresh()
	var s := await _soldier(Vector2(0, 150))
	var box := w.spawn_toy("wood_block", Vector2(220, 120))
	await frames(30)
	var foot := s.limb_point("shin_b", Vector2(0, 6))
	g.set_tool("rope")
	g._left_down(box.global_position, _btn(box.global_position, true))
	g._left_up(foot, _btn(foot, false))
	await frames(2)
	var l: Link = w.links[0] if not w.links.is_empty() else null
	check(l != null and (l.part_b == "shin_b" or l.part_b == "shin_f"), "a rope let go on a foot goes on that leg (%s)" % (l.part_b if l else "none"))
	if l == null:
		return
	var leg := l.part_b
	await frames(60)
	check(l.world_b().distance_to(s.limb_point(leg, l.kb)) < 2.0, "standing, its end is where that foot is drawn")
	s.ragdoll(Vector2(0, -150), true)
	await frames(2)
	check(l.b is FighterPart and (l.b as FighterPart).part == leg, "knocked over, it's tied to that leg of the ragdoll")
	var d := w.serialize()
	var saved: Dictionary = d.links[0]
	check(String(saved.get("pb", "")) == leg, "saved with the limb it's on")
	var up := await wait_steps_for(func(): return s.state == "stand", 5.0)
	check(up and l.valid() and l.part_b == leg and l.world_b().distance_to(s.limb_point(leg, l.kb)) < 2.0, "up again, still on that foot")
	w.restore(d)
	await frames(4)
	var l2: Link = w.links[0] if not w.links.is_empty() else null
	var s2 = w.fighters()[0] if not w.fighters().is_empty() else null
	check(l2 != null and l2.part_b == leg and l2.b is FighterPart and (l2.b as FighterPart).part == leg and s2 != null and s2.state != "stand",
		"loaded: a ragdoll again, the rope on the same leg")
	# Erase snips the rope; ✂️ on the fighter bar cuts what's on them
	w.apply_command(0, {"cmd": "unlink", "uid": s2.uid if s2 else -1})
	await frames(2)
	check(w.links.is_empty(), "✂️ cuts it")
	g.set_tool("grab")


func _tied_up() -> void:
	print("tied to themselves")
	await _fresh()
	var s := await _soldier(Vector2(0, 150), "stick")
	var h1 := s.limb_point("larm_f", Vector2.ZERO)
	var h2 := s.limb_point("larm_b", Vector2.ZERO)
	w.apply_command(0, {"cmd": "link", "kind": "rope", "a": s.uid, "ai": -1, "b": s.uid, "bi": -1,
		"ax": h1.x, "ay": h1.y, "bx": h2.x, "by": h2.y, "pa": "larm_f", "pb": "larm_b"})
	await frames(2)
	check(w.links.size() == 1 and w.links[0].part_a == "larm_f" and w.links[0].part_b == "larm_b", "a fighter's wrists can be roped together")
	check(s.state == "ragdoll" and s.rig and s.rig_mode == "tied", "they become an awake ragdoll, tied up")
	await frames(360)
	check(s.state == "ragdoll" and _torso_tilt(s) < 0.5 and s._feet_hit > 0, "and stand there on their own feet (tilt %.2f)" % _torso_tilt(s))
	w.apply_command(0, {"cmd": "link", "kind": "rope", "a": s.uid, "ai": -1, "b": s.uid, "bi": -1,
		"ax": h1.x, "ay": h1.y, "bx": h1.x, "by": h1.y, "pa": "larm_f", "pb": "larm_f"})
	await frames(1)
	check(w.links.size() == 1, "but not a hand to itself")
	w.apply_command(0, {"cmd": "unlink", "uid": s.uid})
	var up := await wait_steps_for(func(): return s.state == "stand", 4.0)
	check(up, "untied, they're back to standing")


func _balloons() -> void:
	print("balloons on a foot")
	await _fresh()
	var s := await _soldier(Vector2(0, 150))
	var foot := s.limb_point("shin_f", Vector2(0, 6))
	for i in 3:
		var bl := w.spawn_toy("balloon", foot + Vector2(-30 + i * 30, -140))
		w.apply_command(0, {"cmd": "link", "kind": "rope", "a": bl.uid, "ai": -1, "b": s.uid, "bi": -1,
			"ax": bl.global_position.x, "ay": bl.global_position.y, "bx": foot.x, "by": foot.y, "pb": "shin_f"})
	var y0 := s.center().y
	var lifted := await wait_steps_for(func(): return s.state == "ragdoll" and s.rig_mode == "dangle", 3.0)
	check(lifted, "three balloons on a foot lift them off their feet")
	await frames(480)
	check(s.center().y < y0 - 150.0 and _torso_tilt(s) > 2.2, "they float up, upside down (%.0f px up, tilt %.2f)" % [y0 - s.center().y, _torso_tilt(s)])
	check(s.mood == "scared" and s.weapon_id == "rifle", "kicking and still holding their rifle")
	var high := s.center().y
	w.apply_command(0, {"cmd": "unlink", "uid": s.uid})
	var down := await wait_steps_for(func(): return s.center().y > high + 100.0, 3.0)
	check(down and s.nails.is_empty() and w.links.is_empty(), "cut loose, down they come")


func _nails() -> void:
	print("📌 nails")
	await _fresh()
	var s := await _soldier(Vector2(0, 150))
	var hand := s.limb_point("larm_f", Vector2.ZERO)
	g.set_tool("nail")
	g._left_down(hand, _btn(hand, true))
	g._left_up(hand, _btn(hand, false))
	await frames(2)
	check(s.nails.size() == 1 and String(s.nails[0].part) == "larm_f", "📌 on a hand nails that hand (%s)" % (str(s.nails[0].part) if not s.nails.is_empty() else "none"))
	if s.nails.is_empty():
		return
	check(s.state == "ragdoll" and s.rig, "they hang there awake")
	var spot: Vector2 = s.parts.larm_f.to_global(FighterRig.nail_spot(s.parts.larm_f))
	await frames(240)
	var held: Vector2 = s.parts.larm_f.to_global(FighterRig.nail_spot(s.parts.larm_f))
	check(held.distance_to(spot) < 8.0 and s.state == "ragdoll" and s.rig_mode == "dangle", "and stay there, dangling (%.1f px off the nail)" % held.distance_to(spot))
	s.hurt(9999.0)
	await frames(60)
	held = s.parts.larm_f.to_global(FighterRig.nail_spot(s.parts.larm_f))
	check(not s.rig and s.nails.size() == 1 and held.distance_to(spot) < 8.0, "knocked out, they hang there floppy")
	s.revive()
	await frames(2)
	g._left_down(held, _btn(held, true))
	g._left_up(held, _btn(held, false))
	await frames(2)
	check(s.nails.is_empty(), "📌 again pulls the nail out")
	var up := await wait_steps_for(func(): return s.state == "stand", 5.0)
	check(up, "and they drop and get up")
	# nailed to a moving toy (a plank held in place, then slid up, like a Spinny Wheel's spoke)
	await frames(60)
	hand = s.limb_point("larm_f", Vector2.ZERO)
	var plank := w.spawn_toy("plank", hand + Vector2(40, 0))
	plank.nailed = true
	plank.update_freeze()
	await frames(2)
	w.apply_command(0, {"cmd": "nail", "uid": s.uid, "x": hand.x, "y": hand.y, "part": "larm_f"})
	await frames(1)
	check(not s.nails.is_empty() and int(s.nails[0].on) == plank.uid, "nailed where a toy is, the nail goes into the toy")
	if s.nails.is_empty():
		return
	var p0 := plank.global_position
	for i in 120:
		plank.global_position += Vector2(0, -1.0)
		PhysicsServer2D.body_set_state(plank.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, plank.global_transform)
		await frames(1)
	var p1: Vector2 = s.parts.larm_f.to_global(FighterRig.nail_spot(s.parts.larm_f))
	check(plank.global_position.distance_to(p0) > 100.0 and p1.distance_to(plank.to_global(s.nails[0].at)) < 10.0, "and they go where the toy goes (%.0f px off)" % p1.distance_to(plank.to_global(s.nails[0].at)))
	var d := w.serialize()
	var fe: Dictionary = d.fighters[0]
	check(fe.get("nails", []).size() == 1, "saved with its nail")
	w.restore(d)
	await frames(4)
	var s2 = w.fighters()[0] if not w.fighters().is_empty() else null
	check(s2 != null and s2.nails.size() == 1 and int(s2.nails[0].on) == int(fe.nails[0][1]), "loaded, nailed to the same toy again")
	g.set_tool("grab")


func _pose() -> void:
	print("⏸ posing")
	await _fresh()
	var s := await _soldier(Vector2(0, 150), "stick")
	w.apply_command(0, {"cmd": "pause", "on": true})
	await frames(1)
	var hand := s.limb_point("larm_f", Vector2(0, 5))
	w.apply_command(0, {"cmd": "grab", "uid": s.uid, "x": hand.x, "y": hand.y, "part": "larm_f"})
	var want := hand + Vector2(-20, -45)
	var d0 := 0.0
	for i in 20:
		var p := hand.lerp(want, (i + 1) / 20.0)
		w.apply_command(0, {"cmd": "drag", "x": p.x, "y": p.y})
		await frames(1)
	var la: FighterPart = s.parts.larm_f
	var tip := la.to_global(Vector2(0, la.half.y))
	d0 = tip.distance_to(want)
	check(s.state == "ragdoll" and s.rig and s.rig_mode == "hold", "paused, grabbing a limb poses it")
	check(d0 < hand.distance_to(want) * 0.6, "the hand reaches toward the mouse, bending the elbow (%.0f px off)" % d0)
	var inside := true
	for l in s.limits:
		var rel: float = wrapf((l[1] as FighterPart).rotation - (l[0] as FighterPart).rotation, -PI, PI)
		if (l[1] as FighterPart).part in ["uarm_f", "larm_f"] and (rel < float(l[2]) - 0.02 or rel > float(l[3]) + 0.02):
			inside = false
	check(inside, "never past how far the shoulder and elbow go")
	var c0 := s.center()
	w.apply_command(0, {"cmd": "release"})
	var tc: Vector2 = s.parts.torso.global_position
	w.apply_command(0, {"cmd": "grab", "uid": s.uid, "x": tc.x, "y": tc.y, "part": "torso"})
	w.apply_command(0, {"cmd": "drag", "x": tc.x + 50.0, "y": tc.y})
	await frames(1)
	w.apply_command(0, {"cmd": "release"})
	check(s.center().distance_to(c0 + Vector2(50, 0)) < 6.0, "grabbing the body moves all of them")
	var held_rel: float = wrapf(s.parts.larm_f.rotation - s.parts.uarm_f.rotation, -PI, PI)
	w.apply_command(0, {"cmd": "pause", "on": false})
	await frames(60)
	var rel2: float = wrapf(s.parts.larm_f.rotation - s.parts.uarm_f.rotation, -PI, PI)
	check(absf(rel2 - held_rel) < 0.35 and s.rig_mode == "hold", "unpaused, they hold the pose for a moment (elbow %.2f -> %.2f)" % [held_rel, rel2])
	var up := await wait_steps_for(func(): return s.state == "stand", 5.0)
	check(up, "then get back to standing")


func _bar() -> void:
	print("the fighter bar")
	await _fresh()
	var s := await _soldier(Vector2(0, 150))
	g.select(s.uid)
	g.hud.refresh_selection()
	await get_tree().process_frame   # (the bar's old buttons go)
	var txt := texts(g.hud.sel_box)
	check(txt.contains("🤸 Flop") and txt.contains("✂️"), "a standing fighter's bar has 🤸 Flop and ✂️")
	check(_press("🤸"), "pressing 🤸 Flop")
	await frames(2)
	check(s.state == "ragdoll" and s.flopped and not s.rig, "makes them all floppy")
	await frames(360)
	check(s.state == "ragdoll", "and they stay down")
	g.hud.refresh_selection()
	await get_tree().process_frame
	check(texts(g.hud.sel_box).contains("🧍 Stand"), "the bar now has 🧍 Stand")
	_press("🧍")
	var up := await wait_steps_for(func(): return s.state == "stand", 4.0)
	check(up and not s.flopped, "which gets them back up")
	w.undo()
	await frames(2)
	var s2 = w.fighters()[0] if not w.fighters().is_empty() else null
	check(s2 != null and s2.flopped and s2.state == "ragdoll", "↩️ Undo brings back the flop")
	# hovering a limb with a tool that holds one: it glows (drawing it must not fail)
	g.set_tool("rope")
	var hp: Vector2 = s2.parts.head.global_position if s2 and s2.parts.has("head") else Vector2.ZERO
	g.kit.update_hover(hp)
	g.queue_redraw()
	await get_tree().process_frame
	check(FighterArt.hit_limb(s2, hp) == "head", "with the rope in hand, the limb under the mouse is picked out")
	g.set_tool("grab")


func _friend() -> void:
	print("on a friend's screen")
	await _fresh()
	var s := await _soldier(Vector2(0, 150))
	var box := w.spawn_toy("wood_block", Vector2(250, 100))
	await frames(30)
	var foot := s.limb_point("shin_f", Vector2(0, 6))
	w.apply_command(0, {"cmd": "link", "kind": "rope", "a": box.uid, "ai": -1, "b": s.uid, "bi": -1,
		"ax": box.global_position.x, "ay": box.global_position.y, "bx": foot.x, "by": foot.y, "pb": "shin_f"})
	var hand := s.limb_point("larm_b", Vector2.ZERO)
	w.apply_command(0, {"cmd": "nail", "uid": s.uid, "x": hand.x, "y": hand.y, "part": "larm_b"})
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
	var sizes: Array = []
	for i in 3:
		var ds := NetCommon.delta_state(NetCommon.snapshot(host))
		tx.push(ds[0], ds[1])
		var pk := tx.packet(rx.last)
		sizes.append(pk.size())
		rx.take(NetCommon.decode(pk))
		NetCommon.apply_snapshot(friend, NetCommon.from_delta(rx))
		await frames(1)
	var fw: World = friend.world
	var pf = fw.things.get(s.uid)
	check(pf is Fighter and int(pf.net.get("nails", 0)) == 1 << FighterArt.NAIL_PARTS.find("larm_b"), "a friend sees the nailed hand")
	check(pf is Fighter and pf.net.has("parts") and (pf.net.parts as Dictionary).size() >= 10, "and the ragdoll's limbs")
	NetCommon.interpolate(fw, 1.0)
	var rl: Array = fw.link_view.remote_links
	var ok := rl.size() == 1 and int((rl[0].ends[1] as Array)[1]) <= NetCommon.ON_PART
	if ok:
		var want: Vector2 = s.parts.shin_f.to_global(w.links[0].lb)
		ok = (rl[0].b as Vector2).distance_to(want) < 6.0
	check(ok, "the rope's end is on their foot there too (sent as the limb, not where it is)")
	friend.world.queue_free()


func _ceiling() -> void:
	print("Upside-Down gravity")
	await _fresh()
	WorldTerrain.add_platform(w, PackedVector2Array([Vector2(-600, -40), Vector2(600, -40), Vector2(600, 0), Vector2(-600, 0)]), "stone")
	var s := await _soldier(Vector2(0, 150))
	w.set_gravity("flip")
	await frames(10)
	s.ragdoll(Vector2(0, 50))
	var up := await wait_steps_for(func(): return is_instance_valid(s) and s.state == "stand", 8.0)
	await frames(60)
	check(up and is_instance_valid(s) and s.state == "stand" and not w.in_ground(s.center()) and s.center().y > 0.0,
		"knocked over under Upside-Down gravity, they get up on the ceiling, not inside it")
	w.set_gravity("normal")


func _cap() -> void:
	print("only so many awake at once")
	await _fresh()
	var fs: Array = []
	for i in 30:
		fs.append(w.spawn_fighter("stick", Vector2(-870 + i * 60, 150), "red", "peaceful"))
	await frames(60)
	var n := 0
	for f in fs:
		if f.activate("dangle"):
			n += 1
	var rigs: int = fs.filter(func(f): return f.rig).size()
	check(n == FighterRig.MAX_ACTIVE_RIGS and rigs == FighterRig.MAX_ACTIVE_RIGS, "at most %d awake ragdolls (%d)" % [FighterRig.MAX_ACTIVE_RIGS, rigs])
	var all_up := await wait_steps_for(func(): return fs.all(func(f): return f.state == "stand"), 6.0)
	check(all_up, "and they all get back up")


func _stress() -> void:
	print("40 fighters yanked about, tied together and dropped")
	await _fresh()
	var blown0 := w.blown
	var fs: Array = []
	var kinds := ["soldier", "knight", "stick", "archer"]
	for i in 40:
		fs.append(w.spawn_fighter(kinds[i % 4], Vector2(-400 + (i % 20) * 40, 150 - (i / 20) * 90), "red" if i % 2 == 0 else "blue", "peaceful"))
	await frames(60)
	var parts := ["larm_f", "larm_b", "shin_f", "head", "torso", "shin_b"]
	for i in 40:
		var f: Fighter = fs[i]
		var at := f.limb_point(parts[i % 6], Vector2.ZERO)
		w.apply_command(i, {"cmd": "grab", "uid": f.uid, "x": at.x, "y": at.y, "part": parts[i % 6]})
	for i in range(0, 40, 4):
		var a: Fighter = fs[i]
		var b: Fighter = fs[i + 1]
		var pa := a.limb_point("larm_b", Vector2.ZERO)
		var pb := b.limb_point("larm_b", Vector2.ZERO)
		w.apply_command(100, {"cmd": "link", "kind": "rope" if i % 8 == 0 else "spring", "a": a.uid, "ai": -1, "b": b.uid, "bi": -1,
			"ax": pa.x, "ay": pa.y, "bx": pb.x, "by": pb.y, "pa": "larm_b", "pb": "larm_b"})
	var finite := true
	for step in 480:
		for i in 40:
			var tg := Vector2(-300 + 600 * fmod(i * 0.37 + step * 0.013 * (1 + i % 3), 1.0), -200 + 300 * float((step / 15 + i) % 3) / 2.0)
			w.apply_command(i, {"cmd": "drag", "x": tg.x, "y": tg.y})
		await frames(1)
		if step % 20 == 0:
			for f in fs:
				if is_instance_valid(f):
					for b in f.all_bodies():
						finite = finite and b.global_position.is_finite() and b.linear_velocity.is_finite()
	for i in 40:
		w.apply_command(i, {"cmd": "release"})
	await frames(480)
	var gone := 0
	var torn := 0
	for f in fs:
		if not is_instance_valid(f) or f.center().length() > 3000.0:
			gone += 1
			continue
		for b in f.all_bodies():
			finite = finite and b.global_position.is_finite()
		for l in f.limits:
			var a: FighterPart = l[0]
			var b: FighterPart = l[1]
			if is_instance_valid(a) and is_instance_valid(b) and a.to_global(l[4]).distance_to(b.to_global(l[5])) > Fighter.TEAR * maxf(1.0, f.size):
				torn += 1
	check(finite and gone == 0 and w.blown == blown0, "nobody flies apart or off the world (%d gone, %d thrown miles)" % [gone, w.blown - blown0])
	check(torn == 0, "and no limb comes off (%d joints apart)" % torn)
	var rigs: int = fs.filter(func(f): return is_instance_valid(f) and f.rig).size()
	check(rigs <= FighterRig.MAX_ACTIVE_RIGS, "never more than %d awake (%d)" % [FighterRig.MAX_ACTIVE_RIGS, rigs])


func _toys(id: String) -> Array:
	return w.toys().filter(func(t): return t.id == id)


## A fighter with a foot nailed down, pulled by the hand: up and away.
func _nail_and_pull(s: Fighter, by: Vector2, n: int) -> Vector2:
	var foot := s.limb_point("shin_b", Vector2(0, 8))
	w.apply_command(0, {"cmd": "nail", "uid": s.uid, "x": foot.x, "y": foot.y, "part": "shin_b"})
	await frames(5)
	var hand := s.limb_point("larm_f", Vector2(0, 6))
	w.apply_command(1, {"cmd": "grab", "uid": s.uid, "x": hand.x, "y": hand.y, "part": "larm_f"})
	await frames(1)
	await _drag(hand, hand + by, 20, 1)
	var most := 0.0
	for i in n:
		w.apply_command(1, {"cmd": "drag", "x": hand.x + by.x, "y": hand.y + by.y})
		await frames(1)
		most = maxf(most, float(s.stretch.get("larm_f", 0.0)))
		if s.popped.has("arm_f"):
			break
	return Vector2(most, 0)


# ------------------------------------------------------------------ 🧩 stretchy, pop-off limbs
func _stretchy() -> void:
	print("🧩 stretchy limbs")
	await _fresh()
	Settings.pop_limbs = false
	var s := await _soldier(Vector2(0, 150), "stick")
	var r := await _nail_and_pull(s, Vector2(60, -260), 180)
	check(r.x > 12.0 and fx_seen.has("limb_stretch"), "pulled hard, an arm stretches like rubber, creaking (%.0f px)" % r.x)
	check(s.popped.is_empty(), "with 🧩 Pop-off limbs off it only stretches")
	check(s.tricks and not FighterTricks.look(s).get("st", {}).is_empty(), "and it's drawn stretched")
	w.apply_command(1, {"cmd": "release"})
	var back := await wait_steps_for(func(): return s.stretch.is_empty(), 1.5)
	check(back, "let go, it springs back")
	# dragging someone free about only holds them up
	w.apply_command(0, {"cmd": "nail", "uid": s.uid})
	await frames(30)
	var t := await _soldier(Vector2(300, 150), "stick")
	var hand := t.limb_point("larm_f", Vector2(0, 6))
	w.apply_command(2, {"cmd": "grab", "uid": t.uid, "x": hand.x, "y": hand.y, "part": "larm_f"})
	await frames(1)
	var most := 0.0
	for i in 240:
		var p := hand + Vector2(sin(i * 0.05) * 200.0, -150.0 - cos(i * 0.04) * 80.0)
		w.apply_command(2, {"cmd": "drag", "x": p.x, "y": p.y})
		await frames(1)
		most = maxf(most, float(t.stretch.get("larm_f", 0.0)))
	check(t.popped.is_empty(), "swung about free, their arm stretches (%.0f px) but stays on" % most)
	w.apply_command(2, {"cmd": "release"})
	Settings.pop_limbs = true


func _pop_off() -> void:
	print("🧩 pop-off limbs")
	await _fresh()
	var s := await _soldier(Vector2(0, 150))
	var rifle := s.weapon_toy
	var joints := 0
	var r := await _nail_and_pull(s, Vector2(80, -320), 360)
	check(s.popped.has("arm_f") and fx_seen.has("limb_pop"), "pulled past where it stretches to, the arm pops off, POP! (stretched %.0f px)" % r.x)
	var t: Toy = s.popped.get("arm_f")
	check(t != null and is_instance_valid(t) and t.id == "pop_arm" and w.things.get(t.uid) == t, "it's a real toy now")
	check(w.grabs.has(1) and int(w.grabs[1].uid) == (t.uid if t else -1), "and the hand holding it holds the toy")
	check(not s.parts.has("larm_f") and not s.parts.has("uarm_f"), "it's gone from the ragdoll")
	check(s.weapon_toy == null and s.weapon_id == "", "the weapon went with the weapon hand")
	if t == null:
		return
	var to := t.global_position + Vector2(-200, 0)
	await _drag(t.global_position, to, 30, 1)
	await _hold(to, 30, 1)
	check(t.global_position.distance_to(to) < 40.0, "it can be dragged about")
	w.apply_command(1, {"cmd": "release"})
	if is_instance_valid(rifle):   # (wherever it bounced off to: close by)
		rifle.global_position = s.center() + Vector2(60, -30)
		rifle.linear_velocity = Vector2.ZERO
	await frames(int(FighterTricks.HOME_AFTER * 60.0))
	var home := await wait_steps_for(func(): return not s.popped.has("arm_f"), 5.0)
	check(home and fx_seen.has("limb_snap") and fx_seen.has("limb_home"), "lying loose, it floats back, sparkling, and clicks in (CLICK-BOING)")
	check(not is_instance_valid(t) or t.is_queued_for_deletion() or w.things.get(t.uid) != t, "the toy's gone")
	check(s.parts.has("larm_f") and s.parts.has("uarm_f"), "back on the ragdoll")
	joints = 0
	for l in s.limits:
		if (l[1] as FighterPart).part in ["uarm_f", "larm_f"]:
			joints += 1
	check(joints == 2 and s.pins.size() == s.limits.size(), "jointed on again (shoulder and elbow)")
	# its joints bend just as far as the other arm's, measured from straight
	# (FighterRagdoll._join), not from how it hung when it clicked in
	var lims := {}
	for l in s.limits:
		lims[(l[1] as FighterPart).part] = [snappedf(float(l[2]), 0.01), snappedf(float(l[3]), 0.01)]
	check(lims.get("uarm_f") == lims.get("uarm_b") and lims.get("larm_f") == lims.get("larm_b") and lims.has("larm_b"),
		"its shoulder and elbow bend from straight, like the other arm's (%s, %s)" % [str(lims.get("uarm_f")), str(lims.get("larm_f"))])
	await frames(30)
	var tor: FighterPart = s.parts.torso
	var ua: FighterPart = s.parts.uarm_f
	var la: FighterPart = s.parts.larm_f
	check(tor.to_global(Vector2(0, -14.0 * s.size)).distance_to(ua.to_global(Vector2(0, -ua.half.y))) < 6.0, "at the shoulder")
	var bend := wrapf(la.rotation - ua.rotation, -PI, PI)
	var el: Array = lims.get("larm_f", [0.0, 0.0])
	check(bend >= float(el[0]) - 0.3 and bend <= float(el[1]) + 0.3, "and its elbow bends only the way an elbow does (%.2f)" % bend)
	w.apply_command(0, {"cmd": "nail", "uid": s.uid})
	var up := await wait_steps_for(func(): return s.state == "stand", 5.0)
	check(up, "unnailed, they get back up")
	var armed := await wait_steps_for(func(): return s.weapon_id == "rifle", 2.0)
	check(armed, "and pick their rifle back up")


func _pop_more() -> void:
	print("🧩 a leg off: hopping; brought back; a Medic; a War Hammer; saved")
	await _fresh()
	var s := await _soldier(Vector2(0, 150), "stick", "red", "attack")
	var leg := FighterTricks.pop_limb(s, "leg_b", Vector2(100, -100))
	check(leg != null and s.popped.has("leg_b") and s.state == "stand", "a leg pops off someone standing")
	check(not FighterArt.limb_segs(s).has("thigh_b") and FighterArt.limb_segs(s).has("thigh_f"), "it's not drawn (or grabbed) any more")
	check(FighterTricks.walk_k(s) < 1.0, "they hop along slower on one leg")
	await frames(60)
	# brought back close to where it goes: CLICK
	w.apply_command(0, {"cmd": "grab", "uid": leg.uid, "x": leg.global_position.x, "y": leg.global_position.y})
	var sock := FighterTricks.socket(s, "leg_b")
	var peg_off: Vector2 = leg.global_position - leg.to_global(Vector2(-leg.w * 0.5 * leg.size_scale, 0))
	var close := false
	for i in 90:
		sock = FighterTricks.socket(s, "leg_b")
		var tg := sock + peg_off
		w.apply_command(0, {"cmd": "drag", "x": tg.x, "y": tg.y})
		await frames(1)
		if not s.popped.has("leg_b"):
			close = true
			break
	check(close and fx_seen.has("limb_snap"), "brought back close to the hip, it clicks straight back on")
	w.apply_command(0, {"cmd": "release"})
	# a Medic
	var a := FighterTricks.pop_limb(s, "arm_b") != null
	var m := w.spawn_fighter("medic", Vector2(160, 150), "red", "attack")
	var fixed := await wait_steps_for(func(): return s.popped.is_empty(), 4.0)
	check(a and fixed, "a Medic's heal puts a popped arm straight back")
	w.remove(m.uid, false)
	# a War Hammer
	var h := w.spawn_fighter("giant", Vector2(-300, 150), "blue", "peaceful")
	await frames(30)
	check(h.weapon_id == "hammer", "(a Giant has a War Hammer)")
	s.hurt_at(s.limb_point("larm_f", Vector2.ZERO), 10.0, Vector2(300, -100), h, "larm_f")
	check(s.popped.has("arm_f"), "a War Hammer whack knocks the arm right off")
	Settings.pop_limbs = false
	var hp0 := s.hp
	s.hurt_at(s.limb_point("shin_f", Vector2.ZERO), 5.0, Vector2(100, 0), h, "shin_f")
	check(not s.popped.has("leg_f") and s.hp < hp0, "with 🧩 off, it only hurts")
	Settings.pop_limbs = true
	# a soldier: one arm can't hold a rifle (two hands)
	var so := await _soldier(Vector2(400, 150))
	var rifle := so.weapon_toy
	FighterTricks.pop_limb(so, "arm_b")
	check(so.weapon_toy == null and is_instance_valid(rifle), "an arm off, a two-handed rifle is dropped")
	check(not so.equip(rifle), "and can't be picked up one-handed")
	# saved and loaded: back on
	FighterTricks.pop_limb(so, "leg_f")
	var d := w.serialize()
	var any_limb := false
	for e in d.toys:
		any_limb = any_limb or String(e.id).begins_with("pop_")
	check(not any_limb, "popped limbs aren't saved")
	w.restore(d)
	await frames(6)
	var ok := _toys("pop_arm").is_empty() and _toys("pop_leg").is_empty()
	for f in w.fighters():
		ok = ok and f.popped.is_empty()
	check(ok, "loaded, everyone has all their arms and legs")


# ------------------------------------------------------------------ ⚔️ a real grip
func _grip() -> void:
	print("⚔️ a real grip")
	await _fresh()
	w.battle_on = false
	var k := await _soldier(Vector2(0, 150), "knight")
	var sw := k.weapon_toy
	check(sw != null and sw.freeze and sw.collision_layer == 0, "standing, a sword is only put in the hand (quick)")
	k.ragdoll(Vector2(150, -100), true)
	await frames(2)
	check(k.weapon_toy == sw and k._grip != null and is_instance_valid(k._grip) and not sw.freeze and sw.collision_layer != 0,
		"tripped over, they hang on to it: a real grip, the sword a body of its own")
	var up := await wait_steps_for(func(): return k.state == "stand", 5.0)
	await frames(10)
	check(up and k.weapon_toy == sw and k._grip == null and sw.freeze, "back up, still holding it, put in the hand again")
	# swinging the sword knocks a block flying
	var hand := k.limb_point("larm_f", Vector2(0, 6))
	w.apply_command(0, {"cmd": "grab", "uid": k.uid, "x": hand.x, "y": hand.y, "part": "larm_f"})
	await _drag(hand, hand + Vector2(0, -200), 40)
	await _hold(hand + Vector2(0, -200), 60)
	check(k.rig and k._grip != null and k.weapon_toy == sw, "dangling, gripped (%s)" % k.rig_mode)
	var tip: Vector2 = sw.to_global(Vector2(sw.w * 0.3 * sw.facing, 0))
	var ball := w.spawn_toy("wood_block", hand + Vector2(150, -200))
	await frames(2)
	var b0 := ball.global_position
	await _drag(hand + Vector2(0, -200), hand + Vector2(260, -200), 12)
	await _hold(hand + Vector2(260, -200), 30)
	check(ball.global_position.distance_to(b0) > 30.0 or not is_instance_valid(ball), "a swing knocks a block away (%.0f px)" % ball.global_position.distance_to(b0))
	# a tug on the sword: YOINK!
	w.apply_command(0, {"cmd": "release"})
	await wait_steps_for(func(): return k.state == "stand", 5.0)
	await frames(20)
	tip = sw.global_position
	w.apply_command(0, {"cmd": "grab", "uid": sw.uid, "x": tip.x, "y": tip.y})
	await frames(1)
	check(w.grabs.has(0) and int(w.grabs[0].uid) == k.uid and w.grabs[0].get("wpn", false), "grabbing their sword takes hold of it in their hand")
	await _drag(tip, tip + Vector2(250, -80), 20)
	var got := await wait_steps_for(func():
		w.apply_command(0, {"cmd": "drag", "x": tip.x + 250.0, "y": tip.y - 80.0})
		return w.grabs.has(0) and int(w.grabs[0].uid) == sw.uid, 4.0)
	check(got and k.weapon_toy == null and fx_seen.has("yoink"), "they hang on a moment, then YOINK! it's yours")
	w.apply_command(0, {"cmd": "release"})
	# two Knights' swords clash
	await _fresh()
	w.battle_on = false
	var a := await _soldier(Vector2(-60, 150), "knight", "red")
	var b := await _soldier(Vector2(60, 150), "knight", "blue")
	a.facing = 1.0
	b.facing = -1.0
	var ha := a.limb_point("larm_f", Vector2(0, 6))
	var hb := b.limb_point("larm_f", Vector2(0, 6))
	w.apply_command(0, {"cmd": "grab", "uid": a.uid, "x": ha.x, "y": ha.y, "part": "larm_f"})
	w.apply_command(1, {"cmd": "grab", "uid": b.uid, "x": hb.x, "y": hb.y, "part": "larm_f"})
	for i in 150:
		var k2 := sin(i * 0.12)
		w.apply_command(0, {"cmd": "drag", "x": -30.0 + k2 * 40.0, "y": -40.0})
		w.apply_command(1, {"cmd": "drag", "x": 30.0 - k2 * 40.0, "y": -40.0 - k2 * 30.0})
		await frames(1)
	check(fx_seen.has("weapon_clash"), "two Knights' swords clash, CLANG!")
	w.apply_command(0, {"cmd": "release"})
	w.apply_command(1, {"cmd": "release"})
	check(w.blown == 0, "nothing thrown miles away")


# ------------------------------------------------------------------ 🪖 helmets
func _helmets() -> void:
	print("🪖 helmets and shields come off")
	await _fresh()
	w.battle_on = false
	var k := await _soldier(Vector2(0, 150), "knight")
	var h := w.spawn_fighter("giant", Vector2(-300, 150), "blue", "peaceful")
	await frames(20)
	var arm0 := k.armor
	k.hurt_at(k.limb_point("head", Vector2.ZERO), 12.0, Vector2(200, -100), h, "head")
	var hats := _toys("helmet")
	check(k.helmet == "" and hats.size() == 1 and String(hats[0].letter) == "knight" and fx_seen.has("helmet_pop"), "a War Hammer bonk on the head knocks the Knight's helmet off, DING! (a real toy: a Knight's helmet)")
	check(k.armor < arm0 and k.dizzy_t > 0.0 and fx_seen.has("head_bonk"), "BONK! dizzy, and less armor without it")
	if hats.is_empty():
		return
	var hat: Toy = hats[0]
	await frames(60)
	var st := await _soldier(Vector2(250, 150), "stick")
	check(st.equip(hat) and st.helmet == "knight", "it goes on someone else: a Knight's helmet still")
	var trex := w.spawn_fighter("trex", Vector2(-700, 100), "wild", "peaceful")
	await frames(60)
	var hat2 := FighterTricks.pop_helmet(st, Vector2(0, -100))
	await frames(60)
	hat2.global_position = trex.center() + Vector2(0, -20)
	check(WorldTools.equip_target(w, hat2) == trex, "dropped on a T-Rex, it's theirs to wear")
	check(trex.equip(hat2) and trex.helmet == "knight", "a T-Rex in a Knight's helmet")
	var d := w.serialize()
	w.restore(d)
	await frames(6)
	var ok := false
	for f in w.fighters():
		if f.type == "trex":
			ok = f.helmet == "knight"
	check(ok, "saved and loaded, still wearing it")
	# a shield
	await _fresh()
	var k2 := await _soldier(Vector2(0, 150), "knight")
	FighterTricks.pop_limb(k2, "arm_f")
	var sh := _toys("shield")
	check(not k2.shield and sh.size() == 1, "the shield arm off, the shield comes off too (a real toy)")
	FighterTricks.all_back(k2)
	await frames(30)
	if not sh.is_empty():
		check(k2.equip(sh[0]) and k2.shield, "and goes back on")


# ------------------------------------------------------------------ 🎯 hits on one limb
func _limb_hits() -> void:
	print("🎯 hits on one limb")
	await _fresh()
	w.battle_on = false
	var a := await _soldier(Vector2(-200, 150), "stick")
	var b := await _soldier(Vector2(200, 150), "stick")
	a.hurt_at(a.limb_point("head", Vector2.ZERO), 10.0, Vector2.ZERO, null)
	b.hurt_at(b.center(), 10.0, Vector2.ZERO, null)
	var da := a.max_hp - a.hp
	var db := b.max_hp - b.hp
	check(absf(da - db * FighterTricks.HEAD) < 0.5, "a hit on the head does %.1f× (%.1f vs %.1f)" % [FighterTricks.HEAD, da, db])
	check(a.dizzy_t > 0.0 and fx_seen.has("head_bonk") and a.plasters.has("head"), "BONK!, dizzy stars, and a band-aid on the head")
	check(FighterTricks.walk_k(a) < 1.0, "dizzy, they wobble about")
	await frames(int(FighterTricks.DIZZY * 120.0) + 10)
	check(a.dizzy_t <= 0.0, "for a moment")
	# the weapon arm
	await _fresh()
	w.battle_on = false
	var s := await _soldier(Vector2(0, 150))
	var dropped := false
	for i in 12:
		if s.weapon_toy == null:
			dropped = true
			break
		s.hp = s.max_hp
		s.hurt_at(s.limb_point("larm_f", Vector2.ZERO), 25.0, Vector2(150, 0), null, "larm_f")
		check(i > 0 or s.sore_t > 0.0, "hit on the weapon arm, they shake their sore hand")
		await frames(4)
	check(dropped and fx_seen.has("yoink"), "a heavy one can knock the weapon out of the hand, YOINK!")
	check(s.plasters.has("larm_f"), "a band-aid on that arm")
	# the legs
	await _fresh()
	w.battle_on = false
	var l := await _soldier(Vector2(0, 150), "stick")
	l.hurt_at(l.limb_point("shin_f", Vector2.ZERO), 6.0, Vector2(50, 0), null, "shin_f")
	check(l.limp_t > 0.0 and FighterTricks.walk_k(l) < 1.0 and l.plasters.has("shin_f"), "hit on a leg, they hop about on one foot")
	var o := l.pose()
	check((o.foot_f as Vector2).y < (o.foot_b as Vector2).y - 6.0, "holding the sore one up")
	var tripped := false
	for i in 20:
		l.hurt_at(l.limb_point("shin_f", Vector2.ZERO), 1.0, Vector2(320, -40), null, "shin_f")
		if l.state != "stand":
			tripped = true
			break
	check(tripped, "a hard kick at the legs trips them over")
	# a Medic's heart plasters
	await wait_steps_for(func(): return l.state == "stand", 5.0)
	l.hp = l.max_hp * 0.5
	l.dizzy_t = 1.0
	w.battle_on = true
	var m := w.spawn_fighter("medic", Vector2(140, 150), "red", "attack")
	var hearts := await wait_steps_for(func(): return int(l.plasters.get("shin_f", 0)) == 2, 6.0)
	check(hearts and l.heart_t > 0.0 and fx_seen.has("plaster_heart") and l.dizzy_t <= 0.0 and l.limp_t <= 0.0, "a Medic slaps on glowing heart plasters, and they're not dizzy or limping any more")
	w.remove(m.uid, false)


# ------------------------------------------------------------------ 🤲 catching
func _catching() -> void:
	print("🤲 catching a ledge or a rope")
	await _fresh()
	w.battle_on = false
	WorldTerrain.add_platform(w, PackedVector2Array([Vector2(-140, -60), Vector2(100, -60), Vector2(100, -20), Vector2(-140, -20)]), "stone")
	await frames(2)
	var s := w.spawn_fighter("stick", Vector2(116, -420), "red", "peaceful")
	s.facing = -1.0
	var caught := await wait_steps_for(func(): return not s._catch.is_empty(), 3.0)
	check(caught and s.rig_mode == "hang" and fx_seen.has("hand_catch"), "falling past a ledge, a hand catches it")
	var on_top := await wait_steps_for(func(): return s.state == "stand" and s.center().y < -60.0 and s.center().x < 100.0, 4.0)
	check(on_top, "and they climb up onto it (%s)" % str(s.center()))
	await frames(60)
	check(s.state == "stand" and s.center().y < -60.0, "standing on top")
	# a rope
	await _fresh()
	w.battle_on = false
	var top := w.spawn_toy("wood_block", Vector2(60, -300))
	top.nailed = true
	top.update_freeze()
	var bot := w.spawn_toy("wood_block", Vector2(420, 100))
	bot.nailed = true
	bot.update_freeze()
	await frames(30)
	w.apply_command(0, {"cmd": "link", "kind": "rope", "a": top.uid, "ai": -1, "b": bot.uid, "bi": -1,
		"ax": top.global_position.x, "ay": top.global_position.y, "bx": bot.global_position.x, "by": bot.global_position.y})
	await frames(2)
	var p := Geometry2D.get_closest_point_to_segment(Vector2(240, -100), top.global_position, bot.global_position)
	var r := w.spawn_fighter("stick", Vector2(p.x - 14.0, p.y - 300.0), "red", "peaceful")
	r.facing = 1.0
	var got := await wait_steps_for(func(): return not r._catch.is_empty(), 3.0)
	check(got and String(r._catch.get("kind", "")) == "rope", "falling past a rope, a hand catches it")
	var off := await wait_steps_for(func(): return r._catch.is_empty(), 6.0)
	check(off, "and lets go after a swing")
	var up := await wait_steps_for(func(): return r.state == "stand", 6.0)
	check(up and w.blown == 0, "landing on their feet")


# ------------------------------------------------------------------ 🎒 wearables
func _wearables() -> void:
	print("🎒 jetpack, parachute, bouncy boots")
	await _fresh()
	w.battle_on = false
	var j := await _soldier(Vector2(-300, 150), "stick")
	var jp := w.spawn_toy("jetpack", j.center() + Vector2(0, -20))
	check(WorldTools.equip_target(w, jp) == j and j.equip(jp) and String(j.gear.get("back", "")) == "jetpack", "dropped on someone, a jetpack goes on their back")
	var y0 := j.center().y
	j.jet_t = 1.0
	await frames(60)
	check(j.center().y < y0 - 40.0 and fx_seen.has("jet_puff"), "whoosh, up it lifts them (%.0f px)" % (y0 - j.center().y))
	var pc := await _soldier(Vector2(0, 150), "stick")
	var pt := w.spawn_toy("parachute", pc.center())
	check(pc.equip(pt), "a parachute goes on")
	pc.body.global_position = Vector2(0, -1500)
	pc.body.linear_velocity = Vector2.ZERO
	var opened := await wait_steps_for(func(): return pc.chute, 3.0)
	check(opened and fx_seen.has("chute_open"), "falling fast, it opens")
	await frames(30)
	check(pc.body.linear_velocity.y < FighterTricks.CHUTE_FALL + 40.0, "and they float down (%.0f px/s)" % pc.body.linear_velocity.y)
	var hp0 := pc.hp
	var landed := await wait_steps_for(func(): return pc.grounded, 20.0)
	await frames(10)
	check(landed and not pc.chute and pc.hp == hp0, "landing softly, it folds away")
	var bb := await _soldier(Vector2(300, 150), "stick")
	var plain := await _soldier(Vector2(500, 150), "stick")
	check(bb.equip(w.spawn_toy("bouncy_boots", bb.center())), "bouncy boots go on")
	await frames(30)
	var hb := []
	for f in [bb, plain]:
		var y1: float = f.center().y
		f.want_jump = true
		var top := y1
		for i in 90:
			await frames(1)
			top = minf(top, f.center().y)
		hb.append(y1 - top)
	check(float(hb[0]) > float(hb[1]) * 1.4, "bouncy boots jump much higher (%.0f vs %.0f px)" % [hb[0], hb[1]])
	bb.body.global_position = Vector2(300, -900)
	var hp1 := bb.hp
	fx_seen.clear()
	await wait_steps_for(func(): return fx_seen.has("boing"), 5.0)
	check(fx_seen.has("boing") and bb.hp == hp1, "a big drop: BOING, no bump")
	var d := w.serialize()
	w.restore(d)
	await frames(6)
	var gear := {}
	for f in w.fighters():
		for k in f.gear:
			gear[f.gear[k]] = true
	check(gear.has("jetpack") and gear.has("parachute") and gear.has("bouncy_boots"), "saved and loaded, still wearing them")


# ------------------------------------------------------------------ 📡 a friend's screen
func _tricks_friend() -> void:
	print("🧩 on a friend's screen")
	await _fresh()
	w.battle_on = false
	var s := await _soldier(Vector2(0, 150), "stick")
	var jp := w.spawn_toy("jetpack", s.center())
	s.equip(jp)
	FighterTricks.pop_limb(s, "arm_b")
	s.hurt_at(s.limb_point("head", Vector2.ZERO), 5.0, Vector2.ZERO, null)
	await frames(2)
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
	for i in 3:
		var ds := NetCommon.delta_state(NetCommon.snapshot(host))
		tx.push(ds[0], ds[1])
		var pk := tx.packet(rx.last)
		rx.take(NetCommon.decode(pk))
		NetCommon.apply_snapshot(friend, NetCommon.from_delta(rx))
		await frames(1)
	var fw: World = friend.world
	var pf = fw.things.get(s.uid)
	var lk: Dictionary = FighterTricks.look(pf) if pf is Fighter else {}
	check(pf is Fighter and pf.tricks and (lk.get("miss", {}) as Dictionary).has("arm_b"), "a friend sees the arm missing")
	check((lk.get("gear", {}) as Dictionary).get("back", "") == "jetpack" and lk.has("dizzy") and (lk.get("pl", {}) as Dictionary).has("head"), "and the jetpack, the dizzy stars and the band-aid")
	var limb = fw.things.get(s.popped.arm_b.uid) if s.popped.has("arm_b") else null
	check(limb is Toy and limb.id == "pop_arm", "and the popped arm, a toy")
	check(not FighterArt.limb_segs(pf).has("uarm_b"), "drawn without it")
	friend.world.queue_free()


# ------------------------------------------------------------------ lots at once
func _tricks_stress() -> void:
	print("🧩 limbs yanked off 20 fighters, 10 pairs of swords clashing, helmets flying")
	await _fresh()
	w.battle_on = false
	var blown0 := w.blown
	var fs: Array = []
	for i in 20:
		fs.append(w.spawn_fighter(["stick", "soldier"][i % 2], Vector2(-500 + i * 50, 150), "red", "peaceful"))
	var ks: Array = []
	for i in 20:
		ks.append(w.spawn_fighter("knight", Vector2(-500 + (i / 2) * 100 + (i % 2) * 40, -60), "red" if i % 2 == 0 else "blue", "peaceful"))
	await frames(60)
	var popped := 0
	for i in 20:
		var f: Fighter = fs[i]
		if i % 3 == 0:
			f.ragdoll(Vector2(randf_range(-300, 300), -300))
		for key in FighterTricks.LIMBS:
			if FighterTricks.pop_limb(f, key, Vector2(randf_range(-600, 600), randf_range(-700, 0))) != null:
				popped += 1
	var hats := 0
	for i in 20:
		var k: Fighter = ks[i]
		if FighterTricks.pop_helmet(k, Vector2(randf_range(-900, 900), randf_range(-1200, -200))) != null:
			hats += 1
		k.activate("dangle")
	# grab and yank the popped limbs about, and the knights' hands together
	var limbs: Array = w.toys().filter(func(t): return t.id.begins_with("pop_"))
	for i in mini(limbs.size(), 30):
		var t: Toy = limbs[i]
		w.apply_command(200 + i, {"cmd": "grab", "uid": t.uid, "x": t.global_position.x, "y": t.global_position.y})
	for i in 20:
		var k: Fighter = ks[i]
		var hk := k._hand_world()
		w.apply_command(i, {"cmd": "grab", "uid": k.uid, "x": hk.x, "y": hk.y, "part": "larm_f"})
	var finite := true
	for step in 360:
		for i in 20:
			var mid := Vector2(-480 + (i / 2) * 100 + 20, -120)
			var tg := mid + Vector2((1 if i % 2 == 0 else -1) * sin(step * 0.15 + i) * 40.0, cos(step * 0.11) * 30.0)
			w.apply_command(i, {"cmd": "drag", "x": tg.x, "y": tg.y})
		for i in mini(limbs.size(), 30):
			var tg := Vector2(-400 + 800 * fmod(i * 0.31 + step * 0.01, 1.0), -250 + 200 * sin(step * 0.05 + i))
			w.apply_command(200 + i, {"cmd": "drag", "x": tg.x, "y": tg.y})
		await frames(1)
		if step % 20 == 0:
			for f in fs + ks:
				if is_instance_valid(f):
					for b in f.all_bodies():
						finite = finite and b.global_position.is_finite() and b.linear_velocity.is_finite()
	for i in 20:
		w.apply_command(i, {"cmd": "release"})
	for i in 30:
		w.apply_command(200 + i, {"cmd": "release"})
	var all_back := false
	for step in 120 * 14:
		await frames(1)
		if step > 120 * 12 and fs.all(func(f): return is_instance_valid(f) and f.popped.is_empty()):
			all_back = true
	var gone := 0
	var torn := 0
	for f in fs + ks:
		if not is_instance_valid(f) or f.center().length() > 3000.0:
			gone += 1
			continue
		for b in f.all_bodies():
			finite = finite and b.global_position.is_finite()
		for l in f.limits:
			var a: FighterPart = l[0]
			var b: FighterPart = l[1]
			if is_instance_valid(a) and is_instance_valid(b) and a.to_global(l[4]).distance_to(b.to_global(l[5])) > Fighter.TEAR * maxf(1.0, f.size):
				torn += 1
	check(popped >= 60 and hats >= 15, "(%d limbs popped off, %d helmets flying)" % [popped, hats])
	check(fx_seen.has("weapon_clash"), "swords clash")
	check(finite and gone == 0 and w.blown == blown0, "nobody flies apart or off the world (%d gone, %d thrown miles)" % [gone, w.blown - blown0])
	check(all_back and torn == 0, "every limb back on, every joint together (%d apart)" % torn)
	var stray := w.toys().filter(func(t): return t.id.begins_with("pop_")).size()
	check(stray == 0, "no popped limbs left lying about (%d)" % stray)


class _Fake extends RefCounted:
	var world: World
	var cam = null
	var hud = null
	var net = null


class _FakeNet extends RefCounted:
	func players_snapshot() -> Array:
		return []
