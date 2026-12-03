class_name ToyLogic
## What each toy does: power sources, machines, booms and rides.

const SOURCES := ["battery", "switch", "button", "timer", "tripwire", "motion_sensor", "bullseye", "receiver"]   # (the last four: ToyKit)
const FUSED := ["firework", "paint_bomb", "bubble_bomb", "glue_bomb", "freeze_bomb", "boom_barrel", "mega_boom",
	"grenade", "dynamite", "cluster", "napalm", "acid_bomb", "nuke", "barrel"]
const FUSE_TIME := {"firework": 1.0, "paint_bomb": 0.7, "bubble_bomb": 0.7, "glue_bomb": 0.7, "freeze_bomb": 0.7, "boom_barrel": 0.9, "mega_boom": 1.6,
	"grenade": 2.0, "dynamite": 3.0, "cluster": 1.2, "napalm": 1.0, "acid_bomb": 1.0, "nuke": 4.0, "barrel": 0.8}
const GLOWS := ["lamp", "firework", "saucer"]
const MELT_TIME := 1.5   # s: how long a toy splashed with acid (or near a Nuke) takes to melt away
## Booms that go off when power reaches them (a wire from a battery, switch, big
## button or timer, or a Zappy zap): build battle traps!
const WIRED_BOOMS := {"c4": true, "dynamite": true, "landmine": true, "barrel": true, "grenade": true, "cluster": true,
	"napalm": true, "acid_bomb": true, "nuke": true, "boom_barrel": true, "mega_boom": true, "firework": true,
	"paint_bomb": true, "bubble_bomb": true, "glue_bomb": true, "freeze_bomb": true, "confetti": true}


static func is_source(t: Toy) -> bool:
	return t.id in SOURCES


## Is this source putting power on its wires right now?
static func emits(t: Toy) -> bool:
	if t.extra.has("fire_t") and Seats.firing(t):
		return true   # 🪑 F from the driver's seat: a blip of power down its wires
	match t.id:
		"battery":
			return true
		"switch":
			return t.on
		"button":
			return bool(t.extra.get("pressed", false))
		"timer":
			return bool(t.extra.get("blink", false))
	if ToyKit.KIT.has(t.id) and t.world:
		return ToyKit.emits(t.world, t)   # (🎛️ sensors, gates and receivers)
	return false


static func on_spawn(world: World, t: Toy) -> void:
	match t.id:
		"saucer":
			t.gravity_scale = 0.0
			t.extra.hover_y = t.global_position.y
		"balloon", "envelope":
			t.linear_damp = 2.5   # drifts up gently instead of rocketing off
		"timer":
			t.extra.tt = 0.0
	if ToyKit.KIT.has(t.id):
		ToyKit.on_spawn(world, t)
	elif MiniGames.IDS.has(t.id):
		MiniGames.on_spawn(world, t)   # (🏆 a mini-game)
	update_light(world, t)


static func on_remove(world: World, t: Toy) -> void:
	if t.extra.has("rider"):
		Seats.release(world, t, world.things.get(int(t.extra.rider)), "out")   # 🪑 the seat's gone: out they get
	if ToyKit.KIT.has(t.id):
		ToyKit.on_remove(world, t)
	elif MiniGames.IDS.has(t.id):
		MiniGames.on_remove(world, t)


## Use (F / the Use button).
static func use(world: World, t: Toy) -> void:
	world.wake_resting(t.global_position, t.bound_radius() + 40.0)   # (a conveyor or cart starting under someone knocked out)
	if ToyKit.KIT.has(t.id):
		ToyKit.use(world, t)   # (🎛️ the contraption kit)
		return
	if MiniGames.IDS.has(t.id):
		MiniGames.use(world, t)   # (🏆 the mini-games)
		return
	match t.id:
		"switch", "lamp", "fan", "magnet", "motor", "rocket", "propeller", "conveyor", "bubbler", "go_kart", "monster_truck", "saucer":
			t.on = not t.on
			world.fx_event("click", {"p": t.global_position, "on": t.on})
			update_light(world, t)
			if t.on and t.id in ["go_kart", "monster_truck"]:
				Settings.award("rider")
		"bell":
			_ding(world, t)
		"cannon":
			_fire_cannon(world, t)
		"confetti":
			if t.cooldown <= 0.0:
				t.cooldown = 0.8
				var dir := Vector2.UP.rotated(t.rotation)
				world.fx_event("confetti", {"p": t.global_position + dir * 20.0, "dir": dir})
				world.push_away(t.global_position + dir * 40.0, 120.0, 260.0, t)
				for w in world.wigglies():
					if w.com.distance_to(t.global_position) < 300.0:
						w.party_t = 3.0
				_count_boom()
		"c4", "landmine":
			trigger(world, t)
		_:
			if t.id in FUSED:
				light_fuse(world, t)


static func light_fuse(world: World, t: Toy) -> void:
	if t.fuse >= 0.0:
		if t.fuse > 0.25 and t.id != "nuke":
			t.fuse = 0.05   # pressing again: go now
		return
	t.fuse = float(FUSE_TIME.get(t.id, 0.8))
	world.fx_event("fuse", {"p": t.global_position, "uid": t.uid})
	if t.id == "nuke":
		world.fx_event("alarm", {"p": t.global_position})


## Sets off a mine, barrel, C4 or other explosive right now.
static func trigger(world: World, t: Toy) -> void:
	if not world.things.has(t.uid) or t.extra.get("gone", false):
		return
	if t.id == "nuke" and t.fuse < 0.0:
		light_fuse(world, t)
		return
	if t.def.has("explode"):
		t.fuse = 0.0
		_go_off(world, t)
	elif t.id in FUSED:
		light_fuse(world, t)
	update_light(world, t)


## Blaze's flame puff, or fire from a firework.
static func heat(world: World, t: Toy) -> void:
	if t.id in ["landmine", "c4"]:
		trigger(world, t)
	elif t.id in FUSED:
		light_fuse(world, t)
	elif t.id == "ice_cube":
		world.fx_event("steam", {"p": t.global_position})
		world.remove(t.uid, false)
	elif t.id == "balloon":
		_pop_balloon(world, t)


static func step(world: World, t: Toy, dt: float) -> void:
	if t.extra.has("rider"):
		Seats.step(world, t, dt)   # 🪑 someone's in it: carry them, and drive (first: even frozen)
	t.cooldown = maxf(0.0, t.cooldown - dt)
	t.zap_power = maxf(0.0, t.zap_power - dt)
	t.electric = maxf(0.0, t.electric - dt)
	t.wet = maxf(0.0, t.wet - dt * 0.1)
	if t.frozen_t > 0.0:
		t.frozen_t -= dt
		if t.frozen_t <= 0.0:
			t.update_freeze()
			world.fx_event("thaw", {"p": t.global_position})
		return
	if t.bubble_t > 0.0:
		t.bubble_t -= dt
		t.linear_velocity = t.linear_velocity.lerp(Vector2(sin(world.vision_time * 1.7 + t.uid) * 40.0, -70.0), dt * 1.5)
		t.angular_velocity *= 0.95
		if t.bubble_t <= 0.0:
			_unbubble(world, t)
	if t.extra.has("melting"):
		_melt(world, t, dt)
		if not world.things.has(t.uid):
			return
	if t.fuse >= 0.0:
		t.fuse -= dt
		if t.id == "nuke" and int((t.fuse + dt) * 2.0) != int(t.fuse * 2.0):
			world.fx_event("tick", {"p": t.global_position})
		if t.fuse < 0.0:
			_go_off(world, t)
			return
	if t.extra.has("proj"):
		_projectile(world, t, dt)
		if not world.things.has(t.uid):
			return
	if WIRED_BOOMS.has(t.id):
		# power arriving (not staying on) sets it off, once
		var live := t.powered or t.zap_power > 0.0
		if live and not bool(t.extra.get("was_live", false)):
			t.extra.was_live = true
			_power_boom(world, t)
			if not world.things.has(t.uid):
				return
		t.extra.was_live = live
	if t.def.has("lift") and t.bubble_t <= 0.0 and not t.extra.has("rider") and not Seats.driven(t):
		t.apply_central_force(Vector2(0, -float(t.def.lift) * t.mass))
	if t.id == "envelope" and not Seats.driven(t):
		t.apply_central_force(Vector2(0, -5200.0))
	if ToyKit.KIT.has(t.id):
		ToyKit.step(world, t, dt)   # (🎛️ the contraption kit)
		return
	if MiniGames.IDS.has(t.id):
		MiniGames.step(world, t, dt)   # (🏆 the mini-games)
		return
	var on := t.is_on()
	var dir := Vector2.RIGHT.rotated(t.rotation) * t.facing
	var up := Vector2.UP.rotated(t.rotation)
	match t.id:
		"timer":
			# (its ⚡ / ⏱️ / 🐢 pill: the clock just runs faster or slower)
			t.extra.tt = float(t.extra.get("tt", 0.0)) + dt / tempo_secs(t)
			var blink := fmod(float(t.extra.tt), 2.0) < 1.0
			if blink != bool(t.extra.get("blink", false)):
				t.extra.blink = blink
				t.extra.art = "on" if blink else "off"
				if blink:
					world.fx_event("tick", {"p": t.global_position})
		"button":
			var pressed := false
			if t.freeze:
				pressed = _pressed_from_above(world, t, up)   # nailed down: it can't feel its own contacts
			else:
				for b in t.get_colliding_bodies():
					var bp: Vector2 = b.global_position
					if (bp - t.global_position).dot(up) > 2.0:
						pressed = true
						break
			if pressed != bool(t.extra.get("pressed", false)):
				t.extra.pressed = pressed
				t.extra.art = "down" if pressed else "up"
				world.fx_event("click", {"p": t.global_position, "on": pressed})
		"lamp", "saucer":
			var lit := on
			if bool(t.extra.get("lit", false)) != lit:
				t.extra.lit = lit
				update_light(world, t)
			if t.id == "saucer":
				if t.powered:
					# a pressure plate's press keeps the beam on a moment after
					# whoever stood on it is lifted off (see Builders' UFO Abductor)
					t.zap_power = maxf(t.zap_power, 1.5)
				_hover(world, t, dt)
		"bell":
			# power arriving (a wire, or a Zappy zap) rings it once
			var live := t.powered or t.zap_power > 0.0
			if live and not bool(t.extra.get("was", false)):
				_ding(world, t)
			t.extra.was = live
		"fan":
			if on:
				_blow(world, t, dir, dt)
		"magnet":
			if on:
				_magnet(world, t, dt)
		"motor":
			if Seats.driven(t):
				# 🪑 a driver: A/D spin it (a wheel rolls that way), nothing brakes
				var pd := absf(power_k(t))
				t.angular_velocity = move_toward(t.angular_velocity, 9.0 * float(t.extra.get("steer", 0.0)) * pd * Seats.turbo(t), 30.0 * pd * dt)
			elif on:
				var pk := power_k(t)
				t.angular_velocity = move_toward(t.angular_velocity, 9.0 * t.facing * pk, 30.0 * absf(pk) * dt)
		"rocket":
			if on or Seats.driven(t) and bool(t.extra.get("boost", false)):   # (🪑 W from the driver's seat)
				var push := dir * rev_sign(t)   # (↔ Reverse: the flame comes out of its nose)
				t.apply_central_force(push * 5200.0 * power_k(t, false))
				if randf() < 0.5:
					world.fx_event("thrust", {"p": t.global_position - push * 30.0 * t.size_scale, "dir": -push})
		"propeller":
			if on or Seats.driven(t) and bool(t.extra.get("boost", false)):
				t.apply_central_force(up * 3600.0)
		"landmine":
			if t.freeze and _mine_stepped_on(world, t, up):
				trigger(world, t)   # nailed down: it can't feel its own contacts
				return
		"spring_pad":
			if t.freeze and t.cooldown <= 0.0:
				# nailed down: look for whatever landed on it (one launch per Wiggly)
				var seen := {}
				for hit in _on_top(world, t, up):
					var o = hit.collider
					var who = o.wiggly if o is JellyPoint else o
					if not seen.has(who):
						seen[who] = true
						if _spring(world, t, o, up, t.global_position + up * t.h * t.size_scale * 0.5):
							t.cooldown = 0.3
		"conveyor":
			if on:
				var riders: Array = []
				if t.freeze:
					for hit in _on_top(world, t, up, 12):   # nailed down: see _on_top
						riders.append(hit.collider)
				else:
					riders = t.get_colliding_bodies()
				var belt := dir * rev_sign(t)
				var belt_v := 230.0 * power_k(t, false)
				for b in riders:
					if b is RigidBody2D and not (b as RigidBody2D).freeze and (b.global_position - t.global_position).dot(up) > 0.0:
						var rb := b as RigidBody2D
						var along := belt.dot(rb.linear_velocity)
						rb.linear_velocity += belt * (belt_v - along) * minf(1.0, dt * 8.0)
		"cannon":
			# fires again and again while a wire (or a Zappy zap) powers it
			if (t.powered or t.zap_power > 0.0) and t.cooldown <= 0.0:
				_fire_cannon(world, t)
		"bubbler":
			if on and t.cooldown <= 0.0:
				t.cooldown = 0.45
				_blow_bubble(world, t, dir)
		"go_kart", "monster_truck":
			_drive(world, t, on, dt)
		"boat":
			# sails on water (not lava or acid: there it just sinks)
			if world.in_water(t.global_position + Vector2(0, 30)).size != Vector2.ZERO:
				if Seats.driven(t):
					# 🪑 a driver: A/D sail either way (W: the motor, faster)
					var st: float = t.extra.get("steer", 0.0)
					t.apply_central_force(Vector2(st * 1600.0 * Seats.turbo(t), 0))
					if absf(st) > 0.05 and Seats.turbo(t) > 1.0 and randf() < 0.3:
						world.fx_event("exhaust", {"p": t.global_position - Vector2(signf(st) * t.w * 0.5 * t.size_scale, -4), "dir": Vector2(-signf(st), 0)})
				else:
					t.apply_central_force(Vector2(t.facing * 900.0, 0))
		"hot_air", "envelope", "balloon":
			if Seats.driven(t):
				Seats.fly(world, t, dt)   # 🪑 a driver: up, down and along


## A wire (or a zap) brought power to a boom: off it goes.
static func _power_boom(world: World, t: Toy) -> void:
	if t.id == "confetti":
		use(world, t)
	elif t.fuse < 0.0:
		world.fx_event("spark", {"p": t.global_position})
		trigger(world, t)


static var _plate_q: PhysicsShapeQueryParameters2D = null


## A nailed-down Big Button (a pressure plate): is anything standing on it?
static func _pressed_from_above(world: World, t: Toy, up: Vector2) -> bool:
	return not _on_top(world, t, up, 1).is_empty()


## What's lying on (or just landing on) a nailed-down toy's top face: the
## physics hits from a shape query a few pixels above it. Nailed toys are
## frozen, and a frozen body can't feel its own contacts, so a Big Button,
## landmine, spring pad or conveyor belt that's nailed looks for itself.
## `sides`: what's touching its sides counts too.
static func _on_top(world: World, t: Toy, up: Vector2, most := 8, sides := false) -> Array:
	if _plate_q == null:
		_plate_q = PhysicsShapeQueryParameters2D.new()
		_plate_q.shape = RectangleShape2D.new()
		_plate_q.collision_mask = Toy.LAYER_TOYS | Toy.LAYER_WIGGLIES | Toy.LAYER_FIGHTERS
	if sides:
		(_plate_q.shape as RectangleShape2D).size = Vector2(t.w * t.size_scale + 8.0, t.h * t.size_scale + 4.0)
		_plate_q.transform = Transform2D(t.rotation, t.global_position + up * 4.0)
	else:
		# (from 2 px inside its top: someone standing on it rests right on the top)
		(_plate_q.shape as RectangleShape2D).size = Vector2(t.w * t.size_scale * 0.9, 8.0)
		_plate_q.transform = Transform2D(t.rotation, t.global_position + up * (t.h * t.size_scale * 0.5 + 2.0))
	_plate_q.exclude = [t.get_rid()]
	var hits := world.get_world_2d().direct_space_state.intersect_shape(_plate_q, most)
	# (not things that were just taken out of the world: they linger until the frame ends)
	return hits.filter(func(h): return is_instance_valid(h.collider) and not (h.collider as Node).is_queued_for_deletion())


## A nailed landmine: someone (or a Wiggly, or a toy thrown at it) is on it
## or bumping into its sides (it's only 10 px tall: a soldier walks into it).
static func _mine_stepped_on(world: World, t: Toy, up: Vector2) -> bool:
	for hit in _on_top(world, t, up, 6, true):
		var o = hit.collider
		if o is FighterPart or o is JellyPoint:
			return true
		if o is Toy and not o.freeze and (o.linear_velocity as Vector2).length() > 80.0:
			return true   # (one just lying there doesn't count: see impact())
	return false


## A spring pad throws `other` (touching its top) up into the air. Returns
## true if it did.
static func _spring(world: World, t: Toy, other, up: Vector2, at: Vector2) -> bool:
	if not (other is RigidBody2D):
		return false
	var rel: Vector2 = (other as Node2D).global_position - t.global_position
	if rel.dot(up) <= 0.0:
		return false
	if other is JellyPoint:
		other.wiggly.add_velocity(up * 1150.0 - up * other.wiggly.com_vel.dot(up))
	elif not (other as RigidBody2D).freeze:
		var rb := other as RigidBody2D
		rb.linear_velocity += up * (1100.0 - rb.linear_velocity.dot(up))
	else:
		return false
	t.extra.art = str(randi())
	world.fx_event("boing", {"p": at, "big": true})
	return true


static func _count_boom() -> void:
	Settings.count("booms", "boom", 10)


static func _ding(world: World, t: Toy) -> void:
	if t.cooldown > 0.0:
		return
	t.cooldown = 0.25
	t.extra.art = str(randi())
	world.fx_event("ding", {"p": t.global_position})


static func _fire_cannon(world: World, t: Toy) -> void:
	if t.cooldown > 0.0:
		return
	t.cooldown = 0.7
	var dir := Vector2.RIGHT.rotated(t.rotation) * t.facing
	var muzzle := t.global_position + dir * (t.w * 0.5 + 16.0) * t.size_scale
	# keep the number of cannon balls sane
	var mine: Array = world.toys().filter(func(o): return o.extra.get("from_cannon", false))
	if mine.size() > 30:
		world.remove(mine[0].uid, false)
	var ammo := setting(t, "ammo")
	var ball := world.spawn_toy(String(AMMO_TOY.get(ammo, "bouncy_ball")), muzzle)
	if ball:
		ball.extra.from_cannon = true
		var speed := 1250.0
		match ammo:
			"bowling":
				speed = 950.0
				t.cooldown = 0.9
			"grenade", "bubble":
				speed = 850.0
				light_fuse(world, ball)
				ball.fuse = 1.3 if ammo == "grenade" else 0.9   # (goes off where it lands)
			"firework":
				# straight out of the barrel, sparkling, then BANG
				speed = 820.0
				ball.extra.flying = true
				ball.fuse = 0.85
				ball.gravity_scale = 0.0
				ball.rotation = dir.angle() + PI * 0.5
				update_light(world, ball)
				world.fx_event("firework_launch", {"p": muzzle, "uid": ball.uid})
			_:
				ball.paint = Catalog.PAINT[randi() % 8]
		ball.linear_velocity = dir * speed + t.linear_velocity
		world.no_collide(ball, t)   # (and still after a save)
	if not t.freeze:
		t.linear_velocity -= dir * 120.0
	world.fx_event("cannon", {"p": muzzle, "dir": dir})


static func _blow(world: World, t: Toy, dir: Vector2, dt: float) -> void:
	var c := t.global_position
	var reach := 420.0 * t.size_scale
	# its 🐢 / ⚡ / 🔥 pill, and ↔ Reverse: it sucks things in instead
	var pk := power_k(t, false)
	var push := dir * rev_sign(t)
	for o in world.all_things():
		if o == t:
			continue
		var p: Vector2 = world._pos_of(o)
		var d := p - c
		var dist := d.length()
		if dist > reach or dist < 1.0 or d.normalized().dot(dir) < 0.8:
			continue
		var f := (1.0 - dist / reach) * 1700.0 * dt * pk
		if o is Toy and not o.freeze:
			o.linear_velocity += push * f * clampf(1.6 / o.mass, 0.08, 1.2)
		elif o is Wiggly and o.frozen_t <= 0.0:
			o.add_velocity(push * f * (1.6 if o.kind == "puffy" else 0.8))
		elif o is Fighter:
			o.blow(push * (1.0 - dist / reach) * 600.0 * pk, dt)   # (lighter ones go further)
	if randf() < 0.35:
		world.fx_event("wind", {"p": c + dir * 30.0, "dir": push})


static func _magnet(world: World, t: Toy, dt: float) -> void:
	var c := t.global_position
	for o in world.all_things():
		if o is Fighter:
			# metal armor gets pulled, metal weapons get yanked out of their hands
			var fd: float = o.center().distance_to(c)
			if fd < 380.0:
				o.magnetize(c, 1.0 - fd / 380.0, dt)
			continue
		if o == t or not (o is Toy) or not o.def.get("metal", false) or o.freeze:
			continue
		var d: Vector2 = c - o.global_position
		var dist := d.length()
		if dist < 20.0 or dist > 380.0:
			continue
		o.linear_velocity += d / dist * 1900.0 * (1.0 - dist / 380.0) * dt
	if randf() < 0.1:
		world.fx_event("magnet", {"p": c})


static func _hover(world: World, t: Toy, dt: float) -> void:
	var held := false
	for g in world.grabs.values():
		if g.uid == t.uid:
			held = true
	if held or t.freeze:
		# carried about, or nailed in place: hover wherever it's left
		t.extra.hover_y = t.global_position.y
	else:
		var target_y := float(t.extra.get("hover_y", t.global_position.y))
		if Seats.driven(t):
			# 🪑 someone at the controls: W/S up and down, A/D along
			target_y = clampf(target_y - float(t.extra.get("fly", 0.0)) * 260.0 * dt, t.global_position.y - 120.0, t.global_position.y + 120.0)
			t.extra.hover_y = target_y
			t.linear_velocity.x = lerpf(t.linear_velocity.x, float(t.extra.get("steer", 0.0)) * 320.0, minf(1.0, dt * 3.0))
		else:
			t.linear_velocity.x *= 1.0 - dt * 0.8
		var err := target_y - t.global_position.y
		t.linear_velocity.y += (err * 6.0 - t.linear_velocity.y * 2.5) * dt
		t.angular_velocity += (-t.rotation * 6.0 - t.angular_velocity * 2.0) * dt
	if held:
		return
	if t.is_on():   # (Use, a wire from a battery, switch or pressure plate, or a zap)
		# tractor beam: lift things below toward the saucer
		for o in world.all_things():
			if o == t:
				continue
			var p: Vector2 = world._pos_of(o)
			var d := p - t.global_position
			if d.y < 20.0 or d.y > 520.0 or absf(d.x) > 40.0 + d.y * 0.3:
				continue
			if o is Toy and not o.freeze:
				o.linear_velocity = o.linear_velocity.lerp(Vector2(-d.x * 1.5, -260.0), dt * 3.0)
			elif o is Wiggly:
				for jp in o.points:
					jp.linear_velocity = jp.linear_velocity.lerp(Vector2(-d.x * 1.5, -260.0), dt * 3.0)
			elif o is Fighter:
				o.beam(Vector2(-d.x * 1.5, -260.0), dt)   # beam me up! (dinos too, just slower)


static func _blow_bubble(world: World, t: Toy, dir: Vector2) -> void:
	var c := t.global_position + dir * 30.0
	world.fx_event("bubble", {"p": c, "dir": dir})
	# The first small thing in front gets caught in a bubble.
	for o in world.all_things():
		if o == t:
			continue
		var p: Vector2 = world._pos_of(o)
		var d := p - c
		if d.length() > 260.0 or d.normalized().dot(dir) < 0.7:
			continue
		if o is Toy and o.mass < 3.0 and o.bubble_t <= 0.0 and not o.freeze and o.parent_uid == 0:
			_bubble(world, o, 6.0)
			return
		if o is Wiggly and o.size < 1.2 and o.bubble_t <= 0.0:
			o.set_bubble(6.0)
			return
		if o is Fighter and o.state == "stand" and o.alive() and o.bubble_t <= 0.0 and o.weight() <= 3.6:
			o.set_bubble(4.5)   # people and small animals (a T-Rex is too big)
			return


static func _bubble(_world: World, t: Toy, sec: float) -> void:
	t.bubble_t = sec
	t.gravity_scale = 0.0


static func _unbubble(world: World, t: Toy) -> void:
	t.bubble_t = 0.0
	t.gravity_scale = 0.0 if t.def.has("lift") or t.id == "saucer" else 1.0
	world.fx_event("pop_bubble", {"p": t.global_position, "r": t.bound_radius() * 1.5})


static func _drive(world: World, t: Toy, on: bool, dt: float) -> void:
	var speed := 26.0 if t.id == "go_kart" else 15.0
	var dir := t.facing
	if Seats.driven(t):
		# 🪑 someone at the wheel: A/D drive it either way (W: turbo), let go: it stops
		var st: float = t.extra.get("steer", 0.0)
		on = absf(st) > 0.05
		dir = st * Seats.turbo(t)
		Seats.grip(t, dir if on else 0.0, speed, dt)
	if on:
		world.cars_on += 1
	for o in world.ride_parts(t.uid):
		if o.id == "wheel":
			var target := speed * dir if on else 0.0
			var accel := 40.0 if on else 12.0
			o.angular_velocity = move_toward(o.angular_velocity, target, accel * dt)
	if on and randf() < (0.12 if absf(dir) <= 1.0 else 0.4):
		world.fx_event("exhaust", {"p": t.global_position - Vector2.RIGHT.rotated(t.rotation) * t.facing * t.w * 0.55, "dir": -Vector2.RIGHT.rotated(t.rotation) * t.facing})


static func _pop_balloon(world: World, t: Toy) -> void:
	world.fx_event("balloon_pop", {"p": t.global_position, "c": t.shown_color()})
	world.remove(t.uid, false)


static func _projectile(world: World, t: Toy, dt: float) -> void:
	t.extra.life = float(t.extra.get("life", 6.0)) - dt
	if t.extra.life <= 0.0:
		if t.extra.proj in ["rocket", "bomb"]:
			_explode_at(world, t, 140.0, 900.0, 40.0)
		else:
			world.remove(t.uid, false)
		return
	match String(t.extra.proj):
		"rocket":
			var dir := Vector2.from_angle(t.rotation)
			t.linear_velocity = t.linear_velocity.lerp(dir * 950.0, dt * 2.0)
			t.angular_velocity = 0.0
			if randf() < 0.7:
				world.fx_event("thrust", {"p": t.global_position - dir * 16.0, "dir": -dir})
		"arrow":
			if not t.freeze and t.linear_velocity.length() > 60.0:
				t.rotation = t.linear_velocity.angle()
				t.angular_velocity = 0.0
		"bomb":
			if t.linear_velocity.length() > 60.0:
				t.rotation = t.linear_velocity.angle()
			if t.extra.get("meteor", false) and randf() < 0.6:
				world.fx_event("burn", {"p": t.global_position})


static func _explode_at(world: World, t: Toy, r: float, power: float, dmg: float) -> void:
	var p := t.global_position
	t.extra.gone = true
	WorldBattle.boom_begin(world, t)   # (a knock-out now is this boom's: the KO feed)
	world.remove(t.uid, false)
	boom(world, p, r, power, false, dmg)


## A lit fuse runs out.
static func _go_off(world: World, t: Toy) -> void:
	var p := t.global_position
	if t.extra.get("gone", false):
		return
	WorldBattle.boom_begin(world, t)   # (a knock-out now is this boom's: the KO feed)
	if t.def.has("explode"):
		var ex: Dictionary = t.def.explode
		var r := float(ex.r)
		var power := float(ex.power)
		var dmg := float(ex.dmg)
		t.extra.gone = true
		world.remove(t.uid, false)
		match t.id:
			"cluster":
				boom(world, p, r, power, false, dmg)
				for i in 6:
					var g := world.spawn_toy("grenade", p + Vector2(randf_range(-10, 10), -12))
					if g:
						g.linear_velocity = Vector2(randf_range(-420, 420), randf_range(-620, -260))
						g.fuse = randf_range(0.5, 1.2)
			"napalm":
				boom(world, p, r * 0.6, power, false, dmg)
				world.fires.append({"p": p, "r": r, "t": 7.0})
				world.fx_event("napalm", {"p": p, "r": r})
			"acid_bomb":
				for f in world.fighters():
					if f.center().distance_to(p) < r:
						f.acid = 4.0
						f.hurt(dmg)
				for o in world.toys():
					if o.global_position.distance_to(p) < r * 0.7:
						start_melting(world, o, "acid")
				world.fx_event("acid_splash", {"p": p, "r": r})
				world.push_away(p, r, power)
			"nuke":
				_nuke(world, p, r, power, dmg)
			_:
				boom(world, p, r, power, false, dmg)
		return
	match t.id:
		"firework":
			# launch phase: fly up with a sparkly trail, then burst
			if not t.extra.has("flying"):
				t.extra.flying = true
				t.fuse = 0.8
				t.gravity_scale = 0.0
				t.rotation = 0.0
				t.angular_velocity = 0.0
				t.linear_velocity = Vector2(randf_range(-50, 50), -720.0)
				world.fx_event("firework_launch", {"p": p, "uid": t.uid})
				return
			world.fx_event("firework_burst", {"p": p, "c": Catalog.PAINT[randi() % 8], "c2": Catalog.PAINT[randi() % 8]})
			if world.night:
				Settings.award("fireworks")
			_count_boom()
			world.remove(t.uid, false)
		"paint_bomb":
			var col: Color = Catalog.PAINT[randi() % 8]
			for o in world.all_things():
				if o != t and world._pos_of(o).distance_to(p) < 200.0:
					o.paint = col
			world.fx_event("paint_splat", {"p": p, "c": col, "r": 200.0})
			_count_boom()
			world.remove(t.uid, false)
		"bubble_bomb":
			for o in world.all_things():
				if o == t or world._pos_of(o).distance_to(p) > 210.0:
					continue
				if o is Toy and not o.freeze and o.parent_uid == 0:
					_bubble(world, o, 6.0)
				elif o is Wiggly:
					o.set_bubble(6.0)
				elif o is Fighter:
					o.set_bubble(5.0)   # even a T-Rex
			world.fx_event("bubble_burst", {"p": p, "r": 210.0})
			_count_boom()
			world.remove(t.uid, false)
		"glue_bomb":
			var near: Array = []
			for o in world.toys():
				if o != t and o.global_position.distance_to(p) < 160.0 and not o.freeze:
					near.append(o)
			for i in near.size():
				var a: Toy = near[i]
				var best: Toy = null
				var bd := 90.0
				for j in range(i + 1, near.size()):
					var b: Toy = near[j]
					var d := a.global_position.distance_to(b.global_position) - a.bound_radius() - b.bound_radius()
					if d < bd:
						bd = d
						best = b
				if best:
					world.add_link("glue", a, best, (a.global_position + best.global_position) * 0.5, (a.global_position + best.global_position) * 0.5)
			for f in world.fighters():
				if f.center().distance_to(p) < 180.0:
					f.stick(6.0)   # gooey feet: slow going for a while
			world.fx_event("glue_splat", {"p": p, "r": 160.0})
			_count_boom()
			world.remove(t.uid, false)
		"freeze_bomb":
			world.remove(t.uid, false)
			world.freeze_area(p, 200.0, 6.0)
			_count_boom()
		"boom_barrel":
			world.remove(t.uid, false)
			boom(world, p, 260.0, 1500.0, false)
		"mega_boom":
			world.remove(t.uid, false)
			boom(world, p, 560.0, 2600.0, true)


static func _nuke(world: World, p: Vector2, r: float, power: float, dmg: float) -> void:
	Combat.blast(world, p, r, power, dmg)
	for o in world.toys():
		if o.global_position.distance_to(p) < r * 0.5:
			start_melting(world, o, "heat")
	world.fx_event("nuke", {"p": p, "r": r})
	world.booms += 1
	Settings.award("nuke")
	_count_boom()


## A toy splashed by an Acid Bomb (or too close to a Nuke) melts away: it
## fizzes and shrinks for MELT_TIME seconds, then it's gone with a last fizz,
## like a toy dropped in acid or lava. Not nailed toys, ones someone is
## holding, parts of a ride (they go with it) or booms (they go off instead).
static func start_melting(world: World, t: Toy, how: String) -> void:
	if t.nailed or t.parent_uid != 0 or t.extra.has("held_by") or t.extra.get("gone", false) or t.extra.has("melting"):
		return
	if t.id in FUSED or t.def.has("explode") or WIRED_BOOMS.has(t.id):
		return
	t.extra.melting = MELT_TIME
	t.extra.melt_how = how
	t.extra.melt_from = t.size_scale
	t.modulate = Color(0.7, 1.25, 0.55) if how == "acid" else Color(1.35, 0.75, 0.45)
	world.fx_event("fizz" if how == "acid" else "sizzle", {"p": t.global_position})


static func _melt(world: World, t: Toy, dt: float) -> void:
	var left := float(t.extra.melting) - dt
	t.extra.melting = left
	var p := t.global_position
	var how := String(t.extra.get("melt_how", "acid"))
	if left <= 0.0:
		world.fx_event("fizz" if how == "acid" else "sizzle", {"p": p, "big": true})
		world.remove(t.uid, false)
		return
	# shrinks as it goes (a few sizes, not a new one every step: each new size
	# remakes its shape), except a ride, whose wheels are joined on where they are
	var s := float(t.extra.get("melt_from", 1.0)) * (0.4 + 0.6 * left / MELT_TIME)
	if t.size_scale - s > 0.08 and not t.def.has("build"):
		t.set_size(s)
	if randf() < dt * 6.0:
		world.fx_event("fizz" if how == "acid" else "sizzle", {"p": p + Vector2(randf_range(-10.0, 10.0), -8.0)})


static func boom(world: World, p: Vector2, rad: float, power: float, mega: bool, dmg := -1.0) -> void:
	if dmg < 0.0:
		dmg = 120.0 if mega else 55.0
	Combat.blast(world, p, rad, power, dmg)
	for o in world.toys():
		var d: float = o.global_position.distance_to(p)
		if d > rad:
			continue
		if o.def.has("breaks") and d < rad * 0.8:
			_shatter(world, o)
		elif o.id in FUSED and o.fuse < 0.0:
			light_fuse(world, o)
			o.fuse = minf(o.fuse, 0.18)
		elif o.id == "balloon":
			_pop_balloon(world, o)
	world.fx_event("mega_boom" if mega else "boom", {"p": p, "r": rad})
	world.booms += 1
	_count_boom()


## A toy breaks a frozen fighter's ice block. A driving monster truck bursts it
## into chunks of ice and bowls whoever was inside up and over the bonnet.
static func _smash_ice(world: World, t: Toy, f: Fighter, car: bool) -> void:
	var ride: Toy = t
	if t.parent_uid != 0 and world.things.get(t.parent_uid) is Toy:
		ride = world.things.get(t.parent_uid)
	if car and ride.id == "monster_truck":
		var dir := Vector2(signf(f.center().x - ride.global_position.x), 0.0)
		world.fx_event("ice_smash", {"p": f.center(), "r": f.radius(), "dir": dir})
		f.thaw(true)
		f.shove(Vector2(ride.linear_velocity.x * 0.5 + dir.x * 120.0, -560.0), 6.0)
	else:
		f.thaw(true)


static func _shatter(world: World, t: Toy) -> void:
	world.fx_event("shatter", {"p": t.global_position, "c": t.shown_color(), "glass": t.id == "glass_pane", "a": t.rotation, "w": t.w * t.size_scale, "h": t.h * t.size_scale})
	world.remove(t.uid, false)


## Called when a toy hits something.
static func impact(world: World, t: Toy, other, closing: float, at: Vector2) -> void:
	if t.puppet or t.extra.get("gone", false) or t.extra.has("held_by"):
		return
	if t.extra.has("proj"):
		var owner_uid := int(t.extra.get("owner", 0))
		var hit_f = other.fighter if other is FighterPart else null
		if hit_f != null and hit_f.uid == owner_uid:
			return
		match String(t.extra.proj):
			"rocket":
				_explode_at(world, t, 180.0, 1150.0, 55.0)
				return
			"bomb":
				if t.extra.get("meteor", false):
					_explode_at(world, t, 150.0, 900.0, 45.0)
				else:
					_explode_at(world, t, 200.0, 1300.0, 70.0)
				return
			"arrow":
				if hit_f != null and closing > 200.0:
					var team := String(t.extra.get("team", ""))
					if team == "" or hit_f.team != team or team == "wild":
						hit_f.hurt(30.0, t.linear_velocity.normalized() * 160.0, world.things.get(owner_uid))
					world.fx_event("arrow_hit", {"p": at})
					world.remove(t.uid, false)
					return
				# arrows stick into the ground and platforms, not into toys or wobbly Wigglies
				# (a Wiggly moves away and would leave the arrow floating in the air),
				# and into a nailed-up 🎯 Bullseye
				if closing > 300.0 and (not (other is Toy or other is JellyPoint) or (other is Toy and other.id == "bullseye" and other.freeze)):
					t.extra.proj = "stuck"
					t.extra.life = 5.0
					t.nailed = true
					t.update_freeze()
					world.fx_event("arrow_hit", {"p": at})
					return
	if t.id == "landmine" and (other is FighterPart or (other is Toy and closing > 80.0) or other is JellyPoint):
		trigger(world, t)
		return
	if other is FighterPart and other.fighter and other.fighter.frozen_t > 0.0:
		# something heavy smashes the ice block. A driving car counts with its
		# wheels and body (its wheels touch first), and always gets through.
		var car := t.driving()
		if car or closing * t.mass > 1500.0:
			_smash_ice(world, t, other.fighter, car)
	if t.id in ["barrel", "dynamite", "nuke", "c4"] and closing > 900.0:
		trigger(world, t)
		return
	if t.bubble_t > 0.0 and closing > 200.0:
		_unbubble(world, t)
	if t.def.has("breaks") and closing > float(t.def.breaks):
		_shatter(world, t)
		return
	if t.id == "balloon" and closing > 700.0:
		_pop_balloon(world, t)
		return
	if t.id == "spring_pad" and other is RigidBody2D:
		if _spring(world, t, other, Vector2.UP.rotated(t.rotation), at):
			return
	if t.id == "bell" and closing > 120.0:
		_ding(world, t)
	if closing > 180.0:
		var kind := "thud"
		if t.def.get("metal", false):
			kind = "clink"
		elif t.id in ["bouncy_ball", "beach_ball", "soccer_ball", "pillow"]:
			kind = "boing"
		elif t.id in ["glass_pane", "ice_cube", "marble"]:
			kind = "tink"
		world.fx_event(kind, {"p": at, "v": closing, "m": t.mass})


## Adds or removes the glow light for lamps, saucers and fireworks.
static func update_light(world: World, t: Toy) -> void:
	var want := false
	match t.id:
		"lamp":
			want = t.is_on()
		"saucer":
			want = true
		"firework":
			want = t.fuse >= 0.0
	var light: PointLight2D = t.get_node_or_null("Glow")
	if want and light == null:
		light = PointLight2D.new()
		light.name = "Glow"
		light.texture = Art.light_texture()
		light.texture_scale = 2.2 if t.id == "lamp" else 1.4
		light.color = Color(1.0, 0.9, 0.6) if t.id == "lamp" else Color(0.6, 1.0, 0.9)
		light.energy = _glow_energy(world, t)
		light.blend_mode = Light2D.BLEND_MODE_ADD
		t.add_child(light)
	elif not want and light != null:
		light.queue_free()
	elif light:
		light.energy = _glow_energy(world, t)


## By day a saucer's glow is faint (brighter, it washed the saucer itself out
## to a ghostly outline); at night everything glows its brightest.
static func _glow_energy(world: World, t: Toy) -> float:
	if world.night:
		return 1.4
	return 0.2 if t.id == "saucer" else 0.6


# ------------------------------------------------------- machine settings
## The setting pills on a machine's selection bar (HUD._machine_pills): what
## the Ball Cannon fires, how fast the Blinky Timer blinks, and how hard a
## Motor, Fan, Conveyor Belt or Rocket goes (and which way). Kept in
## `t.extra` (only when not the usual: see save_settings), saved and undone
## with the toy, and sent to friends packed into its snapshot bits (pack_settings).
const AMMO := ["ball", "bowling", "grenade", "firework", "bubble"]
const AMMO_TOY := {"ball": "bouncy_ball", "bowling": "bowling_ball", "grenade": "grenade", "firework": "firework", "bubble": "bubble_bomb"}
const TEMPOS := ["fast", "normal", "slow"]
const TEMPO_SECS := {"fast": 0.5, "normal": 1.0, "slow": 2.5}   # Blinky Timer: this long on, then this long off
const POWERS := ["gentle", "normal", "turbo"]
const POWER_K := {"gentle": 0.5, "normal": 1.0, "turbo": 1.8}
const POWER_TOYS := ["motor", "fan", "conveyor", "rocket"]
## Each setting: its choices (the first is how a new one comes, except where
## DEFAULT says), and which toys have it.
const SETTINGS := {"ammo": AMMO, "tempo": TEMPOS, "power": POWERS, "rev": ["off", "on"]}
const DEFAULT := {"ammo": "ball", "tempo": "normal", "power": "normal", "rev": "off"}
const SETTING_BITS := 20   # (where they go in a toy's snapshot bits: see pack_settings)


## The settings toy `t` has ([] for most toys).
static func settings_of(t) -> Array:
	if not (t is Toy):
		return []
	match String(t.id):
		"cannon":
			return ["ammo"]
		"timer":
			return ["tempo"]
	if POWER_TOYS.has(String(t.id)) and not t.def.get("part", false):
		return ["power", "rev"]
	return []


## What setting `k` of toy `t` is now ("ball", "fast", "turbo", "on"...).
static func setting(t, k: String) -> String:
	var v := String(t.extra.get(k, DEFAULT.get(k, ""))) if t is Toy else ""
	return v if (SETTINGS.get(k, []) as Array).has(v) else String(DEFAULT.get(k, ""))


## Changes a setting. False if `t` doesn't have it, or `v` isn't one of its
## choices (a friend's copy of the game sent something odd).
static func set_setting(t, k: String, v: String) -> bool:
	if not settings_of(t).has(k) or not (SETTINGS[k] as Array).has(v):
		return false
	if v == String(DEFAULT[k]):
		t.extra.erase(k)
	else:
		t.extra[k] = v
	return true


## The settings that aren't the usual, for saving ({} for most toys).
static func save_settings(t) -> Dictionary:
	var out := {}
	for k: String in settings_of(t):
		if setting(t, k) != String(DEFAULT[k]):
			out[k] = setting(t, k)
	return out


static func load_settings(t, d: Dictionary) -> void:
	for k in d:
		set_setting(t, String(k), String(d[k]))


## The settings as a few bits for a friend's snapshot (on top of the toy's
## other yes/noes, from bit SETTING_BITS): which ammo (3 bits), tempo (2),
## power (2) and reverse (1).
static func pack_settings(t) -> int:
	if settings_of(t).is_empty():
		return 0
	var n := AMMO.find(setting(t, "ammo")) | (TEMPOS.find(setting(t, "tempo")) << 3) \
		| (POWERS.find(setting(t, "power")) << 5) | (int(setting(t, "rev") == "on") << 7)
	return n << SETTING_BITS


## A friend's copy: the settings from the snapshot bits (pack_settings).
static func unpack_settings(t, bits: int) -> void:
	if settings_of(t).is_empty():
		return
	var n := bits >> SETTING_BITS
	set_setting(t, "ammo", AMMO[clampi(n & 7, 0, AMMO.size() - 1)])
	set_setting(t, "tempo", TEMPOS[clampi((n >> 3) & 3, 0, TEMPOS.size() - 1)])
	set_setting(t, "power", POWERS[clampi((n >> 5) & 3, 0, POWERS.size() - 1)])
	set_setting(t, "rev", "on" if (n >> 7) & 1 else "off")


## How long a Blinky Timer stays on (and then off), in seconds.
static func tempo_secs(t) -> float:
	return float(TEMPO_SECS.get(setting(t, "tempo"), 1.0))


## How hard a Motor, Fan, Conveyor Belt or Rocket goes (1 = the usual), and
## if `signed`, negative when it's set to ↔ Reverse.
static func power_k(t, signed := true) -> float:
	var k := float(POWER_K.get(setting(t, "power"), 1.0))
	return k * rev_sign(t) if signed else k


## -1 when a machine is set to ↔ Reverse, else 1.
static func rev_sign(t) -> float:
	return -1.0 if setting(t, "rev") == "on" else 1.0


## "source" for a battery, switch, button or timer (anything that makes power),
## "use" for things a wire switches on (machines, lamps, booms...), else "".
## (The Wire tool lights them up gold and green: Highlight.)
static func power_role(t) -> String:
	if not (t is Toy):
		return ""
	var p := String(t.def.get("power", ""))
	if is_source(t) or p == "source":
		return "source"
	if p == "use" or p == "logic" or WIRED_BOOMS.has(t.id) or t.id == "saucer":
		return "use"
	return ""
