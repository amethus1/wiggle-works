class_name BeastParts
## A beast's body, for Fighter: the jointed parts of its ragdoll (an
## articulated beast: legs, wings, a long neck, a tail in one or two pieces,
## a hinged jaw, a trunk), where each one is standing (the same space as the
## ragdoll's part, so a rope or a nail on a limb stays on it), the bend each
## joint springs toward when it's awake (FighterRig), and finding which limb
## is under the mouse. Standing, a beast is still one cheap body (tier 0, see
## FighterRig): these parts are only made for a ragdoll.
## (What beasts do with their jaws, trunks and tails is BeastAI.)
##
## Every part but the body and the head is "limb-like", as a person's limbs
## are: a box whose own y axis runs from its joint (local (0, -half.y)) to
## its far end (local (0, half.y)).

## Long tails come in two pieces (tail, tail2): Brachiosaurus, Stegosaurus, T-Rex.
const TAIL2_FROM := 90.0
## Hinged bite jaws.
const JAWS := ["trex", "dog", "wolf"]
## Every name a beast's part can have.
const NAMES := ["torso", "head", "jaw", "neck1", "neck2", "neck3", "tail", "tail2", "trunk1", "trunk2",
	"thigh_f", "shin_f", "thigh_b", "shin_b", "wing_f", "wing_b"]

static var _bones := {}
static var _rest := {}


## A beast's bones, standing, facing right, around the middle of its body
## (the standing body's middle is `legs * 0.5` lower): each is
## [name, parent, joint, far end, half width, weight share, lo, hi, angle, rest bend]
## (the head's "far end" is where it is; the body has none). `lo`/`hi`: how
## far the joint bends either way from its rest bend. Worked out once per kind
## and size.
static func bones(f) -> Array:
	var key := "%s|%.3f" % [f.type, f.size]
	var got = _bones.get(key)
	if got != null:
		return got
	var d: Dictionary = f.def
	var s: float = f.size
	var b: Vector2 = d.body * s
	var legs := float(d.legs) * s
	var hr := float(d.head) * s
	var neck := float(d.neck) * s
	var tl := float(d.tail) * s
	var long_neck: bool = d.get("long_neck", false)
	var biped: bool = d.get("biped", false)
	var lw := maxf(4.0, b.y * 0.22)
	var out: Array = []
	out.append(["torso", "", Vector2.ZERO, Vector2.ZERO, b.x * 0.45, 0.55, 0.0, 0.0])
	# the neck and head (where the standing art draws them: see BeastArt)
	var sh := Vector2(b.x * 0.4, -b.y * 0.2)
	var hp := head_spot(f)
	if long_neck:
		var q := (sh + hp) * 0.5 + Vector2(0, -neck * 0.16)
		var pts: Array = []
		for i in 4:
			var k := i / 3.0
			pts.append(sh * (1.0 - k) * (1.0 - k) + q * 2.0 * k * (1.0 - k) + hp * k * k)
		var nw := maxf(4.0, hr * 0.3)
		out.append(["neck1", "torso", pts[0], pts[1], nw * 1.15, 0.045, -0.5, 0.5])
		out.append(["neck2", "neck1", pts[1], pts[2], nw, 0.035, -0.55, 0.55])
		out.append(["neck3", "neck2", pts[2], pts[3], nw * 0.9, 0.03, -0.6, 0.6])
		out.append(["head", "neck3", hp, hp, hr * 0.8, 0.06, -0.8, 0.8])
	else:
		out.append(["head", "torso", sh, hp, hr * 0.8, 0.09, -0.8, 0.8])
	if JAWS.has(f.type):
		out.append(["jaw", "head", hp + Vector2(-0.2, 0.15) * hr, hp + Vector2(1.15, 0.32) * hr, maxf(2.5, hr * 0.13), 0.012, -0.05, 0.9])
	if d.get("trunk", false):
		var t0 := hp + Vector2(0.6, 0.1) * hr
		var t1 := hp + Vector2(1.0, 0.8) * hr
		var t2 := hp + Vector2(0.85, 1.6) * hr
		var tw := maxf(3.0, hr * 0.14)
		out.append(["trunk1", "head", t0, t1, tw, 0.02, -1.0, 1.0])
		out.append(["trunk2", "trunk1", t1, t2, tw * 0.85, 0.012, -1.9, 0.5])
	# the tail
	if tl > 14.0:
		var base := Vector2(-b.x * 0.45, -b.y * 0.05)
		var dir := Vector2(-1, -0.12).normalized()
		var tw := maxf(3.0, b.y * 0.15)
		if float(d.tail) >= TAIL2_FROM:
			out.append(["tail", "torso", base, base + dir * tl * 0.5, tw, 0.05, -0.9, 0.9])
			out.append(["tail2", "tail", base + dir * tl * 0.5, base + dir * tl, tw * 0.6, 0.025, -1.0, 1.0])
		else:
			out.append(["tail", "torso", base, base + dir * tl * 0.9, tw, 0.05, -0.9, 0.9])
	# the legs (front and back; a biped's near and far one)
	var hip_y := b.y * 0.3
	var foot_y := b.y * 0.5 + legs - lw * 0.5
	for side in ["f", "b"]:
		var hx: float = (-b.x * 0.05 if side == "f" else b.x * 0.05) if biped else (b.x * 0.3 if side == "f" else -b.x * 0.32)
		var hip := Vector2(hx, hip_y)
		var foot := Vector2(hx, foot_y)
		var knee := (hip + foot) * 0.5 + Vector2((-1.0 if biped else 1.0) * legs * 0.12, 0.0)
		out.append(["thigh_" + side, "torso", hip, knee, lw * 0.5, 0.05, -1.2, 1.2])
		out.append(["shin_" + side, "thigh_" + side, knee, foot, lw * 0.45, 0.03, -1.2, 1.2])
	# wings, spread out
	if d.get("wings", false):
		var root := Vector2(0, -b.y * 0.05)
		for side in ["f", "b"]:
			var sgn := 1.0 if side == "f" else -1.0
			var tip := Vector2(-b.x * 0.2, -b.y * 0.2) + Vector2.from_angle(-PI * 0.5 + 1.1 * sgn) * b.x * 1.4
			out.append(["wing_" + side, "torso", root, tip, maxf(3.0, b.y * 0.18), 0.04, -1.3, 1.3])
	# each part's angle standing, and each joint's bend at rest
	var ang := {}
	var total := 0.0
	for bn: Array in out:
		var a := 0.0
		if bn[0] != "torso" and bn[0] != "head":
			a = ((bn[3] as Vector2) - (bn[2] as Vector2)).angle() - PI * 0.5
		ang[bn[0]] = a
		total += float(bn[5])
	for bn: Array in out:
		bn[5] = float(bn[5]) / total
		var rest := 0.0 if bn[1] == "" else wrapf(float(ang[bn[0]]) - float(ang[bn[1]]), -PI, PI)
		bn.append(float(ang[bn[0]]))
		bn.append(rest)
	_bones[key] = out
	return out


## Where the head is (the standing art's head spot), from the middle of the body, facing right.
static func head_spot(f) -> Vector2:
	var d: Dictionary = f.def
	var s: float = f.size
	var b: Vector2 = d.body * s
	var neck := float(d.neck) * s
	var hr := float(d.head) * s
	var long_neck: bool = d.get("long_neck", false)
	return Vector2(b.x * 0.4, -b.y * 0.2) + Vector2(neck * (0.35 if long_neck else 0.7) + hr * 0.5, -neck * (0.95 if long_neck else 0.6))


## The middle of the body of a beast standing at `c` (its standing body's middle).
static func body_mid(f, c: Vector2) -> Vector2:
	return c + Vector2(0, -float(f.def.legs) * f.size * 0.5)


## Bone `name` (or []).
static func bone(f, name: String) -> Array:
	for bn: Array in bones(f):
		if bn[0] == name:
			return bn
	return []


## Each joint's bend at rest (child part -> bend, facing right).
static func rest_bends(f) -> Dictionary:
	var key := "%s|%.3f" % [f.type, f.size]
	var got = _rest.get(key)
	if got != null:
		return got
	var out := {}
	for bn: Array in bones(f):
		if bn[1] != "":
			out[bn[0]] = float(bn[9])
	_rest[key] = out
	return out


## Where each part of a beast standing at `c` is: name -> [middle, angle,
## length] (see FighterRagdoll.person_segs: a ragdoll's parts are made from these).
static func segs(f, c: Vector2) -> Dictionary:
	var bc := body_mid(f, c)
	var fc: float = f.facing
	var out := {}
	for bn: Array in bones(f):
		var n: String = bn[0]
		if n == "torso":
			out[n] = [bc, 0.0, float(f.def.body.y) * f.size]
		elif n == "head":
			var hp: Vector2 = bn[3]
			out[n] = [bc + Vector2(hp.x * fc, hp.y), 0.0, 0.0]
		else:
			var a: Vector2 = bn[2]
			var b: Vector2 = bn[3]
			var m := (a + b) * 0.5
			out[n] = [bc + Vector2(m.x * fc, m.y), float(bn[8]) * fc, a.distance_to(b)]
	return out


## The names of a beast's parts (standing or not).
static func part_names(f) -> Array:
	var out: Array = []
	for bn: Array in bones(f):
		out.append(bn[0])
	return out


## Builds a beast's ragdoll standing at `c` (see FighterRagdoll.make_beast).
static func make(f, c: Vector2, v: Vector2, imp: Vector2, still: bool) -> void:
	var w: float = f.weight()
	var vel := v + imp
	var bc := body_mid(f, c)
	var fc: float = f.facing
	var sg := segs(f, c)
	var b: Vector2 = f.def.body * f.size
	for bn: Array in bones(f):
		var n: String = bn[0]
		var e: Array = sg[n]
		var m := w * float(bn[5])
		var pv := vel * (1.0 if still or n == "torso" else randf_range(0.9, 1.15))
		if n == "torso":
			FighterRagdoll._part(f, n, e[0], 0.0, Vector2(b.x * 0.45, b.y * 0.42), false, m, pv)
		elif n == "head":
			FighterRagdoll._part(f, n, e[0], 0.0, Vector2(bn[4], bn[4]), true, m, pv)
		else:
			FighterRagdoll._part(f, n, e[0], e[1], Vector2(bn[4], float(e[2]) * 0.5), false, m, pv)
	for p in f.parts.values():
		p.angular_velocity = 0.0 if still else randf_range(-3.0, 3.0)
	for bn: Array in bones(f):
		if bn[1] == "":
			continue
		var j: Vector2 = bn[2]
		var rest: float = bn[9]
		FighterRagdoll._join(f, bn[1], bn[0], bc + Vector2(j.x * fc, j.y), rest + float(bn[6]), rest + float(bn[7]))
	FighterRagdoll._no_self_collide(f)


# ------------------------------------------------------------ muscles
## The bend each joint of an awake beast springs toward (child -> bend, the
## fighter's way round): standing pose, legs paddling and tail wagging when
## dangling, wings flapping, a jaw snapping, a stegosaurus's tail lashing (see
## FighterRig.targets).
static func targets(f, tm: float) -> Dictionary:
	var out := {}
	var rest := rest_bends(f)
	var fc: float = f.facing
	var dangle: bool = f.rig_mode == "dangle"
	var whip := BeastAI.whip_angles(f)
	for n: String in rest:
		var r: float = rest[n]
		var off := 0.0
		if dangle:
			match n:
				"thigh_f": off = sin(tm * 12.0) * 0.55
				"thigh_b": off = sin(tm * 12.0 + PI) * 0.55
				"shin_f": off = sin(tm * 12.0 + 1.0) * 0.45
				"shin_b": off = sin(tm * 12.0 + PI + 1.0) * 0.45
				"tail": off = sin(tm * 8.0) * 0.4
				"tail2": off = sin(tm * 8.0 - 1.0) * 0.5
				"head": off = sin(tm * 6.0) * 0.3
				"neck1", "neck2", "neck3": off = sin(tm * 3.0 + float(n.right(1).to_int())) * 0.2
				"jaw": off = 0.45 + sin(tm * 10.0) * 0.4
				"trunk1": off = sin(tm * 5.0) * 0.6
				"trunk2": off = sin(tm * 5.0 - 1.2) * -0.8
				"wing_f": off = sin(tm * 12.0) * 0.7
				"wing_b": off = -sin(tm * 12.0) * 0.7
		if not whip.is_empty() and (n == "tail" or n == "tail2"):
			continue   # (whipping: its own, stronger muscle, see BeastAI.rig_step)
		out[n] = (r + off) * fc
	return out


## Holding a beast by `hp`: the joints from there back to its body don't fight
## the hand (see FighterRig._held_chain).
static func held_chain(f, hp: String) -> Dictionary:
	var out := {}
	var parent := {}
	for bn: Array in bones(f):
		parent[bn[0]] = bn[1]
	var n := hp
	for i in 8:
		if n == "" or n == "torso" or not parent.has(n):
			break
		out[n] = true
		n = parent[n]
	return out


## Where an awake beast's feet are: the ends of its legs (FighterRig.feet_of).
static func feet(f) -> Array:
	var out: Array = []
	for k in ["shin_f", "shin_b"]:
		var p = f.parts.get(k)
		if p != null and is_instance_valid(p):
			out.append([p, Vector2(0.0, p.half.y)])
	if out.is_empty():
		var tor = f.parts.get("torso")
		if tor != null:
			return [[tor, Vector2(tor.half.x * 0.6, tor.half.y)], [tor, Vector2(-tor.half.x * 0.6, tor.half.y)]]
	return out


# ------------------------------------------------------------ the mouse
## Each part of beast `f` as a fat line, for finding the limb under the mouse
## and lighting it up (FighterArt.limb_segs): name -> [joint end, far end,
## half width]. Standing (where it's drawn), a ragdoll, or a friend's copy.
static func limb_segs(f) -> Dictionary:
	var out := {}
	var standing: bool = (f.puppet and String(f.net.get("st", "stand")) == "stand") or (not f.puppet and f.state == "stand")
	var b: Vector2 = f.def.body * f.size
	var widths := {}
	for bn: Array in bones(f):
		widths[bn[0]] = float(bn[4])
	if standing:
		var bc := body_mid(f, f.center())
		var fc: float = f.facing
		for bn: Array in bones(f):
			var n: String = bn[0]
			var a: Vector2 = bn[2]
			var e: Vector2 = bn[3]
			match n:
				"torso":
					out[n] = [bc - Vector2(fc * b.x * 0.3, 0), bc + Vector2(fc * b.x * 0.3, 0), b.y * 0.5]
				_:
					out[n] = [bc + Vector2(a.x * fc, a.y), bc + Vector2(e.x * fc, e.y), float(bn[4])]
		return out
	var parts: Dictionary = FighterArt._rag_parts(f)
	for k in parts:
		var e: Array = parts[k]
		var at: Vector2 = e[0]
		var rot := float(e[1])
		var half := float(e[2])
		match String(k):
			"torso":
				out.torso = [at - Vector2(b.x * 0.3, 0).rotated(rot), at + Vector2(b.x * 0.3, 0).rotated(rot), b.y * 0.5]
			"head":
				var r: float = widths.get("head", half)
				out.head = [at, at, r]
				var hb := bone(f, "head")
				if not hb.is_empty() and hb[1] != "" and parts.has(hb[1]):
					# (from the end of the neck, or the shoulder, to the head)
					var pe: Array = parts[hb[1]]
					if hb[1] == "torso":
						var j: Vector2 = hb[2]
						out.head = [(pe[0] as Vector2) + Vector2(j.x * f.facing, j.y).rotated(float(pe[1])), at, r]
					else:
						out.head = [(pe[0] as Vector2) + Vector2(0, float(pe[2])).rotated(float(pe[1])), at, r]
			_:
				out[k] = [at - Vector2(0, half).rotated(rot), at + Vector2(0, half).rotated(rot), float(widths.get(k, 4.0 * f.size))]
	return out


## Is `p` on standing beast `f` (its body, or its head, neck, tail or legs)?
static func hit_test(f, p: Vector2, pad: float) -> bool:
	var l: Vector2 = p - f.center()
	var hs: Vector2 = f.half_size()
	if absf(l.x) <= hs.x + pad + 4.0 and absf(l.y) <= hs.y + pad:
		return true
	if l.length() > reach(f) + pad + 8.0:
		return false
	var segs_now := limb_segs(f)
	for k in segs_now:
		var e: Array = segs_now[k]
		var q := Geometry2D.get_closest_point_to_segment(p, e[0], e[1])
		if q.distance_to(p) <= float(e[2]) + pad + 4.0:
			return true
	return false


## How far any of a standing beast's parts reach from its middle.
static func reach(f) -> float:
	var d: Dictionary = f.def
	var s: float = f.size
	var b: Vector2 = d.body * s
	return maxf(b.x * 0.5 + float(d.tail) * s, b.x * 0.4 + (float(d.neck) + float(d.head) * 2.0) * s) + float(d.legs) * s


# ------------------------------------------------------------ standing
## A long-necked beast's standing body gets its neck and head too (a slide
## down from its head onto its back, where the saddle is), and the back of a
## saddle. Only a few shapes on its one body: standing stays cheap. Turned
## round when it turns round (see BeastAI.step).
static func standing_shapes(f, body: RigidBody2D) -> void:
	if not f.def.get("long_neck", false):
		return
	var legs: float = float(f.def.legs) * f.size
	var off := Vector2(0, -legs * 0.5)   # (from the standing body's middle to the body's)
	var nb := bone(f, "neck2")
	var hb := bone(f, "head")
	var n1 := bone(f, "neck1")
	var n3 := bone(f, "neck3")
	if hb.is_empty() or n1.is_empty() or n3.is_empty() or nb.is_empty():
		return
	var a: Vector2 = n1[2]
	var e: Vector2 = n3[3]
	var neck := CollisionShape2D.new()
	var cap := CapsuleShape2D.new()
	cap.radius = float(nb[4])
	cap.height = a.distance_to(e) + cap.radius * 2.0
	neck.shape = cap
	neck.set_meta("at", off + (a + e) * 0.5)
	neck.set_meta("rot", (e - a).angle() - PI * 0.5)
	neck.name = "Neck"
	body.add_child(neck)
	var head := CollisionShape2D.new()
	var ball := CircleShape2D.new()
	ball.radius = float(hb[4])
	head.shape = ball
	head.set_meta("at", off + (hb[3] as Vector2))
	head.set_meta("rot", 0.0)
	head.name = "Head"
	body.add_child(head)
	# the back of the saddle: something to sit against
	var back := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(10.0, 22.0) * f.size
	back.shape = box
	back.set_meta("at", off + saddle_spot(f) + Vector2(-46.0 * f.size, -6.0 * f.size))
	back.set_meta("rot", -0.3)
	back.name = "Cantle"
	body.add_child(back)
	turn_shapes(f, body)


## Puts a standing beast's extra shapes round the way it faces.
static func turn_shapes(f, body: RigidBody2D) -> void:
	var fc: float = f.facing
	for c in body.get_children():
		if c is CollisionShape2D and c.has_meta("at"):
			var at: Vector2 = c.get_meta("at")
			c.position = Vector2(at.x * fc, at.y)
			c.rotation = float(c.get_meta("rot")) * fc
	body.set_meta("fc", fc)


## The saddle on a long-necked beast's back, from the middle of its body, facing right.
static func saddle_spot(f) -> Vector2:
	var b: Vector2 = f.def.body * f.size
	return Vector2(-b.x * 0.02, -b.y * 0.5)


## Has a saddle (a fighter or a Wiggly can sit on its back).
static func has_saddle(f) -> bool:
	return bool(f.def.get("long_neck", false))
