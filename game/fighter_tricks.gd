class_name FighterTricks
## Cartoon limb tricks, for Fighter. Zero blood: a fighter is a wooden action
## figure, a toy, never anyone getting hurt.
##   🧩 stretchy limbs: pulled hard (FighterRig: a grab), an arm or a leg
##      stretches thin like rubber; pulled past POP it pops off at its peg
##      (or a War Hammer knocks it off) and is a real toy you can grab, throw
##      and glue. Loose for HOME_AFTER, brought close to where it goes, or a
##      Medic's heal, and it floats back and clicks into place. Missing a leg
##      a fighter hops; missing an arm, no two-handed weapons.
##   🎯 hits on one limb (hurt_part): a bonk on the head (more damage, dizzy
##      stars, and the helmet can fly off), on the weapon arm (YOINK!, a sore
##      hand to shake), on a leg (a trip, or hopping on one foot). Bonked
##      limbs get a band-aid; a Medic slaps on a glowing heart plaster.
##   🪖 helmets and shields come off as real toys (and go on someone else).
##   🎒 wearables: 🚀 Jetpack, 🪂 Parachute, 🟢 Bouncy Boots.
##   🤲 catching a rope or a ledge while falling (hang, swing, climb up).
## Fighter.tricks says whether any of it is going on: everyone else costs one
## check a step. Everything here takes the fighter; all the state stays in
## Fighter. (The grip of a weapon in an awake ragdoll's hand is FighterRig's.)

const POP := 52.0            # px (× size): a limb pulled this far past where it reaches pops off...
const POP_HOLD := 0.3        # s: ...pulled that hard this long (a quick fling only stretches it)
const SLACK := 16.0          # px (× size): a pull this hard is only holding someone up
const HELD_BACK := 240.0     # px/s: it only pops off while the body stays put (nailed, tied, pulled both ways); swung about free, it only stretches
const HOME_AFTER := 2.5      # s: a popped limb lying loose floats back after this
const HOME_NEAR := 40.0      # px: brought this close to where it goes, it clicks straight back
const HOME_SPEED := 560.0    # px/s: floating back
const HEAD := 1.4            # a bonk on the head hurts this much more
const DIZZY := 1.5           # s of dizzy stars
const LIMP := 2.5            # s of hopping on one foot
const SORE := 1.2            # s of shaking a sore hand
const HEART := 6.0           # s a Medic's heart plasters glow
const MAX_PLASTERS := 4
const PLASTER := 25.0        # s a band-aid stays on
const LIMBS := {"arm_f": ["uarm_f", "larm_f"], "arm_b": ["uarm_b", "larm_b"], "leg_f": ["thigh_f", "shin_f"], "leg_b": ["thigh_b", "shin_b"]}
const TWO_HANDED := ["rifle", "shotgun", "mg", "sniper", "bazooka", "flamethrower", "bow", "hammer", "axe", "spear"]
## The hats a big bonk knocks off, and how much armor each gives (it comes off with it).
const HATS := {"army": 0.05, "knight": 0.1, "viking": 0.05, "beret": 0.0, "medic": 0.0}
const JET_UP := 2.2          # 🚀 thrust, × gravity
const JET_MAX := 430.0       # px/s: the fastest a jetpack climbs
const CHUTE_OPEN := 430.0    # 🪂 falling faster than this (px/s), it opens...
const CHUTE_FALL := 110.0    # ...and floats down this slowly
const BOOTS_JUMP := 1.35     # 🟢 jumps this much faster (nearly twice as high)
const BOOTS_BOUNCE := 380.0  # px/s: 🟢 landing faster than this, BOING (and no bump)
const CATCH_R := 30.0        # px (× size): a hand this close to a rope or a ledge catches it
const CATCH_FALL := 160.0    # px/s: only falling faster than this
const CATCH_AGAIN := 1.2     # s: let go, no catching again for this long
const NONE := {}


static func _w(f: Fighter) -> World:
	return f.world as World


## "arm_f" for "uarm_f" or "larm_f", "leg_b" for "thigh_b" or "shin_b"; "" otherwise.
static func limb_of(part: String) -> String:
	if part.length() < 6:
		return ""
	var side := part.substr(part.length() - 1)
	if part.begins_with("uarm_") or part.begins_with("larm_"):
		return "arm_" + side
	if part.begins_with("thigh_") or part.begins_with("shin_"):
		return "leg_" + side
	return ""


## Is limb `key` ("arm_f"...) on (here, or on a friend's screen)?
static func has_limb(f: Fighter, key: String) -> bool:
	if f.puppet:
		return not (look(f).get("miss", NONE) as Dictionary).has(key)
	return not f.popped.has(key)


## Is part `part` ("larm_f", "head"...) on?
static func has_part(f: Fighter, part: String) -> bool:
	var k := limb_of(part)
	return k == "" or has_limb(f, k)


# ------------------------------------------------------------ each step
## Every physics step while anything is going on (Fighter.tricks).
static func step(f: Fighter, dt: float) -> void:
	if f.puppet:
		return
	f.dizzy_t = maxf(0.0, f.dizzy_t - dt)
	f.limp_t = maxf(0.0, f.limp_t - dt)
	f.sore_t = maxf(0.0, f.sore_t - dt)
	if not f.plasters.is_empty():
		f._plaster_t -= dt
		if f._plaster_t <= 0.0:
			f.plasters.clear()   # (all better)
			f._trick_key += 1
	if f.heart_t > 0.0:
		f.heart_t -= dt
		if f.heart_t <= 0.0:
			for k in f.plasters.keys():
				if int(f.plasters[k]) == 2:
					f.plasters.erase(k)
			f._trick_key += 1
	if f.dizzy_t > 0.0 and f.state == "stand":
		f.cool = maxf(f.cool, 0.15)   # (seeing stars: no attacking)
	if f.sore_t > 0.0:
		f.cool = maxf(f.cool, minf(f.sore_t, 0.6))
	# a stretched limb springs back when nobody's pulling it
	if not f.stretch.is_empty() and f._pull_frame < Engine.get_physics_frames() - 1:
		for k in f.stretch.keys():
			var v := float(f.stretch[k]) * exp(-dt * 14.0)
			if v < 0.5:
				f.stretch.erase(k)
			else:
				f.stretch[k] = v
		f._pull_t = 0.0
	if not f.popped.is_empty():
		_homes(f, dt)
	if not f.gear.is_empty() or f.chute:
		_gear(f, dt)
	if not f._catch.is_empty() and (f.state == "stand" or not f.rig):
		let_go(f)   # (got up, or went floppy: the hand let go)
	f.tricks = f.dizzy_t > 0.0 or f.limp_t > 0.0 or f.sore_t > 0.0 or f.heart_t > 0.0 or not f.stretch.is_empty() \
		or not f.popped.is_empty() or not f.plasters.is_empty() or not f.gear.is_empty() or not f._catch.is_empty() or f.chute


## How fast it walks, × (hopping on one leg, or dizzy: staggering about).
static func walk_k(f: Fighter) -> float:
	var k := 1.0
	if f.limp_t > 0.0 or f.popped.has("leg_f") or f.popped.has("leg_b"):
		k *= 0.6
	if f.dizzy_t > 0.0:
		k *= 0.5
		f.move = clampf(f.move * 0.5 + sin(f.t * 6.0 + f.uid) * 0.6, -1.0, 1.0)
	return k


## Just before it jumps: with a 🚀 jetpack, a jetpack hop instead (the AI's
## hop over a wall).
static func before_jump(f: Fighter) -> void:
	if f.want_jump and f.grounded and String(f.gear.get("back", "")) == "jetpack" and f.alive():
		f.want_jump = false
		f.stuck_t = 0.0
		f.jet_t = maxf(f.jet_t, 0.5)


## After it walks: hopping along on one foot (a leg missing, or sore).
static func after_walk(f: Fighter, dt: float) -> void:
	f._hop_t = maxf(0.0, f._hop_t - dt)
	var one_leg := f.limp_t > 0.0 or f.popped.has("leg_f") or f.popped.has("leg_b")
	if one_leg and f.grounded and absf(f.move) > 0.1 and f._hop_t <= 0.0:
		f._hop_t = 0.32
		var g: Vector2 = _w(f).gravity_dir()
		var up := -g if g != Vector2.ZERO else Vector2.UP
		f.body.linear_velocity += up * 200.0 * sqrt(maxf(0.6, f.size))


## Something bumped into it (Fighter.on_part_impact; only with Fighter.tricks
## or a toy): 🟢 bouncy boots land with a BOING and no bump (true: that's
## all); a toy falling on its head, BONK! (dizzy).
static func impact(f: Fighter, other, closing: float, at: Vector2, hit: Vector2) -> bool:
	var w := _w(f)
	if f.tricks and String(f.gear.get("feet", "")) == "bouncy_boots" and closing > BOOTS_BOUNCE and not (other is Toy) and not (other is FighterPart):
		var g: Vector2 = w.gravity_dir()
		if g == Vector2.ZERO or (at - f.center()).dot(g) < 0.0:
			return false   # (feet first only)
		if f.state == "stand" and is_instance_valid(f.body):
			var v := f.body.linear_velocity
			v -= g * v.dot(g)
			f.body.linear_velocity = v - g * minf(closing * 0.6, 820.0)
			w.fx_event("boing", {"p": at, "big": closing > 700.0})
		return true
	if other is Toy and f.state == "stand" and f.alive() and f.dizzy_t <= 0.5 and hit.length() > 380.0 \
			and not (other as Toy).extra.has("proj") and not (other as Toy).driving() and f._hitter_mass(other) > 0.6 \
			and quick_part(f, at) == "head":
		_bonk(f, clampf(hit.length() * f._hitter_mass(other) * 0.01, 5.0, 30.0), hit * 0.3, false)
		f.tricks = true
	return false


## The standing pose `o` (Fighter.pose_from), changed for what's going on: a
## sore leg held up (hopping), a missing one's partner straight under it, a
## sore hand shaken about. (Here, or a friend's copy.)
static func adjust_pose(f: Fighter, o: Dictionary) -> void:
	var s := f.size
	var lk := look(f) if f.puppet else NONE
	var limp := ""
	var sore := false
	if f.puppet:
		limp = String(lk.get("limp", ""))
		sore = bool(lk.get("sore", false))
		var miss: Dictionary = lk.get("miss", NONE)
		if limp == "" and miss.has("leg_f") != miss.has("leg_b"):
			limp = "f" if miss.has("leg_f") else "b"
	else:
		if f.limp_t > 0.0:
			limp = f._limp_side
		elif f.popped.has("leg_f") != f.popped.has("leg_b"):
			limp = "f" if f.popped.has("leg_f") else "b"   # (the one that's gone: it hops on the other)
		sore = f.sore_t > 0.0
	if limp != "":
		# hopping on the other leg: this one's knee pulled up
		var hip: Vector2 = o.hip
		o["knee_" + limp] = hip + Vector2(7.0, 12.0) * s
		o["foot_" + limp] = hip + Vector2(0.0, 22.0) * s
		var other := "b" if limp == "f" else "f"
		o["knee_" + other] = hip + Vector2(1.0, 19.0) * s
		o["foot_" + other] = hip + Vector2(0.0, 38.0) * s
	if sore:
		var sh: Vector2 = o.shoulder
		var shake := sin(f.t * 40.0) * 3.0 * s
		o.elbow_f = sh + Vector2(12.0, 6.0 + shake * 0.5) * s
		o.hand_f = sh + Vector2(24.0, 2.0 + shake) * s


# ------------------------------------------------------------ 🧩 stretchy, pop-off limbs
## A grab pulling part `part` toward `target` (WorldCommands.drive_grabs, every
## step, before it pulls): how hard. How far the hand is from the mouse beyond
## what its own speed explains is how hard the rest of the body holds it back
## (dragging someone free along, it's about nothing; nailed, tied or tugged
## the other way, it's the whole distance). That stretches the limb; past
## POP for POP_HOLD it pops off (with 🧩 Pop-off limbs on in ⚙️ Settings).
## A grab that took hold of the weapon (`g.wpn`) tugs it out of the hand.
static func pulled(f: Fighter, part: PhysicsBody2D, g: Dictionary, target: Vector2, dt: float) -> void:
	if f.puppet or not (part is FighterPart) or _w(f).paused:
		return
	var fp := part as FighterPart
	var pa: Vector2 = fp.to_global(g.get("local", Vector2.ZERO))
	var v := Vector2.ZERO
	var st := PhysicsServer2D.body_get_direct_state(fp.get_rid())
	if st:
		v = st.get_velocity_at_local_position(pa - st.transform.origin)
	var tension := pa.distance_to(target) - v.length() / 16.0
	var s := f.size
	if g.get("wpn", false) and f.weapon_toy and is_instance_valid(f.weapon_toy):
		# tugging their weapon: they hold on a moment (a Knight longer), then YOINK!
		f.yank_t += dt * clampf((tension - 12.0 * s) / 30.0, 0.0, 3.0) / maxf(0.4, FighterRig.brace_time(f) * 0.6)
		if f.yank_t >= 1.0:
			_yoink_to_grab(f, g, target)
			return
	var key := limb_of(fp.part)
	if key == "":
		return
	var pop := POP * s
	var px := clampf(tension - SLACK * s, 0.0, pop * 1.15)
	var was := float(f.stretch.get(fp.part, 0.0))
	px = lerpf(was, px, minf(1.0, dt * 14.0))
	f._pull_frame = Engine.get_physics_frames()
	if px < 0.5 and was < 0.5:
		f.stretch.erase(fp.part)
		f._pull_t = 0.0
		return
	f.stretch[fp.part] = px
	f.tricks = true
	var w := _w(f)
	if px > pop * 0.3 and w.vision_time - f._creak_t > 0.55:
		f._creak_t = w.vision_time
		w.fx_event("limb_stretch", {"p": pa, "k": clampf(px / pop, 0.0, 1.0)})   # a creaky rubber sound
	# (digging in against a pull, a fighter's arm stretches, but holds on; and
	# someone swung about free only stretches: their body goes along)
	var tor = f.parts.get("torso")
	var stuck: bool = is_instance_valid(tor) and tor is FighterPart and (tor as FighterPart).linear_velocity.length() < HELD_BACK * maxf(1.0, s)
	if px >= pop and stuck and Settings.pop_limbs and f.rig_mode != "brace":
		f._pull_t += dt
		if f._pull_t >= POP_HOLD:
			pop_limb(f, key, (target - pa).limit_length(400.0) * 2.0)
	else:
		f._pull_t = maxf(0.0, f._pull_t - dt * 2.0)


## Pulled out of their hand by a player's grab: the grab holds the weapon now.
static func _yoink_to_grab(f: Fighter, g: Dictionary, target: Vector2) -> void:
	var w := _w(f)
	var wt := f.weapon_toy
	f.yank_t = 0.0
	f._drop_weapon((target - wt.global_position).limit_length(300.0) * 2.0)
	f.weapon_id = ""
	for pid in w.grabs.keys():
		if is_same(w.grabs[pid], g):
			g.uid = wt.uid
			g.local = Vector2.ZERO
			g.erase("part")
			g.erase("pname")
			g.erase("wpn")
			f.held_by.erase(pid)
	if f.held_by.is_empty():
		f.held_part = ""
	w.fx_event("yoink", {"p": wt.global_position})


## Where limb `key` joins on (the shoulder or the hip), on the body.
static func socket(f: Fighter, key: String) -> Vector2:
	return f.limb_point("torso", Vector2(0.0, (-14.0 if key.begins_with("arm") else 14.0) * f.size))


## Limb `key`'s joint end (shoulder, hip) and far end (hand, foot), standing or not.
static func limb_ends(f: Fighter, key: String) -> Array:
	var names: Array = LIMBS[key]
	if f.state != "stand":
		var up = f.parts.get(names[0])
		var lo = f.parts.get(names[1])
		if is_instance_valid(up) and is_instance_valid(lo) and up is FighterPart and lo is FighterPart:
			return [(up as FighterPart).to_global(Vector2(0.0, -(up as FighterPart).half.y)), (lo as FighterPart).to_global(Vector2(0.0, (lo as FighterPart).half.y))]
	var sg := FighterRagdoll.person_segs(f, f.center(), f.pose())
	var a: Array = sg[names[0]]
	var b: Array = sg[names[1]]
	return [(a[0] as Vector2) + Vector2(0.0, -float(a[2]) * 0.5).rotated(float(a[1])), (b[0] as Vector2) + Vector2(0.0, float(b[2]) * 0.5).rotated(float(b[1]))]


## Limb `key` pops off at its peg, POP!: a real toy now (thrown along by `vel`).
## A grab holding it holds the toy now; a rope or glue on it stays on it.
## Gives back the toy (null if it can't: 🧩 off in ⚙️ Settings, a beast...).
static func pop_limb(f: Fighter, key: String, vel := Vector2.ZERO) -> Toy:
	if f.puppet or f.beast or not LIMBS.has(key) or f.popped.has(key) or not Settings.pop_limbs:
		return null
	var w := _w(f)
	var ends := limb_ends(f, key)
	var root: Vector2 = ends[0]
	var far: Vector2 = ends[1]
	var arm := key.begins_with("arm")
	var id := "pop_arm" if arm else "pop_leg"
	var t := w.spawn_toy(id, (root + far) * 0.5, (far - root).angle(), f.size, Combat.PROJ[id])
	if t == null:
		return null
	t.letter = "%s:%d" % [key, f.uid]
	t.color = f.team_color() if arm else f.team_color().darkened(0.55)
	t.extra.limb_of = f.uid
	t.extra.limb = key
	t.extra.loose_t = 0.0
	var base := Vector2.ZERO
	var names: Array = LIMBS[key]
	if f.state == "stand" and is_instance_valid(f.body):
		base = f.body.linear_velocity
	elif is_instance_valid(f.parts.get(names[1])) and f.parts.get(names[1]) is FighterPart:
		base = (f.parts.get(names[1]) as FighterPart).linear_velocity
	var up: Vector2 = -w.gravity_dir() if w.gravity_dir() != Vector2.ZERO else Vector2.UP
	t.linear_velocity = (base + vel + up * 180.0).limit_length(1800.0)
	t.angular_velocity = randf_range(-10.0, 10.0)
	for b in f.all_bodies():
		t.add_collision_exception_with(b)
	f.popped[key] = t
	for n in names:
		f.stretch.erase(n)
	f._pull_t = 0.0
	f.tricks = true
	f._trick_key += 1
	_take_off(f, key, t)
	# the weapon goes with the weapon hand (and a shield with the arm it's on);
	# one arm left can't hold a two-handed weapon
	if f.weapon_toy and is_instance_valid(f.weapon_toy) and (key == "arm_f" or f.weapon_id in TWO_HANDED and arm):
		f._drop_weapon(t.linear_velocity * 0.5)
		f.weapon_id = ""
	if key == "arm_f" and f.shield:
		pop_shield(f, t.linear_velocity * 0.5)
	w.fx_event("limb_pop", {"p": root, "s": f.size})
	return t


## Limb `key`'s parts come off the ragdoll (and what's on them goes onto `t`).
static func _take_off(f: Fighter, key: String, t: Toy) -> void:
	var w := _w(f)
	var names: Array = LIMBS[key]
	# a hand holding it: it holds the popped limb now
	for pid in w.grabs.keys():
		var g: Dictionary = w.grabs[pid]
		if int(g.uid) != f.uid or g.get("fwhole", false):
			continue
		var gp = g.get("part")
		var on: bool = String(g.get("pname", "")) in names or (is_instance_valid(gp) and gp is FighterPart and (gp as FighterPart).part in names)
		if not on:
			continue
		var at: Vector2 = (gp as FighterPart).to_global(g.get("local", Vector2.ZERO)) if is_instance_valid(gp) and gp is FighterPart else t.global_position
		g.uid = t.uid
		g.local = t.to_local(at)
		g.erase("part")
		g.erase("pname")
		g.erase("wpn")
		f.held_by.erase(pid)
	if f.held_by.is_empty():
		f.held_part = ""
	# 📌 nails through it come out
	for n in f.nails.duplicate():
		if String(n.part) in names:
			FighterRig.unnail(f, String(n.part))
	# ropes and glue on it stay on it
	for l: Link in w.links:
		if l.broken:
			continue
		for end in 2:
			var body: PhysicsBody2D = l.a if end == 0 else l.b
			var pname: String = l.part_a if end == 0 else l.part_b
			if not is_instance_valid(body) or not (body is FighterPart) or (body as FighterPart).fighter != f or not (pname in names):
				continue
			var at := l.world_a() if end == 0 else l.world_b()
			if end == 0:
				l.a = t
				l.la = t.to_local(at)
				l.part_a = ""
				l.uid_a = t.uid
			else:
				l.b = t
				l.lb = t.to_local(at)
				l.part_b = ""
				l.uid_b = t.uid
			if l.kind == "glue" or l.kind == "hinge":
				for j in l.pins:
					if is_instance_valid(j):
						j.queue_free()
				l.pins.clear()
				l.build(w.pin_parent)
		if l.a == l.b:
			l.destroy()
	if f.state == "stand" or f.parts.is_empty():
		return
	# the parts and their joints go
	for i in range(f.limits.size() - 1, -1, -1):
		var lb: FighterPart = f.limits[i][1]
		if is_instance_valid(lb) and lb.part in names:
			if i < f.pins.size():
				if is_instance_valid(f.pins[i]):
					(f.pins[i] as Node).queue_free()
				f.pins.remove_at(i)
			f.limits.remove_at(i)
	for n in names:
		var p = f.parts.get(n)
		if p != null and is_instance_valid(p):
			(p as Node).queue_free()
		f.parts.erase(n)
		f._rest_at.erase(n)
	f._tgt = PackedFloat32Array()
	f._tgt_at = -100
	f._hold = PackedFloat32Array()   # (a paused pose went joint by joint)


## A popped limb on its way home: lying loose for HOME_AFTER, it floats back
## (sparkling) and clicks on; brought close enough, it clicks straight on;
## gone (rubbed out), it grows straight back.
static func _homes(f: Fighter, dt: float) -> void:
	var w := _w(f)
	for key in f.popped.keys():
		var t = f.popped[key]
		if not is_instance_valid(t) or not (t is Toy) or w.things.get((t as Toy).uid) != t:
			snap_back(f, key)
			continue
		var toy := t as Toy
		var sock := socket(f, key)
		var peg := toy.to_global(Vector2(-toy.w * 0.5 * toy.size_scale, 0.0))
		var held := false
		for g in w.grabs.values():
			if int(g.uid) == toy.uid:
				held = true
		var stuck: bool = toy.nailed or toy.frozen_t > 0.0 or toy.bubble_t > 0.0 or not w.links_of(toy.uid).is_empty()
		var near := peg.distance_to(sock) < HOME_NEAR * maxf(1.0, f.size)
		if not near:
			toy.extra.away = true   # (it went away first: just popped, it's still right there)
		elif toy.extra.has("away") and (held or toy.extra.has("home")):
			snap_back(f, key)   # brought back close to where it goes: CLICK
			continue
		if held or stuck:
			toy.extra.loose_t = 0.0
			if toy.extra.has("home"):
				_stop_home(toy)
			continue
		toy.extra.loose_t = float(toy.extra.get("loose_t", 0.0)) + dt
		if float(toy.extra.loose_t) < HOME_AFTER:
			continue
		if not toy.extra.has("home"):
			# off it floats, through everything, sparkling
			toy.extra.home = true
			toy.collision_layer = 0
			toy.collision_mask = 0
			toy.gravity_scale = 0.0
		var to := sock - peg
		if to.length() < 14.0 * maxf(1.0, f.size) or float(toy.extra.loose_t) > HOME_AFTER + 4.0:
			snap_back(f, key)
			continue
		var want_v := to.normalized() * minf(HOME_SPEED, to.length() * 6.0 + 120.0)
		toy.linear_velocity = toy.linear_velocity.lerp(want_v, minf(1.0, dt * 8.0))
		# turning to fit: the peg end first
		var want_a := (sock - toy.global_position).angle() + PI
		toy.angular_velocity = clampf(wrapf(want_a - toy.rotation, -PI, PI) * 8.0, -12.0, 12.0)
		if randf() < dt * 14.0:
			w.fx_event("limb_home", {"p": toy.global_position})


static func _stop_home(toy: Toy) -> void:
	toy.extra.erase("home")
	toy.collision_layer = Toy.LAYER_TOYS
	toy.collision_mask = Toy.LAYER_GROUND | Toy.LAYER_TOYS | Toy.LAYER_WIGGLIES | Toy.LAYER_FIGHTERS
	toy.gravity_scale = 1.0


## Limb `key` back on, CLICK-BOING (`show`: with the sparkles and the sound).
static func snap_back(f: Fighter, key: String, show := true) -> void:
	if not f.popped.has(key):
		return
	var w := _w(f)
	var t = f.popped[key]
	f.popped.erase(key)
	var at := socket(f, key)
	if is_instance_valid(t) and t is Toy and w.things.get((t as Toy).uid) == t:
		w.remove((t as Toy).uid, false)
	if f.state != "stand" and not f.parts.is_empty():
		FighterRagdoll.add_limb(f, key)
	f._trick_key += 1
	if show:
		w.fx_event("limb_snap", {"p": at, "s": f.size})
	if f.state == "stand" and f.weapon_toy == null and f.alive():
		f._pickup_near(220.0)   # (back to the weapon it had to let go of)


## Every popped limb back on.
static func all_back(f: Fighter, show := true) -> void:
	for k in f.popped.keys():
		snap_back(f, k, show)


## Its popped limbs gone with it (the fighter's being removed: World.remove
## has already let go of it. Everything being cleared away at once, they go
## with everything else).
static func drop_limbs(f: Fighter) -> void:
	var w := _w(f)
	var going: bool = w != null and w.things.get(f.uid) != f
	for k in f.popped.keys():
		var t = f.popped[k]
		if going and is_instance_valid(t) and t is Toy and w.things.get((t as Toy).uid) == t:
			w.remove((t as Toy).uid, false)
	f.popped.clear()


## Can it hold weapon `toy` (an arm missing: the weapon hand's, or one for a
## two-handed weapon)?
static func can_hold(f: Fighter, toy: Toy) -> bool:
	if f.popped.has("arm_f"):
		return false
	return not (f.popped.has("arm_b") and toy.id in TWO_HANDED)


# ------------------------------------------------------------ 🎯 hits on one limb
## Where on `o` a melee blow from `f` lands: up on the head now and then, the
## body, or the legs. (Beasts' bites and stomps land on the middle.)
static func blow_spot(f: Fighter, o: Fighter) -> Vector2:
	if f.beast or o.beast:
		return o.center()
	var r := randf()
	var y := -36.0 if r < 0.2 else (randf_range(-20.0, 2.0) if r < 0.65 else randf_range(12.0, 36.0))
	var x := signf(f.center().x - o.center().x) * 7.0
	return o.center() + Vector2(x, y) * o.size


## Which part of a standing fighter `p` is on, roughly (quick: a bullet).
static func quick_part(f: Fighter, p: Vector2) -> String:
	if f.state != "stand":
		return f.limb_at(p)
	var s := f.size
	if f.beast:
		var hx := f.limb_xform("head")
		return "head" if hx.origin.distance_to(p) < float(f.def.get("head", 10)) * s * 1.3 else "torso"
	var l := p - f.center()
	if l.y < -27.0 * s:
		return "head"
	var side := "f" if l.x * f.facing >= 0.0 else "b"
	if l.y > 8.0 * s:
		return ("shin_" if l.y > 26.0 * s else "thigh_") + side
	if side == "f" and absf(l.x) > 7.0 * s and l.y > -24.0 * s and l.y < 2.0 * s:
		return "larm_f"
	return "torso"


## A hit on part `part` (Fighter.hurt_at): what that does on top, then the hurt.
static func hurt_part(f: Fighter, part: String, amount: float, knock: Vector2, from) -> void:
	if f.puppet or not f.alive() or part == "" or part == "torso" or part == "body" or part == "tail":
		f.hurt(amount, knock, from)
		return
	var w := _w(f)
	var hammer: bool = from is Fighter and is_instance_valid(from) and (from as Fighter).weapon_id == "hammer"
	var key := limb_of(part)
	if part == "head":
		amount *= HEAD
		_bonk(f, amount, knock, hammer)
	elif not f.beast and key != "":
		if hammer and Settings.pop_limbs and pop_limb(f, key, knock * 0.8) != null:
			pass   # a huge cartoon hammer: off it pops
		elif part == "uarm_f" or part == "larm_f":
			# the weapon arm: a sore hand to shake, and a heavy one knocks the weapon out of it
			f.sore_t = SORE
			if f.weapon_toy and is_instance_valid(f.weapon_toy) and (amount >= 20.0 or knock.length() >= 420.0) and randf() < 0.5:
				var wt := f.weapon_toy
				f._drop_weapon(knock * 0.5 + Vector2(0, -200))
				f.weapon_id = ""
				w.fx_event("yoink", {"p": wt.global_position})
		elif key.begins_with("leg"):
			if f.state == "stand" and knock.length() > 200.0 and randf() < 0.45:
				# tripped up
				f.ragdoll(knock * 0.4, true)
				knock = Vector2.ZERO
			else:
				f.limp_t = LIMP
				f._limp_side = key.substr(key.length() - 1)
		_plaster(f, part, amount)
	f.tricks = true
	f.hurt(amount, knock, from)


## BONK! Dizzy stars, wobbly, and a big one knocks the helmet off.
static func _bonk(f: Fighter, amount: float, knock: Vector2, hammer: bool) -> void:
	var w := _w(f)
	f.dizzy_t = DIZZY
	w.fx_event("head_bonk", {"p": f.limb_point("head", Vector2.ZERO) + Vector2(0, -12.0 * f.size), "big": amount >= 25.0})
	if f.helmet != "" and (HATS.has(f.helmet) or f.beast) and (hammer or amount >= 18.0 and randf() < 0.6):
		pop_helmet(f, knock * 0.6)
	if not f.beast:
		_plaster(f, "head", amount)


## A band-aid on part `part` (a hit of `amount`).
static func _plaster(f: Fighter, part: String, amount: float) -> void:
	if amount < 5.0 or f.beast:
		return
	if f.plasters.size() >= MAX_PLASTERS and not f.plasters.has(part):
		return
	f._plaster_t = PLASTER
	if int(f.plasters.get(part, 0)) != 1:
		f.plasters[part] = 1
		f._trick_key += 1


## 💊 A Medic patching them up (every step while healing: only does anything
## once there's something to do): limbs back, heart plasters on the
## band-aids, no more dizzy or limping.
static func medic(f: Fighter) -> void:
	if f.puppet:
		return
	if not f.popped.is_empty():
		all_back(f)
	var any := false
	for k in f.plasters.keys():
		if int(f.plasters[k]) == 1:
			f.plasters[k] = 2
			any = true
	if any:
		f.heart_t = HEART
		f._plaster_t = maxf(f._plaster_t, HEART)
		f._trick_key += 1
		_w(f).fx_event("plaster_heart", {"p": f.center()})
	if f.dizzy_t > 0.0 or f.limp_t > 0.0 or f.sore_t > 0.0:
		f.dizzy_t = 0.0
		f.limp_t = 0.0
		f.sore_t = 0.0
	if any or not f.popped.is_empty():
		f.tricks = true


## 💖 Back to full health: all better.
static func cure(f: Fighter) -> void:
	all_back(f)
	f.plasters.clear()
	f.dizzy_t = 0.0
	f.limp_t = 0.0
	f.sore_t = 0.0
	f._trick_key += 1


# ------------------------------------------------------------ 🪖 helmets and shields
## The helmet flies off, spinning, DING!: a real toy (it keeps its look).
static func pop_helmet(f: Fighter, vel := Vector2.ZERO) -> Toy:
	if f.helmet == "" or f.puppet:
		return null
	var w := _w(f)
	var at := f.limb_point("head", Vector2.ZERO) + Vector2(0, -10.0 * f.size)
	var t := w.spawn_toy("helmet", at, 0.0, 1.0, Catalog.toy("helmet"))
	if t == null:
		return null
	t.letter = f.helmet
	t.extra.hv = f.helmet_v
	var up: Vector2 = -w.gravity_dir() if w.gravity_dir() != Vector2.ZERO else Vector2.UP
	t.linear_velocity = (vel + up * 380.0 + Vector2(randf_range(-80, 80), 0)).limit_length(1400.0)
	t.angular_velocity = randf_range(14.0, 22.0) * (1.0 if randf() < 0.5 else -1.0)
	for b in f.all_bodies():
		t.add_collision_exception_with(b)
	f.armor = maxf(0.0, f.armor - f.helmet_v)
	f.helmet = ""
	f.helmet_v = 0.0
	w.fx_event("helmet_pop", {"p": at})
	return t


## The shield's knocked away (CLANG): a real toy in the team's color.
static func pop_shield(f: Fighter, vel := Vector2.ZERO) -> Toy:
	if not f.shield or f.puppet:
		return null
	var w := _w(f)
	var at := f.center() + Vector2(f.facing * 14.0 * f.size, 0)
	var t := w.spawn_toy("shield", at, 0.0, 1.0, Catalog.toy("shield"))
	if t == null:
		return null
	t.paint = f.shield_paint if f.shield_paint.a > 0.0 else f.team_color()
	t.linear_velocity = (vel + Vector2(f.facing * 120.0, -320.0)).limit_length(1400.0)
	t.angular_velocity = randf_range(-12.0, 12.0)
	for b in f.all_bodies():
		t.add_collision_exception_with(b)
	f.shield = false
	f.armor = maxf(0.0, f.armor - f.shield_v)
	f.shield_v = 0.0
	w.fx_event("clang", {"p": at})
	return t


## Putting on helmet `toy` (it keeps its look: a Knight's, a Viking's...).
static func put_on_helmet(f: Fighter, toy: Toy, value: float) -> void:
	f.helmet = toy.letter if HATS.has(toy.letter) else "army"
	f.helmet_v = float(toy.extra.get("hv", value))
	f.armor = minf(0.7, f.armor + f.helmet_v)


# ------------------------------------------------------------ 🎒 wearables
## Puts on wearable `toy` in `slot` (back: 🚀 🪂, feet: 🟢). One of each.
static func wear(f: Fighter, toy: Toy, slot: String) -> bool:
	if f.beast or f.gear.has(slot):
		return false
	f.gear[slot] = toy.id
	_w(f).remove(toy.uid, false)
	_w(f).fx_event("equip", {"p": f.center()})
	f.tricks = true
	f._trick_key += 1
	return true


## Wearing `id`?
static func wears(f: Fighter, id: String) -> bool:
	if f.puppet:
		return (look(f).get("gear", NONE) as Dictionary).values().has(id)
	return f.gear.values().has(id)


static func _gear(f: Fighter, dt: float) -> void:
	var back := String(f.gear.get("back", ""))
	if back == "jetpack":
		_jet(f, dt)
	if back == "parachute" or f.chute:
		_chute(f, dt)


## 🚀 Thrusting: the AI's hops (before_jump) and aiming for someone up high;
## played, W or Space.
static func _jet(f: Fighter, dt: float) -> void:
	var w := _w(f)
	if f.state != "stand" or not is_instance_valid(f.body) or not f.alive() or f.helpless():
		f.jet_t = 0.0
		f.jetting = false
		return
	if f.player_id < 0 and w.battle_on and f.target != null and is_instance_valid(f.target) and f.grounded \
			and f.target.center().y < f.center().y - 90.0 and randf() < dt * 1.5:
		f.jet_t = 0.7   # someone up there: up we go
	var on := f.jet_t > 0.0 or (f.player_id >= 0 and f.fly_input > 0.0)
	f.jet_t = maxf(0.0, f.jet_t - dt)
	if on != f.jetting:
		f.jetting = on
		f._trick_key += 1
	if not on:
		return
	var g: Vector2 = w.gravity_vec()
	var gm := g.length()
	var up := -g / gm if gm > 1.0 else Vector2.UP
	var v := f.body.linear_velocity
	if v.dot(up) < JET_MAX:
		v += up * maxf(gm, 300.0) * JET_UP * dt
	f.body.linear_velocity = v
	if w.vision_time - f._puff_t > 0.07:
		f._puff_t = w.vision_time
		w.fx_event("jet_puff", {"p": f.center() + Vector2(-f.facing * 10.0, 10.0) * f.size, "d": -up})


## 🪂 Falling fast it opens; then down it floats, gently (even knocked out).
static func _chute(f: Fighter, dt: float) -> void:
	var w := _w(f)
	var g: Vector2 = w.gravity_dir()
	if g == Vector2.ZERO or f._resting or f.frozen_t > 0.0:
		_close_chute(f)
		return
	var bodies := f.all_bodies()
	if bodies.is_empty():
		return
	var main: RigidBody2D = f.body if f.state == "stand" and is_instance_valid(f.body) else f.parts.get("torso")
	if main == null or not is_instance_valid(main):
		return
	var fall := main.linear_velocity.dot(g)
	if not f.chute:
		if String(f.gear.get("back", "")) == "parachute" and fall > CHUTE_OPEN and not (f.state == "stand" and f.grounded) and f.held_by.is_empty():
			f.chute = true
			f._chute_t = 0.0
			f._trick_key += 1
			w.fx_event("chute_open", {"p": f.center()})
		return
	f._chute_t += dt
	if (f.state == "stand" and f.grounded) or (f.state != "stand" and fall < 30.0 and f._chute_t > 0.5) or not f.held_by.is_empty():
		_close_chute(f)
		return
	f._soft = true   # (a soft landing)
	var sway := Vector2(-g.y, g.x) * sin(f._chute_t * 1.8) * 40.0
	var gm: float = w.gravity_vec().length()
	for b in bodies:
		var bv: Vector2 = b.linear_velocity
		var bf := bv.dot(g)
		if bf > CHUTE_FALL:
			# (and what gravity will add this step: it hangs from the canopy)
			bv -= g * minf(bf - CHUTE_FALL + gm * dt, (bf - CHUTE_FALL) * dt * 9.0 + gm * dt)
		bv += (sway - (bv - g * bv.dot(g)) * 0.5) * minf(1.0, dt * 2.0)
		b.linear_velocity = bv


static func _close_chute(f: Fighter) -> void:
	if f.chute:
		f.chute = false
		f._trick_key += 1


# ------------------------------------------------------------ 🤲 catching
## Falling past a rope or a ledge, a hand catches it (every few steps, only
## while falling: Fighter._step). It hangs there (an awake ragdoll,
## FighterRig "hang"), then climbs up.
static func maybe_catch(f: Fighter) -> void:
	if (Engine.get_physics_frames() + f.uid) % 4 != 0 or f.puppet or f.beast or not f.alive() or f.def.get("flies", false):
		return
	var w := _w(f)
	var g: Vector2 = w.gravity_dir()
	if g.y < 0.7 or w.vision_time - f._catch_at < CATCH_AGAIN or not f.held_by.is_empty() or f.helpless() or f.flopped:
		return
	var main: RigidBody2D = f.body if f.state == "stand" else f.parts.get("torso")
	if main == null or not is_instance_valid(main) or main.linear_velocity.dot(g) < CATCH_FALL:
		return
	if w.fighters().size() > FighterRig.SCRAMBLE_MAX or not FighterRig.room(w):
		return
	var r := CATCH_R * f.size
	# (looked at every 4th step: a hand falling fast passes that far below a ledge in between)
	var below := r + main.linear_velocity.dot(g) * 4.0 / float(Engine.physics_ticks_per_second)
	var o := f.pose() if f.state == "stand" else NONE
	for side in ["f", "b"]:
		if f.popped.has("arm_" + side):
			continue
		var hand: Vector2
		if f.state == "stand":
			hand = f.center() + f.flipped(o["hand_" + side])
		else:
			var la = f.parts.get("larm_" + side)
			if not is_instance_valid(la) or not (la is FighterPart):
				continue
			hand = (la as FighterPart).to_global(Vector2(0.0, (la as FighterPart).half.y))
		# a ledge: the top corner of a platform
		for pl in w.platforms:
			var poly: PackedVector2Array = pl.poly
			if poly.size() < 3:
				continue
			var lo := poly[0]
			var hi := poly[0]
			for v in poly:
				lo = lo.min(v)
				hi = hi.max(v)
			if hand.x < lo.x - r or hand.x > hi.x + r or hand.y < lo.y - r or hand.y > lo.y + below:
				continue
			for k in 2:
				var corner := Vector2(lo.x if k == 0 else hi.x, lo.y)
				var out := -1.0 if k == 0 else 1.0
				if absf(hand.x - corner.x) > r or hand.y < corner.y - r * 0.3 or hand.y > corner.y + below:
					continue
				var real := false
				for v in poly:
					if v.distance_to(corner) < 4.0:
						real = true
				if real and not w.in_ground(corner + Vector2(out * 10.0, -10.0)) and _catch_ledge(f, side, corner, -out):
					return
		# a rope hanging from something
		for l: Link in w.links:
			if l.kind != "rope" or not l.valid() or l.has_meta("catch") or l.uid_a == f.uid or l.uid_b == f.uid:
				continue
			var pa := l.world_a()
			var pb := l.world_b()
			var top_end := 0 if pa.y < pb.y else 1
			var top := pa if top_end == 0 else pb
			var top_body: PhysicsBody2D = l.a if top_end == 0 else l.b
			if not (top_body is Toy):
				continue
			var q := Geometry2D.get_closest_point_to_segment(hand, pa, pb)
			if hand.distance_to(q) < r and q.distance_to(top) > 24.0 and _catch_rope(f, side, top_body, top):
				return


static func _start_hang(f: Fighter) -> bool:
	if f.state == "stand":
		return FighterRig.activate(f, "hang")
	if not f.rig:
		return FighterRig.start(f, "hang", 0.7)
	return true


static func _catch_ledge(f: Fighter, side: String, corner: Vector2, inward: float) -> bool:
	if not _start_hang(f):
		return false
	var hp = f.parts.get("larm_" + side)
	if not is_instance_valid(hp) or not (hp is FighterPart):
		return false
	var w := _w(f)
	var end := (hp as FighterPart).to_global(Vector2(0.0, (hp as FighterPart).half.y))
	var by := corner - end
	for b in f.parts.values():
		if is_instance_valid(b):
			b.global_position += by
			b.linear_velocity *= 0.25
	var post := StaticBody2D.new()
	post.collision_layer = 0
	post.collision_mask = 0
	w.pin_parent.add_child(post)
	post.global_position = corner
	var j := PinJoint2D.new()
	w.pin_parent.add_child(j)
	j.global_position = corner
	j.disable_collision = true
	j.softness = 0.0
	j.node_a = j.get_path_to(hp)
	j.node_b = j.get_path_to(post)
	f._catch = {"kind": "ledge", "pin": j, "post": post, "at": corner, "in": inward, "t": 0.0, "side": side}
	_caught(f, corner)
	return true


static func _catch_rope(f: Fighter, side: String, top_body: PhysicsBody2D, top: Vector2) -> bool:
	if not _start_hang(f):
		return false
	var hp = f.parts.get("larm_" + side)
	if not is_instance_valid(hp) or not (hp is FighterPart):
		return false
	var w := _w(f)
	var end := (hp as FighterPart).to_global(Vector2(0.0, (hp as FighterPart).half.y))
	var l := WorldLinks.add_link(w, "rope", hp, top_body, end, top, "larm_" + side, "")
	if l == null:
		return false
	l.rest = maxf(20.0, end.distance_to(top))
	l.set_meta("catch", f.uid)
	f._catch = {"kind": "rope", "link": l, "t": 0.0, "side": side}
	_caught(f, end)
	return true


static func _caught(f: Fighter, at: Vector2) -> void:
	f.rig_mode = "hang"
	f.rig_t = 0.0
	f._tgt_at = -100
	f.tricks = true
	_w(f).fx_event("hand_catch", {"p": at})


## Hanging on (FighterRig.step, mode "hang"): on a ledge it pulls itself up
## (played: Space); on a rope it climbs a little way, swings (played: A/D),
## and lets go (played: Space).
static func hang_step(f: Fighter, dt: float) -> void:
	var c := f._catch
	if c.is_empty():
		return
	c.t = float(c.t) + dt
	var t := float(c.t)
	var played := f.player_id >= 0
	if String(c.kind) == "ledge":
		if not is_instance_valid(c.get("pin")):
			let_go(f)
			return
		if (not played and t > 0.8) or (played and f.want_jump) or t > 10.0:
			f.want_jump = false
			climb_up(f)
		return
	var l: Link = c.get("link")
	if l == null or not l.valid():
		let_go(f)
		return
	if t > 0.4:
		l.rest = maxf(26.0 * f.size, l.rest - 45.0 * dt)   # climbing up hand over hand
	var tor = f.parts.get("torso")
	if played and is_instance_valid(tor) and tor is FighterPart and absf(f.move_input) > 0.1:
		(tor as FighterPart).linear_velocity.x += f.move_input * 500.0 * dt   # swing!
	if (played and f.want_jump) or (not played and t > 3.5) or t > 12.0:
		f.want_jump = false
		let_go(f)
		if is_instance_valid(tor) and tor is FighterPart:
			for b in f.parts.values():
				if is_instance_valid(b):
					b.linear_velocity += Vector2(f.facing * 120.0, -260.0)


## Up onto the ledge, hup!
static func climb_up(f: Fighter) -> void:
	var c := f._catch
	var at: Vector2 = c.get("at", f.center())
	var inward := float(c.get("in", 1.0))
	let_go(f, false)
	var top := at + Vector2(inward * 18.0 * f.size, -f.half_size().y - 6.0)
	var by := top - f.center()
	for b in f.parts.values():
		if is_instance_valid(b):
			b.global_position += by
			b.linear_velocity = Vector2.ZERO
			b.angular_velocity = 0.0
	f.stand_up()
	if f.state == "stand" and is_instance_valid(f.body):
		f.body.linear_velocity = Vector2(inward * 80.0, -140.0)
	_w(f).fx_event("jump", {"p": top})


## Lets go of whatever it's hanging on.
static func let_go(f: Fighter, show := true) -> void:
	var c := f._catch
	if c.is_empty():
		return
	f._catch = {}
	f._catch_at = _w(f).vision_time if _w(f) else 0.0
	for k in ["pin", "post"]:
		var n = c.get(k)
		if is_instance_valid(n) and n is Node:
			(n as Node).queue_free()
	var l = c.get("link")
	if l is Link:
		(l as Link).destroy()
	if f.rig and f.rig_mode == "hang":
		f.rig_mode = "getup"
		f.rig_t = 0.0
		f.muscle = minf(f.muscle, 0.4)
		f._tgt_at = -100
	if show and _w(f):
		pass


# ------------------------------------------------------------ what it looks like
## For drawing (here or a friend's copy): {"miss": {limb: true}, "pl": {part:
## 1 band-aid / 2 heart}, "gear": {slot: id}, "jet", "chute", "dizzy",
## "limp": side, "sore", "st": {part: px stretched}}.
static func look(f) -> Dictionary:
	if f.puppet:
		return f.net.get("look", NONE)
	if not f.tricks:
		return NONE
	var o := {}
	if not f.popped.is_empty():
		var m := {}
		for k in f.popped:
			m[k] = true
		o.miss = m
	if not f.plasters.is_empty():
		o.pl = f.plasters
	if not f.gear.is_empty():
		o.gear = f.gear
	if f.jetting:
		o.jet = true
	if f.chute:
		o.chute = true
	if f.dizzy_t > 0.0:
		o.dizzy = true
	if f.limp_t > 0.0:
		o.limp = f._limp_side
	if f.sore_t > 0.0:
		o.sore = true
	if not f.stretch.is_empty():
		o.st = f.stretch
	return o


## look() as a short text for a friend's screen ("" nearly always).
static func net_look(f: Fighter) -> String:
	if not f.tricks:
		return ""
	var out := PackedStringArray()
	for k in f.popped:
		out.append("-" + String(k))
	for k in f.plasters:
		out.append(("b:" if int(f.plasters[k]) == 1 else "h:") + String(k))
	for k in f.gear:
		out.append("g:%s:%s" % [k, f.gear[k]])
	if f.jetting:
		out.append("J")
	if f.chute:
		out.append("C")
	if f.dizzy_t > 0.0:
		out.append("D")
	if f.limp_t > 0.0:
		out.append("L:" + f._limp_side)
	if f.sore_t > 0.0:
		out.append("S")
	for k in f.stretch:
		var px := int(roundf(float(f.stretch[k]) / 4.0)) * 4
		if px > 0:
			out.append("s:%s:%d" % [k, px])
	return ",".join(out)


static func parse_look(s: String) -> Dictionary:
	var o := {}
	if s == "":
		return o
	for tok in s.split(",", false):
		if tok.begins_with("-"):
			if not o.has("miss"):
				o.miss = {}
			o.miss[tok.substr(1)] = true
		elif tok.begins_with("b:") or tok.begins_with("h:"):
			if not o.has("pl"):
				o.pl = {}
			o.pl[tok.substr(2)] = 1 if tok.begins_with("b:") else 2
		elif tok.begins_with("g:"):
			var bits := tok.split(":")
			if bits.size() >= 3:
				if not o.has("gear"):
					o.gear = {}
				o.gear[bits[1]] = bits[2]
		elif tok.begins_with("s:"):
			var bits := tok.split(":")
			if bits.size() >= 3:
				if not o.has("st"):
					o.st = {}
				o.st[bits[1]] = float(bits[2])
		elif tok.begins_with("L:"):
			o.limp = tok.substr(2)
		else:
			match tok:
				"J":
					o.jet = true
				"C":
					o.chute = true
				"D":
					o.dizzy = true
				"S":
					o.sore = true
	return o


# ------------------------------------------------------------ saving
## What to save of it (WorldSave): what it wears. (Popped limbs aren't saved:
## loaded, they're back on.)
static func save(f: Fighter, e: Dictionary) -> void:
	if not f.gear.is_empty():
		e.gear = f.gear.duplicate()
	if f.helmet != "":
		e.hv = f.helmet_v
	if f.shield:
		e.sv = f.shield_v
		if f.shield_paint.a > 0.0:
			e.sp = f.shield_paint.to_html()


static func load_from(f: Fighter, e: Dictionary) -> void:
	var gr = e.get("gear")
	if gr is Dictionary:
		for k in gr:
			if String(k) in ["back", "feet"] and Catalog.toy(String(gr[k])).has("armor"):
				f.gear[String(k)] = String(gr[k])
	if e.has("hv"):
		f.helmet_v = float(e.hv)
	if e.has("sv"):
		f.shield_v = float(e.sv)
	if String(e.get("sp", "")) != "":
		f.shield_paint = Color(String(e.sp))
	f.tricks = f.tricks or not f.gear.is_empty()
