extends TestBase
## Beasts' jaws, necks, trunks, tails, legs and wings (BeastParts, BeastAI,
## BeastArt): a Brachiosaurus's three-piece neck (a rope from its head, sliding
## down it, riding in its saddle), a dog fetching a thrown ball back, a T-Rex
## chomping someone (or a go-kart), shaking and tossing them, an elephant's
## trunk throwing things and a wet one's water jet putting out a fire, a
## stegosaurus's tail batting a block, beasts' legs and wings to grab and nail,
## what a friend sees, saving while a dog carries a ball, standing beasts still
## one cheap body, and 10 Brachiosauruses yanked by the head and 10
## stegosauruses whipping in a pile without anything flying apart.
## godot --headless --path . -- --test=beasts

var g: Game
var w: World
var fx_seen: Array = []
var beast_fx: Array = []


## (frames() waits physics steps here: the playground's clock)
func _init() -> void:
	frames_are_steps = true


func _ready() -> void:
	seed(11)
	await get_tree().process_frame
	g = Game.new()
	add_child(g)
	g.begin({"world": "canvas", "mode": "solo"})
	w = g.world
	w.fx.connect(_on_fx)
	await frames(2)
	await _one_body()
	await _brachio()
	await _rope_from_head()
	await _neck_slide()
	await _saddle()
	await _fetch()
	await _chomp()
	await _chomp_kart()
	await _trunk()
	await _spray()
	await _whip()
	await _legs()
	await _friend()
	await _save()
	await _stress_brachios()
	await _stress_stegos()
	finish()


# ------------------------------------------------------------------ helpers
func _on_fx(n: String, a: Dictionary) -> void:
	fx_seen.append(n)
	if n == "beast":
		beast_fx.append(String(a.get("k", "")))


func _fresh() -> void:
	w.set_paused(false)
	w.set_gravity("normal")
	w.load_world("canvas", false)
	w.battle_on = false
	g.drag = {}
	g.select(-1)
	g.set_tool("grab")
	fx_seen.clear()
	beast_fx.clear()
	await frames(2)


func _beast(kind: String, at: Vector2, team := "red", pers := "peaceful") -> Fighter:
	var f := w.spawn_fighter(kind, at, team, pers)
	await frames(90)
	return f


func _drag(from: Vector2, to: Vector2, n: int, pid := 0) -> void:
	for i in n:
		var p := from.lerp(to, float(i + 1) / n)
		w.apply_command(pid, {"cmd": "drag", "x": p.x, "y": p.y})
		await frames(1)


func _hold(at: Vector2, n: int, pid := 0) -> void:
	for i in n:
		w.apply_command(pid, {"cmd": "drag", "x": at.x, "y": at.y})
		await frames(1)


func _speed(f: Fighter) -> float:
	var top := 0.0
	for b in f.all_bodies():
		top = maxf(top, b.linear_velocity.length())
	return top


## Joints of `f` pulled apart (see Fighter.TEAR).
func _torn(f: Fighter) -> int:
	var n := 0
	for l in f.limits:
		var a: FighterPart = l[0]
		var b: FighterPart = l[1]
		if is_instance_valid(a) and is_instance_valid(b) and a.to_global(l[4]).distance_to(b.to_global(l[5])) > Fighter.TEAR * maxf(1.0, f.size):
			n += 1
	return n


func _finite(fs: Array) -> bool:
	for f in fs:
		if is_instance_valid(f):
			for b in f.all_bodies():
				if not (b.global_position.is_finite() and b.linear_velocity.is_finite()):
					return false
	return true


# ------------------------------------------------------------------ checks
func _one_body() -> void:
	print("standing beasts stay cheap")
	await _fresh()
	var ok := true
	var x := -900.0
	for kind in ["brachio", "trex", "dog", "wolf", "elephant", "stego", "ptero"]:
		var f := w.spawn_fighter(kind, Vector2(x, 100), "red", "peaceful")
		x += 300.0
		await frames(2)
		if f.state != "stand" or f.all_bodies().size() != 1 or not f.parts.is_empty() or not f.limits.is_empty():
			ok = false
			print("    %s: %d bodies" % [kind, f.all_bodies().size()])
	check(ok, "every beast standing is still one body (no jaw, neck or tail pieces until it falls over)")


func _brachio() -> void:
	print("a Brachiosaurus's neck and tail")
	await _fresh()
	var b := await _beast("brachio", Vector2(0, 100))
	var shapes: Array = []
	for c in b.body.get_children():
		if c is CollisionShape2D:
			shapes.append(String(c.name))
	check(shapes.has("Neck") and shapes.has("Head") and shapes.has("Cantle"), "standing, its one body has a neck, a head and a saddle back to bump into (%s)" % ", ".join(shapes))
	var segs := FighterArt.limb_segs(b)
	check(segs.has("neck1") and segs.has("neck2") and segs.has("neck3") and segs.has("tail") and segs.has("tail2") and segs.has("shin_f"),
		"its neck (3 pieces), tail (2) and legs glow under the mouse")
	b.ragdoll(Vector2.ZERO, true)
	await frames(2)
	var names := ["neck1", "neck2", "neck3", "head", "tail", "tail2", "thigh_f", "shin_f", "thigh_b", "shin_b"]
	var has_all := true
	for k in names:
		has_all = has_all and b.parts.has(k)
	check(has_all and not b.parts.has("jaw"), "knocked over: neck in 3 pieces, tail in 2, real legs (%s)" % ", ".join(b.parts.keys()))
	await frames(60)
	var ok := true
	for k in ["neck1", "neck2", "neck3"]:
		var p = b.parts.get(k)
		ok = ok and p != null and (p as FighterPart).global_position.is_finite()
	check(ok and _torn(b) == 0, "and it holds together lying there")
	# grabbed by the head, the whole neck comes along (an awake ragdoll)
	b.revive()
	var up := await wait_steps_for(func(): return b.state == "stand", 6.0)
	check(up and b.all_bodies().size() == 1, "it gets back up as one body")
	var head := b.limb_point("head", Vector2.ZERO)
	w.apply_command(0, {"cmd": "grab", "uid": b.uid, "x": head.x, "y": head.y, "part": "head"})
	await frames(1)
	check(b.state == "ragdoll" and b.held_part == "head", "grabbed by the head it's an awake ragdoll, held by its head")
	await _drag(head, head + Vector2(-120, -80), 40)
	await _hold(head + Vector2(-120, -80), 60)
	var hp: FighterPart = b.parts.get("head")
	check(hp != null and hp.global_position.distance_to(head + Vector2(-120, -80)) < 60.0 and _torn(b) == 0,
		"the head goes with the grab, the neck bending behind it")
	w.apply_command(0, {"cmd": "release"})
	await frames(30)


func _rope_from_head() -> void:
	print("a swing hanging from its head")
	await _fresh()
	var b := await _beast("brachio", Vector2(0, 100))
	var head := b.limb_point("head", Vector2.ZERO)
	var seat := w.spawn_toy("wood_block", head + Vector2(40, 140))
	await frames(2)
	w.apply_command(0, {"cmd": "link", "kind": "rope", "a": seat.uid, "ai": -1, "b": b.uid, "bi": -1,
		"ax": seat.global_position.x, "ay": seat.global_position.y, "bx": head.x, "by": head.y, "pb": "head"})
	await frames(2)
	var l: Link = w.links[0] if not w.links.is_empty() else null
	check(l != null and l.part_b == "head", "a rope can be tied to its head (%s)" % (l.part_b if l else "none"))
	if l == null:
		return
	await frames(180)
	check(l.valid() and l.world_b().distance_to(b.limb_point("head", l.kb)) < 3.0 and seat.global_position.y > head.y + 40.0,
		"the block hangs from it like a swing")
	check(b.state == "stand", "and it stays standing (%s)" % b.state)


func _neck_slide() -> void:
	print("sliding down its neck")
	await _fresh()
	var b := await _beast("brachio", Vector2(0, 100))
	var top := b.limb_point("neck3", Vector2.ZERO)
	var neck := b.limb_point("neck1", Vector2.ZERO)
	var sp := BeastAI.saddle_point(b)
	var s := w.spawn_fighter("stick", top + Vector2(0, -50), "red", "peaceful")
	await frames(2)
	s.ragdoll(Vector2.ZERO, true)
	var d0 := s.center().distance_to(sp)
	var y0 := s.center().y
	var on_neck := false
	for i in 110:
		await frames(1)
		if s.center().distance_to(neck) < 80.0:
			on_neck = true
	check(on_neck and s.center().y > y0 + 60.0 and s.center().distance_to(sp) < d0 - 60.0,
		"a stick figure dropped on its neck slides down it (%.0f px down, %.0f px nearer the saddle)" % [s.center().y - y0, d0 - s.center().distance_to(sp)])
	var sat := await wait_steps_for(func(): return s.seat == b.uid, 4.0)
	check(sat and s.state == "stand", "into the saddle, sitting up in it")


func _saddle() -> void:
	print("riding in the saddle")
	await _fresh()
	var b := await _beast("brachio", Vector2(0, 100))
	var s := await _beast("stick", Vector2(400, 100))
	s.max_hp = 500.0
	s.hp = 500.0
	var sp := BeastAI.saddle_point(b)
	var c0 := s.center()
	w.apply_command(0, {"cmd": "grab", "uid": s.uid, "x": c0.x, "y": c0.y, "part": "torso"})
	await _drag(c0, Vector2(c0.x, sp.y - 260.0), 30)
	await _drag(Vector2(c0.x, sp.y - 260.0), sp + Vector2(0, -60), 40)
	await _hold(sp + Vector2(0, -60), 20)
	w.apply_command(0, {"cmd": "release"})
	await frames(2)
	check(s.seat == b.uid and s.state == "stand", "a fighter let go over the saddle sits in it")
	check(beast_fx.has("saddle"), "Giddy-up!")
	# it walks off with them on its back
	b.body.linear_velocity = Vector2(200, 0)
	var x0 := b.center().x
	for i in 90:
		b.move = 1.0
		await frames(1)
	sp = BeastAI.saddle_point(b)
	check(b.center().x > x0 + 40.0 and s.seat == b.uid and s.center().distance_to(sp) < 70.0, "and rides along (%.0f px from the saddle)" % s.center().distance_to(sp))
	# a Wiggly too
	var jw := w.spawn_wiggly("bloop", sp + Vector2(0, -200))
	await frames(10)
	var jc := jw.com
	w.apply_command(1, {"cmd": "grab", "uid": jw.uid, "x": jc.x, "y": jc.y})
	await _drag(jc, sp + Vector2(0, -40), 30, 1)
	w.apply_command(1, {"cmd": "release"})
	await frames(2)
	var riders: Array = b.get_meta("riders", [])
	check(riders.has(jw.uid) and s.seat == 0, "a Wiggly dropped in the saddle rides there instead (one in the saddle at a time)")
	for i in 120:
		b.move = -1.0
		await frames(1)
	check(jw.com.distance_to(BeastAI.saddle_point(b)) < 80.0, "and goes along with it (%.0f px off)" % jw.com.distance_to(BeastAI.saddle_point(b)))
	# pulled off
	jc = jw.com
	w.apply_command(1, {"cmd": "grab", "uid": jw.uid, "x": jc.x, "y": jc.y})
	await _drag(jc, jc + Vector2(400, -100), 30, 1)
	w.apply_command(1, {"cmd": "release"})
	await frames(30)
	check(not (b.get_meta("riders", []) as Array).has(jw.uid), "pulled off, it's off")


func _fetch() -> void:
	print("🐕 fetch")
	await _fresh()
	var d := await _beast("dog", Vector2(0, 150))
	var ball := w.spawn_toy("beach_ball", Vector2(-250, 0))
	await frames(10)
	var from := ball.global_position
	w.apply_command(0, {"cmd": "grab", "uid": ball.uid, "x": from.x, "y": from.y})
	await _hold(from, 30)
	# a throw to the right
	await _drag(from, from + Vector2(140, -60), 6)
	w.apply_command(0, {"cmd": "release"})
	var thrown_at := from + Vector2(140, -60)
	var chasing := await wait_steps_for(func(): return String(d.beast_job.get("job", "")) == "fetch", 2.0)
	check(chasing, "a dog runs after a thrown ball")
	var got := await wait_steps_for(func(): return int(ball.extra.get("mouth", 0)) == d.uid, 8.0)
	check(got and d.shows("jaw"), "picks it up in its mouth")
	var back := await wait_steps_for(func(): return d.beast_job.is_empty(), 9.0)
	await frames(60)
	check(back and not ball.extra.has("mouth") and absf(ball.global_position.x - thrown_at.x) < 160.0,
		"and brings it back to whoever threw it (%.0f px off)" % absf(ball.global_position.x - thrown_at.x))
	check(beast_fx.has("fetch"), "WOOF!")


func _chomp() -> void:
	print("🦖 chomp, shake and toss")
	await _fresh()
	w.battle_on = true
	var r := await _beast("trex", Vector2(-150, 100), "red", "attack")
	var s := await _beast("soldier", Vector2(120, 150), "blue", "peaceful")
	s.max_hp = 400.0
	s.hp = 400.0
	var hp0 := s.hp
	var got := await wait_steps_for(func(): return String(r.beast_job.get("job", "")) == "chomp", 8.0)
	check(got and int(r.beast_job.get("uid", 0)) == s.uid, "a T-Rex gets someone in its jaws")
	if not got:
		return
	check(s.state == "ragdoll" and r.shows("jaw") and r.shows("shake"), "and shakes them about")
	await frames(10)   # (pulled in...)
	var far := 0.0
	var moved := 0.0
	var last := s.center()
	for i in 30:
		await frames(1)
		far = maxf(far, s.center().distance_to(BeastAI.mouth_point(r)))
		moved += s.center().distance_to(last)
		last = s.center()
	check(far < 80.0 and moved > 30.0, "held right in its mouth (%.0f px), wiggling (%.0f px)" % [far, moved])
	var tossed := await wait_steps_for(func(): return r.beast_job.is_empty(), 1.5)
	await frames(1)
	var tor: FighterPart = s.parts.get("torso")
	var vy := tor.linear_velocity.y if tor else 0.0
	check(tossed and vy < -700.0 and beast_fx.has("toss"), "then tosses them sky-high (%.0f px/s up)" % -vy)
	check(s.dizzy_t > 0.0, "seeing stars")
	check(hp0 - s.hp <= float(r.def.dmg) + 0.5, "no worse than its bite (%.0f of %.0f)" % [hp0 - s.hp, float(r.def.dmg)])
	var top := s.center().y
	for i in 120:
		await frames(1)
		top = minf(top, s.center().y)
	check(top < 100.0 - 250.0, "way up (%.0f px)" % (100.0 - top))
	var up := await wait_steps_for(func(): return s.state == "stand", 8.0)
	check(up and s.alive() and w.blown == 0, "and come down, get up and carry on (%s, %.0f hp)" % [s.state, s.hp])


func _chomp_kart() -> void:
	print("🦖 chomping a go-kart")
	await _fresh()
	var r := await _beast("trex", Vector2(-150, 100), "red", "peaceful")
	var m := BeastAI.mouth_point(r)
	var kart := w.spawn_toy("go_kart", m + Vector2(30, 0))
	var got := await wait_steps_for(func(): return String(r.beast_job.get("job", "")) == "chomp", 3.0)
	check(got and int(r.beast_job.get("uid", 0)) == kart.uid, "a go-kart right by its mouth gets chomped")
	var tossed := await wait_steps_for(func(): return r.beast_job.is_empty(), 2.0)
	await frames(1)
	check(tossed and kart.linear_velocity.y < -600.0 and not kart.extra.has("mouth"), "and tossed (%.0f px/s up)" % -kart.linear_velocity.y)
	await frames(240)
	check(w.blown == 0 and kart.global_position.is_finite(), "and it comes back down")


func _trunk() -> void:
	print("🐘 trunk")
	await _fresh()
	var e := await _beast("elephant", Vector2(-100, 100), "red", "peaceful")
	var ball := w.spawn_toy("beach_ball", BeastAI.trunk_point(e, 0.0))
	var got := await wait_steps_for(func(): return String(e.beast_job.get("job", "")) == "trunk", 6.0)
	check(got and int(e.beast_job.get("uid", 0)) == ball.uid and e.shows("trunk"), "an elephant's trunk grabs a ball lying about")
	var hi := ball.global_position.y
	var thrown := false
	for i in 120:
		await frames(1)
		hi = minf(hi, ball.global_position.y)
		if e.beast_job.is_empty():
			thrown = true
			break
	await frames(1)
	check(thrown and hi < e.center().y - 40.0, "lifts it up")
	check(ball.linear_velocity.x * e.facing > 300.0 and beast_fx.has("yeet"), "and YEETs it (%.0f px/s)" % ball.linear_velocity.length())
	# and someone in a fight
	await _fresh()
	w.battle_on = true
	e = await _beast("elephant", Vector2(-100, 100), "red", "attack")
	var s := await _beast("stick", BeastAI.trunk_point(e, 0.0) + Vector2(10, 0), "blue", "peaceful")
	s.max_hp = 500.0
	s.hp = 500.0
	got = await wait_steps_for(func(): return String(e.beast_job.get("job", "")) == "trunk" and int(e.beast_job.get("uid", 0)) == s.uid, 10.0)
	check(got, "it grabs someone it's fighting with its trunk")
	var flew := false
	var thrown2 := await wait_steps_for(func():
		return e.beast_job.is_empty(), 2.0)
	for i in 20:
		await frames(1)
		flew = flew or _speed(s) > 500.0
	check(thrown2 and flew, "and throws them")
	check(w.blown == 0, "nothing thrown miles away")


func _spray() -> void:
	print("🐘 water jet")
	await _fresh()
	var e := await _beast("elephant", Vector2(-200, 100), "red", "peaceful")
	e.wet = 1.0
	var fire := {"p": Vector2(180, 180), "r": 60.0, "t": 30.0}
	w.fires.append(fire)
	var s := await _beast("stick", Vector2(140, 150), "blue", "peaceful")
	s.ignite(20.0, 1.0)
	var spraying := await wait_steps_for(func(): return String(e.beast_job.get("job", "")) == "spray", 2.0)
	check(spraying and e.shows("spray"), "a wet elephant sprays water at a fire")
	var out := await wait_steps_for(func(): return not w.fires.has(fire) or float(fire.t) <= 0.0, 6.0)
	check(out, "and puts it out (PSSSH!)")
	check(s.burning <= 0.0 and s.wet > 0.3, "and the burning stick figure by it, soaking them")
	check(beast_fx.has("splash"), "splash")
	var dry := await wait_steps_for(func(): return e.beast_job.is_empty(), 4.0)
	check(dry, "until it's run out of water")
	e.wet = 0.0
	w.fires.append({"p": Vector2(100, 180), "r": 60.0, "t": 30.0})
	await frames(120)
	check(e.beast_job.is_empty(), "a dry elephant can't")


func _whip() -> void:
	print("🦕 tail whip")
	await _fresh()
	var st := await _beast("stego", Vector2(-200, 100), "red", "peaceful")
	var dir := st.facing
	var en := await _beast("knight", st.center() + Vector2(dir * 300.0, -40.0), "blue", "peaceful")
	var block := w.spawn_toy("wood_block", st.center() + Vector2(dir * 130.0, -20.0))
	await frames(40)
	st.target = en
	FighterAI.attack(st, en.center(), "beast")
	check(st.facing == -dir and String(st.beast_job.get("job", "")) == "whip", "a stegosaurus attacking turns its back to whip its tail")
	var x0 := block.global_position.x
	var y0 := block.global_position.y
	var batted := await wait_steps_for(func(): return beast_fx.has("bat") and block.linear_velocity.x * dir > 350.0, 1.0)
	var fast := block.linear_velocity.length()
	var top := y0
	for i in 30:
		await frames(1)
		top = minf(top, block.global_position.y)
	check(batted and (block.global_position.x - x0) * dir > 80.0 and top < y0 - 30.0,
		"its tail scoops up the block behind it and bats it flying (%.0f px/s)" % fast)
	# a squad
	await _fresh()
	w.battle_on = true
	st = await _beast("stego", Vector2(-200, 100), "red", "attack")
	var squad: Array = []
	for i in 3:
		var j := w.spawn_wiggly("bloop", Vector2(-40 + i * 40, 100))
		squad.append(j)
	en = await _beast("knight", Vector2(160, 150), "blue", "peaceful")
	en.max_hp = 2000.0
	en.hp = 2000.0
	var flung := await wait_steps_for(func():
		for j in squad:
			if j.com_vel.length() > 300.0:
				return true
		return false, 8.0)
	check(flung, "and Wigglies too")
	# an awake (dangling) one lashes its tail
	await _fresh()
	st = await _beast("stego", Vector2(0, 100), "red", "peaceful")
	var c := st.center()
	w.apply_command(0, {"cmd": "grab", "uid": st.uid, "x": c.x, "y": c.y, "part": "torso"})
	await _drag(c, c + Vector2(0, -200), 30)
	var bend := 0.0
	for i in 240:
		w.apply_command(0, {"cmd": "drag", "x": c.x, "y": c.y - 200.0})
		await frames(1)
		var t1 = st.parts.get("tail")
		var tor = st.parts.get("torso")
		if t1 and tor:
			bend = maxf(bend, absf((t1 as FighterPart).angular_velocity - (tor as FighterPart).angular_velocity))
	check(bend > 6.0 and _torn(st) == 0, "held up, it lashes its tail (%.1f rad/s)" % bend)
	w.apply_command(0, {"cmd": "release"})
	await frames(30)


func _legs() -> void:
	print("legs and wings")
	await _fresh()
	var d := await _beast("dog", Vector2(0, 150))
	var ok := true
	for k in ["shin_f", "tail", "head"]:
		var got := FighterArt.hit_limb(d, d.limb_point(k, Vector2.ZERO))
		if got != k and not (k == "shin_f" and got == "thigh_f"):
			ok = false
			print("    %s -> %s" % [k, got])
	check(ok, "the leg, tail or head under the mouse glows on a dog standing")
	var foot := d.limb_point("shin_b", Vector2(0, 4))
	w.apply_command(0, {"cmd": "grab", "uid": d.uid, "x": foot.x, "y": foot.y, "part": "shin_b"})
	await frames(1)
	check(d.state == "ragdoll" and d.held_part == "shin_b" and d.parts.has("thigh_b"), "grabbed by a back leg, it's a ragdoll with real legs, held by that leg")
	await _drag(foot, foot + Vector2(0, -200), 30)
	await _hold(foot + Vector2(0, -200), 60)
	var sh: FighterPart = d.parts.get("shin_b")
	check(sh != null and sh.to_global(Vector2(0, sh.half.y)).distance_to(foot + Vector2(0, -200)) < 40.0 and _torn(d) == 0, "dangling upside down by it")
	w.apply_command(0, {"cmd": "release"})
	await wait_steps_for(func(): return d.state == "stand", 5.0)
	# 📌 a nail through a leg
	var knee := d.limb_point("thigh_f", Vector2.ZERO)
	w.apply_command(0, {"cmd": "nail", "uid": d.uid, "x": knee.x, "y": knee.y, "part": "thigh_f"})
	await frames(2)
	check(d.nails.size() == 1 and String(d.nails[0].part) == "thigh_f", "📌 nails go through a beast's leg")
	await frames(120)
	check(d.state == "ragdoll" and _torn(d) == 0, "and it hangs there")
	# wings
	await _fresh()
	var p := await _beast("ptero", Vector2(0, 0))
	var segs := FighterArt.limb_segs(p)
	check(segs.has("wing_f") and segs.has("wing_b"), "a pterodactyl's wings glow under the mouse")
	var wing := p.limb_point("wing_f", Vector2.ZERO)
	w.apply_command(0, {"cmd": "grab", "uid": p.uid, "x": wing.x, "y": wing.y, "part": "wing_f"})
	await frames(1)
	check(p.held_part == "wing_f" and p.parts.has("wing_b"), "and can be grabbed by a wing")
	await _drag(wing, wing + Vector2(100, -100), 30)
	check(_torn(p) == 0, "without it coming off")
	w.apply_command(0, {"cmd": "release"})
	await frames(10)


func _friend() -> void:
	print("on a friend's screen")
	await _fresh()
	w.battle_on = true
	var r := await _beast("trex", Vector2(-300, 100), "red", "attack")
	var s := await _beast("soldier", Vector2(-30, 150), "blue", "peaceful")
	s.max_hp = 500.0
	s.hp = 500.0
	var b := await _beast("brachio", Vector2(500, 100))
	var hd := b.limb_point("neck2", Vector2.ZERO)
	w.apply_command(0, {"cmd": "nail", "uid": b.uid, "x": hd.x, "y": hd.y, "part": "neck2"})
	await wait_steps_for(func(): return String(r.beast_job.get("job", "")) == "chomp", 8.0)
	await frames(10)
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
		rx.take(NetCommon.decode(tx.packet(rx.last)))
		NetCommon.apply_snapshot(friend, NetCommon.from_delta(rx))
		await frames(1)
	var fw: World = friend.world
	var pr = fw.things.get(r.uid)
	check(pr is Fighter and pr.shows("jaw") and pr.shows("shake"), "a friend sees the T-Rex's jaws shut on someone, shaking")
	var pb = fw.things.get(b.uid)
	var bits := 1 << FighterArt.NAIL_PARTS.find("neck2")
	check(pb is Fighter and int(pb.net.get("nails", 0)) == bits, "and the nail in the Brachiosaurus's neck")
	var pp: Dictionary = pb.net.get("parts", {}) if pb is Fighter else {}
	check(pp.has("neck1") and pp.has("neck3") and pp.has("tail2") and pp.has("shin_b"), "and its neck, tail and legs where they are")
	friend.world.queue_free()


func _save() -> void:
	print("saved with a ball in its mouth")
	await _fresh()
	var d := await _beast("dog", Vector2(0, 150))
	var ball := w.spawn_toy("beach_ball", Vector2(300, 50))
	ball.linear_velocity = Vector2(300, -100)
	await wait_steps_for(func(): return int(ball.extra.get("mouth", 0)) == d.uid, 8.0)
	check(int(ball.extra.get("mouth", 0)) == d.uid, "(the dog has the ball)")
	var data := w.serialize()
	w.restore(data)
	await frames(4)
	var balls: Array = w.toys().filter(func(t): return t.id == "beach_ball")
	var dogs: Array = w.fighters().filter(func(f): return f.type == "dog")
	check(balls.size() == 1 and dogs.size() == 1 and not balls[0].extra.has("mouth") and dogs[0].beast_job.is_empty(),
		"loaded: the ball's dropped, the dog's free")
	await frames(120)
	check(w.blown == 0 and balls[0].global_position.is_finite(), "and nothing's stuck")


func _stress_brachios() -> void:
	print("10 Brachiosauruses yanked by the head")
	await _fresh()
	var blown0 := w.blown
	var fs: Array = []
	for i in 10:
		fs.append(w.spawn_fighter("brachio", Vector2(-1200 + i * 260, 100), "red" if i % 2 == 0 else "blue", "peaceful"))
	await frames(60)
	for i in 10:
		var f: Fighter = fs[i]
		var at := f.limb_point("head", Vector2.ZERO)
		w.apply_command(i, {"cmd": "grab", "uid": f.uid, "x": at.x, "y": at.y, "part": "head"})
	var finite := true
	for step in 420:
		for i in 10:
			var tg := Vector2(-900 + 1800 * fmod(i * 0.37 + step * 0.011 * (1 + i % 3), 1.0), -350 + 300 * float((step / 20 + i) % 3) / 2.0)
			w.apply_command(i, {"cmd": "drag", "x": tg.x, "y": tg.y})
		await frames(1)
		if step % 20 == 0:
			finite = finite and _finite(fs)
	for i in 10:
		w.apply_command(i, {"cmd": "release"})
	await frames(360)
	var gone := 0
	var torn := 0
	for f in fs:
		if not is_instance_valid(f) or f.center().length() > 4000.0:
			gone += 1
			continue
		torn += _torn(f)
	finite = finite and _finite(fs)
	check(finite and gone == 0 and w.blown == blown0, "nothing flies apart or off the world (%d gone, %d thrown miles)" % [gone, w.blown - blown0])
	check(torn == 0, "and no neck comes off (%d joints apart)" % torn)


func _stress_stegos() -> void:
	print("10 stegosauruses whipping in a pile")
	await _fresh()
	w.battle_on = true
	var blown0 := w.blown
	var fs: Array = []
	for i in 10:
		fs.append(w.spawn_fighter("stego", Vector2(-300 + (i % 5) * 120, 100 - (i / 5) * 120), "red" if i % 2 == 0 else "blue", "attack"))
	for i in 6:
		w.spawn_toy("wood_block", Vector2(-260 + i * 90, 0))
	await frames(30)
	# some of them knocked over into a heap (awake, lashing about), the rest fighting
	for i in range(0, 10, 2):
		var f: Fighter = fs[i]
		var c := f.center()
		w.apply_command(i, {"cmd": "grab", "uid": f.uid, "x": c.x, "y": c.y, "part": "torso"})
	var finite := true
	for step in 360:
		for i in range(0, 10, 2):
			w.apply_command(i, {"cmd": "drag", "x": -100.0 + 40.0 * sin(step * 0.05 + i), "y": -150.0 + 30.0 * cos(step * 0.07 + i)})
		await frames(1)
		if step % 20 == 0:
			finite = finite and _finite(fs)
	for i in range(0, 10, 2):
		w.apply_command(i, {"cmd": "release"})
	await frames(480)
	var gone := 0
	var torn := 0
	for f in fs:
		if not is_instance_valid(f) or f.center().length() > 4000.0:
			gone += 1
			continue
		torn += _torn(f)
	finite = finite and _finite(fs)
	check(beast_fx.has("bat") or fx_seen.has("hit"), "they whip away at each other")
	check(finite and gone == 0 and w.blown == blown0, "nothing flies apart or off the world (%d gone, %d thrown miles)" % [gone, w.blown - blown0])
	check(torn == 0, "and no tail comes off (%d joints apart)" % torn)


class _Fake extends RefCounted:
	var world: World
	var cam = null
	var hud = null
	var net = null


class _FakeNet extends RefCounted:
	func players_snapshot() -> Array:
		return []
