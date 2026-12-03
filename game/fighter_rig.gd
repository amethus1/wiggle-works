class_name FighterRig
## An awake ragdoll (an "active ragdoll"), for Fighter. A fighter comes in
## three tiers:
##   0. standing: one cheap body with its arms and legs drawn on (most
##      fighters, most of the time: walking, fighting);
##   1. awake ragdoll (here): the jointed parts of its ragdoll with muscles;
##   2. knocked over or out: the same parts, floppy (muscles off).
## Tiers 1 and 2 share their bodies, so glue and ropes never move between
## them. With muscles, every joint springs toward a pose (critically damped,
## the same for big and small, light and heavy fighters, and only so strong,
## so a grab or a heavy toy always wins), the body keeps itself upright, and
## its feet feel the ground below and hold it up (on slopes, seesaws, cars).
## That's how a fighter dangles from a grab kicking its legs, braces against
## a pull, hangs from a nail, stands tied up, holds a pose struck while
## paused, and scrambles back up. Only MAX_ACTIVE_RIGS at once: past that it's
## the floppy ragdoll and snapping straight back up, as before.
## The joints' springs run in Fighter._solve_limits (every step, with the
## joints' limits); the rest is here. Everything here takes the fighter; all
## the state stays in Fighter.
##
## Modes (Fighter.rig_mode): getup (scramble up, then stand: tier 0 again),
## dangle (held, nailed or lifted: kick and wave), brace (pulled by an arm
## while standing: dig in and lean back, then tumble), tied (tied to itself:
## stand there), hold (a pose struck while paused, for a moment after),
## stumble (a small knock: wobble, then stand), hang (caught a rope or a
## ledge falling past: FighterTricks.maybe_catch).

const MAX_ACTIVE_RIGS := 24
const SCRAMBLE_MAX := 60    # more fighters than this: a knocked-over one just stands back up, as before (big battles stay quick)
const RAMP := 0.45          # s: getting up, the muscles go from nothing to full strength
const HOLD := 1.4           # s: a pose struck while paused is held this long after
const GETUP_MAX := 3.0      # s: not up by then (in a heap, in zero-G): just stand, as before muscles
const FIRM := 22.0          # rad/s: how quickly a joint springs to its pose (see Fighter._solve_limits)
const DAMP := 0.9           # (just under critically damped: no wobble)
const STRONG := 900.0       # rad/s²: the most a muscle can bend a joint
const UP_FIRM := 11.0       # rad/s: the body righting itself
const UP_STRONG := 160.0    # rad/s²
const LIFT_FIRM := 8.0      # rad/s: scrambling up, lifted to standing height this quickly
const FOOT_FIRM := 18.0     # rad/s: the feet's spring on the ground
const FOOT_REACH := 12.0    # px (× size): how far below a foot the ground is felt
const FOOT_GAP := 1.5       # px (× size): a foot stands this far above the ground
const NO_MUSCLE := 99.0     # a joint target meaning "no muscle here" (a limb being held)
const LIFTED := 0.55        # a pull up on our limbs this strong (× our weight) lifts us off our feet
const BALLOON := 0.4        # each balloon tied on carries this much of a person (cartoon balloons)
const GRIP_FIRM := 26.0     # rad/s: how stiffly a gripped weapon keeps pointing along the forearm
const GRIP_BREAK := 22.0    # px (× size): pulled this far out of the hand, the grip gives (YOINK!)
const GRIP_FLOPPY := 1.6    # s: tripped over, it hangs on to its weapon this long
const GRIP_MASS := 0.3      # (× size²) a gripped weapon weighs at most this (a hammer mustn't tear the arm off)
const GRIP_LAYER := 64      # a gripped weapon's collision layer: it bumps toys, the ground and other gripped weapons only
const WHACK_MASS := 2.0     # a gripped weapon this heavy (a War Hammer, a Battle Axe) whacks toys it hits...
const WHACK_MAX := 420.0    # ...this much faster (px/s) at most

static var _ray: PhysicsRayQueryParameters2D = null
static var _count_world: Object = null
static var _count_at := -1
static var _count := 0


## Room for another awake ragdoll? (Counted once a physics step.)
static func room(world) -> bool:
	var now := Engine.get_physics_frames()
	if now != _count_at or world != _count_world:
		_count_at = now
		_count_world = world
		_count = 0
		for f in world.fighters():
			if f.rig:
				_count += 1
	return _count < MAX_ACTIVE_RIGS


## Does a knocked-over fighter scramble up with its muscles (not too many
## fighters about, and room)? Otherwise it just stands up, as before.
static func scramble_ok(f: Fighter) -> bool:
	return f.world.fighters().size() <= SCRAMBLE_MAX and room(f.world)


## A standing fighter becomes an awake ragdoll (tier 0 to 1), in the pose
## it's drawn in, still holding its weapon. False (nothing changes) if it
## can't: not standing, knocked out, or too many awake ragdolls already.
static func activate(f: Fighter, mode: String) -> bool:
	if f.state != "stand" or f.puppet or not f.alive() or not room(f.world):
		return false
	if f.frozen_t > 0.0:
		f.thaw(true)
	if f.bubble_t > 0.0:
		f.pop_bubble(false)
	var c := f.body.global_position if is_instance_valid(f.body) else f.center()
	var v := f.body.linear_velocity if is_instance_valid(f.body) else Vector2.ZERO
	var old: Array = []
	if is_instance_valid(f.body):
		old.append(f.body)
		f.body.queue_free()
	f.body = null
	if f.beast:
		FighterRagdoll.make_beast(f, c, v, Vector2.ZERO, true)
	else:
		FighterRagdoll.make_person(f, c, v, Vector2.ZERO, true)
	f.state = "ragdoll"
	f._soft = true   # (not knocked over: bumping its neighbours as it comes alive mustn't hurt)
	FighterRagdoll.carry_links(f, old)
	f.down_t = 0.0
	f.swing = 0.0
	f.hit_t = 0.0
	f.charge_t = 0.0
	_on(f, mode, 1.0)
	return true


## A floppy ragdoll (tier 2) that's awake gets its muscles (tier 1). False if
## there's no room for another.
static func start(f: Fighter, mode: String, strength := 0.0) -> bool:
	if f.puppet or f.state != "ragdoll" or not f.alive() or f.parts.is_empty():
		return false
	if not f.rig and not room(f.world):
		return false
	_on(f, mode, strength)
	return true


static func _on(f: Fighter, mode: String, strength: float) -> void:
	if not f.rig and _count_world == f.world:
		_count += 1
	f.rig = true
	f.rig_mode = mode
	f.rig_t = 0.0
	f.muscle = strength
	f._tgt = PackedFloat32Array()
	f._tgt_at = -100
	f._lifted_t = 0.0


## Muscles off (tier 1 to 2): knocked over by a big hit, knocked out, 🤸
## Flopped. The weapon flies out of its hand, as when knocked over standing.
static func go_limp(f: Fighter) -> void:
	if not f.rig:
		return
	f.rig = false
	f.muscle = 0.0
	f.rig_mode = ""
	f.down_t = 0.0
	drop_weapon(f)


## Lets go of the weapon (going floppy): it mustn't push against our own limbs.
static func drop_weapon(f: Fighter) -> void:
	var held := f.weapon_toy
	if held == null or not is_instance_valid(held):
		return
	var tor = f.parts.get("torso")
	f._drop_weapon(tor.linear_velocity if tor and is_instance_valid(tor) else Vector2.ZERO)
	for p in f.parts.values():
		if is_instance_valid(p):
			held.add_collision_exception_with(p)


## Tied to itself (wrists or ankles roped or glued together): it can't stand
## up as one body, so it stays an awake ragdoll. (Looked up now and then: it's
## asked every step.)
static func tied(f: Fighter) -> bool:
	if f.world.vision_time - f._tied_at < 0.25:
		return f._tied
	f._tied_at = f.world.vision_time
	f._tied = false
	for l: Link in f.world.links:
		if l.uid_a == f.uid and l.uid_b == f.uid and not l.broken:
			f._tied = true
			break
	return f._tied


## Nailed or tied: it can't get up as one standing body.
static func held_down(f: Fighter) -> bool:
	return not f.nails.is_empty() or tied(f)


## What an awake ragdoll should be doing now.
static func _mode_now(f: Fighter) -> String:
	if not f.held_by.is_empty():
		return "brace" if f.rig_mode == "brace" else "dangle"
	if not f._catch.is_empty():
		return "hang"
	if not f.nails.is_empty() or f.lift_t > 0.0 or f._lifted_t > 0.0:
		return "dangle"
	if f.rig_mode == "hold" and f.rig_t < HOLD:
		return "hold"
	if tied(f):
		return "tied"
	if f.rig_mode == "stumble":
		return "stumble"
	return "getup"


# ------------------------------------------------------------ each step
## Every physics step for an awake ragdoll (before its joints' springs and
## limits in Fighter._solve_limits): what to do, the pose to spring toward,
## standing up straight on its feet, its weapon, and shooting.
static func step(f: Fighter, dt: float) -> void:
	f.rig_t += dt
	f._lifted_t = maxf(0.0, f._lifted_t - dt)
	var mode := _mode_now(f)
	if mode != f.rig_mode:
		if mode == "getup" and f.rig_mode in ["dangle", "brace"]:
			f.muscle = minf(f.muscle, 0.35)   # dropped: a scramble back up
		f.rig_mode = mode
		f.rig_t = 0.0
		f._tgt_at = -100
	# how strong the muscles are
	match mode:
		"getup":
			f.muscle = move_toward(f.muscle, 1.0, dt / RAMP)
		"stumble":
			f.muscle = move_toward(f.muscle, 0.8, dt * 4.0)
		_:
			f.muscle = move_toward(f.muscle, 1.0, dt * 4.0)
	if f.dizzy_t > 0.0:
		f.muscle = minf(f.muscle, 0.35)   # (seeing stars: wobbly)
	if f.beast:
		BeastAI.rig_step(f, dt)   # (a stegosaurus lashing its tail)
	# the pose (worked out every few steps: it changes slowly)
	var now := Engine.get_physics_frames()
	if now - f._tgt_at >= 3 or f._tgt.size() != f.limits.size():
		f._tgt_at = now
		targets(f)
	# upright on its feet
	var standing_up := mode in ["getup", "brace", "tied", "stumble", "hold"]
	f._feet_hit = 0
	if standing_up:
		_support(f, dt, 6.0 if mode != "brace" else 22.0)
		_root(f, dt, mode == "getup")
	# the face
	if f.alive():
		if mode == "dangle":
			f.mood = "scared"
		elif mode == "brace":
			f.mood = "angry"
	if mode == "hang":
		FighterTricks.hang_step(f, dt)   # (climbing up, swinging, letting go)
		if f.state != "ragdoll":
			return
	# the weapon stays in its hand (gripped: a real body jointed to it), and a gunner keeps shooting
	if f.weapon_toy and is_instance_valid(f.weapon_toy):
		_shoot(f, dt)
		if grip(f):
			grip_step(f, dt)
		elif f.weapon_toy and is_instance_valid(f.weapon_toy):
			hold_weapon(f)
	elif f.weapon_id != "":
		f.weapon_id = ""
	# back on its feet?
	if mode == "getup" or mode == "stumble":
		if _steady(f) and absf(f.world.gravity_dir().y) > 0.7:
			f.stand_up()
		elif f.rig_t > GETUP_MAX:
			f.stand_up()   # (stuck in a heap, or floating in zero-G: as before muscles)


## Is it standing up straight and still on its feet?
static func _steady(f: Fighter) -> bool:
	if f.rig_t < 0.2 or f._feet_hit == 0 or f.muscle < 0.9:
		return false
	var tor = f.parts.get("torso")
	if tor == null or not is_instance_valid(tor):
		return false
	var g: Vector2 = f.world.gravity_dir()
	var up_rot := (-g).angle() + PI * 0.5
	return absf(wrapf(tor.rotation - up_rot, -PI, PI)) < 0.32 and absf(tor.angular_velocity) < 3.0 \
		and (tor.linear_velocity - f._ground_v).length() < 110.0


## Rights the whole body: it turns as one, about its middle, toward upright
## (against gravity, leaning `f._lean` in a brace): a spring on the torso's
## angle, critically damped and only so strong. Scrambling up (`lift`), it's
## also lifted to its standing height over the ground below while it isn't
## on its feet yet (a cartoon hop up; once on them, the feet hold it).
static func _root(f: Fighter, dt: float, lift: bool) -> void:
	var gv: Vector2 = f.world.gravity_vec()
	var gm := gv.length()
	if gm < 1.0:
		return
	var down := gv / gm
	var tor = f.parts.get("torso")
	if tor == null or not is_instance_valid(tor):
		return
	var ts := PhysicsServer2D.body_get_direct_state(tor.get_rid())
	if ts == null:
		return
	var sts: Array[PhysicsDirectBodyState2D] = []
	var com := Vector2.ZERO
	var vcom := Vector2.ZERO
	var m := 0.0
	for p in f.parts.values():
		if not is_instance_valid(p):
			continue
		var st := PhysicsServer2D.body_get_direct_state(p.get_rid())
		if st == null:
			continue
		sts.append(st)
		var pm: float = p.mass
		com += st.transform.origin * pm
		vcom += st.linear_velocity * pm
		m += pm
	if m <= 0.0:
		return
	com /= m
	vcom /= m
	var up_rot := (-down).angle() + PI * 0.5
	var tilt := absf(wrapf(ts.transform.get_rotation() - up_rot, -PI, PI))
	var e := wrapf(ts.transform.get_rotation() - up_rot - (f._lean if f.rig_mode == "brace" else 0.0), -PI, PI)
	var w := ts.angular_velocity
	var den := 1.0 + 2.0 * DAMP * UP_FIRM * dt + UP_FIRM * UP_FIRM * dt * dt
	var dw := -(UP_FIRM * UP_FIRM * dt * e + w * (2.0 * DAMP * UP_FIRM * dt + UP_FIRM * UP_FIRM * dt * dt)) / den * f.muscle
	dw = clampf(dw, -UP_STRONG * dt, UP_STRONG * dt)
	var dv := Vector2.ZERO
	if lift and (f._feet_hit == 0 or tilt > 0.4):
		var ray := _ray_for(f)
		ray.from = com - down * 4.0 * f.size
		ray.to = com + down * f.half_size().y * 2.6
		var hit: Dictionary = f.world.get_world_2d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty():
			var under := Vector2.ZERO
			var col = hit.get("collider")
			if col is RigidBody2D and not (col as RigidBody2D).freeze:
				var cs := PhysicsServer2D.body_get_direct_state((col as RigidBody2D).get_rid())
				if cs:
					under = cs.get_velocity_at_local_position((hit.position as Vector2) - cs.transform.origin)
			var hgt: float = ((hit.position as Vector2) - com).dot(down)
			var err := f.half_size().y * 0.95 - hgt
			var vup := -(vcom - under).dot(down)
			var a := gm + LIFT_FIRM * LIFT_FIRM * err - 2.0 * DAMP * LIFT_FIRM * vup
			var k := 1.0 if f._feet_hit == 0 else clampf((tilt - 0.4) / 0.6, 0.0, 1.0)
			dv = -down * clampf(a, 0.0, gm * 3.0) * dt * k * f.muscle
	for st in sts:
		var r := st.transform.origin - com
		st.angular_velocity += dw
		st.linear_velocity += Vector2(-dw * r.y, dw * r.x) + dv


## The ray for looking down below us: the ground and toys, not our own
## parts or weapon.
static func _ray_for(f: Fighter) -> PhysicsRayQueryParameters2D:
	if _ray == null:
		_ray = PhysicsRayQueryParameters2D.new()
		_ray.collision_mask = Toy.LAYER_GROUND | Toy.LAYER_TOYS
	var mine: Array[RID] = []
	for p in f.parts.values():
		if is_instance_valid(p):
			mine.append(p.get_rid())
	if f.weapon_toy and is_instance_valid(f.weapon_toy):
		mine.append(f.weapon_toy.get_rid())
	_ray.exclude = mine
	return _ray


## The feet: a short look down from each one. On the ground, a spring holds
## the whole body up (so it stands at its height, even on a slope), and it
## goes along with what it stands on (a seesaw, a moving car): `grip` is how
## quickly (per second).
static func _support(f: Fighter, dt: float, grip: float) -> void:
	var gv: Vector2 = f.world.gravity_vec()
	var gm := gv.length()
	if gm < 1.0:
		return
	var down := gv / gm
	var tor = f.parts.get("torso")
	if tor == null or not is_instance_valid(tor):
		return
	var ts := PhysicsServer2D.body_get_direct_state(tor.get_rid())
	if ts == null:
		return
	_ray_for(f)
	var space: PhysicsDirectSpaceState2D = f.world.get_world_2d().direct_space_state
	var s := f.size
	var lift := 0.0
	var hits := 0
	var vg := Vector2.ZERO
	var feet := feet_of(f)
	for ft: Array in feet:
		var p: FighterPart = ft[0]
		if not is_instance_valid(p):
			continue
		var fp: Vector2 = p.to_global(ft[1])
		_ray.from = fp - down * 6.0 * s
		_ray.to = fp + down * FOOT_REACH * s
		var hit := space.intersect_ray(_ray)
		if hit.is_empty():
			continue
		hits += 1
		var d: float = ((hit.position as Vector2) - fp).dot(down)
		var under := Vector2.ZERO
		var col = hit.get("collider")
		if col is RigidBody2D and not (col as RigidBody2D).freeze:
			var cs := PhysicsServer2D.body_get_direct_state((col as RigidBody2D).get_rid())
			if cs:
				under = cs.get_velocity_at_local_position((hit.position as Vector2) - cs.transform.origin)
		vg += under
		var vup := -(ts.linear_velocity - under).dot(down)
		var share := 1.0 / float(feet.size())
		lift += (gm + FOOT_FIRM * FOOT_FIRM * (FOOT_GAP * s - d) - 2.0 * DAMP * FOOT_FIRM * vup) * share
	f._feet_hit = hits
	if hits == 0:
		f._ground_v = Vector2.ZERO
		return
	vg /= float(hits)
	f._ground_v = vg
	# how upright it is: lying flat its feet don't hold it up (its body rights itself first)
	var g_dir := down
	var up_rot := (-g_dir).angle() + PI * 0.5
	var tilt := absf(wrapf(tor.rotation - up_rot, -PI, PI))
	var k := clampf((1.3 - tilt) / 0.6, 0.0, 1.0) * f.muscle
	lift = maxf(0.0, lift) * k
	var rel := ts.linear_velocity - vg
	var side := rel - down * rel.dot(down)
	var slow := side * minf(1.0, grip * dt) * k
	var dv := -down * lift * dt - slow
	for p in f.parts.values():
		if is_instance_valid(p):
			var st := PhysicsServer2D.body_get_direct_state(p.get_rid())
			if st:
				st.linear_velocity += dv


## Where its feet are: [part, spot in that part's space] (a person's two
## shins' ends; a beast's legs' ends: BeastParts.feet).
static func feet_of(f: Fighter) -> Array:
	if f.beast:
		return BeastParts.feet(f)
	var out: Array = []
	for k in ["shin_f", "shin_b"]:
		var p = f.parts.get(k)
		if p:
			out.append([p, Vector2(0.0, p.half.y)])
	return out


# ------------------------------------------------------------ poses
## The bend each joint springs toward (Fighter._tgt, one per Fighter.limits,
## as the bend of the part from the one it hangs from, facing as the fighter
## does), for what it's doing now. NO_MUSCLE: none (the limb you're holding).
static func targets(f: Fighter) -> void:
	var n := f.limits.size()
	if f._tgt.size() != n:
		f._tgt.resize(n)
	var want := {}
	var tm: float = f.world.vision_time + float(f.uid % 13) * 0.37
	if f.beast:
		want = BeastParts.targets(f, tm)   # (its standing pose, legs paddling, tail wagging, a tail whip...)
	elif f.rig_mode == "hold":
		for i in n:
			f._tgt[i] = float(f._hold[i]) if i < f._hold.size() else 0.0
		return
	else:
		want = _person_targets(f, tm)
	var held := _held_chain(f)
	for i in n:
		var l: Array = f.limits[i]
		var child: String = (l[1] as FighterPart).part
		if held.has(child) or not want.has(child):
			f._tgt[i] = NO_MUSCLE
			continue
		var lo: float = l[2]
		var hi: float = l[3]
		var m := minf(0.05, (hi - lo) * 0.25)
		f._tgt[i] = clampf(wrapf(float(want[child]), -PI, PI), lo + m, hi - m)


## A person's joint targets (child part -> bend, facing as the fighter does).
static func _person_targets(f: Fighter, tm: float) -> Dictionary:
	var o: Dictionary
	var mode := f.rig_mode
	match mode:
		"dangle":
			o = f.pose_from(tm * 14.0, 1.0, false, f.aim, 0.0)    # legs kicking
		"getup":
			var scramble := clampf(1.0 - f.rig_t / 0.4, 0.0, 1.0)
			o = f.pose_from(f.rig_t * 20.0, scramble, true, f.aim, 0.0)
		_:
			o = f.pose_from(0.0, 0.0, true, f.aim, 0.0)
	var sg := FighterRagdoll.person_segs(f, Vector2.ZERO, o)
	var rot := {}
	for k in sg:
		rot[k] = float(sg[k][1])
	rot["head"] = rot.torso
	var out := {}
	for k in ["head", "uarm_f", "uarm_b", "thigh_f", "thigh_b"]:
		out[k] = float(rot[k]) - float(rot.torso)
	for side in ["f", "b"]:
		out["larm_" + side] = float(rot["larm_" + side]) - float(rot["uarm_" + side])
		out["shin_" + side] = float(rot["shin_" + side]) - float(rot["thigh_" + side])
	var fc := f.facing
	if mode == "dangle":
		# arms waving about (the gun arm keeps aiming: see _aim_arm)
		for side in ["f", "b"]:
			var ph := tm * (10.0 if side == "f" else 9.0) + (0.0 if side == "f" else 2.1)
			out["uarm_" + side] = (-2.5 + sin(ph) * 0.55) * fc
			out["larm_" + side] = (-0.5 + sin(ph + 1.0) * 0.4) * fc
	elif mode == "hang":
		# hanging on by one hand, reaching up; the legs kick a little
		var side := String(f._catch.get("side", "f"))
		out["uarm_" + side] = 2.6 * fc
		out["larm_" + side] = 0.0
		out.thigh_f = (0.2 + sin(tm * 6.0) * 0.3) * fc
		out.thigh_b = (-0.2 - sin(tm * 6.0) * 0.3) * fc
	elif mode == "brace":
		# dig in, one foot toward the pull, lean back (see _root and f._lean)
		var toward := signf(f._pull.x) * fc if f._pull.x != 0.0 else 1.0
		out.thigh_f = -0.55 * toward * fc
		out.shin_f = 0.15 * fc
		out.thigh_b = 0.45 * toward * fc
		out.shin_b = 0.35 * fc
		out.uarm_b = (0.4 - sin(tm * 9.0) * 0.4) * fc
		out.larm_b = -0.7 * fc
	_aim_arm(f, out)
	return out


## A gunner keeps its gun arm pointing at what it's shooting at.
static func _aim_arm(f: Fighter, out: Dictionary) -> void:
	if f.weapon_toy == null or not is_instance_valid(f.weapon_toy) or not (f._wtype() in ["gun", "launcher", "bow", "flame"]):
		return
	if f.target == null or not is_instance_valid(f.target) or f.rig_mode in ["brace", "hold"]:
		return
	var tor = f.parts.get("torso")
	if tor == null:
		return
	var world_rot := f.aim - PI * 0.5   # (a part pointing along the aim)
	out.uarm_f = wrapf(world_rot - tor.rotation, -PI, PI)
	out.larm_f = -0.2 * f.facing


## The joints you mustn't fight while holding a limb: from the one you hold
## to the body (holding the hand: the elbow and the shoulder).
static func _held_chain(f: Fighter) -> Dictionary:
	var out := {}
	var hp := f.held_part
	if f.held_by.is_empty() or hp == "" or hp == "torso":
		return out
	if f.beast:
		return BeastParts.held_chain(f, hp)   # (held by the head: the whole neck goes along)
	out[hp] = true
	if hp.begins_with("larm_"):
		out["uarm_" + hp.substr(5)] = true
	elif hp.begins_with("shin_"):
		out["thigh_" + hp.substr(5)] = true
	return out


## The weapon goes where its hand is, pointing where it aims (or along the
## arm). (A held weapon is a frozen body with no collisions: it's only put
## there. A person's awake ragdoll grips it for real instead: see grip.)
static func hold_weapon(f: Fighter) -> void:
	var w := f.weapon_toy
	var la = f.parts.get("larm_f")
	if la == null or not is_instance_valid(la):
		return
	var hand: Vector2 = la.to_global(Vector2(0.0, la.half.y))
	var rot: float = (hand - la.global_position).angle()
	if f.target != null and is_instance_valid(f.target) and f._wtype() in ["gun", "launcher", "bow", "flame"] and f.rig_mode != "brace":
		rot = f.aim
	var flip := 1.0 if cos(rot) >= 0.0 else -1.0
	if w.facing != flip:
		w.set_facing(flip)
	var xf := Transform2D(rot if flip > 0.0 else rot + PI, hand)
	w.global_transform = xf
	PhysicsServer2D.body_set_state(w.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, xf)


## Where weapon `w` is held, in its own space: by the hilt (a sword's, a
## hammer's handle), a gun by its grip.
static func hilt(w: Toy) -> Vector2:
	var a := 0.0
	var wd: Dictionary = w.def.get("weapon", {})
	match String(wd.get("type", "melee")):
		"melee":
			a = -0.39
		"gun", "launcher", "flame", "bow":
			a = -0.12
		_:
			a = -0.25
	return Vector2(a * w.w * w.facing, 0.0) * w.size_scale


## A real grip (a person's awake ragdoll): the weapon is a body of its own,
## jointed to the hand at its hilt and held pointing along the forearm by a
## stiff spring, so it knocks into toys and clashes with other weapons (not
## its holder). Pulled out of the hand (a grab, a magnet) it flies off,
## YOINK! True if it's gripped (already, or now). Standing (tier 0) a held
## weapon is only put in the hand as before (hold_weapon): big fights stay quick.
static func grip(f: Fighter) -> bool:
	var w := f.weapon_toy
	if w == null or not is_instance_valid(w) or f.beast or f.puppet:
		return false
	if f._grip != null and is_instance_valid(f._grip):
		return true
	var la = f.parts.get("larm_f")
	if not is_instance_valid(la) or not (la is FighterPart):
		return false
	var lp := la as FighterPart
	var hand := lp.to_global(Vector2(0.0, lp.half.y))
	var rot := (hand - lp.global_position).angle()
	var flip := 1.0 if cos(rot) >= 0.0 else -1.0
	if w.facing != flip:
		w.set_facing(flip)
	var xf := Transform2D(rot if flip > 0.0 else rot + PI, hand)
	xf.origin = hand - xf.basis_xform(hilt(w))
	w.global_transform = xf
	PhysicsServer2D.body_set_state(w.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, xf)
	if not w.extra.has("grip_m"):
		w.extra.grip_m = w.mass
	w.mass = minf(float(w.extra.grip_m), GRIP_MASS * f.size * f.size)
	w.gravity_scale = 0.0
	w.freeze = false
	w.collision_layer = GRIP_LAYER   # (its own layer: fighters don't bump into it, a sword wedged in someone can't fling them)
	w.collision_mask = Toy.LAYER_GROUND | Toy.LAYER_TOYS | GRIP_LAYER
	for p in f.parts.values():
		if is_instance_valid(p):
			w.add_collision_exception_with(p)
	w.linear_velocity = lp.linear_velocity
	w.angular_velocity = lp.angular_velocity
	var j := PinJoint2D.new()
	f.world.pin_parent.add_child(j)
	j.global_position = hand
	j.disable_collision = true
	j.softness = 0.0
	j.node_a = j.get_path_to(lp)
	j.node_b = j.get_path_to(w)
	f._grip = j
	f._grip_t = 0.0
	f.tricks = true
	return true


## Every step while gripped: the spring that keeps it pointing along the
## forearm (or where a gunner aims), letting go if it's pulled out of the
## hand, and what it bumps into: CLANG on another weapon, a whack on a toy.
static func grip_step(f: Fighter, dt: float) -> void:
	var w := f.weapon_toy
	var la = f.parts.get("larm_f")
	if w == null or not is_instance_valid(w) or not is_instance_valid(la) or not (la is FighterPart):
		ungrip(f, false)
		return
	var lp := la as FighterPart
	var hand := lp.to_global(Vector2(0.0, lp.half.y))
	var at := w.to_global(hilt(w))
	if at.distance_to(hand) > GRIP_BREAK * f.size or not at.is_finite():
		# pulled clean out of its hand
		f._drop_weapon(w.linear_velocity)
		f.weapon_id = ""
		f.world.fx_event("yoink", {"p": at})
		return
	var rot := (hand - lp.global_position).angle()
	if f.target != null and is_instance_valid(f.target) and f._wtype() in ["gun", "launcher", "bow", "flame"] and f.rig_mode != "brace":
		rot = f.aim
	var want := rot if w.facing > 0.0 else rot + PI
	var e := wrapf(w.rotation - want, -PI, PI)
	var av := w.angular_velocity - lp.angular_velocity
	var den := 1.0 + 2.0 * DAMP * GRIP_FIRM * dt + GRIP_FIRM * GRIP_FIRM * dt * dt
	var dw := -(GRIP_FIRM * GRIP_FIRM * dt * e + av * (2.0 * DAMP * GRIP_FIRM * dt + GRIP_FIRM * GRIP_FIRM * dt * dt)) / den
	w.angular_velocity += clampf(dw, -STRONG * dt, STRONG * dt)
	f._grip_t += dt
	if (Engine.get_physics_frames() + f.uid) % 3 == 0:
		_grip_hits(f, w)


## What a gripped weapon is touching: another fighter's weapon, CLANG!; a
## heavy one (a War Hammer, a Battle Axe) gives a loose toy a whack on top of
## the bump (blocks and balls go flying).
static func _grip_hits(f: Fighter, w: Toy) -> void:
	var heavy := float(w.extra.get("grip_m", w.mass))
	for b in w.get_colliding_bodies():
		if not is_instance_valid(b) or not (b is Toy):
			continue
		var o := b as Toy
		if o.extra.has("held_by"):
			if f.world.vision_time - float(w.extra.get("clash_t", -10.0)) > 0.35:
				w.extra.clash_t = f.world.vision_time
				o.extra.clash_t = f.world.vision_time
				f.world.fx_event("weapon_clash", {"p": (w.global_position + o.global_position) * 0.5})
			continue
		if heavy < WHACK_MASS or o.freeze or o.nailed or o.extra.has("proj") or o.extra.has("limb_of") \
				or f.world.vision_time - float(o.extra.get("whack_t", -10.0)) < 0.4:
			continue
		var away := (o.global_position - w.global_position).normalized()
		var spd := maxf(0.0, (w.linear_velocity - o.linear_velocity).dot(away))
		if spd < 80.0:
			continue
		o.extra.whack_t = f.world.vision_time
		var was := o.linear_velocity.length()
		o.linear_velocity = (o.linear_velocity + away * minf(spd * heavy / (heavy + o.mass), WHACK_MAX)).limit_length(maxf(was, WHACK_MAX * 2.0))
		f.world.fx_event("toy_whack", {"p": o.global_position})


## Lets go of the grip. `keep`: still holding it, just not for real any more
## (getting back up: tier 0 puts it in the hand again).
static func ungrip(f: Fighter, keep: bool) -> void:
	var j = f._grip
	f._grip = null
	if j != null and is_instance_valid(j):
		(j as Node).queue_free()
	var w := f.weapon_toy
	if w == null or not is_instance_valid(w) or not w.extra.has("grip_m"):
		return
	w.mass = float(w.extra.grip_m)
	w.extra.erase("grip_m")
	w.gravity_scale = 1.0
	if keep:
		w.collision_layer = 0
		w.collision_mask = 0
		w.freeze_mode = RigidBody2D.FREEZE_MODE_KINEMATIC
		w.freeze = true


## Tripped over (a floppy ragdoll still gripping its weapon): it hangs on
## to it a moment, then lets go (unless it's scrambling up by then).
static func grip_floppy(f: Fighter, dt: float) -> void:
	if not f.alive() or f._grip_t > GRIP_FLOPPY:
		drop_weapon(f)
		return
	grip_step(f, dt)


## Dangling from a grab, a gunner keeps shooting (it's still in the fight).
static func _shoot(f: Fighter, dt: float) -> void:
	if not f.alive() or f.helpless() or f.rig_mode == "hold":
		return
	var wt := f._wtype()
	if not (wt in ["gun", "launcher", "bow", "flame"]):
		return
	if f.player_id >= 0:
		if f.want_attack and f.cool <= 0.0:
			f.aim = (f.aim_point - f._hand_world()).angle()
			FighterAI.attack(f, f.aim_point, wt)
		return
	if not f.world.battle_on:
		return
	f.think_t -= dt
	if f.think_t <= 0.0:
		f.think_t = randf_range(0.15, 0.25)
		FighterAI.think(f)
	if f.target == null or not is_instance_valid(f.target) or not f.target.alive():
		return
	var tc: Vector2 = f.target.center()
	f.aim = (tc - f._hand_world()).angle()
	if f.cool <= 0.0 and f._hand_world().distance_to(tc) <= f._reach() and FighterAI.clear_shot(f, tc):
		FighterAI.attack(f, tc, wt)


# ------------------------------------------------------------ grabbing
## Grabbed by `part` (a limb name). A standing person grabbed by an arm on
## the ground braces against the pull; anything else dangles. Gives back the
## part to hold (or the nearest body, with no room for another awake ragdoll:
## then it's floppy, as before muscles).
static func grabbed(f: Fighter, part: String) -> PhysicsBody2D:
	if not f._catch.is_empty():
		FighterTricks.let_go(f)   # (hanging on a rope or a ledge: picked off it)
	if f.state == "stand":
		var brace := not f.beast and f.grounded and part.contains("arm") and not f.helpless()
		if not activate(f, "brace" if brace else "dangle"):
			f.ragdoll()
		f._soft = false   # (thrown about, bumps hurt, as they always have)
	elif f.state == "ragdoll" and not f.rig and not f.flopped:
		start(f, "dangle", 0.6)   # awake (only knocked over): grabbed, it panics
	if f.rig and f.rig_mode == "brace":
		f._brace_t = 0.0
	f.held_part = part if f.parts.has(part) else ""
	var p = f.parts.get(part)
	return p if p and is_instance_valid(p) else null


## How long a fighter digs in before it's pulled off its feet: the heavier
## and the more armored, the longer (a Knight holds on a good while).
static func brace_time(f: Fighter) -> float:
	return 0.45 + f.armor * 1.6 + maxf(0.0, f.size - 1.0) * 0.5


## Being pulled by the arm while bracing (WorldCommands.drive_grabs): the arm
## reaches for where you pull, but the body stays put, leaning back and
## tugging, until it's pulled too long or too far: then it tumbles after the
## grab (dangle).
static func brace_pull(f: Fighter, part: FighterPart, local: Vector2, target: Vector2, dt: float) -> void:
	var tor = f.parts.get("torso")
	if tor == null:
		return
	var side := part.part.substr(part.part.length() - 1)
	var sh: Vector2 = tor.global_position
	for l in f.limits:
		if (l[1] as FighterPart).part == "uarm_" + side:
			sh = (l[0] as FighterPart).to_global(l[4])
	var ua = f.parts.get("uarm_" + side)
	var reach := (((ua as FighterPart).half.y if ua else 8.0 * f.size) + part.half.y) * 2.0 * 0.85   # (nearly the arm's length)
	var pull := target - sh
	f._pull = pull
	# lean back away from the pull, tugging (a little jerk now and then)
	f._lean = clampf(-signf(pull.x) * 0.42 + sin(f.rig_t * 13.0) * 0.07, -0.6, 0.6)
	var want := sh + pull.limit_length(reach)
	var pa := part.to_global(local)
	part.linear_velocity = ((want - pa) * 16.0).limit_length(1600.0)
	if pull.length() > reach + 12.0 * f.size:
		f._brace_t += dt
	var lifted_up := -pull.dot(f.world.gravity_dir()) > maxf(reach + 40.0 * f.size, absf(pull.dot(f.world.gravity_dir().orthogonal())))
	if f._brace_t > brace_time(f) or pull.length() > reach + 190.0 * f.size or lifted_up:
		# off its feet!
		f.rig_mode = "dangle"
		f.rig_t = 0.0
		f._tgt_at = -100
		f.world.fx_event("oof", {"p": f.center()})


# ------------------------------------------------------------ nails
## Where a nail goes on a part, in its own space: through the hand or the
## foot, otherwise the middle.
static func nail_spot(p: FighterPart) -> Vector2:
	if p.part.begins_with("larm_") or p.part.begins_with("shin_"):
		return Vector2(0.0, p.half.y * 0.7)
	return Vector2.ZERO


## 📌 Nails limb `part` to whatever is behind it (a toy, a Ferris wheel's
## spoke...) or to the world, or pulls the nail out if it's nailed already.
## Nailed, it hangs there: awake it dangles and kicks, knocked out it's floppy.
static func toggle_nail(f: Fighter, part: String) -> bool:
	if f.puppet:
		return false
	for n in f.nails:
		if String(n.part) == part:
			unnail(f, part)
			return false
	if f.state == "stand":
		if not activate(f, "dangle"):
			f.ragdoll(Vector2.ZERO, true)
	var p = f.parts.get(part)
	if p == null or not is_instance_valid(p):
		p = f.parts.get("torso")
		if p == null:
			return false
		part = "torso"
	var spot: Vector2 = p.to_global(nail_spot(p))
	_nail_at(f, part, spot, _toy_behind(f, spot))
	if f.state == "ragdoll" and not f.rig and not f.flopped:
		start(f, "dangle", 0.6)
	return true


static func _nail_at(f: Fighter, part: String, spot: Vector2, on: Toy) -> void:
	var p: FighterPart = f.parts.get(part)
	if p == null:
		return
	var other: PhysicsBody2D = on
	var post: StaticBody2D = null
	if other == null:
		# a post in the world for the pin (a joint needs two bodies)
		post = StaticBody2D.new()
		post.collision_layer = 0
		post.collision_mask = 0
		f.world.pin_parent.add_child(post)
		post.global_position = spot
		other = post
	var j := PinJoint2D.new()
	f.world.pin_parent.add_child(j)
	j.global_position = spot
	j.disable_collision = true
	j.softness = 0.0
	j.node_a = j.get_path_to(p)
	j.node_b = j.get_path_to(other)
	f.nails.append({"part": part, "pin": j, "post": post, "on": on.uid if on else 0, "at": on.to_local(spot) if on else spot})
	f.wake()


## The toy at `spot` a nail goes into (not our own weapon, or anyone's).
## (A hand can only touch a toy, not be inside it: anything within a few
## pixels counts.)
static func _toy_behind(f: Fighter, spot: Vector2) -> Toy:
	var q := PhysicsShapeQueryParameters2D.new()
	var ball := CircleShape2D.new()
	ball.radius = 7.0 * f.size
	q.shape = ball
	q.transform = Transform2D(0.0, spot)
	q.collision_mask = Toy.LAYER_TOYS
	var best: Toy = null
	var bd := INF
	for hit in f.world.get_world_2d().direct_space_state.intersect_shape(q, 8):
		var c = hit.get("collider")
		if c is Toy and not (c as Toy).extra.has("held_by") and f.world.things.get((c as Toy).uid) == c:
			var d := (c as Toy).global_position.distance_to(spot)
			if d < bd:
				bd = d
				best = c
	return best


## Pulls the nail out of limb `part` (or every nail: "").
static func unnail(f: Fighter, part := "") -> void:
	var keep: Array = []
	for n in f.nails:
		if part == "" or String(n.part) == part:
			_free_nail(n)
		else:
			keep.append(n)
	f.nails = keep
	f.wake()


static func _free_nail(n: Dictionary) -> void:
	if is_instance_valid(n.get("pin")):
		(n.pin as Node).queue_free()
	if is_instance_valid(n.get("post")):
		(n.post as Node).queue_free()


## Where each nail is, for saving: [part, toy number (0: the world), x, y]
## (on the toy: in its own space).
static func save_nails(f: Fighter) -> Array:
	var out: Array = []
	for n in f.nails:
		var at: Vector2 = n.at
		out.append([String(n.part), int(n.on), at.x, at.y])
	return out


## Nails it back where `list` (save_nails) says. Its ragdoll is moved so the
## first nailed part is right on its nail.
## (`shift`, `made`: a 📦 build put down somewhere else, its toys under new
## numbers: see WorldSave.add_things.)
static func load_nails(f: Fighter, list: Array, shift := Vector2.ZERO, made := {}) -> void:
	if list.is_empty() or f.puppet:
		return
	if f.state == "stand":
		if not activate(f, "dangle"):
			f.ragdoll(Vector2.ZERO, true)
	var first := true
	for e in list:
		if not (e is Array) or (e as Array).size() < 4:
			continue
		var part := String(e[0])
		var p = f.parts.get(part)
		if p == null:
			continue
		var on = (made.get(int(e[1])) if not made.is_empty() else f.world.things.get(int(e[1]))) if int(e[1]) != 0 else null
		var spot := Vector2(float(e[2]), float(e[3]))
		if on is Toy:
			spot = (on as Toy).to_global(spot)
		else:
			on = null
			spot += shift
		if first:
			first = false
			var by: Vector2 = spot - p.to_global(nail_spot(p))
			for b in f.parts.values():
				if is_instance_valid(b):
					b.global_position += by
		_nail_at(f, part, spot, on)


# ------------------------------------------------------------ links
## A balloon tied to one of our parts (WorldLinks.step): cartoon balloons
## carry people (a real one would hardly lift an arm). Each one lifts
## BALLOON of a person's weight, at the part it's tied to (so three on a
## foot float someone up upside down). Only while its rope is taut.
static func balloon_lift(l: Link, part: FighterPart, balloon: Toy, dt: float) -> void:
	var f: Fighter = part.fighter
	if f == null or f.puppet or f.frozen_t > 0.0 or balloon.bubble_t > 0.0:
		return
	if (l.kind == "rope" or l.kind == "spring") and l.world_a().distance_to(l.world_b()) < l.rest * 0.97:
		return
	var gv: Vector2 = f.world.gravity_vec()
	if gv.length() < 1.0:
		return
	var imp := -gv * BALLOON * 3.0 * dt
	part.apply_central_impulse(imp)
	f._tug += imp.length()


## Something tied to a standing fighter's limbs pulls it up off its feet
## (a crane, a balloon bunch): it becomes an awake ragdoll, dangling from
## that limb (or floppy, with no room). Fighter.physics_step calls this when
## the pull (`tug`, from the last step) is strong enough.
static func lifted(f: Fighter, tug: float, dt: float) -> void:
	var gm: float = (f.world.gravity_vec() as Vector2).length()
	if tug < LIFTED * f.weight() * maxf(gm, 200.0) * dt:
		return
	if f.state == "stand":
		if not activate(f, "dangle"):
			f.ragdoll(Vector2.ZERO, true)
	f._lifted_t = 0.4


# ------------------------------------------------------------ posing
## ⏸ Paused, dragging limb `part` of a ragdoll poses it: the limb turns at
## its joint toward `target` (a hand or a foot bends its elbow or knee too:
## two-bone reaching), never past how far that joint goes. The body itself
## is carried along (Shift-drag carries anyone whole). An awake one holds the
## pose for a moment after the game goes on (HOLD).
static func pose_drag(f: Fighter, part: String, target: Vector2, local: Vector2) -> void:
	var p: FighterPart = f.parts.get(part)
	if p == null or part == "torso":
		var tor = f.parts.get("torso")
		if tor == null:
			return
		var by: Vector2 = target - (tor as FighterPart).to_global(local if p != null else Vector2.ZERO)
		for b in f.parts.values():
			if is_instance_valid(b):
				b.global_position += by
		_after_pose(f)
		return
	var ci := _joint_of(f, part)
	if ci < 0:
		return
	var lc: Array = f.limits[ci]
	var parent: FighterPart = lc[0]
	var far := _far_end(p)
	var ui := _joint_of(f, parent.part)
	if (part.begins_with("larm_") or part.begins_with("shin_")) and ui >= 0:
		# a hand or a foot: reach for the target with the whole arm or leg
		var lu: Array = f.limits[ui]
		var root: FighterPart = lu[0]
		var s0: Vector2 = root.to_global(lu[4])
		var u_dir: Vector2 = (lc[4] as Vector2) - (lu[5] as Vector2)    # (in the upper part: joint to joint)
		var l_dir: Vector2 = far - (lc[5] as Vector2)
		var l1 := u_dir.length()
		var l2 := l_dir.length()
		var to := target - s0
		var d := clampf(to.length(), absf(l1 - l2) + 0.5, l1 + l2 - 0.5)
		var base := to.angle()
		var cosa := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
		var a := acos(cosa)
		var best := []
		var best_bad := INF
		for sgn in [1.0, -1.0]:
			var e: Vector2 = s0 + Vector2.from_angle(base + a * sgn) * l1
			var reach_to: Vector2 = s0 + Vector2.from_angle(base) * d
			var ur: float = (e - s0).angle() - u_dir.angle()
			var lr: float = (reach_to - e).angle() - l_dir.angle()
			var rel := wrapf(lr - ur, -PI, PI)
			var bad := maxf(0.0, float(lc[2]) - rel) + maxf(0.0, rel - float(lc[3]))
			if bad < best_bad:
				best_bad = bad
				best = [ur, lr]
		parent.rotation = root.rotation + clampf(wrapf(float(best[0]) - root.rotation, -PI, PI), float(lu[2]), float(lu[3]))
		p.rotation = parent.rotation + clampf(wrapf(float(best[1]) - parent.rotation, -PI, PI), float(lc[2]), float(lc[3]))
	else:
		# an upper arm or leg, the head, a tail: turn it at its joint
		var j: Vector2 = parent.to_global(lc[4])
		var dir: Vector2 = far - (lc[5] as Vector2)
		if dir.length() < 1.0:
			dir = (local - (lc[5] as Vector2)) if local.distance_to(lc[5]) > 1.0 else Vector2(0, -1)
		var want: float = (target - j).angle() - dir.angle()
		p.rotation = parent.rotation + clampf(wrapf(want - parent.rotation, -PI, PI), float(lc[2]), float(lc[3]))
	fk(f)
	_after_pose(f)


## Puts every part back on its joints from the body outward, keeping each
## part's angle (after posing).
static func fk(f: Fighter) -> void:
	for l in f.limits:
		var a: FighterPart = l[0]
		var b: FighterPart = l[1]
		if is_instance_valid(a) and is_instance_valid(b):
			b.global_position = a.to_global(l[4]) - (l[5] as Vector2).rotated(b.rotation)


## Posed: it holds that pose (as its joints' targets) when the game goes on.
static func _after_pose(f: Fighter) -> void:
	for b in f.parts.values():
		if is_instance_valid(b):
			b.linear_velocity = Vector2.ZERO
			b.angular_velocity = 0.0
	if not f.rig:
		return
	f._hold = PackedFloat32Array()
	for l in f.limits:
		f._hold.append(wrapf((l[1] as FighterPart).rotation - (l[0] as FighterPart).rotation, -PI, PI))
	f.rig_mode = "hold"
	f.rig_t = 0.0
	f._tgt_at = -100


## Which of Fighter.limits joins part `name` to the one it hangs from (-1: the body).
static func _joint_of(f: Fighter, name: String) -> int:
	for i in f.limits.size():
		if (f.limits[i][1] as FighterPart).part == name:
			return i
	return -1


## The far end of a part (a hand, a foot, the top of the head...), in its own space.
static func _far_end(p: FighterPart) -> Vector2:
	if p.round_part:
		return Vector2.ZERO
	return Vector2(0.0, p.half.y)
