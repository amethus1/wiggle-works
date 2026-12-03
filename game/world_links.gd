class_name WorldLinks
## Links between things, for World: glue, hinges, ropes, springs and wires,
## and the power that flows along the wires. Everything here takes the world;
## all the state stays in World.


## A new link of `kind` from `a` (at `pa`) to `b` (at `pb`). An end on a
## fighter goes on part `part_a` / `part_b` (a hand, a foot...: see
## Fighter.limb_at; "" works it out from where it is). Two parts of one
## fighter can be joined (its wrists tied together), but nothing else to
## itself.
static func add_link(world: World, kind: String, a: PhysicsBody2D, b: PhysicsBody2D, pa: Vector2, pb: Vector2, part_a := "", part_b := "") -> Link:
	if a == null or b == null or a == b:
		return null
	var l := Link.new()
	l.setup(kind, a, b, pa, pb)
	l.uid_a = _owner_uid(a)
	l.uid_b = _owner_uid(b)
	if l.uid_a == l.uid_b and l.uid_a != 0 and not (a is FighterPart and b is FighterPart):
		return null
	for end in 2:
		var body: PhysicsBody2D = a if end == 0 else b
		if body is FighterPart:
			var fp := body as FighterPart
			var want: String = part_a if end == 0 else part_b
			if want == "" or not (fp.part == "body" or fp.part == want):
				want = fp.part if fp.part != "body" else fp.fighter.limb_at(pa if end == 0 else pb)
			l.set_part(end, want)
	l.build(world.pin_parent)
	world.links.append(l)
	for body in [a, b]:
		if body is FighterPart and body.fighter:
			body.fighter.wake()   # (a knocked-out fighter lying still: the rope or glue can move it now)
	return l


## Toy `a` passes through toy `b` from now on, and goes on doing so after a
## save, an undo or loading (the Spinny Wheel's arms and seats turn in front
## of its post). Kept in `a.extra.nc`: asking the physics for a body's list
## complains about bodies that have gone since.
static func no_collide(a: Toy, b: Toy) -> void:
	a.add_collision_exception_with(b)
	if not a.extra.has("nc"):
		a.extra.nc = []
	if not (a.extra.nc as Array).has(b.uid):
		(a.extra.nc as Array).append(b.uid)


static func _owner_uid(body: PhysicsBody2D) -> int:
	if body is JellyPoint:
		return body.wiggly.uid
	if body is FighterPart:
		return body.fighter.uid
	if body is Toy:
		return body.uid
	return 0


static func links_of(world: World, uid: int) -> Array:
	return world.links.filter(func(l): return l.uid_a == uid or l.uid_b == uid)


static func resolve_body(world: World, uid: int, idx: int, at := Vector2.INF, part := "") -> PhysicsBody2D:
	var t = world.things.get(uid)
	if t is Toy:
		return t
	if t is Fighter:
		if part != "" and t.state != "stand" and t.parts.has(part) and is_instance_valid(t.parts[part]):
			return t.parts[part]
		return t.body_near(at if at != Vector2.INF else t.center())
	if t is Wiggly and not t.points.is_empty():
		return t.points[clampi(idx, 0, t.points.size() - 1)]
	return null


## Every physics step: links stretch and snap, and a Gummy stuck on someone
## slows them down (and sooner or later they shake it off).
static func step(world: World, dt: float) -> void:
	for l in world.links:
		if not l.broken and not l.step(dt):
			world.fx_event("snap", {"p": l.world_b() if is_instance_valid(l.b) else Vector2.ZERO})
			l.destroy()
		elif l.part_a != "" or l.part_b != "":
			# a balloon tied to someone carries them off (see FighterRig.balloon_lift)
			if l.kind != "wire" and l.a is Toy and l.a.id == "balloon" and l.b is FighterPart:
				FighterRig.balloon_lift(l, l.b, l.a, dt)
			elif l.kind != "wire" and l.b is Toy and l.b.id == "balloon" and l.a is FighterPart:
				FighterRig.balloon_lift(l, l.a, l.b, dt)
		elif l.kind == "glue" and l.a is JellyPoint and l.b is FighterPart and l.b.fighter:
			l.b.fighter.goo_t = maxf(l.b.fighter.goo_t, 0.3)   # a Wiggly stuck on: slow going
			if l.a.wiggly.special_t <= 0.0 and randf() < dt * 0.4:
				# Sticky Mode is over: sooner or later they shake the Gummy off
				world.fx_event("snap", {"p": l.world_b()})
				l.destroy()
	if world.links.any(func(l): return l.broken):
		world.links = world.links.filter(func(l): return not l.broken)


## Power flows from active sources through wires to everything connected.
## A switch, button, timer or sensor that is off blocks the flow. A 🎛️ gate
## (Delay Box, Inverter, Toggle Switch: ToyKit) never lets power straight
## through: power reaching its IN plug is noted for it (ToyKit.gate_inputs,
## it switches next step), and when it's on it sends power out of its OUT
## plug only. Only wired toys are looked at (nothing to do without wires).
static func step_power(world: World) -> void:
	var ts := world.toys()
	for t in ts:
		t.powered = false
	var adj := {}
	for l in world.links:
		l.signal_on = false
		if l.kind != "wire" or l.broken:
			continue
		if not adj.has(l.uid_a):
			adj[l.uid_a] = []
		adj[l.uid_a].append(l)
		if not adj.has(l.uid_b):
			adj[l.uid_b] = []
		adj[l.uid_b].append(l)
	if adj.is_empty():
		return
	var queue: Array = []
	for u in adj:
		var t = world.things.get(u)
		if t is Toy and ToyLogic.emits(t):
			queue.append(u)
	var gin := ToyKit.gate_inputs(world)
	var frame := Engine.get_physics_frames()
	var seen := {}
	while not queue.is_empty():
		var u: int = queue.pop_back()
		if seen.has(u):
			continue
		seen[u] = true
		var t = world.things.get(u)
		var gate: bool = t is Toy and ToyKit.is_gate(t)
		if t is Toy and not gate and not ToyLogic.emits(t):
			t.powered = true
			if ToyLogic.is_source(t):
				continue   # an "off" switch/button/timer stops the power here
		for l: Link in adj[u]:
			if gate and ToyKit.port(world, t, l) != ToyKit.OUT:
				continue   # (a gate sends power out of its OUT plug only)
			l.signal_on = true
			var v: int = l.uid_b if l.uid_a == u else l.uid_a
			var o = world.things.get(v)
			if o is Toy and ToyKit.is_gate(o):
				if ToyKit.port(world, o, l) == ToyKit.IN:
					gin[v] = frame
				continue   # (it switches its OUT plug itself, next step)
			if not seen.has(v):
				queue.append(v)
