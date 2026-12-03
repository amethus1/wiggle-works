class_name FighterRagdoll
## A fighter's ragdoll, for Fighter: building its jointed parts from the
## standing pose (and moving glue and ropes over to it, and back when it gets
## up), popping it back out of the ground, and lying still once
## knocked out: still lying on something?, knocked while lying there, waking
## up. (Keeping the joints together and noticing it has stopped are
## Fighter._solve_limits and _rest_check: they run every physics step. Its
## muscles, for an awake ragdoll, are FighterRig.)
## Everything here takes the fighter; all the state stays in Fighter.

static var _touch_q: PhysicsShapeQueryParameters2D = null


## Squeezed deep into the ground: back out on top, standing still (see World._cleanup).
static func unbury(f: Fighter) -> void:
	var bs := f.all_bodies()
	if f.puppet or bs.is_empty() or f.frozen_t > 0.0 or f._resting:
		return
	var c := f.center()
	var hs := f.half_size()
	var to: Vector2 = clear_spot(f, c, 6.0 * f.size)
	if f.state == "stand":
		var feet := Vector2(0.0, hs.y - minf(hs.x, hs.y))
		to = clear_spot(f, to + feet, minf(hs.x, hs.y) * 0.9) - feet
	var up: Vector2 = to - c
	if up.length() < 1.0:
		return
	for b in bs:
		b.global_position += up
		b.linear_velocity = Vector2.ZERO
		b.angular_velocity = 0.0


## The nearest spot "up" from `at` (against gravity: under Upside Down
## gravity that's downward) where a circle of radius `r` is clear of the
## ground. World.lift_out_of_ground always goes up the screen: a fighter
## getting up against the ceiling under Upside Down gravity was lifted right
## through it, out of the world.
static func clear_spot(f: Fighter, at: Vector2, r: float) -> Vector2:
	var g: Vector2 = f.world.gravity_dir()
	var up := -g
	if up.y <= 0.0:
		return f.world.lift_out_of_ground(at, r)
	var p := at
	for step in 80:
		var blocked := false
		for k in 9:
			if f.world.in_ground(p if k == 8 else p + Vector2.from_angle(TAU * k / 8.0) * r):
				blocked = true
				break
		if not blocked:
			return p
		p += up * 12.0
	return at


static func _part(f: Fighter, name: String, pos: Vector2, rot: float, half: Vector2, round_p: bool, m: float, vel: Vector2) -> FighterPart:
	var p := FighterPart.new()
	p.fighter = f
	p.part = name
	p.half = half
	p.round_part = round_p
	var cs := CollisionShape2D.new()
	if round_p:
		var c := CircleShape2D.new()
		c.radius = half.x
		cs.shape = c
	else:
		var r := RectangleShape2D.new()
		r.size = half * 2.0
		cs.shape = r
	p.add_child(cs)
	p.mass = m
	p.angular_damp = 1.0       # a little joint friction, so limbs settle instead of spinning on
	p.physics_material_override = f._mat(0.8, 0.05)
	p.collision_layer = Fighter.LAYER
	p.collision_mask = Toy.LAYER_GROUND | Toy.LAYER_TOYS | Toy.LAYER_WIGGLIES | Fighter.LAYER
	p.max_contacts_reported = 3   # (no contact_monitor: see make_standing)
	p.angular_damp = 1.2
	p.linear_damp = 0.1
	p.global_position = pos
	p.rotation = rot
	p.linear_velocity = vel
	f.world.bodies.add_child(p)
	f.parts[name] = p
	return p


static func _seg(f: Fighter, c: Vector2, a: Vector2, b: Vector2) -> Array:
	# world centre and rotation of a limb from local points a->b
	var wa := c + f.flipped(a)
	var wb := c + f.flipped(b)
	return [(wa + wb) * 0.5, (wb - wa).angle() - PI * 0.5, wa.distance_to(wb)]


## Where each part of a person standing in pose `o` (Fighter.pose) around
## `c` is: name -> [middle, angle, length]. A ragdoll part's own space is the
## same as its piece here (it's made from these), so a spot on a limb in that
## space (a rope's end, a nail) is the same spot standing or tumbling.
static func person_segs(f: Fighter, c: Vector2, o: Dictionary) -> Dictionary:
	var out := {"head": [c + f.flipped(o.head), 0.0, 0.0], "torso": _seg(f, c, o.shoulder, o.hip)}
	for side in ["f", "b"]:
		out["uarm_" + side] = _seg(f, c, o.shoulder, o["elbow_" + side])
		out["larm_" + side] = _seg(f, c, o["elbow_" + side], o["hand_" + side])
		out["thigh_" + side] = _seg(f, c, o.hip, o["knee_" + side])
		out["shin_" + side] = _seg(f, c, o["knee_" + side], o["foot_" + side])
	return out


## The same for a beast standing at `c`: its body, head, legs, neck, tail,
## jaw, trunk and wings (see BeastParts).
static func beast_segs(f: Fighter, c: Vector2) -> Dictionary:
	return BeastParts.segs(f, c)


## `still`: made from standing on purpose (grabbed, getting active: see
## Fighter.activate), not knocked flying: no random tumble.
static func make_person(f: Fighter, c: Vector2, v: Vector2, imp: Vector2, still := false) -> void:
	var o := f.pose()
	var s := f.size
	var m := 3.0 * s * s
	var spin := 0.0 if still else randf_range(-4.0, 4.0)
	var vel := v + imp
	var sg := person_segs(f, c, o)
	_part(f, "head", sg.head[0], 0.0, Vector2(11, 11) * s, true, m * 0.13, vel * (1.0 if still else 1.1))
	var tor: Array = sg.torso
	_part(f, "torso", tor[0], tor[1], Vector2(7, maxf(8.0, tor[2] * 0.5 + 4.0 * s)) * Vector2(s, 1.0), false, m * 0.4, vel)
	for side in ["f", "b"]:
		if not f.popped.has("arm_" + side):   # (🧩 popped off: see FighterTricks)
			var ua: Array = sg["uarm_" + side]
			_part(f, "uarm_" + side, ua[0], ua[1], Vector2(3.0 * s, ua[2] * 0.5), false, m * 0.06, vel * (1.0 if still else 1.15))
			var la: Array = sg["larm_" + side]
			_part(f, "larm_" + side, la[0], la[1], Vector2(2.6 * s, la[2] * 0.5), false, m * 0.05, vel * (1.0 if still else 1.2))
		if not f.popped.has("leg_" + side):
			var th: Array = sg["thigh_" + side]
			_part(f, "thigh_" + side, th[0], th[1], Vector2(3.6 * s, th[2] * 0.5), false, m * 0.1, vel * (1.0 if still else 0.95))
			var sn: Array = sg["shin_" + side]
			_part(f, "shin_" + side, sn[0], sn[1], Vector2(3.2 * s, sn[2] * 0.5), false, m * 0.08, vel * (1.0 if still else 0.9))
	for p in f.parts.values():
		p.angular_velocity = spin
	_join(f, "torso", "head", c + f.flipped(o.neck), -0.7, 0.7)
	for side in ["f", "b"]:
		# arms flail almost all the way round, but not quite: with no gap at
		# all, nothing ever slowed a spinning arm and it whirled like a helicopter
		_join(f, "torso", "uarm_" + side, c + f.flipped(o.shoulder), -2.7, 2.7)
		_join(f, "uarm_" + side, "larm_" + side, c + f.flipped(o["elbow_" + side]), -2.4, 0.2)
		_join(f, "torso", "thigh_" + side, c + f.flipped(o.hip), -1.6, 1.6)
		_join(f, "thigh_" + side, "shin_" + side, c + f.flipped(o["knee_" + side]), -0.1, 2.4)
	_no_self_collide(f)


## Limb `key` ("arm_f", "leg_b"...) back on a person's ragdoll (popped off
## and clicked back in: FighterTricks.snap_back), where it goes on the torso,
## hanging as it would standing. Its joints work just like the others.
static func add_limb(f: Fighter, key: String) -> void:
	var tor = f.parts.get("torso")
	if f.beast or not (tor is FighterPart) or not is_instance_valid(tor) or not FighterTricks.LIMBS.has(key):
		return
	var names: Array = FighterTricks.LIMBS[key]
	if f.parts.has(names[0]) or f.parts.has(names[1]):
		return
	var s := f.size
	var m := 3.0 * s * s
	var o := f.pose_from(0.0, 0.0, true, f.aim, 0.0)
	var sg := person_segs(f, Vector2.ZERO, o)
	var st: Array = sg.torso
	# from where it is in the standing pose (round 0, 0) to where the torso is now
	var xf: Transform2D = (tor as FighterPart).global_transform * Transform2D(float(st[1]), st[0]).affine_inverse()
	var turn := xf.get_rotation()
	var side := key.substr(key.length() - 1)
	var arm := key.begins_with("arm")
	var halves := [3.0, 2.6] if arm else [3.6, 3.2]
	var masses := [0.06, 0.05] if arm else [0.1, 0.08]
	var v: Vector2 = (tor as FighterPart).linear_velocity
	var made: Array = []
	for i in 2:
		var e: Array = sg[names[i]]
		made.append(_part(f, names[i], xf * (e[0] as Vector2), float(e[1]) + turn, Vector2(float(halves[i]) * s, float(e[2]) * 0.5), false, m * float(masses[i]), v))
	if arm:
		_join(f, "torso", names[0], xf * f.flipped(o.shoulder), -2.7, 2.7)
		_join(f, names[0], names[1], xf * f.flipped(o["elbow_" + side]), -2.4, 0.2)
	else:
		_join(f, "torso", names[0], xf * f.flipped(o.hip), -1.6, 1.6)
		_join(f, names[0], names[1], xf * f.flipped(o["knee_" + side]), -0.1, 2.4)
	for p: FighterPart in made:
		for q in f.parts.values():
			if q != p and is_instance_valid(q):
				p.add_collision_exception_with(q)
		if f.weapon_toy and is_instance_valid(f.weapon_toy):
			f.weapon_toy.add_collision_exception_with(p)
		if f._resting:
			p.freeze = true
	f._tgt = PackedFloat32Array()
	f._tgt_at = -100
	f._hold = PackedFloat32Array()
	if f._resting:
		wake(f)


## An articulated beast: its body and head, legs, a long neck in three
## pieces, a tail in one or two, a hinged jaw, a trunk, wings (see BeastParts:
## its joints get muscles all the same, FighterRig.targets and feet_of).
static func make_beast(f: Fighter, c: Vector2, v: Vector2, imp: Vector2, still := false) -> void:
	BeastParts.make(f, c, v, imp, still)


static func _join(f: Fighter, a: String, b: String, at: Vector2, lo: float, hi: float) -> void:
	var pa: FighterPart = f.parts.get(a)
	var pb: FighterPart = f.parts.get(b)
	if pa == null or pb == null:
		return
	var j := PinJoint2D.new()
	f.world.pin_parent.add_child(j)
	j.global_position = at
	j.disable_collision = true
	j.softness = 0.0
	j.node_a = j.get_path_to(pa)
	j.node_b = j.get_path_to(pb)
	f.pins.append(j)
	# The limits go from the straight standing pose (every part upright, in
	# line with the one it hangs from), not from how we stood when we fell:
	# a ragdoll made mid-stride or mid-swing used to keep its knees bent the
	# wrong way and its arms twisted round for good.
	if f.facing < 0.0:
		var t2 := lo
		lo = -hi
		hi = -t2
	f.limits.append([pa, pb, lo, hi, pa.to_local(at), pb.to_local(at)])


## Glue, hinges, ropes, springs and wires tied to us stay on when we fall
## over or get back up (Fighter.ragdoll, activate and stand_up swap our
## bodies): each end on one of the `old` bodies (about to go) moves to the
## part it's tied to (Link.part_a / part_b: a hand stays on the hand), or
## (an end from before limbs were remembered) to the part nearest that spot,
## which it then remembers. Glue and hinges keep the very spot and get new
## pins, so what's stuck on stays put; ropes, springs and wires go to their
## spot on the part itself (standing, where that part is drawn: Link.world_a).
static func carry_links(f: Fighter, old: Array) -> void:
	if old.is_empty():
		return
	var rebuild: Array = []
	for l: Link in f.world.links:
		if l.broken:
			continue
		for end in 2:
			var was: PhysicsBody2D = l.a if end == 0 else l.b
			if not old.has(was) or not is_instance_valid(was):
				continue
			var p: Vector2 = l.world_a() if end == 0 else l.world_b()
			var pname: String = l.part_a if end == 0 else l.part_b
			var k: Vector2 = l.ka if end == 0 else l.kb
			if pname == "" and was is FighterPart and (was as FighterPart).part != "body":
				pname = (was as FighterPart).part
				k = (was as FighterPart).to_local(p)
			var nb: FighterPart = f.body if f.state == "stand" else (f.parts.get(pname) as FighterPart if pname != "" else null)
			if nb == null or not is_instance_valid(nb):
				nb = f.body_near(p) as FighterPart
			if nb == null:
				continue
			if pname == "":
				# (from before limbs were remembered: the nearest one from now on)
				pname = nb.part if nb.part != "body" else f.limb_at(p)
				k = f.limb_xform(pname).affine_inverse() * p
			var pinned := l.kind == "glue" or l.kind == "hinge"
			var at: Vector2
			if pinned:
				at = nb.to_local(p)   # (the very spot)
				k = at if nb.part == pname else f.limb_xform(pname).affine_inverse() * p
			elif nb.part == pname:
				k = _onto(nb, k)
				at = k
			else:
				at = nb.to_local(f.limb_point(pname, k))
			if end == 0:
				l.a = nb
				l.la = at
				l.part_a = pname
				l.ka = k
			else:
				l.b = nb
				l.lb = at
				l.part_b = pname
				l.kb = k
			if pinned and not rebuild.has(l):
				rebuild.append(l)
	for l: Link in rebuild:
		for j in l.pins:
			if is_instance_valid(j):
				j.queue_free()
		l.pins.clear()
		l.build(f.world.pin_parent)


## `local` (a spot in part `p`'s own space) moved onto the part itself.
static func _onto(p: FighterPart, local: Vector2) -> Vector2:
	if p.round_part:
		return local.limit_length(p.half.x)
	return local.clamp(-p.half, p.half)


static func _no_self_collide(f: Fighter) -> void:
	var ps := f.parts.values()
	for i in ps.size():
		for j in range(i + 1, ps.size()):
			ps[i].add_collision_exception_with(ps[j])


## Lying still: is any of our parts still touching the ground, a platform, a
## toy or someone else (a couple of pixels in the direction of gravity)?
## If what we lay on went (a toy knocked away, a Wiggly hopping off), we fall.
static func supported(f: Fighter) -> bool:
	if _touch_q == null:
		_touch_q = PhysicsShapeQueryParameters2D.new()
		_touch_q.collision_mask = Toy.LAYER_GROUND | Toy.LAYER_TOYS | Toy.LAYER_WIGGLIES | Fighter.LAYER
	var down: Vector2 = f.world.gravity_vec().normalized() * 3.0
	var mine: Array[RID] = []
	for p in f.parts.values():
		if is_instance_valid(p):
			mine.append(p.get_rid())
	_touch_q.exclude = mine
	var space: PhysicsDirectSpaceState2D = f.world.get_world_2d().direct_space_state
	for p in f.parts.values():
		if not is_instance_valid(p) or p.get_child_count() == 0:
			continue
		var cs := p.get_child(0) as CollisionShape2D
		if cs == null or cs.shape == null:
			continue
		_touch_q.shape = cs.shape
		_touch_q.transform = p.global_transform.translated(down)
		if not space.intersect_shape(_touch_q, 1).is_empty():
			return true
	return false


## Something hit us while we lay still (World._handle_impacts): wake up and
## take some of the blow, as if we'd been loose all along. `from` is where it
## came from, `m` how heavy it is.
static func knocked_while_resting(f: Fighter, from: Vector2, closing: float, m: float) -> void:
	wake(f)
	var dir := (f.center() - from).normalized()
	var dv := dir * closing * m / (m + f.weight())
	for p in f.all_bodies():
		p.linear_velocity += dv


## A knocked-out ragdoll lying still moves again: a blast or a bump, a fan,
## a beam, a grab, the gravity changing, the ground (or whatever it lay on)
## going. Frozen bodies don't feel any of that by themselves, so everything
## that can move them calls this first (see also World.wake_resting and
## World._handle_impacts).
static func wake(f: Fighter, and_neighbours := true) -> void:
	if not f._resting:
		return
	f._resting = false
	f._rest_t = 0.0
	f._still_t = 0.0
	f._rest_at.clear()
	f._roam_at = Vector2.INF
	for p in f.parts.values():
		if is_instance_valid(p):
			p.freeze = false
	# anyone lying on (or right next to) us moves too; further into a heap,
	# supported() notices soon enough if we were holding someone up
	if and_neighbours:
		f.world.wake_resting(f.center(), f.radius() * 1.5, false)
