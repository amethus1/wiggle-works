class_name SetPiece
extends Node2D
## One of a world's 🎪 World toys (see Setpieces): the Toy Room's floor piano,
## the Lagoon's whale, Battle Valley's drawbridge... It's part of the world,
## not a thing in it: the eraser and 🧹 Clear leave it, and it comes back
## (as new) whenever the world is loaded.
##
## Each kind is a subclass (SetpieceKinds) that fills in the parts it needs:
## build() makes its bodies, step() runs on the host every physics step (it
## must cost next to nothing while nobody is near it), animate() every frame
## on every screen (moving parts follow the world toys' clock, so a friend's
## copy moves along with no help), click() is a player clicking it, blast()
## a boom nearby, save()/load_state() its state in saves and undo, and
## net()/apply_net() the little that friends need beyond the clock.

const GROUND := 1                # Toy.LAYER_GROUND: everything stands on it, bumps into it

var world: World = null
var sp = null                    # the Setpieces it belongs to (its clock)
var key := ""                    # its name in saves and snapshots
var puppet := false              # a friend's copy: no physics of its own, drawn from the host's snapshots


# ------------------------------------------------------------ what kinds do
func build() -> void:
	pass


func step(_dt: float) -> void:
	pass


func animate(_dt: float) -> void:
	pass


## A player clicked at `p`: true if that was this one (and it did something).
func click(_p: Vector2) -> bool:
	return false


## Is there something to click at `p`? (The mouse doesn't pan the camera then.)
func clickable(_p: Vector2) -> bool:
	return false


func blast(_p: Vector2, _r: float, _dmg: float) -> void:
	pass


## Its state as plain data for saves and undo (null: nothing to keep).
func save() -> Variant:
	return null


func load_state(_d: Variant) -> void:
	pass


## A small number (or 0) a friend's copy needs besides the clock.
func net() -> int:
	return 0


func apply_net(_v: int) -> void:
	pass


## One of its own events ("sp" fx), on every screen: a key going down, the
## whale spouting... (the host's events reach friends too).
func on_fx(_k: String, _a: Dictionary) -> void:
	pass


## 🎪 World toys switched off: put back whatever it took the place of.
func teardown() -> void:
	pass


## The playground was just loaded or undone (after load_state, or with no
## saved state at all: a save from before world toys).
func restored() -> void:
	pass


# ------------------------------------------------------------------ helpers
func clock() -> float:
	return float(sp.clock) if sp else 0.0


## One of its own events: it happens here (on_fx) and on every screen (the
## "sp" effect: sounds and sparkles, and friends' copies are told too).
func fx(k: String, a := {}) -> void:
	a.k = k
	a.key = key
	a.c = snappedf(clock(), 0.01)
	on_fx(k, a)
	world.fx_event("sp", a)


## The top of the world's own ground at `x` (the first ground surface below `above`).
func ground_at(x: float, above := -5000.0) -> float:
	return land_y(world, x, above)


## The top of world `w`'s own ground at `x`, below `above` (300 if there's none).
static func land_y(w: World, x: float, above := -5000.0) -> float:
	var best := INF
	for g in w.terrain.get_children():
		if not (g is Ground) or g.is_queued_for_deletion():
			continue
		var poly: PackedVector2Array = g.poly
		var n := poly.size()
		for i in n:
			var a := poly[i]
			var b := poly[(i + 1) % n]
			if (a.x <= x and b.x > x) or (b.x <= x and a.x > x):
				var y := lerpf(a.y, b.y, (x - a.x) / (b.x - a.x))
				if y >= above and y < best:
					best = y
	return best if best < INF else 300.0


## A solid body of the world: "static" stays put, "moving" is carried along by
## step()/animate() and carries whatever is on it. A friend's copy collides
## with nothing (it's only drawn).
func make_body(kind := "static", fric := 0.9, bounce := 0.05) -> PhysicsBody2D:
	var b: PhysicsBody2D = AnimatableBody2D.new() if kind == "moving" else StaticBody2D.new()
	if b is AnimatableBody2D:
		# (moved straight from step(), in the physics step: synced to physics, one
		# that has stood still a while, like the gondola waiting at the bottom,
		# stops following where it's put)
		(b as AnimatableBody2D).sync_to_physics = false
	b.collision_layer = 0 if puppet else GROUND
	b.collision_mask = 0
	var pm := PhysicsMaterial.new()
	pm.friction = fric
	pm.bounce = bounce
	if b is StaticBody2D:
		(b as StaticBody2D).physics_material_override = pm
	add_child(b)
	return b


func add_box(b: Node, r: Rect2, one_way := false, rot := 0.0) -> CollisionShape2D:
	var cs := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = r.size
	cs.shape = s
	cs.position = r.get_center()
	cs.rotation = rot
	if one_way:
		cs.one_way_collision = true
		cs.one_way_collision_margin = 10.0
	b.add_child(cs)
	return cs


func add_poly(b: Node, pts: PackedVector2Array, one_way := false) -> CollisionShape2D:
	var cs := CollisionShape2D.new()
	var s := ConvexPolygonShape2D.new()
	s.points = Geometry2D.convex_hull(pts).slice(0, -1) if pts.size() > 3 else pts
	cs.shape = s
	if one_way:
		cs.one_way_collision = true
		cs.one_way_collision_margin = 10.0
	b.add_child(cs)
	return cs


func add_circle(b: Node, c: Vector2, r: float) -> CollisionShape2D:
	var cs := CollisionShape2D.new()
	var s := CircleShape2D.new()
	s.radius = r
	cs.shape = s
	cs.position = c
	b.add_child(cs)
	return cs


## A picture that moves with `parent` (a moving body, usually): `fn(ci)` draws it.
func art(parent: Node, fn: Callable, z := 0) -> Node2D:
	var a := Painter.new()
	a.fn = fn
	a.z_index = z
	parent.add_child(a)
	return a


class Painter extends Node2D:
	var fn: Callable

	func _draw() -> void:
		if fn.is_valid():
			fn.call(self)


# ------------------------------------------------------ things near it
## Every toy, Wiggly and fighter whose middle is inside `r`.
static func things_in(w: World, r: Rect2) -> Array:
	var out: Array = []
	for o in w.all_things():
		if r.has_point(pos_of(o)):
			out.append(o)
	return out


static func pos_of(o) -> Vector2:
	if o is Wiggly:
		return o.com
	if o is Fighter:
		return o.center()
	return (o as Node2D).global_position


## Roughly how far below its middle its bottom is.
static func low_of(o) -> float:
	if o is Wiggly:
		return o.radius() * 0.8
	if o is Fighter:
		return o.half_size().y
	var t := o as Toy
	var he := t.half_extents()
	if t.shape_kind == "circle":
		return he.x
	return absf(he.y * cos(t.rotation)) + absf(he.x * sin(t.rotation))


static func vel_of(o) -> Vector2:
	if o is Wiggly:
		return o.com_vel
	if o is Fighter:
		var f := o as Fighter
		var b = f.body if f.state == "stand" and is_instance_valid(f.body) else f.parts.get("torso")
		return (b as RigidBody2D).linear_velocity if b is RigidBody2D and is_instance_valid(b) else Vector2.ZERO
	return (o as RigidBody2D).linear_velocity


## Can a world toy move it? (Not nailed, frozen, held in a hand or part of a ride's frame.)
static func movable(o) -> bool:
	if o is Toy:
		var t := o as Toy
		return not t.freeze and not t.extra.has("held_by") and t.parent_uid == 0
	if o is Wiggly:
		return o.frozen_t <= 0.0 and not o.points.is_empty()
	if o is Fighter:
		return not o.puppet and o.frozen_t <= 0.0
	return false


## A sudden push: it's now going `dv` faster (a geyser, a springboard).
static func kick(o, dv: Vector2) -> void:
	if not movable(o):
		return
	if o is Toy:
		(o as Toy).linear_velocity += dv
	elif o is Wiggly:
		o.add_velocity(dv)
	elif o is Fighter:
		o.shove(dv)


## Sets how fast it's going up (or along) to at least `v` (a launch that
## doesn't add up if it's already flying that way).
static func launch(o, v: Vector2) -> void:
	var now := vel_of(o)
	var along := v.normalized()
	var need := v.length() - now.dot(along)
	if need > 0.0:
		kick(o, along * need)


## A steady push, `acc` px/s² for `dt` (updrafts, the current, a magnet).
static func push(o, acc: Vector2, dt: float) -> void:
	if not movable(o):
		return
	if o is Toy:
		(o as Toy).linear_velocity += acc * dt
	elif o is Wiggly:
		o.add_velocity(acc * dt)
	elif o is Fighter:
		o.blow(acc / 3.0, dt)     # (see Fighter.blow: lighter people go further)


## Slows it down, like wading through something thick: keeps `keep` of its speed each second.
static func drag(o, keep: float, dt: float) -> void:
	if not movable(o):
		return
	var k := pow(clampf(keep, 0.0, 1.0), dt)
	if o is Toy:
		var t := o as Toy
		t.linear_velocity *= k
		t.angular_velocity *= k
	elif o is Wiggly:
		var v: Vector2 = o.com_vel
		o.add_velocity(-v * (1.0 - k))
