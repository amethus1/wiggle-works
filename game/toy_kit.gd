class_name ToyKit
## 🎛️ The contraption kit, for ToyLogic: sensors that make power (Laser
## Tripwire, Motion Sensor, Bullseye, Receiver), logic (Delay Box, Inverter,
## Toggle Switch), the Wireless Remote, and moving parts (Piston, Decoupler,
## Toy Dispenser, Circus Cannon, Portals, Wide Trampoline, Gravity Vortex,
## Grow/Shrink Gate).
##
## Power: the sensors and the Receiver are sources, like a battery. A gate
## (Delay Box, Inverter, Toggle Switch) has an IN plug on its left and an OUT
## plug on its right: power never flows straight through it (see port and
## WorldLinks.step_power). Its output follows its input a physics step later,
## so a gate wired back into itself just blinks instead of hanging the game.
##
## Caps: a Circus Cannon holds MAX_IN things, a dispenser has MAX_OUT toys out
## (making another takes the oldest away), a portal sends PORTAL_MOST things a
## step and the same thing only every PORTAL_WAIT seconds, a gate resizes
## GATE_MOST a step. Nothing is sent flying faster than PORTAL_TOP, and
## Toy.stop_wild_jump (and the fighters' and Wigglies' own) watches the rest.
##
## Cost: ToyLogic hands a toy over only if it's one of these (KIT). The ones
## that look about (portals, gates, sensors, the cannon's mouth, the hopper,
## the trampoline) make one small physics query each, every step or every few.
## Settings (a sensor's team, a delay, a channel, grow or shrink) live in the
## toy's `extra`; save_state / load_state keep them in saves and undo, and
## net_state / apply_net show them on a friend's screen.
## (🏆 The mini-games' pills, saves and Wi-Fi looks come through here too, and
## go on to MiniGames.)

const KIT := {"tripwire": true, "motion_sensor": true, "bullseye": true, "delay_box": true, "inverter": true,
	"toggle": true, "remote": true, "receiver": true, "piston": true, "decoupler": true, "dispenser": true,
	"circus_cannon": true, "portal": true, "trampoline": true, "vortex": true, "size_gate": true}
## Make power by themselves (ToyLogic.SOURCES has them too).
const SOURCES := ["tripwire", "motion_sensor", "bullseye", "receiver"]
const GATES := {"delay_box": true, "inverter": true, "toggle": true}
## Things go right through these (they only touch the ground).
const PASSABLE := {"portal": true, "size_gate": true, "vortex": true}
## Hang in the air where they're put.
const HOVER := {"portal": true, "vortex": true}
## A nailed one can't feel what hits it: World tells it (see felt).
const FEELS := {"bullseye": true}
const IN := 1
const OUT := 2
const THINGS := 2 | 4 | 16        # Toy.LAYER_TOYS | LAYER_WIGGLIES | LAYER_FIGHTERS
const FIGHTERS_ONLY := 16
const CHANNELS := ["red", "blue", "green"]
const CHANNEL_COLOR := {"red": Color("ff4757"), "blue": Color("3d8bfd"), "green": Color("2ed573")}
const CHANNEL_EMOJI := {"red": "🔴", "blue": "🔵", "green": "🟢"}
## A motion sensor sees anyone (""), or only fighters of one team.
const FILTERS := ["", "red", "blue", "green", "yellow", "wild"]
const DELAYS := ["1", "2"]
const PULSE := 0.5             # s of power from a sensor each time it's set off
const BEAM := 1400.0           # px: as far as a tripwire's laser reaches
const SEES := 340.0            # px: as far as a motion sensor sees...
const SEE_COS := 0.82          # ...in a cone 35° each side
const STROKE := 100.0          # px a piston pushes out (at size 1)
const PUSH_SPEED := 480.0
const PULL_SPEED := 220.0
const MAX_IN := 3
const MAX_OUT := 8
const SHOT := 950.0            # px/s out of the Circus Cannon
const PORTAL_MOST := 6
const PORTAL_WAIT := 0.6
const PORTAL_TOP := 2600.0
const VORTEX_R := 340.0
const GATE_MOST := 3
const GROW := 1.18             # one size step (Game._resize's ➕ and ➖)
const TRAMP_TOP := 1300.0

static var _worlds := {}       # world -> {gin: {gate uid: frame its input had power}, ch: {channel: frame}, wait, boing, pow}
static var _ray: PhysicsRayQueryParameters2D = null
static var _box_q: PhysicsShapeQueryParameters2D = null


static func _st(world: World) -> Dictionary:
	var k := world.get_instance_id()
	var s: Variant = _worlds.get(k)
	if s == null:
		s = {"gin": {}, "ch": {}, "wait": {}, "boing": {}, "pow": {}}
		_worlds[k] = s
	return s


static func _frame() -> int:
	return Engine.get_physics_frames()


## WorldLinks.step_power writes here which gates got power at their IN plug
## this step (uid -> physics frame).
static func gate_inputs(world: World) -> Dictionary:
	return _st(world).gin


## Is a Wireless Remote of this color sending right now?
static func channel_on(world: World, ch: String) -> bool:
	return int(_st(world).ch.get(ch, -1)) >= _frame()


## Which way a toy points (its front: a laser, an eye, a cannon's mouth).
static func _fwd(t: Toy) -> Vector2:
	return Vector2.RIGHT.rotated(t.rotation) * t.facing


static func is_gate(t: Toy) -> bool:
	return GATES.has(t.id)


## Is wire `l` plugged into gate `g`'s IN or its OUT? A wire from something
## that only ever sends power (a battery, a switch, a sensor) is an input.
## Otherwise it's the side it's plugged into (IN on the left, OUT on the
## right, as drawn), and a wire plugged into the middle goes the way it was
## drawn: from the gate is out of it.
static func port(world: World, g: Toy, l: Link) -> int:
	var mine_a: bool = l.uid_a == g.uid
	var o: Variant = world.things.get(l.uid_b if mine_a else l.uid_a)
	if o is Toy and ToyLogic.is_source(o):
		return IN
	var at: Vector2 = l.la if mine_a else l.lb
	var x: float = at.x * g.facing
	var edge: float = g.w * g.size_scale * 0.12
	if x < -edge:
		return IN
	if x > edge:
		return OUT
	return OUT if mine_a else IN


## Sources and gates: putting power on their wires right now?
static func emits(world: World, t: Toy) -> bool:
	match t.id:
		"receiver":
			return channel_on(world, String(t.extra.get("ch", "red")))
		"tripwire", "motion_sensor", "bullseye", "delay_box", "inverter", "toggle":
			return bool(t.extra.get("out", false))
	return false   # (a Remote talks to Receivers, not down its wires)


## Makes two portals a pair: `a` the blue one, `b` the orange one (turned
## round, so going in one side of blue is coming out the far side of orange).
static func pair(a: Toy, b: Toy) -> void:
	a.extra.pair = b.uid
	b.extra.pair = a.uid
	a.extra.orange = false
	b.extra.orange = true
	if b.facing == a.facing:
		b.set_facing(-a.facing)
	_mark(a)
	_mark(b)


# ------------------------------------------------------------ spawning
static func on_spawn(_world: World, t: Toy) -> void:
	match t.id:
		"motion_sensor":
			t.extra.team = ""
		"delay_box":
			t.extra.dl = 1.0
		"inverter":
			t.extra.out = true      # nothing in: power out
		"remote", "receiver":
			t.extra.ch = "red"
		"size_gate":
			t.extra.mode = "grow"
		"vortex":
			t.on = true   # (swirling as soon as it's put down: Use turns it off)
	if PASSABLE.has(t.id):
		t.collision_layer = 0
		t.collision_mask = Toy.LAYER_GROUND
	if HOVER.has(t.id):
		t.gravity_scale = 0.0
		t.linear_damp = 6.0
		t.angular_damp = 6.0
	_mark(t)


## Taken away: whoever is in a Circus Cannon tumbles out (nobody vanishes).
static func on_remove(world: World, t: Toy) -> void:
	_st(world).gin.erase(t.uid)
	if t.id == "circus_cannon":
		var belly: Array = t.extra.get("belly", [])
		t.extra.belly = []
		for e: Dictionary in belly:
			_unpack(world, e, t.global_position + Vector2(randf_range(-20.0, 20.0), -30.0), Vector2(randf_range(-120.0, 120.0), -200.0))


## The toy's look changed: Toy._process redraws it (and a friend sees it).
static func _mark(t: Toy) -> void:
	t.extra.art = net_state(t)


static func _set_out(world: World, t: Toy, on: bool, fx := "") -> void:
	if on == bool(t.extra.get("out", false)):
		return
	t.extra.out = on
	if on and fx != "":
		world.fx_event("kit", {"k": fx, "p": t.global_position})
	_mark(t)


# ------------------------------------------------------------ every step
static func step(world: World, t: Toy, dt: float) -> void:
	if world.things.get(t.uid) != t:
		return   # (gobbled up or taken away earlier this step)
	match t.id:
		"tripwire":
			_tripwire(world, t, dt)
		"motion_sensor":
			_motion(world, t, dt)
		"bullseye":
			var pulse := maxf(0.0, float(t.extra.get("pulse", 0.0)) - dt)
			t.extra.pulse = pulse
			_set_out(world, t, pulse > 0.0)
		"receiver":
			_set_out(world, t, channel_on(world, String(t.extra.get("ch", "red"))))
		"delay_box", "inverter", "toggle":
			_gate(world, t, dt)
		"remote":
			_remote(world, t, dt)
		"piston":
			_piston(world, t, dt)
		"decoupler":
			if _rising(t):
				decouple(world, t)
			if t.extra.has("pop"):
				_count_down(t, "pop", dt)
		"dispenser":
			if _rising(t):
				dispense(world, t)
			if (_frame() + t.uid) % 4 == 0:
				_hopper(world, t)
		"circus_cannon":
			_circus(world, t)
		"portal":
			_hover(t)
			_portal(world, t)
		"trampoline":
			if t.extra.has("sag"):
				_count_down(t, "sag", dt)
			if (_frame() + t.uid) % 2 == 0:
				_trampoline(world, t)
		"vortex":
			_hover(t)
			_vortex(world, t, dt)
		"size_gate":
			if (_frame() + t.uid) % 2 == 0:
				_size_gate(world, t)


## Power arriving (a wire, or a Zappy zap): true on the step it starts.
static func _rising(t: Toy) -> bool:
	var live := t.powered or t.zap_power > 0.0
	var was := bool(t.extra.get("was_live", false))
	if live != was:
		t.extra.was_live = live
	return live and not was


static func _count_down(t: Toy, key: String, dt: float) -> void:
	var left := float(t.extra[key]) - dt
	if left <= 0.0:
		t.extra.erase(key)
		_mark(t)
	else:
		t.extra[key] = left


## (a bubble's pop sets gravity back on: a portal or vortex floats again)
static func _hover(t: Toy) -> void:
	if t.bubble_t <= 0.0 and t.gravity_scale != 0.0:
		t.gravity_scale = 0.0


## Use (F, the ⚡ button, or a double-click). True if it did something.
static func use(world: World, t: Toy) -> void:
	match t.id:
		"toggle":
			_flip(world, t)
		"remote":
			t.extra.press = 0.4
			world.fx_event("kit", {"k": "remote", "p": t.global_position, "c": CHANNEL_COLOR.get(String(t.extra.get("ch", "red")), Color.RED)})
		"piston", "vortex":
			t.on = not t.on
			world.fx_event("click", {"p": t.global_position, "on": t.on})
		"decoupler":
			decouple(world, t)
		"dispenser":
			dispense(world, t)
		"circus_cannon":
			if t.cooldown <= 0.0:
				blast(world, t)


# --------------------------------------------------------------- queries
## The bodies in a box `size` big, turned `rot`, around `c` (up to `most`).
static func _in_box(world: World, c: Vector2, size: Vector2, rot: float, most: int, skip: Array, mask := THINGS) -> Array:
	if _box_q == null:
		_box_q = PhysicsShapeQueryParameters2D.new()
		_box_q.shape = RectangleShape2D.new()
	(_box_q.shape as RectangleShape2D).size = size
	_box_q.transform = Transform2D(rot, c)
	_box_q.collision_mask = mask
	_box_q.exclude = skip
	return world.get_world_2d().direct_space_state.intersect_shape(_box_q, most)


## The toy, Wiggly or fighter a body belongs to (null if it's gone).
static func _owner(world: World, body: Variant) -> Variant:
	if not is_instance_valid(body) or (body as Node).is_queued_for_deletion():
		return null
	var o: Variant = null
	if body is Toy:
		o = body
	elif body is JellyPoint:
		o = (body as JellyPoint).wiggly
	elif body is FighterPart:
		o = (body as FighterPart).fighter
	if o == null or not is_instance_valid(o) or world.things.get(o.uid) != o:
		return null
	return o


static func _held(world: World, uid: int) -> bool:
	for g: Dictionary in world.grabs.values():
		if int(g.uid) == uid:
			return true
	return false


## A toy that's free to be gobbled up, sent through a portal or resized: not
## nailed or frozen, not part of a ride (or a ride), not in someone's hands,
## not flying as a shot, not being dragged.
static func _loose(world: World, o: Toy) -> bool:
	return not (o.freeze or o.nailed or o.puppet or o.parent_uid != 0 or o.def.has("build") or o.def.has("tub")
		or o.def.get("part", false) or o.extra.has("held_by") or o.extra.has("proj") or o.extra.get("gone", false)
		or PASSABLE.has(o.id) or _held(world, o.uid))


static func _vel_of(o: Variant) -> Vector2:
	if o is Toy:
		return (o as Toy).linear_velocity
	if o is Wiggly:
		return (o as Wiggly).com_vel
	if o is Fighter:
		var f := o as Fighter
		if f.state == "stand" and is_instance_valid(f.body):
			return f.body.linear_velocity
		var tor: Variant = f.parts.get("torso")
		return (tor as RigidBody2D).linear_velocity if is_instance_valid(tor) else Vector2.ZERO
	return Vector2.ZERO


static func _radius_of(o: Variant) -> float:
	if o is Toy:
		return (o as Toy).bound_radius()
	if o is Wiggly or o is Fighter:
		return float(o.radius())
	return 20.0


# --------------------------------------------------------------- sensors
static func _tripwire(world: World, t: Toy, dt: float) -> void:
	var pulse := maxf(0.0, float(t.extra.get("pulse", 0.0)) - dt)
	if (_frame() + t.uid) % 2 == 0 or not t.extra.has("beam"):
		var dir := _fwd(t)
		var from := t.global_position + dir * (t.w * 0.5 * t.size_scale + 1.0)
		if _ray == null:
			_ray = PhysicsRayQueryParameters2D.new()
		_ray.from = from
		_ray.to = from + dir * BEAM
		_ray.collision_mask = Toy.LAYER_GROUND | THINGS
		_ray.exclude = [t.get_rid()]
		var hit := world.get_world_2d().direct_space_state.intersect_ray(_ray)
		var beam := BEAM
		if not hit.is_empty():
			beam = from.distance_to(hit.position)
			var c: Variant = hit.collider
			# the ground, a platform or something nailed down is the wall at the end
			var wall: bool = not (c is Toy or c is JellyPoint or c is FighterPart) or (c is Toy and (c as Toy).freeze)
			if not wall:
				pulse = PULSE
		beam = snappedf(beam, 4.0)
		if beam != float(t.extra.get("beam", -1.0)):
			t.extra.beam = beam
			_mark(t)
	t.extra.pulse = pulse
	_set_out(world, t, pulse > 0.0, "beep")


static func _motion(world: World, t: Toy, dt: float) -> void:
	var pulse := maxf(0.0, float(t.extra.get("pulse", 0.0)) - dt)
	if (_frame() + t.uid) % 4 == 0 and _sees(world, t):
		pulse = 0.3
	t.extra.pulse = pulse
	_set_out(world, t, pulse > 0.0, "beep")


## Someone in front of the motion sensor (or a toy flying past): a fighter,
## a Wiggly or a moving toy, or with a team set, only that team's fighters.
static func _sees(world: World, t: Toy) -> bool:
	var dir := _fwd(t)
	var reach := SEES * t.size_scale
	var team := String(t.extra.get("team", ""))
	var hits := _in_box(world, t.global_position + dir * reach * 0.5, Vector2(reach, reach * 1.4), dir.angle(), 32, [t.get_rid()],
		THINGS if team == "" else FIGHTERS_ONLY)
	for h: Dictionary in hits:
		var o: Variant = _owner(world, h.collider)
		if o == null:
			continue
		var d: Vector2 = (h.collider as Node2D).global_position - t.global_position
		var dist := d.length()
		if dist > reach or dist < 1.0 or d.dot(dir) / dist < SEE_COS:
			continue
		if o is Fighter:
			if team == "" or (o as Fighter).team == team:
				return true
		elif team == "":
			if o is Wiggly:
				return true
			if o is Toy and not (o as Toy).freeze and (o as Toy).linear_velocity.length() > 40.0:
				return true
	return false


## Something hit a Bullseye (`hitter`: a toy, a Wiggly's jelly or a
## fighter's body). Hard enough: DING, and a pulse of power.
static func felt(world: World, t: Toy, hitter: Variant, closing: float) -> void:
	if t.puppet or closing < 240.0 or t.cooldown > 0.0 or world.things.get(t.uid) != t:
		return
	if not (hitter is Toy or hitter is JellyPoint or hitter is FighterPart):
		return   # (falling on the ground isn't a hit)
	t.cooldown = 0.35
	t.extra.hits = int(t.extra.get("hits", 0)) + 1
	t.extra.pulse = PULSE
	t.extra.out = true
	_mark(t)
	world.fx_event("ding", {"p": t.global_position})
	world.fx_event("kit", {"k": "bullseye", "p": t.global_position, "n": int(t.extra.hits)})


# ------------------------------------------------------------ logic gates
static func _gate(world: World, t: Toy, dt: float) -> void:
	var inp: bool = int(_st(world).gin.get(t.uid, -1)) == _frame() or t.zap_power > 0.0
	var was := bool(t.extra.get("inp", false))
	var out := bool(t.extra.get("out", false))
	var old := out
	match t.id:
		"inverter":
			out = not inp
		"toggle":
			if inp and not was:
				out = not out
				world.fx_event("click", {"p": t.global_position, "on": out})
		"delay_box":
			var q: Array = t.extra.get("q", [])
			if inp != was:
				if q.size() >= 24:
					q.pop_front()
				q.append([float(t.extra.get("dl", 1.0)), inp])
				t.extra.q = q
				if q.size() == 1:
					_mark(t)   # (busy: the sand starts running)
			if not q.is_empty():
				for e: Array in q:
					e[0] = float(e[0]) - dt
				while not q.is_empty() and float(q[0][0]) <= 0.0:
					out = bool(q[0][1])
					q.pop_front()
				if q.is_empty():
					_mark(t)
	if inp != was or out != old:
		t.extra.inp = inp
		t.extra.out = out
		_mark(t)
		if out and not old and t.id == "delay_box":
			world.fx_event("tick", {"p": t.global_position})


static func _flip(world: World, t: Toy) -> void:
	t.extra.out = not bool(t.extra.get("out", false))
	world.fx_event("click", {"p": t.global_position, "on": t.extra.out})
	_mark(t)


static func _remote(world: World, t: Toy, dt: float) -> void:
	if t.extra.has("press"):
		var left := float(t.extra.press) - dt
		if left <= 0.0:
			t.extra.erase("press")
		else:
			t.extra.press = left
	var on: bool = t.powered or t.zap_power > 0.0 or t.extra.has("press")
	if on:
		_st(world).ch[String(t.extra.get("ch", "red"))] = _frame() + 1   # (Receivers see it next step)
	_set_out(world, t, on)


# ------------------------------------------------------------ the piston
static func head_of(world: World, t: Toy) -> Toy:
	for o: Toy in world.ride_parts(t.uid):
		if o.id == "piston_head" or o.id == "piston_glove":
			return o
	return null


## Out when it's on (Use, a wire, a zap), back in when it's not. The head is
## its own body, held on the end of the rod (so things glued or hinged to it
## go with it).
static func _piston(world: World, t: Toy, dt: float) -> void:
	var s := t.size_scale
	var ext := float(t.extra.get("ext", 0.0))
	var goal := STROKE * s if t.is_on() else 0.0
	var speed := 0.0
	if ext != goal:
		speed = (PUSH_SPEED if goal > ext else PULL_SPEED) * s
		if not t.extra.has("moving"):
			t.extra.moving = true
			world.fx_event("kit", {"k": "piston", "p": t.global_position, "out": goal > ext})
		var was_px := int(ext)
		ext = move_toward(ext, goal, speed * dt)
		t.extra.ext = ext
		if int(ext) != was_px:
			_mark(t)
	elif t.extra.has("moving"):
		t.extra.erase("moving")
	var head := head_of(world, t)
	if head == null or head.freeze or head.frozen_t > 0.0:
		return
	if absf(head.size_scale - s) > 0.001:
		head.set_size(s)
	var axis := _fwd(t)
	var at := t.global_position + axis * ((t.w + head.w) * 0.5 * s + ext)
	var err := at - head.global_position
	if err.length() > 160.0 * s + 40.0:
		# knocked right off the end (or just loaded): back on it
		head.global_position = at
		head.rotation = t.rotation
		head.linear_velocity = t.linear_velocity
		head.angular_velocity = 0.0
		return
	var push := axis * signf(goal - ext) * speed
	head.linear_velocity = (t.linear_velocity + push + (err * 30.0).limit_length(900.0)).limit_length(2400.0)
	head.angular_velocity = t.angular_velocity + wrapf(t.rotation - head.rotation, -PI, PI) * 30.0
	if head.facing != t.facing:
		head.set_facing(t.facing)
	if head.id == "piston_glove" and goal > ext and (_frame() + t.uid) % 2 == 0:
		_punch(world, t, head, axis)


## The boxing glove going out: whoever's in front of it goes flying (a soft
## tumble that hardly hurts, not a real punch).
static func _punch(world: World, t: Toy, glove: Toy, axis: Vector2) -> void:
	var s := glove.size_scale
	var c := glove.global_position + axis * (glove.r * s + 10.0)
	var hits := _in_box(world, c, Vector2(36.0 * s, glove.r * 2.4 * s), axis.angle(), 8, [glove.get_rid(), t.get_rid()], 4 | 16)
	if hits.is_empty():
		return
	var pow: Dictionary = _st(world).pow
	var now := world.vision_time
	if pow.size() > 100:
		pow.clear()
	for h: Dictionary in hits:
		var o: Variant = _owner(world, h.collider)
		if o == null or float(pow.get(o.uid, -1.0)) > now:
			continue
		pow[o.uid] = now + 0.6
		var kick := axis * 560.0 + Vector2(0, -240.0)
		if o is Fighter:
			(o as Fighter).shove(kick, 2.0)
		elif o is Wiggly:
			(o as Wiggly).add_velocity(kick)
		world.fx_event("kit", {"k": "pow", "p": c})


# ------------------------------------------------------- the decoupler
## Lets go of everything holding on (glue, hinges, ropes, springs: not its
## wires), with a little push apart.
static func decouple(world: World, t: Toy) -> void:
	var n := 0
	for l: Link in world.links_of(t.uid):
		if l.kind == "wire" or l.broken:
			continue
		var other: Variant = l.b if l.uid_a == t.uid else l.a
		l.destroy()
		n += 1
		if other is RigidBody2D and is_instance_valid(other) and not (other as RigidBody2D).freeze:
			var rb := other as RigidBody2D
			rb.linear_velocity += (rb.global_position - t.global_position).normalized() * 160.0
	if n > 0:
		world.links = world.links.filter(func(l: Link) -> bool: return not l.broken)
	t.extra.pop = 0.5
	_mark(t)
	world.fx_event("kit", {"k": "decouple", "p": t.global_position, "n": n})


# -------------------------------------------------------- the dispenser
## A toy dropped in the top becomes what it makes.
static func _hopper(world: World, t: Toy) -> void:
	var up := Vector2.UP.rotated(t.rotation)
	var s := t.size_scale
	var c := t.global_position + up * (t.h * 0.5 * s + 10.0)
	for h: Dictionary in _in_box(world, c, Vector2(t.w * s * 0.7, 22.0), t.rotation, 4, [t.get_rid()], Toy.LAYER_TOYS):
		var o: Variant = _owner(world, h.collider)
		if not (o is Toy) or not _loose(world, o) or o.id in ["dispenser", "circus_cannon"]:
			continue
		var toy := o as Toy
		t.extra.rec = {"id": toy.id, "paint": toy.paint.to_html() if toy.paint.a > 0.0 else "", "s": toy.size_scale, "letter": toy.letter}
		world.remove(toy.uid, false)
		world.fx_event("kit", {"k": "gulp", "p": c})
		_mark(t)
		return


## Makes another of what was dropped in, out of its chute (MAX_OUT at most:
## another takes the oldest away).
static func dispense(world: World, t: Toy) -> void:
	var rec: Dictionary = t.extra.get("rec", {})
	if rec.is_empty():
		world.fx_event("kit", {"k": "empty", "p": t.global_position})
		return
	var made: Array = (t.extra.get("made", []) as Array).filter(func(u: Variant) -> bool: return world.things.has(int(u)))
	while made.size() >= MAX_OUT:
		world.remove(int(made.pop_front()), true)
	var d := Catalog.toy(String(rec.id))
	if d.is_empty():
		return
	var rs := float(rec.get("s", 1.0))
	var rad := (float(d.r) if String(d.get("shape", "box")) == "circle" else maxf(float(d.get("w", 24)), float(d.get("h", 24))) * 0.5) * rs
	var front := _fwd(t)
	var at := t.global_position + front * (t.w * 0.5 * t.size_scale + rad + 6.0) + Vector2.DOWN.rotated(t.rotation) * t.h * 0.2 * t.size_scale
	var o := world.spawn_toy(String(rec.id), at, 0.0, rs)
	if o == null:
		return
	if String(rec.get("paint", "")) != "":
		o.paint = Color(String(rec.paint))
	if String(rec.get("letter", "")) != "":
		o.letter = String(rec.letter)
	o.linear_velocity = t.linear_velocity + front * 260.0
	made.append(o.uid)
	t.extra.made = made
	world.fx_event("kit", {"k": "dispense", "p": at})
	_mark(t)


# ----------------------------------------------------- the Circus Cannon
static func _circus(world: World, t: Toy) -> void:
	var belly: Array = t.extra.get("belly", [])
	var live := t.powered or t.zap_power > 0.0
	if _rising(t):
		blast(world, t)
		return
	if live and not belly.is_empty() and t.cooldown <= 0.0 and world.vision_time - float(t.extra.get("ate_t", 0.0)) > 0.5:
		blast(world, t)   # powered all the time: whoever hops in flies straight out again
		return
	if belly.size() < MAX_IN and t.cooldown <= 0.0 and (_frame() + t.uid) % 3 == 0:
		_gobble(world, t)


## Whoever is at its mouth goes in (MAX_IN at most).
static func _gobble(world: World, t: Toy) -> void:
	var s := t.size_scale
	var dir := _fwd(t)
	var mouth := t.global_position + dir * (t.w * 0.42 * s)
	var hits := _in_box(world, mouth, Vector2(t.w * 0.3 * s + 24.0, t.h * 0.9 * s), t.rotation, 12, [t.get_rid()])
	if hits.is_empty():
		return
	var belly: Array = t.extra.get("belly", [])
	var spat: Dictionary = t.extra.get("spat", {})
	var ate := false
	for h: Dictionary in hits:
		var o: Variant = _owner(world, h.collider)
		if o == null or o == t or float(spat.get(o.uid, -1.0)) > world.vision_time:
			continue
		var e := _pack(world, o)
		if e.is_empty():
			continue
		belly.append(e)
		ate = true
		if belly.size() >= MAX_IN:
			break
	if ate:
		t.extra.belly = belly
		t.extra.ate_t = world.vision_time
		world.fx_event("kit", {"k": "gulp", "p": mouth})
		_mark(t)


## BOOM: everyone inside flies out of its mouth, ragdolled and barely hurt.
static func blast(world: World, t: Toy) -> void:
	t.cooldown = 0.6
	var belly: Array = t.extra.get("belly", [])
	var dir := _fwd(t)
	var s := t.size_scale
	var muzzle := t.global_position + dir * (t.w * 0.5 * s + 34.0)
	var spat := {}
	var left: Array = []
	var n := belly.size()
	for i in n:
		var e: Dictionary = belly[i]
		var spread := (float(i) - float(n - 1) * 0.5) * 0.06
		var v := dir.rotated(spread) * SHOT * clampf(s, 0.7, 1.4) + t.linear_velocity
		# one after another along the way out (side by side, they'd knock into each other)
		var o: Variant = _unpack(world, e, muzzle + dir * (70.0 * i), v)
		if o == null:
			left.append(e)    # (no room in the world right now: stays in)
		else:
			spat[o.uid] = world.vision_time + 1.0
	t.extra.belly = left
	t.extra.spat = spat
	if not t.freeze:
		t.linear_velocity -= dir * 160.0
	world.fx_event("kit", {"k": "cc_boom", "p": muzzle, "dir": dir, "n": n})
	_mark(t)


## A thing as plain data, taken out of the world (empty if it can't go in).
static func _pack(world: World, o: Variant) -> Dictionary:
	var e := {}
	if o is Toy:
		var t := o as Toy
		if not _loose(world, t) or t.id == "circus_cannon":
			return {}
		e = {"k": "toy", "uid": t.uid, "id": t.id, "paint": t.paint.to_html() if t.paint.a > 0.0 else "", "s": t.size_scale,
			"letter": t.letter, "on": t.on, "fuse": t.fuse}
		var ks := save_state(t)
		if not ks.is_empty():
			e.kit = ks
	elif o is Wiggly:
		var w := o as Wiggly
		if w.puppet or w.frozen_t > 0.0 or not w.grabbed_by.is_empty() or w.points.is_empty():
			return {}
		e = {"k": "w", "uid": w.uid, "kind": w.kind, "s": w.size, "paint": w.paint.to_html() if w.paint.a > 0.0 else "", "pid": w.player_id}
	elif o is Fighter:
		var f := o as Fighter
		if f.puppet or f.frozen_t > 0.0 or not f.held_by.is_empty():
			return {}
		e = {"k": "f", "uid": f.uid, "type": f.type, "team": f.team, "pers": f.pers, "s": f.size / float(f.def.get("scale", 1.0)),
			"hp": f.hp, "armor": f.armor, "helmet": f.helmet, "body_armor": f.body_armor, "shield": f.shield,
			"paint": f.paint.to_html() if f.paint.a > 0.0 else "", "pid": f.player_id, "kos": f.kos, "f": f.facing, "mhp": f.max_hp}
		var wt: Toy = f.weapon_toy if f.weapon_toy and is_instance_valid(f.weapon_toy) else null
		if wt:
			e.wid = wt.id
			f._drop_weapon(Vector2.ZERO)
			world.remove(wt.uid, false)
	else:
		return {}
	world.remove(int(o.uid), false)
	return e


## Puts a packed thing back in the world at `at`, flying at `v` (under its
## old number if that's free). Null if there's no room for it.
static func _unpack(world: World, e: Dictionary, at: Vector2, v: Vector2) -> Variant:
	var uid := int(e.get("uid", 0))
	var paint := String(e.get("paint", ""))
	match String(e.get("k", "")):
		"toy":
			var t := world.spawn_toy(String(e.get("id", "")), at, 0.0, float(e.get("s", 1.0)))
			if t == null:
				return null
			_reclaim(world, t, uid)
			if paint != "":
				t.paint = Color(paint)
			t.letter = String(e.get("letter", t.letter))
			t.on = bool(e.get("on", false))
			if e.get("kit") is Dictionary:
				load_state(world, t, e.kit)
			if float(e.get("fuse", -1.0)) >= 0.0:
				t.fuse = maxf(0.05, float(e.fuse))
			t.linear_velocity = v
			t.angular_velocity = randf_range(-8.0, 8.0)
			ToyLogic.update_light(world, t)
			return t
		"w":
			var w := world.spawn_wiggly(String(e.get("kind", "bloop")), at, float(e.get("s", 1.0)))
			if w == null:
				return null
			_reclaim(world, w, uid)
			if paint != "":
				w.paint = Color(paint)
			w.player_id = int(e.get("pid", -1))
			w.set_velocity(v)
			return w
		"f":
			var f := world.spawn_fighter(String(e.get("type", "stick")), at, String(e.get("team", "")), String(e.get("pers", "")), float(e.get("s", 1.0)), false)
			if f == null:
				return null
			_reclaim(world, f, uid)
			f.armor = float(e.get("armor", f.armor))
			f.helmet = String(e.get("helmet", f.helmet))
			f.body_armor = bool(e.get("body_armor", false))
			f.shield = bool(e.get("shield", false))
			f.kos = int(e.get("kos", 0))
			f.facing = signf(v.x) if absf(v.x) > 1.0 else float(e.get("f", 1.0))
			f.player_id = int(e.get("pid", -1))
			if paint != "":
				f.paint = Color(paint)
			f.max_hp = maxf(1.0, float(e.get("mhp", f.max_hp)))
			var hp := float(e.get("hp", f.max_hp))
			if hp <= 0.0:
				f.hp = 0.0
				f._ko(Vector2.ZERO, null)   # knocked out stays knocked out
			else:
				f.hp = minf(hp, f.max_hp)
				f.ragdoll(Vector2.ZERO, true)   # a soft landing: barely hurt
			f._soft = true
			for b: RigidBody2D in f.all_bodies():
				b.linear_velocity = v
			if String(e.get("wid", "")) != "":
				var wt := world.spawn_toy(String(e.wid), at - v.normalized() * 30.0)
				if wt:
					wt.linear_velocity = v * 0.9
			return f
	return null


static func _reclaim(world: World, o: Variant, uid: int) -> void:
	if uid > 0 and not world.things.has(uid):
		world.renumber(o, uid)


## Numbers of the things inside the Circus Cannons (Game keeps playing as one
## that's in there). Works on a friend's copy too (see net_state).
static func inside_cannon(world: World, uid: int) -> bool:
	for t: Toy in world.toys():
		if t.id == "circus_cannon":
			for e: Variant in t.extra.get("belly", []):
				if e is Dictionary and int((e as Dictionary).get("uid", 0)) == uid:
					return true
			if uid in (t.extra.get("in_uids", []) as Array):
				return true
	return false


# ------------------------------------------------------------- portals
static func _portal(world: World, t: Toy) -> void:
	var other: Variant = world.things.get(int(t.extra.get("pair", 0)))
	var paired: bool = other is Toy and (other as Toy).id == "portal" and int((other as Toy).extra.get("pair", 0)) == t.uid
	if not paired and (_frame() + t.uid) % 30 == 0:
		paired = _find_partner(world, t)
	if paired != bool(t.extra.get("linked", false)):
		t.extra.linked = paired
		_mark(t)
	if not paired:
		return
	var s := t.size_scale
	var hits := _in_box(world, t.global_position, Vector2(t.w * s, t.h * s * 0.9), t.rotation, 10, [])
	if hits.is_empty():
		return
	var wait: Dictionary = _st(world).wait
	var now := world.vision_time
	var n := 0
	for h: Dictionary in hits:
		var o: Variant = _owner(world, h.collider)
		if o == null or (o is Toy and not _loose(world, o)) or float(wait.get(o.uid, -1.0)) > now:
			continue
		if o is Wiggly and (not (o as Wiggly).grabbed_by.is_empty() or (o as Wiggly).frozen_t > 0.0):
			continue
		if o is Fighter and (not (o as Fighter).held_by.is_empty() or (o as Fighter).frozen_t > 0.0):
			continue
		_warp(world, t, other, o)
		wait[o.uid] = now + PORTAL_WAIT
		n += 1
		if n >= PORTAL_MOST:
			break
	if wait.size() > 200:
		for k: Variant in wait.keys():
			if float(wait[k]) < now:
				wait.erase(k)


## A portal on its own pairs up with another one on its own (one of a pair
## was taken away, or ⧉ copied).
static func _find_partner(world: World, t: Toy) -> bool:
	for o: Toy in world.toys():
		if o == t or o.id != "portal" or o.puppet:
			continue
		var p: Variant = world.things.get(int(o.extra.get("pair", 0)))
		if p is Toy and (p as Toy).id == "portal" and int((p as Toy).extra.get("pair", 0)) == o.uid:
			continue
		if bool(t.extra.get("orange", false)):
			pair(o, t)
		else:
			pair(t, o)
		return true
	return false


## Through portal `a` and out of `b`, keeping its speed (turned to come out
## of `b` the way it went into `a`), and at least a little push out of it.
static func _warp(world: World, a: Toy, b: Toy, o: Variant) -> void:
	var na := _fwd(a)
	var nb := _fwd(b)
	var p: Vector2 = world._pos_of(o)
	var v := _vel_of(o)
	var side := -1.0 if v.dot(na) > 0.0 else 1.0     # +1: in through the front
	if v.length() < 30.0:
		side = 1.0 if (p - a.global_position).dot(na) >= 0.0 else -1.0
	var turn := nb.angle() - (-na).angle()
	var v2 := v.rotated(turn)
	var out_dir := nb * side
	if v2.dot(out_dir) < 220.0:
		v2 += out_dir * (220.0 - v2.dot(out_dir))
	v2 = v2.limit_length(PORTAL_TOP)
	var along_a := Vector2.DOWN.rotated(a.rotation)
	var along_b := Vector2.DOWN.rotated(b.rotation)
	var half := a.h * 0.4 * a.size_scale
	var off := clampf((p - a.global_position).dot(along_a), -half, half) * b.size_scale / a.size_scale
	var to := b.global_position + along_b * off + out_dir * (b.w * 0.5 * b.size_scale + _radius_of(o) + 8.0)
	if o is Toy:
		var t := o as Toy
		t.global_position = to
		t.linear_velocity = v2
	elif o is Wiggly:
		(o as Wiggly).teleport(to)
		(o as Wiggly).set_velocity(v2)
	elif o is Fighter:
		var f := o as Fighter
		var by := to - f.center()
		f.wake()
		for body: RigidBody2D in f.all_bodies():
			body.global_position += by
			body.linear_velocity = v2
	world.fx_event("kit", {"k": "warp", "a": p, "p": to})


# ------------------------------------------------------------ trampoline
## Whatever lands on it bounces back up higher (up to TRAMP_TOP), and anyone
## walking on it goes boing boing boing.
static func _trampoline(world: World, t: Toy) -> void:
	var up := Vector2.UP.rotated(t.rotation)
	var s := t.size_scale
	var hits := _in_box(world, t.global_position + up * (t.h * 0.5 * s + 14.0), Vector2(t.w * s * 0.95, 28.0), t.rotation, 12, [t.get_rid()])
	if hits.is_empty():
		return
	var boing: Dictionary = _st(world).boing
	var now := world.vision_time
	for h: Dictionary in hits:
		var o: Variant = _owner(world, h.collider)
		if o == null or float(boing.get(o.uid, -1.0)) > now:
			continue
		var vup := _vel_of(o).dot(up)
		var go := 0.0
		if o is Fighter and (o as Fighter).state == "stand" and (o as Fighter).alive():
			go = 760.0
		elif vup < -120.0:
			go = minf(-vup * 1.08 + 60.0, TRAMP_TOP)   # landing on it: back up, a bit higher each time
		else:
			continue
		if o is Toy:
			var rb := o as Toy
			if rb.freeze:
				continue
			rb.linear_velocity += up * (go - rb.linear_velocity.dot(up))
		elif o is Wiggly:
			(o as Wiggly).add_velocity(up * (go - vup))
		elif o is Fighter:
			if not (o as Fighter).bounce(up * go):
				continue
		boing[o.uid] = now + 0.3
		t.extra.sag = 0.25
		_mark(t)
		world.fx_event("boing", {"p": (h.collider as Node2D).global_position, "v": go * 0.6})
	if boing.size() > 200:
		for k: Variant in boing.keys():
			if float(boing[k]) < now:
				boing.erase(k)


# --------------------------------------------------------------- vortex
static func _vortex(world: World, t: Toy, dt: float) -> void:
	var on := t.is_on()
	_set_out(world, t, on)
	if not on:
		return
	var c := t.global_position
	var reach := VORTEX_R * t.size_scale
	var gv: Vector2 = Catalog.gravity_def(world.gravity_id).get("g", Vector2(0, 980))
	for o: Variant in world.all_things():
		if o == t:
			continue
		var d: Vector2 = c - world._pos_of(o)
		var dist := d.length()
		if dist > reach or dist < 1.0:
			continue
		var k := 1.0 - dist / reach
		# a pull to its middle, gravity fading away closer in (so light things
		# float up into it), and a drag that grows closer in (they settle in the
		# middle, swirling, instead of shooting through)
		var pull := d / dist * (300.0 + 900.0 * k) * dt - gv * dt * minf(1.0, k * 2.0)
		var drag := minf(1.0, dt * 3.0 * k + (dt * 3.0 if dist < 60.0 else 0.0))
		if o is Toy:
			var toy := o as Toy
			if toy.freeze or toy.parent_uid != 0 or PASSABLE.has(toy.id) or toy.extra.has("held_by"):
				continue
			var mf := clampf(3.0 / toy.mass, 0.25, 1.0)
			toy.linear_velocity = toy.linear_velocity * (1.0 - drag * mf) + pull * mf * toy.gravity_scale
		elif o is Wiggly:
			var wg := o as Wiggly
			if wg.frozen_t <= 0.0 and wg.grabbed_by.is_empty():
				wg.add_velocity(pull - wg.com_vel * drag)
		elif o is Fighter:
			(o as Fighter).blow(d / dist * 260.0 * k, dt)
	if randf() < dt * 8.0:
		world.fx_event("kit", {"k": "swirl", "p": c, "r": reach})


# ------------------------------------------------------ grow/shrink gate
## Anything that goes into it comes out one size bigger (or smaller), once
## per trip through.
static func _size_gate(world: World, t: Toy) -> void:
	var was: Dictionary = t.extra.get("inside", {})
	var s := t.size_scale
	var hits := _in_box(world, t.global_position, Vector2(t.w * 0.55 * s, t.h * 0.95 * s), t.rotation, 16, [])
	if hits.is_empty():
		if not was.is_empty():
			t.extra.inside = {}
		return
	var now := {}
	var n := 0
	var grow := String(t.extra.get("mode", "grow")) == "grow"
	for h: Dictionary in hits:
		var o: Variant = _owner(world, h.collider)
		if o == null or now.has(o.uid):
			continue
		var uid: int = o.uid
		now[uid] = true
		if was.has(uid) or n >= GATE_MOST:
			continue
		if resize_thing(world, o, grow):
			n += 1
			world.fx_event("kit", {"k": "grow" if grow else "shrink", "p": world._pos_of(world.things.get(uid))})
	t.extra.inside = now


## One size step bigger or smaller (within the usual limits), as ➕ / ➖ do,
## keeping how fast it's going. False if it can't (already as big or small
## as it gets, or it's stuck: nailed, frozen, held).
static func resize_thing(world: World, o: Variant, grow: bool) -> bool:
	var k := GROW if grow else 1.0 / GROW
	if o is Toy:
		var t := o as Toy
		if not _loose(world, t):
			return false
		var ns := clampf(t.size_scale * k, 0.4, 3.0)
		if absf(ns - t.size_scale) < 0.01:
			return false
		t.set_size(ns)
		return true
	if o is Wiggly:
		var w := o as Wiggly
		if w.frozen_t > 0.0 or not w.grabbed_by.is_empty():
			return false
		var ns := clampf(w.size * k, 0.45, 2.2)
		if absf(ns - w.size) < 0.01:
			return false
		var uid := w.uid
		var v := w.com_vel
		var last := world.next_uid
		WorldPowers.resize_wiggly(world, w, ns)
		var nw: Variant = world.things.get(world.next_uid) if world.next_uid > last else null
		if nw is Wiggly:
			if (nw as Wiggly).uid != uid and not world.things.has(uid):
				world.renumber(nw, uid)
			(nw as Wiggly).set_velocity(v)
		return true
	if o is Fighter:
		var f := o as Fighter
		if f.frozen_t > 0.0 or not f.held_by.is_empty() or f.puppet:
			return false
		var base := float(f.def.get("scale", 1.0))
		var ns := clampf(f.size * k, base * 0.5, base * 2.5)
		if absf(ns - f.size) < 0.01:
			return false
		var uid := f.uid
		var v := _vel_of(f)
		var flying := f.state == "ragdoll"
		world.resize_fighter(f, ns)
		var nf: Variant = world.things.get(uid)
		if nf is Fighter and nf != f:
			var g := nf as Fighter
			if flying and g.alive():
				g.ragdoll(Vector2.ZERO, true)
			for b: RigidBody2D in g.all_bodies():
				b.linear_velocity = v
		return true
	return false


# ------------------------------------------------------------- settings
## Settings for the selection bar's pills: [kind, now, every choice].
static func options(t: Toy) -> Array:
	if MiniGames.IDS.has(t.id):
		return MiniGames.options(t)   # (🏆 a mini-game's)
	match t.id:
		"motion_sensor":
			return [["team", String(t.extra.get("team", "")), FILTERS]]
		"delay_box":
			return [["delay", str(int(float(t.extra.get("dl", 1.0)))), DELAYS]]
		"remote", "receiver":
			return [["ch", String(t.extra.get("ch", "red")), CHANNELS]]
		"size_gate":
			return [["mode", String(t.extra.get("mode", "grow")), ["grow", "shrink"]]]
	return []


## A pill's words for a setting's value.
static func option_text(kind: String, v: String) -> String:
	if MiniGames.KINDS.has(kind):
		return MiniGames.option_text(kind, v)
	match kind:
		"team":
			return "👀 Anyone" if v == "" else "👀 %s team" % String(Catalog.TEAMS.get(v, Catalog.TEAMS.wild).name)
		"delay":
			return "⏱️ %s s" % v
		"ch":
			return "%s %s" % [CHANNEL_EMOJI.get(v, "📡"), v.capitalize()]
		"mode":
			return "🔼 Grow" if v == "grow" else "🔽 Shrink"
	return v


## A pill's tooltip.
static func option_tip(kind: String, v: String) -> String:
	if MiniGames.KINDS.has(kind):
		return MiniGames.option_tip(kind, v)
	match kind:
		"team":
			return "Sees anyone who moves" if v == "" else "Only sees the %s team" % String(Catalog.TEAMS.get(v, Catalog.TEAMS.wild).name)
		"delay":
			return "Waits %s second%s, then passes the power on" % [v, "" if v == "1" else "s"]
		"ch":
			return "Talks to the %s ones" % v.capitalize()
		"mode":
			return "Things that go through get bigger" if v == "grow" else "Things that go through get smaller"
	return ""


static func option_ok(kind: String, v: String) -> bool:
	if MiniGames.KINDS.has(kind):
		return MiniGames.option_ok(kind, v)
	match kind:
		"team":
			return FILTERS.has(v)
		"delay":
			return DELAYS.has(v)
		"ch":
			return CHANNELS.has(v)
		"mode":
			return v in ["grow", "shrink"]
	return false


## The "kit" command (a pill on the selection bar).
static func set_option(t: Toy, kind: String, v: String) -> void:
	if MiniGames.IDS.has(t.id):
		MiniGames.set_option(t, kind, v)
		return
	if not option_ok(kind, v):
		return
	for o: Array in options(t):
		if String(o[0]) == kind:
			match kind:
				"team":
					t.extra.team = v
				"delay":
					t.extra.dl = float(v)
				"ch":
					t.extra.ch = v
				"mode":
					t.extra.mode = v
			_mark(t)


## ⧉ Make a copy: the copy gets the same settings (and what a dispenser makes).
static func copy_settings(from: Toy, to: Toy) -> void:
	for o: Array in options(from):
		set_option(to, String(o[0]), String(o[1]))
	if from.id == "dispenser" and from.extra.has("rec"):
		to.extra.rec = (from.extra.rec as Dictionary).duplicate()
		_mark(to)


# ------------------------------------------------------------ saving
## What a save (or undo) keeps of a kit toy, as plain JSON-safe data.
static func save_state(t: Toy) -> Dictionary:
	if MiniGames.IDS.has(t.id):
		return MiniGames.save_state(t)   # (🏆 a mini-game's score)
	var d := {}
	match t.id:
		"motion_sensor":
			d.team = String(t.extra.get("team", ""))
		"delay_box":
			d.dl = float(t.extra.get("dl", 1.0))
		"toggle":
			d.out = bool(t.extra.get("out", false))
		"remote", "receiver":
			d.ch = String(t.extra.get("ch", "red"))
		"bullseye":
			d.hits = int(t.extra.get("hits", 0))
		"piston":
			d.ext = float(t.extra.get("ext", 0.0))
		"dispenser":
			if t.extra.has("rec"):
				d.rec = (t.extra.rec as Dictionary).duplicate()
			d.made = (t.extra.get("made", []) as Array).duplicate()
		"circus_cannon":
			d.belly = (t.extra.get("belly", []) as Array).duplicate(true)
			for e: Dictionary in d.belly:
				e.erase("pid")   # (who was playing as them isn't kept, as for everyone else in a save)
		"portal":
			d.pair = int(t.extra.get("pair", 0))
			d.orange = bool(t.extra.get("orange", false))
		"size_gate":
			d.mode = String(t.extra.get("mode", "grow"))
	return d


## Puts back what save_state kept (numbers from a JSON save come back as floats).
static func load_state(_world: World, t: Toy, d: Dictionary) -> void:
	if MiniGames.IDS.has(t.id):
		MiniGames.load_state(_world, t, d)
		return
	match t.id:
		"motion_sensor":
			if FILTERS.has(String(d.get("team", ""))):
				t.extra.team = String(d.get("team", ""))
		"delay_box":
			t.extra.dl = 2.0 if float(d.get("dl", 1.0)) >= 1.5 else 1.0
		"toggle":
			t.extra.out = bool(d.get("out", false))
		"remote", "receiver":
			if CHANNELS.has(String(d.get("ch", "red"))):
				t.extra.ch = String(d.get("ch", "red"))
		"bullseye":
			t.extra.hits = int(d.get("hits", 0))
		"piston":
			t.extra.ext = clampf(float(d.get("ext", 0.0)), 0.0, STROKE * 3.0)
		"dispenser":
			if d.get("rec") is Dictionary and Catalog.toy(String((d.rec as Dictionary).get("id", ""))).size() > 0:
				t.extra.rec = (d.rec as Dictionary).duplicate()
			var made: Array = []
			for u: Variant in d.get("made", []):
				made.append(int(u))
			t.extra.made = made
		"circus_cannon":
			var belly: Array = []
			for e: Variant in d.get("belly", []):
				if e is Dictionary and belly.size() < MAX_IN:
					belly.append((e as Dictionary).duplicate(true))
			t.extra.belly = belly
		"portal":
			t.extra.pair = int(d.get("pair", 0))
			t.extra.orange = bool(d.get("orange", false))
		"size_gate":
			t.extra.mode = "shrink" if String(d.get("mode", "grow")) == "shrink" else "grow"
	_mark(t)


## A 📦 build put down again (WorldSave.add_things: everything has a new
## number): a portal's other half, and the toys a dispenser made.
static func renumbered(t: Toy, made: Dictionary) -> void:
	if MiniGames.IDS.has(t.id):
		MiniGames.renumbered(t, made)
		return
	if t.id == "portal":
		var o: Variant = made.get(int(t.extra.get("pair", 0)))
		t.extra.pair = (o as Toy).uid if o is Toy else 0
	elif t.id == "dispenser":
		var out: Array = []
		for u: Variant in t.extra.get("made", []):
			if made.get(int(u)) is Toy:
				out.append((made[int(u)] as Toy).uid)
		t.extra.made = out


# ------------------------------------------------------------ Wi-Fi
## What a friend's copy needs to draw a kit toy ("" for any other toy).
static func net_state(t: Toy) -> String:
	if MiniGames.IDS.has(t.id):
		return MiniGames.net_state(t)   # (🏆 a mini-game's score)
	if not KIT.has(t.id):
		return ""
	var out := int(bool(t.extra.get("out", false)))
	match t.id:
		"tripwire":
			return "%d|%d" % [out, int(float(t.extra.get("beam", 0.0)))]
		"motion_sensor":
			return "%d|%s" % [out, String(t.extra.get("team", ""))]
		"bullseye":
			return "%d|%d" % [out, int(t.extra.get("hits", 0))]
		"remote", "receiver":
			return "%d|%s" % [out, String(t.extra.get("ch", "red"))]
		"delay_box":
			return "%d|%d|%d|%d" % [int(bool(t.extra.get("inp", false))), out, int(float(t.extra.get("dl", 1.0))), int(not (t.extra.get("q", []) as Array).is_empty())]
		"inverter", "toggle":
			return "%d|%d" % [int(bool(t.extra.get("inp", false))), out]
		"piston":
			return "%d" % int(float(t.extra.get("ext", 0.0)))
		"decoupler":
			return "%d" % int(t.extra.has("pop"))
		"dispenser":
			var rec: Dictionary = t.extra.get("rec", {})
			return "%s|%s" % [String(rec.get("id", "")), String(rec.get("paint", ""))]
		"circus_cannon":
			var uids: Array = []
			var kinds := ""
			for e: Variant in t.extra.get("belly", []):
				if e is Dictionary:
					uids.append(str(int((e as Dictionary).get("uid", 0))))
					kinds += String((e as Dictionary).get("k", "toy")).left(1)
			return "%s|%s" % [kinds, ",".join(uids)]
		"portal":
			return "%d|%d" % [int(bool(t.extra.get("orange", false))), int(bool(t.extra.get("linked", false)))]
		"trampoline":
			return "%d" % int(t.extra.has("sag"))
		"size_gate":
			return String(t.extra.get("mode", "grow"))
	return "%d" % out


## A friend's copy takes the host's net_state.
static func apply_net(t: Toy, s: String) -> void:
	if MiniGames.IDS.has(t.id):
		MiniGames.apply_net(t, s)
		return
	if not KIT.has(t.id):
		return
	var p := s.split("|")
	var a := p[0] if p.size() > 0 else ""
	var b := p[1] if p.size() > 1 else ""
	match t.id:
		"tripwire":
			t.extra.out = a == "1"
			t.extra.beam = float(b.to_int())
		"motion_sensor":
			t.extra.out = a == "1"
			t.extra.team = b if FILTERS.has(b) else ""
		"bullseye":
			t.extra.out = a == "1"
			t.extra.hits = b.to_int()
		"remote", "receiver":
			t.extra.out = a == "1"
			t.extra.ch = b if CHANNELS.has(b) else "red"
		"delay_box":
			t.extra.inp = a == "1"
			t.extra.out = b == "1"
			t.extra.dl = 2.0 if p.size() > 2 and p[2] == "2" else 1.0
			t.extra.busy = p.size() > 3 and p[3] == "1"
		"inverter", "toggle":
			t.extra.inp = a == "1"
			t.extra.out = b == "1"
		"piston":
			t.extra.ext = float(a.to_int())
		"decoupler":
			if a == "1":
				t.extra.pop = 0.5
			else:
				t.extra.erase("pop")
		"dispenser":
			if a != "" and not Catalog.toy(a).is_empty():
				t.extra.rec = {"id": a, "paint": b if Color.html_is_valid(b) else ""}
			else:
				t.extra.erase("rec")
		"circus_cannon":
			var uids: Array = []
			for u in b.split(",", false):
				uids.append(u.to_int())
			t.extra.in_uids = uids
			t.extra.in_kinds = a
		"portal":
			t.extra.orange = a == "1"
			t.extra.linked = b == "1"
		"trampoline":
			if a == "1":
				t.extra.sag = 0.25
			else:
				t.extra.erase("sag")
		"size_gate":
			t.extra.mode = "shrink" if a == "shrink" else "grow"
		_:
			t.extra.out = a == "1"


# -------------------------------------------------------------- the look
## Kit toys drawn moving every frame right now (Art.animates).
static func animates(t: Toy) -> bool:
	match t.id:
		"portal":
			return bool(t.extra.get("linked", false))
		"vortex":
			return t.is_on() or bool(t.extra.get("out", false))
		"delay_box":
			return not (t.extra.get("q", []) as Array).is_empty() or bool(t.extra.get("busy", false))
		"tripwire":
			return true     # (the laser shimmers)
		"bullseye":
			return t.cooldown > 0.0
		"trampoline":
			return t.extra.has("sag")
		"size_gate":
			return true
	return false
