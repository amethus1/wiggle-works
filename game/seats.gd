class_name Seats
## 🪑 Ride Seats. A Wiggly or a fighter dropped by an empty seat buckles in
## and goes wherever the seat goes. A cartoon seat belt holds them in through
## bumps, flips and loops; a big crash, getting grabbed, a bubble or a beam,
## or ⏏️ Hop off lets them out. The 🪑 Ride Seat toy is one (glue it on
## anything), and the ready-made rides have one built in (SPOTS): the kart,
## the monster truck, the hot air balloon's basket, the saucer, the boat, and
## a plain balloon (you hang on under it).
##
## Someone playing the rider (🎮), or a fighter on its own, drives whatever
## the seat is part of (all that's glued, hinged or tied to it, and its ride
## parts: the "group"): A/D the wheels, motors, boat and saucer; W boosts (a
## hop, a turbo, rockets and propellers, the balloon's burner, up); S goes
## down; H honks; F fires the cannons, switches and the like on it, and sends
## a blip of power down its wires. A Wiggly on its own just enjoys the ride.
## (The group's toys do the driving themselves, in ToyLogic.step: Seats marks
## them `driven` with the driver's steer, fly and boost.)
##
## Where it's kept: the seat's `extra.rider` (the rider's number: saved, and
## sent to friends in the toy's spare number, see NetCommon.snapshot), the
## fighter's `ride_seat`, a Wiggly's "ride_seat" meta, and the world's list
## of seats someone's in (_reg). A rider is carried by setting its speed
## every step (step, from ToyLogic.step: only for a seat someone's in, so an
## empty one costs nothing). Seated, a fighter's body doesn't bump into the
## ground or its own ride (it's still there to be hit), and a Wiggly's jelly
## bumps into nothing; both get their bumps back when they get out.

## Each seat's [where you sit, the steering wheel] in its own space, as parts
## of its width and height (unflipped: x forward). A balloon: under it.
const SPOTS := {
	"seat": [Vector2(-0.05, -0.5), Vector2(0.62, -1.9)],
	"go_kart": [Vector2(-0.06, -0.5), Vector2(0.2, -1.3)],
	"monster_truck": [Vector2(-0.02, -0.5), Vector2(0.16, -0.85)],
	"hot_air": [Vector2(0.0, -0.15), Vector2(0.3, -0.5)],
	"saucer": [Vector2(0.0, -0.2), Vector2(0.18, -0.55)],
	"boat": [Vector2(-0.22, -0.5), Vector2(-0.02, -1.15)],
	"balloon": [Vector2(0.0, 1.05), Vector2.ZERO],
}
const EMOJI := {"seat": "🪑", "go_kart": "🏎️", "monster_truck": "🛻", "hot_air": "🎈", "saucer": "🛸", "boat": "⛵", "balloon": "🎈"}
## Toys F sets off (Use) when they're part of the ride.
const FIRE_IDS := {"cannon": true, "circus_cannon": true, "switch": true, "toggle": true, "remote": true, "confetti": true,
	"bell": true, "piston": true, "firework": true, "saucer": true}
const NEAR := 80.0            # px: dropped this close to an empty seat, you buckle in
const CRASH := 1400.0         # px/s: the seat's speed changing this much in one step throws you out
const GROUP_MAX := 40
const GROUP_EVERY := 30       # physics steps between looking again at what the seat is joined to
const HOP_EVERY := 0.8        # s between W hops
const PULSE := 0.25           # s: F's blip of power down the wires
const GRIP := 520.0           # px/s²: how hard a driven car speeds up (and slows down: less)
# what's in a group (seat.extra.kinds)
const K_CAR := 1
const K_WHEEL := 2            # motor wheels
const K_BURN := 4             # rockets and propellers
const K_FLY := 8              # balloons, the hot air balloon, the saucer
const K_BOAT := 16
const FIGHTER_MASK := Toy.LAYER_GROUND | Toy.LAYER_TOYS
const JELLY_MASK := Toy.LAYER_GROUND | Toy.LAYER_TOYS | Toy.LAYER_WIGGLIES


# ------------------------------------------------------------ who's where
## Can someone sit in toy `t`?
static func is_seat(t) -> bool:
	return t is Toy and SPOTS.has(t.id) and not t.extra.has("limb_of")


## The number of whoever's in seat `t` (0: nobody). A friend's copy gets it in
## the toy's spare number (see NetCommon.snapshot).
static func rider_uid(t) -> int:
	if not (t is Toy) or not SPOTS.has(t.id):
		return 0
	if t.puppet:
		return int(float(t.extra.get("tt", 0.0)))
	return int(t.extra.get("rider", 0))


## The Wiggly or fighter in seat `t`, or null.
static func rider_of(world, t):
	var u := rider_uid(t)
	if u == 0 or world == null:
		return null
	var r = world.things.get(u)
	return r if r is Wiggly or r is Fighter else null


## The seat rider `r` (a Wiggly or a fighter) is buckled into, or null.
static func seat_of(world, r):
	if world == null:
		return null
	var u := 0
	if r is Fighter:
		u = r.ride_seat
	elif r is Wiggly:
		u = int(r.get_meta("ride_seat", 0))
	if u == 0:
		return null
	var s = world.things.get(u)
	return s if s is Toy and rider_uid(s) == r.uid else null


## Is thing `uid` sitting in a seat?
static func seated(world, uid: int) -> bool:
	return world != null and seat_of(world, world.things.get(uid)) != null


## The seat someone's in that toy `t` is (or is a part of, or is joined to).
static func seat_for_toy(world, t):
	if not (t is Toy) or world == null:
		return null
	if is_seat(t) and rider_uid(t) != 0:
		return t
	if t.parent_uid != 0:
		var p = world.things.get(t.parent_uid)
		if is_seat(p) and rider_uid(p) != 0:
			return p
	for su in _reg(world):
		var s = world.things.get(int(su))
		if s is Toy and (s.extra.get("grp", []) as Array).has(t.uid):
			return s
	return null


## 🎮 Play on a ride plays its rider: the number to play for `uid`.
static func play_target(world, uid: int) -> int:
	var t = world.things.get(uid) if world else null
	if t is Toy:
		var r = rider_of(world, seat_for_toy(world, t))
		if r != null:
			return r.uid
	return uid


## The seats someone's in: {seat number: rider number}.
static func _reg(world) -> Dictionary:
	if not world.has_meta("ride_seats"):
		world.set_meta("ride_seats", {})
	return world.get_meta("ride_seats")


## Forgets seats on the list that are gone or empty now (the world cleared,
## ↩️ undo...).
static func _prune(world) -> void:
	var reg := _reg(world)
	for su in reg.keys():
		var s = world.things.get(int(su))
		if not (s is Toy) or not is_instance_valid(s) or int(s.extra.get("rider", 0)) != int(reg[su]):
			reg.erase(su)


## [seat, rider] number pairs (📦 a build keeps who's in its seats: Blueprints.gather).
static func pairs(world) -> Array:
	var out: Array = []
	if world == null or not world.has_meta("ride_seats"):
		return out
	for su in _reg(world):
		var s = world.things.get(int(su))
		var ru := rider_uid(s)
		if ru != 0 and world.things.has(ru):
			out.append([int(su), ru])
	return out


# ------------------------------------------------------------ where
## Where on seat `s` you sit, in the world.
static func spot(s: Toy) -> Vector2:
	var k: Vector2 = (SPOTS[s.id] as Array)[0]
	if s.id == "balloon":
		return s.global_position + Vector2(0.0, s.r * k.y * s.size_scale)
	return s.global_transform * (Vector2(k.x * s.w * s.facing, k.y * s.h) * s.size_scale)


## Which way is up for someone in seat `s` (a balloon: you hang straight down).
static func up_of(s: Toy) -> Vector2:
	return Vector2.UP if s.id == "balloon" else Vector2.UP.rotated(s.rotation)


## How far a rider in seat `s` is tipped over (radians).
static func tilt_of(s: Toy) -> float:
	return 0.0 if s.id == "balloon" else s.rotation


## Where rider `r`'s middle goes in seat `s`.
static func rider_at(s: Toy, r) -> Vector2:
	var sp := spot(s)
	if s.id == "balloon":
		return sp + Vector2(0.0, 46.0 * r.size if r is Fighter else r.radius())
	if r is Fighter:
		return sp + up_of(s) * (6.0 * r.size + 3.0)
	return sp + up_of(s) * (r.radius() * 0.85)


## The steering wheel, from a seated fighter's middle (unflipped, like pose()).
static func _wheel_from(f: Fighter, s: Toy) -> Vector2:
	var sp: Array = SPOTS[s.id]
	var k0: Vector2 = sp[0]
	var k1: Vector2 = sp[1]
	return Vector2((k1.x - k0.x) * s.w, (k1.y - k0.y) * s.h) * s.size_scale + Vector2(0.0, 6.0 * f.size + 3.0)


## Fighter.pose() of someone in a seat: sitting, hands on the wheel (the
## weapon hand stays free to aim a gun or swing; a sword rests on the wheel).
## On a balloon: hanging on with both hands, legs dangling.
static func sit_pose(f: Fighter, o: Dictionary) -> void:
	if o.is_empty() or f.world == null:
		return
	var s = f.world.things.get(f.ride_seat)
	if not (s is Toy) or not SPOTS.has(s.id):
		return
	var z := f.size
	var sh: Vector2 = o.shoulder
	if s.id == "balloon":
		var sw := sin(f.t * 2.4) * 0.15
		o.hand_f = sh + Vector2(2, -24) * z
		o.elbow_f = sh + Vector2(6, -12) * z
		o.hand_b = sh + Vector2(-2, -24) * z
		o.elbow_b = sh + Vector2(-6, -12) * z
		o.knee_f = o.hip + Vector2(sin(sw + 0.1), cos(sw + 0.1)) * 19.0 * z
		o.foot_f = o.knee_f + Vector2(sin(sw - 0.2), cos(sw - 0.2)) * 19.0 * z
		o.knee_b = o.hip + Vector2(sin(-sw - 0.1), cos(-sw - 0.1)) * 19.0 * z
		o.foot_b = o.knee_b + Vector2(sin(-sw + 0.1), cos(-sw + 0.1)) * 19.0 * z
		return
	var hip: Vector2 = o.hip
	o.knee_f = hip + Vector2(17, 1) * z
	o.foot_f = o.knee_f + Vector2(3, 15) * z
	o.knee_b = hip + Vector2(15, 3) * z
	o.foot_b = o.knee_b + Vector2(0, 15) * z
	var d := _wheel_from(f, s) - sh
	var reach := 27.0 * z
	if d.length() > reach:
		d = d.normalized() * reach
	var n := Vector2(-d.y, d.x).normalized()
	if n.y < 0.0:
		n = -n
	var bend := sqrt(maxf(0.0, pow(14.5 * z, 2.0) - d.length_squared() * 0.25))
	var hand := sh + d
	var elbow := sh + d * 0.5 + n * bend
	o.hand_b = hand + Vector2(-2, 1) * z
	o.elbow_b = elbow + Vector2(-2, 1) * z
	if f.swing <= 0.0 and not (f._wtype() in ["gun", "launcher", "bow", "flame", "throw"]):
		o.hand_f = hand
		o.elbow_f = elbow


# ------------------------------------------------------------ in and out
## Let go of (WorldCommands.grab_end), or just put down (spawned): someone
## dropped by an empty seat buckles in.
static func dropped(world, t) -> void:
	if world.puppet or not (t is Wiggly or t is Fighter) or seat_of(world, t) != null:
		return
	if t is Fighter:
		if t.beast or not t.alive() or t.puppet or t.seat != 0 or not t.held_by.is_empty():
			return
	elif not t.grabbed_by.is_empty():
		return
	var c: Vector2 = t.center() if t is Fighter else t.com
	var best = null
	var bd: float = NEAR + (0.0 if t is Fighter else t.radius() * 0.5)
	for o in world.toys():
		if not SPOTS.has(o.id) or rider_uid(o) != 0 or not is_seat(o):
			continue
		var d: float = c.distance_to(rider_at(o, t))
		if d < bd:
			bd = d
			best = o
	if best == null:
		return
	if t is Fighter and t.state != "stand":
		t.stand_up()
	buckle(world, best, t)


## Buckles `r` (a Wiggly or a fighter) into seat `s`. False if it can't.
static func buckle(world, s: Toy, r) -> bool:
	if world.puppet or not is_seat(s) or rider_uid(s) != 0:
		return false
	if r is Fighter:
		if r.beast or not r.alive() or r.puppet or r.state != "stand" or not is_instance_valid(r.body):
			return false
		var old = seat_of(world, r)
		if old != null:
			release(world, old, r, "quiet")
		r.seat = 0
		r.ride_seat = s.uid
		r.body.collision_mask = 0
		r.move = 0.0
		r.want_jump = false
		r.facing = s.facing
	elif r is Wiggly:
		if r.points.is_empty() or r.puppet:
			return false
		var old = seat_of(world, r)
		if old != null:
			release(world, old, r, "quiet")
		r.set_meta("ride_seat", s.uid)
		for p in r.points:
			p.collision_layer = 0
			p.collision_mask = 0
		r.move_input = 0.0
		r.want_jump = false
	else:
		return false
	_prune(world)
	s.extra.rider = r.uid
	s.extra.erase("grp_at")
	s.extra.sv = s.linear_velocity
	s.extra.home_y = s.global_position.y
	_reg(world)[s.uid] = r.uid
	_regroup(world, s, r)
	s.extra.grp_at = Engine.get_physics_frames() + GROUP_EVERY
	_place(s, r, true)
	world.fx_event("ride", {"k": "buckle", "p": spot(s)})
	return true


## `r` gets out of seat `s`: "off" (⏏️ Hop off: up and out), "crash" (thrown
## out, tumbling), "out" (put next to it, nothing more), "quiet" (grabbed,
## knocked out, a bubble...: just let go). Either may be gone already.
static func release(world, s, r, how := "off", fling := Vector2.INF) -> void:
	var have_s: bool = s is Toy and is_instance_valid(s)
	if have_s:
		s.extra.erase("rider")
		s.extra.erase("grp")
		s.extra.erase("grp_at")
		_reg(world).erase(s.uid)
	elif world != null and r != null and is_instance_valid(r):
		# (the seat is gone: just make sure nobody keeps it on the list)
		for su in _reg(world).keys():
			if int(_reg(world)[su]) == r.uid:
				_reg(world).erase(su)
	if r == null or not is_instance_valid(r):
		return
	var up: Vector2 = up_of(s) if have_s else Vector2.UP
	var sp: Vector2 = spot(s) if have_s else (r.center() if r is Fighter else r.com)
	var sv: Vector2 = s.linear_velocity if have_s else Vector2.ZERO
	var g_up: Vector2 = -world.gravity_dir() if world.gravity_dir() != Vector2.ZERO else Vector2.UP
	var v := sv
	if how == "off":
		v = sv + g_up * 240.0
	elif how == "crash":
		v = (fling if fling.is_finite() else sv) * 0.8 + g_up * 200.0
	if r is Fighter:
		r.ride_seat = 0
		r.transform = Transform2D.IDENTITY
		if r.state == "stand" and is_instance_valid(r.body):
			r.body.collision_mask = FIGHTER_MASK
			if how != "quiet":
				var to: Vector2 = sp + up * (r.half_size().y + 6.0)
				r.body.global_position = world.lift_out_of_ground(to, 14.0 * r.size)
				r.body.linear_velocity = v
			if how == "crash":
				r.ragdoll(Vector2.ZERO, true)   # (tumbling out)
		elif have_s:
			# knocked out of it (or grabbed): its limbs fall out through the ride
			for p in r.parts.values():
				if is_instance_valid(p):
					for o in _members(world, s):
						p.add_collision_exception_with(o)
	elif r is Wiggly:
		r.remove_meta("ride_seat")
		r.remove_meta("seat_move")
		r.remove_meta("seat_fly")
		r.remove_meta("seat_hop")
		for p in r.points:
			if is_instance_valid(p):
				p.collision_layer = Toy.LAYER_WIGGLIES
				p.collision_mask = JELLY_MASK
		if how != "quiet" and not r.points.is_empty():
			r.teleport(world.lift_out_of_ground(sp + up * (r.radius() + 6.0), r.radius() * 0.9))
			r.set_velocity(v)
	if how in ["off", "crash"]:
		world.fx_event("ride", {"k": how, "p": sp})


## ⏏️ Hop off: whoever's in (or is) `t` gets out.
static func hop_off(world, t, how := "off") -> bool:
	if world.puppet:
		return false
	var s = null
	var r = null
	if t is Toy:
		s = seat_for_toy(world, t)
		r = rider_of(world, s)
	elif t is Wiggly or t is Fighter:
		s = seat_of(world, t)
		r = t if s != null else null
	if s == null or r == null:
		return false
	release(world, s, r, how)
	return true


## The 🪑 "seat" command: k "off" = ⏏️ Hop off.
static func command(world, _pid: int, t, c: Dictionary) -> void:
	if String(c.get("k", "off")) == "off" and t != null:
		var s = seat_for_toy(world, t) if t is Toy else seat_of(world, t)
		if s != null:
			WorldSave.push_undo(world, "seat %d" % s.uid)
			hop_off(world, t)


## Fighter.ragdoll() of someone buckled in: the seat belt holds (true), unless
## they're knocked out or 🤸 flopping (then they're let out, and fall).
static func belted(f: Fighter) -> bool:
	var s = seat_of(f.world, f)
	if s != null and f.hp > 0.0 and not f.flopped and f.held_by.is_empty():
		return true
	release(f.world, s, f, "out")
	f.ride_seat = 0
	return false


## Loading (WorldSave.add_things): who was in which seat. `made`: saved number
## -> what was made (a 📦 build's things have new numbers).
static func load_riders(world, d: Dictionary, made: Dictionary, fresh: bool) -> void:
	for e in d.get("toys", []):
		if not (e is Dictionary) or not (e as Dictionary).has("rider"):
			continue
		var s = made.get(int(e.get("uid", 0)))
		var ru := int(e.rider)
		var r = made.get(ru) if fresh or made.has(ru) else world.things.get(ru)
		if s is Toy and (r is Wiggly or r is Fighter):
			buckle(world, s, r)


## Saving (WorldSave.serialize): who's in toy `t`.
static func save(t: Toy, e: Dictionary) -> void:
	var u := rider_uid(t)
	if u != 0:
		e.rider = u


# ------------------------------------------------------------ every step
## Seat `s` with someone in it, every physics step (ToyLogic.step, first
## thing, even frozen): checks they're still in, carries them, and drives.
static func step(world, s: Toy, dt: float) -> void:
	var r = world.things.get(int(s.extra.get("rider", 0)))
	if not _still_in(world, s, r):
		return
	var frame := Engine.get_physics_frames()
	if frame >= int(s.extra.get("grp_at", -1)):
		_regroup(world, s, r)
		s.extra.grp_at = frame + GROUP_EVERY
	# a big crash throws you out
	var sv := s.linear_velocity
	var pv: Vector2 = s.extra.get("sv", sv)
	s.extra.sv = sv
	if (sv - pv).length() > CRASH and not _held(world, s):
		release(world, s, r, "crash", pv)
		return
	# rolled over into the ground: out you tumble
	if (frame + s.uid) % 8 == 0 and world.in_ground(r.center() if r is Fighter else r.com):
		release(world, s, r, "out")
		return
	_place(s, r, false, dt)
	_drive(world, s, r, dt)


## Still sitting there? (If not, they're let go.)
static func _still_in(world, s: Toy, r) -> bool:
	if r == null or not is_instance_valid(r):
		release(world, s, null, "quiet")
		return false
	if r is Fighter:
		if r.ride_seat != s.uid:
			# made bigger or smaller (a new body with the same number): back in
			s.extra.erase("rider")
			if r.ride_seat != 0 or not buckle(world, s, r):
				release(world, s, null, "quiet")
			return false
		if r.state != "stand" or not is_instance_valid(r.body) or not r.alive():
			release(world, s, r, "quiet")
			return false
		if not r.held_by.is_empty() or r.bubble_t > 0.0 or r.lift_t > 0.0 or r.frozen_t > 0.0:
			release(world, s, r, "quiet")
			return false
		if r.body.collision_mask != 0:
			r.body.collision_mask = 0     # (got a new body: stood up again)
			s.extra.erase("grp_at")
	elif r is Wiggly:
		if int(r.get_meta("ride_seat", 0)) != s.uid:
			s.extra.erase("rider")
			if r.has_meta("ride_seat") or not buckle(world, s, r):
				release(world, s, null, "quiet")
			return false
		if r.points.is_empty() or not r.grabbed_by.is_empty() or r.frozen_t > 0.0 or r.bubble_t > 0.0:
			release(world, s, r, "quiet")
			return false
	else:
		release(world, s, null, "quiet")
		return false
	return true


## Carries rider `r` along with seat `s` (`snap`: right into place).
static func _place(s: Toy, r, snap: bool, dt := 1.0 / 120.0) -> void:
	var want := rider_at(s, r)
	var rel := want - s.global_position
	var sv := s.linear_velocity + Vector2(-rel.y, rel.x) * s.angular_velocity
	if r is Fighter:
		var b: FighterPart = r.body
		var err := want - b.global_position
		if snap or err.length() > 150.0:
			b.global_position = want
			b.linear_velocity = sv
		else:
			b.linear_velocity = (sv + err * 30.0).limit_length(4000.0)
		r.facing = s.facing
		r.walk = 0.0
		# tipped over with the seat (drawn turned: the fighter's own node)
		var a := tilt_of(s)
		var c: Vector2 = b.global_position
		r.transform = Transform2D(a, c - c.rotated(a)) if absf(a) > 0.01 else Transform2D.IDENTITY
		if absf(a) > 0.01 and r.frozen_t <= 0.0 and r.weapon_toy != null and is_instance_valid(r.weapon_toy):
			var xf: Transform2D = r.transform * r.weapon_toy.global_transform
			r.weapon_toy.global_transform = xf
			PhysicsServer2D.body_set_state(r.weapon_toy.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, xf)
	elif r is Wiggly:
		var err: Vector2 = want - r.com
		if snap or err.length() > 150.0:
			r.teleport(want)
			r.set_velocity(sv)
		else:
			var dv: Vector2 = (sv + err * 12.0) - r.com_vel
			r.add_velocity(dv * minf(1.0, dt * 40.0))


## What seat `s` is part of: the toys glued, hinged or tied to it (not just
## wired), and ride parts, up to GROUP_MAX. Kept as numbers (extra.grp), and
## what kinds of things are in it (extra.kinds). A fighter in it doesn't bump
## into any of them.
static func _regroup(world, s: Toy, r) -> void:
	var adj := {}
	for l: Link in world.links:
		if l.broken or l.kind == "wire" or not (l.a is Toy) or not (l.b is Toy):
			continue
		if not adj.has(l.uid_a):
			adj[l.uid_a] = []
		if not adj.has(l.uid_b):
			adj[l.uid_b] = []
		(adj[l.uid_a] as Array).append(l.uid_b)
		(adj[l.uid_b] as Array).append(l.uid_a)
	var seen := {s.uid: true}
	var todo: Array = [s.uid]
	var out: Array = []
	var kinds := 0
	while not todo.is_empty() and out.size() < GROUP_MAX:
		var u: int = todo.pop_back()
		var t = world.things.get(u)
		if not (t is Toy):
			continue
		out.append(u)
		match String(t.id):
			"go_kart", "monster_truck":
				kinds |= K_CAR
			"motor":
				kinds |= K_WHEEL
			"rocket", "propeller":
				kinds |= K_BURN
			"hot_air", "envelope", "balloon", "saucer":
				kinds |= K_FLY
			"boat":
				kinds |= K_BOAT
		var next: Array = (adj.get(u, []) as Array).duplicate()
		if t.parent_uid != 0:
			next.append(t.parent_uid)
		for p in world.ride_parts(u):
			next.append(p.uid)
		for v in next:
			if not seen.has(int(v)):
				seen[int(v)] = true
				todo.append(int(v))
	s.extra.grp = out
	s.extra.kinds = kinds
	if r is Fighter and is_instance_valid(r.body):
		for u in out:
			var o = world.things.get(u)
			if o is Toy:
				r.body.add_collision_exception_with(o)


## The toys of seat `s`'s group (that are still there).
static func _members(world, s: Toy) -> Array:
	var out: Array = []
	for u in s.extra.get("grp", [s.uid]):
		var o = world.things.get(int(u))
		if o is Toy and is_instance_valid(o):
			out.append(o)
	return out


## Someone's dragging the ride about (that's no crash).
static func _held(world, s: Toy) -> bool:
	if world.grabs.is_empty():
		return false
	var grp: Array = s.extra.get("grp", [s.uid])
	for g in world.grabs.values():
		if grp.has(int(g.get("uid", 0))):
			return true
	return false


# ------------------------------------------------------------ driving
## Is toy `t` being driven right now (a driver in a seat it's part of)?
static func driven(t) -> bool:
	return int(t.extra.get("drv", -9)) >= Engine.get_physics_frames() - 1


## ...and giving it gas (A/D)? (Toy.driving: it bowls people over then.)
static func steering(t) -> bool:
	return driven(t) and absf(float(t.extra.get("steer", 0.0))) > 0.05


## A balloon or a hot air balloon flown by a driver (ToyLogic.step): W up, S
## down, nothing a gentle sink; A/D along.
static func fly(world, t: Toy, dt: float) -> void:
	var f: float = t.extra.get("fly", 0.0)
	var vy := -170.0 * f if f > 0.05 else (150.0 * -f if f < -0.05 else 40.0)
	var want := Vector2(float(t.extra.get("steer", 0.0)) * 200.0, vy)
	t.linear_velocity = t.linear_velocity.lerp(want, minf(1.0, dt * 2.0)) - world.gravity_vec() * dt * t.gravity_scale
	if f > 0.05 and t.id == "hot_air" and randf() < 0.3:
		world.fx_event("thrust", {"p": t.global_position + Vector2(0, -t.h * 0.5 * t.size_scale - 8.0), "dir": Vector2.UP})


## What the rider wants this step: [steer -1..1, fly -1..1, boost held, boost
## just pressed], or [] (a Wiggly nobody plays: just along for the ride).
static func _controls(world, s: Toy, r, dt: float) -> Array:
	var steer := 0.0
	var f := 0.0
	var held := false
	var press := false
	if r is Wiggly:
		if r.player_id < 0:
			return []
		steer = float(r.get_meta("seat_move", 0.0))
		f = float(r.get_meta("seat_fly", 0.0))
		held = f > 0.3
		press = bool(r.get_meta("seat_hop", false))
		r.remove_meta("seat_hop")
	elif r.player_id >= 0:
		steer = clampf(r.move_input, -1.0, 1.0)
		f = r.fly_input
		held = f > 0.3
		press = r.want_jump
		r.want_jump = false
	else:
		return _ai(world, s, r, dt)
	var was := bool(s.extra.get("held", false))
	s.extra.held = held
	return [steer, f, held, press or (held and not was)]


## A fighter driving on its own: toward whoever it's after (FighterAI.think
## and Fighter._act worked out which way: `move`), or just cruising about;
## up in the air at a height a bit above them. Stuck, or on its roof: a hop.
## Something on the ride to fire, and them in front: fire!
static func _ai(world, s: Toy, f: Fighter, dt: float) -> Array:
	var steer := clampf(f.move, -1.0, 1.0)
	var kinds := int(s.extra.get("kinds", 0))
	var fl := 0.0
	var tgt = f.target if f.target is Fighter and is_instance_valid(f.target) and f.target.alive() else null
	if (kinds & K_FLY) != 0:
		var want_y := float(s.extra.get("home_y", s.global_position.y)) - 120.0
		if tgt != null:
			var d: Vector2 = tgt.center() - s.global_position
			want_y = tgt.center().y - 200.0
			steer = signf(d.x) if absf(d.x) > 90.0 else 0.0
		fl = clampf((s.global_position.y - want_y) / 100.0, -1.0, 1.0)
	var press := false
	# stuck (or on its roof) for a bit: hop
	var slow: bool = s.linear_velocity.length() < 25.0
	var stuck_t := float(s.extra.get("stuck_t", 0.0))
	if slow and (absf(steer) > 0.3 or up_of(s).dot(Vector2.UP) < 0.2):
		stuck_t += dt
	else:
		stuck_t = 0.0
	if stuck_t > 1.0:
		stuck_t = 0.0
		press = true
	s.extra.stuck_t = stuck_t
	# fire the ride's cannons at whoever's in front
	var ai_t := float(s.extra.get("ai_t", 0.0)) - dt
	if ai_t <= 0.0:
		ai_t = 0.5
		if tgt != null:
			var d2: Vector2 = tgt.center() - s.global_position
			if d2.x * s.facing > 0.0 and absf(d2.x) < 900.0 and absf(d2.y) < 220.0 and f.world.battle_on:
				fire(world, s, true)
	s.extra.ai_t = ai_t
	return [steer, fl, false, press]


## Drives what seat `s` is part of, for whoever's in it.
static func _drive(world, s: Toy, r, dt: float) -> void:
	var c := _controls(world, s, r, dt)
	if c.is_empty():
		if s.id == "balloon":
			_drift(world, s, dt)
		return
	var steer: float = c[0]
	var fl: float = c[1]
	var held: bool = c[2]
	var frame := Engine.get_physics_frames()
	var ms := _members(world, s)
	for o: Toy in ms:
		o.extra.drv = frame
		o.extra.steer = steer
		o.extra.fly = fl
		o.extra.boost = held
	var kinds := int(s.extra.get("kinds", 0))
	if bool(c[3]):
		_boost(world, s, ms, kinds)
	if (kinds & (K_CAR | K_WHEEL | K_FLY | K_BOAT)) == 0 and absf(steer) > 0.05 and s.linear_velocity.x * signf(steer) < 220.0:
		# nothing to drive it with (a seat on a Ferris wheel, a plank, a rocket sled...): a push
		s.apply_central_force(Vector2(steer * 1400.0, 0.0))


## A balloon someone's hanging on to, nobody driving: it drifts about, not
## too high.
static func _drift(world, s: Toy, dt: float) -> void:
	var want_y := float(s.extra.get("home_y", s.global_position.y)) - 160.0
	var want := Vector2(sin(world.vision_time * 0.4 + s.uid) * 40.0, clampf((want_y - s.global_position.y) * 0.8, -60.0, 60.0))
	s.linear_velocity = s.linear_velocity.lerp(want, minf(1.0, dt * 2.0)) - world.gravity_vec() * dt * s.gravity_scale


## W pressed: a hop (on its roof: a flip back over), for something on wheels.
static func _boost(world, s: Toy, ms: Array, kinds: int) -> void:
	if (kinds & (K_CAR | K_WHEEL)) == 0 or (kinds & (K_BURN | K_FLY)) != 0:
		return   # (rockets, propellers, balloons and the saucer: W held does it)
	if world.vision_time - float(s.extra.get("hop_t", -9.0)) < HOP_EVERY:
		return
	var touching := false
	for o: Toy in ms:
		if o.get_contact_count() > 0:
			touching = true
			break
	if not touching:
		return
	s.extra.hop_t = world.vision_time
	var g_up: Vector2 = -world.gravity_dir() if world.gravity_dir() != Vector2.ZERO else Vector2.UP
	var main: Toy = s
	for o: Toy in ms:
		if o.id in ["go_kart", "monster_truck"]:
			main = o
			break
	var upright := Vector2.UP.rotated(main.rotation).dot(g_up)
	for o: Toy in ms:
		o.linear_velocity += g_up * (330.0 if upright < 0.3 else 430.0)
	if upright < 0.3:
		# on its side or its roof: flip back over
		var turn := -signf(wrapf(main.rotation - g_up.angle() - PI * 0.5, -PI, PI))
		if turn == 0.0:
			turn = 1.0
		for o: Toy in ms:
			o.angular_velocity += turn * 7.0
	world.fx_event("ride", {"k": "hop", "p": main.global_position + g_up * -main.h * 0.5 * main.size_scale})


## How fast a car goes with W held (ToyLogic._drive).
static func turbo(t: Toy) -> float:
	return 1.5 if bool(t.extra.get("boost", false)) else 1.0


## A car someone's driving (ToyLogic._drive): its wheels on the ground grip
## harder than a car left to drive itself, so it gets going (and stops, and
## turns back) quickly. `dir`: -1..1 (times turbo), `spin`: the wheels' top
## spin (rad/s).
static func grip(t: Toy, dir: float, spin: float, dt: float) -> void:
	var r := 0.0
	var m := t.mass
	for o in t.world.ride_parts(t.uid):
		if o.id == "wheel":
			m += o.mass
			if o.get_contact_count() > 0:
				r = maxf(r, o.r * o.size_scale)
	if r <= 0.0:
		return   # (in the air)
	var ax := Vector2.RIGHT.rotated(t.rotation)
	var along := t.linear_velocity.dot(ax)
	var want := spin * r * dir
	var dv := clampf(want - along, -GRIP * dt, GRIP * dt) if absf(dir) > 0.05 else clampf(-along, -GRIP * 0.4 * dt, GRIP * 0.4 * dt)
	t.apply_central_force(ax * dv / dt * m)


# ------------------------------------------------------------ F and H
## F: sets off the cannons, switches and the like on seat `s`'s ride, and
## sends a blip of power down the wires from it. False if there was nothing.
## (`ai`: a fighter driving on its own only fires cannons and wires: it
## doesn't flick switches on and off.)
static func fire(world, s: Toy, ai := false) -> bool:
	var any := false
	var ms := _members(world, s)
	var wired := {}
	for l: Link in world.links:
		if l.kind == "wire" and not l.broken:
			wired[l.uid_a] = true
			wired[l.uid_b] = true
	for o: Toy in ms:
		if FIRE_IDS.has(o.id) and (not ai or o.id in ["cannon", "circus_cannon"]):
			ToyLogic.use(world, o)
			any = true
		if wired.has(o.uid) and not ToyLogic.is_source(o):
			o.extra.fire_t = world.vision_time + PULSE
			any = true
	if any and not ai:
		world.fx_event("ride", {"k": "fire", "p": s.global_position})
	return any


## Is toy `t` sending F's blip of power down its wires (ToyLogic.emits)?
static func firing(t: Toy) -> bool:
	return t.world != null and float(t.extra.fire_t) > t.world.vision_time


## H: HONK!
static func honk(world, s: Toy) -> void:
	if world.vision_time - float(s.extra.get("honk_t", -9.0)) < 0.3:
		return
	s.extra.honk_t = world.vision_time
	world.fx_event("ride", {"k": "honk", "p": s.global_position, "id": s.id})


## The "input" command (after WorldCommands has done the usual): someone
## playing a rider steers with it, and F fires and H honks.
static func input(world, pid: int, c: Dictionary) -> void:
	if not world.has_meta("ride_seats") or _reg(world).is_empty():
		return
	for su in _reg(world).keys():
		var s = world.things.get(int(su))
		var r = rider_of(world, s)
		if r == null:
			_reg(world).erase(su)   # (gone)
			continue
		if r.player_id != pid:
			continue
		if r is Wiggly:
			# (it doesn't roll about in the seat: A/D and W drive instead)
			r.set_meta("seat_move", r.move_input)
			r.move_input = 0.0
			if r.want_jump:
				r.want_jump = false
				r.set_meta("seat_hop", true)
			if c.has("fly"):
				r.set_meta("seat_fly", clampf(float(c.fly), -1.0, 1.0))
		if bool(c.get("honk", false)):
			honk(world, s)
		if bool(c.get("fire", false)) and not fire(world, s):
			# nothing on the ride to fire: the usual
			if r is Wiggly:
				r.use_special()
			else:
				r.want_attack = true


## Fighter._locomote for someone buckled in: no walking (the seat carries
## them: step). False if they aren't really in a seat any more.
static func ride(f: Fighter, _dt: float) -> bool:
	if seat_of(f.world, f) == null:
		f.ride_seat = 0
		f.transform = Transform2D.IDENTITY
		if is_instance_valid(f.body):
			f.body.collision_mask = FIGHTER_MASK
		return false
	return true


# ------------------------------------------------------------ a friend's copy
## After a snapshot (NetCommon.apply_snapshot): who's in which seat, from the
## seats' spare numbers.
static func apply_net(world) -> void:
	var reg := _reg(world)
	var now := {}
	for t in world.toys():
		if SPOTS.has(t.id):
			var u := rider_uid(t)
			if u != 0:
				now[t.uid] = u
	for su in reg.keys():
		if int(now.get(su, 0)) != int(reg[su]):
			var old = world.things.get(int(reg[su]))
			if old is Fighter and old.ride_seat == int(su):
				old.ride_seat = 0
				old.transform = Transform2D.IDENTITY
			elif old is Wiggly and int(old.get_meta("ride_seat", 0)) == int(su):
				old.remove_meta("ride_seat")
	reg.clear()
	for su in now:
		reg[su] = now[su]
		var r = world.things.get(int(now[su]))
		if r is Fighter:
			r.ride_seat = int(su)
		elif r is Wiggly:
			r.set_meta("ride_seat", int(su))


## Every frame on a friend's copy (NetCommon.interpolate): fighters in seats
## tip over with them.
static func puppet_tilt(world) -> void:
	if not world.has_meta("ride_seats"):
		return
	for su in _reg(world):
		var s = world.things.get(int(su))
		var r = world.things.get(int(_reg(world)[su]))
		if s is Toy and r is Fighter and r.ride_seat == int(su):
			var a := tilt_of(s)
			var c: Vector2 = r.center()
			r.transform = Transform2D(a, c - c.rotated(a)) if absf(a) > 0.01 else Transform2D.IDENTITY


# ------------------------------------------------------------ the HUD
## What changes the selection bar (HUD.refresh_selection): who's in it, or
## what it's in.
static func sig(world, t) -> String:
	if t is Toy:
		return str(rider_uid(seat_for_toy(world, t)))
	if t is Fighter or t is Wiggly:
		var s = seat_of(world, t)
		return str(s.uid) if s != null else ""
	return ""


## The selection bar's ride buttons: 🎮 Play (its rider) and ⏏️ Hop off.
static func bar_buttons(game, t, add: Callable) -> void:
	var world = game.world
	var s = seat_for_toy(world, t) if t is Toy else seat_of(world, t)
	var r = rider_of(world, s) if s != null else null
	if r == null:
		return
	var ru: int = r.uid
	if t is Toy:
		if game.playing_uid == ru:
			add.call("⏹ Stop", "Stop playing [Esc]", func(): game.stop_playing(), UI.BAD.darkened(0.2))
		else:
			add.call("🎮 Play", "Drive it! [C]", func(): game.play_as(ru), UI.GOOD.darkened(0.25))
	var su: int = s.uid
	add.call("⏏️ Hop off", "Get out of the seat", func(): game.send({"cmd": "seat", "k": "off", "uid": su}))


## The play bar's ride line for someone in a seat ("" if they aren't).
static func hint(world, uid: int) -> String:
	var r = world.things.get(uid) if world else null
	var s = seat_of(world, r)
	if s == null:
		return ""
	var e := String(EMOJI.get(s.id, "🪑"))
	match String(s.id):
		"hot_air", "balloon":
			return e + "  A/D steer · W up · S down · H honk"
		"saucer":
			return e + "  A/D fly · W/S up, down · H honk · F beam"
		"boat":
			return e + "  A/D sail · H honk · F fire"
		"go_kart", "monster_truck":
			return e + "  A/D drive · W hop, turbo · H honk · F fire"
	return e + "  A/D go · W boost · H honk · F fire"
