class_name WorldTools
## The 2D tools' own work in the world, for World: ✂️ snipping a rope, spring
## or wire the Eraser is swiped across, the 🪄 Magic Wand (a swirl that pulls
## things in, or a blast that throws them away), and who'd take a weapon
## dropped on them. Everything here takes the world; the wands in use are in
## World.wands (player id -> {p, mode, seen, fx_t}).

## Links the Eraser snips when swiped across their line (glue and hinges are
## just a dot: the Eraser's click or ✂️ on the bar takes those off).
const SNIP_KINDS := ["rope", "spring", "wire"]
const SNIP_NEAR := 4.0          # px: a swipe ending this close to the line counts too

const WAND_R := 320.0           # px: how far the wand reaches
const WAND_PULL := 520.0        # px/s: things are drawn in this fast (near the middle)...
const WAND_SWIRL := 300.0       # ...while going round and round this fast
const WAND_PUSH := 520.0        # px/s: held down to blast, things are blown away this fast
const WAND_BLAST := 760.0       # px/s: the burst when you start blasting
const WAND_BLAST_GAP := 400     # ms: the soonest one burst can follow another
const WAND_LEFT_ON := 1500      # ms: a friend's wand with no word from them for this long stops


## Every physics step (World._physics_process): the wands, and fighters on
## the 🧊 Slippery Ice you built.
static func step(world: World, dt: float) -> void:
	if not world.wands.is_empty():
		drive_wands(world, dt)
	WorldTerrain.step_materials(world, dt)


# --------------------------------------------------------------- ✂️ snip
## The points a link is drawn through (see LinkView): a rope hangs by its
## slack, a wire droops a little, a spring is straight.
static func link_path(world: World, kind: String, a: Vector2, b: Vector2, rest: float) -> PackedVector2Array:
	match kind:
		"rope":
			var d := a.distance_to(b)
			var sag := 3.0
			if rest > d:
				sag = maxf(sag, sqrt(rest * rest - d * d) * 0.5 * 0.85)
			var down := Vector2.DOWN
			if not world.puppet:
				var g := world.gravity_dir()
				if g == Vector2.ZERO:
					sag *= 0.35
				else:
					down = g
			var mid := (a + b) * 0.5 + down * sag * 2.0
			var pts := PackedVector2Array()
			for i in 17:
				var k := i / 16.0
				pts.append(a.lerp(mid, k).lerp(mid.lerp(b, k), k))
			return pts
		"wire":
			var mid := (a + b) * 0.5 + Vector2(0, 14)
			var pts := PackedVector2Array()
			for i in 13:
				var k := i / 12.0
				pts.append(a.lerp(mid, k).lerp(mid.lerp(b, k), k))
			return pts
	return PackedVector2Array([a, b])


## Where the swipe from `p0` to `p1` crosses `path` (or ends right on it), or null.
static func _crossing(path: PackedVector2Array, p0: Vector2, p1: Vector2) -> Variant:
	for i in path.size() - 1:
		var hit: Variant = Geometry2D.segment_intersects_segment(p0, p1, path[i], path[i + 1])
		if hit != null:
			return hit
		var q := Geometry2D.get_closest_point_to_segment(p1, path[i], path[i + 1])
		if q.distance_to(p1) < SNIP_NEAR:
			return q
	return null


## The links the swipe from `p0` to `p1` crosses: [[link, where]]. On a
## friend's copy (a puppet) the links are the host's, as drawn: [[{k, a, b...}, where]].
static func swiped(world: World, p0: Vector2, p1: Vector2) -> Array:
	var out: Array = []
	var box := Rect2(p0, Vector2.ZERO).expand(p1).grow(SNIP_NEAR)
	if world.puppet:
		for l: Dictionary in world.link_view.remote_links:
			var k := String(l.get("k", ""))
			if SNIP_KINDS.has(k):
				var hit: Variant = _crossing_in(world, box, k, l.a, l.b, float(l.get("r", 0.0)), p0, p1)
				if hit != null:
					out.append([l, hit])
		return out
	for l: Link in world.links:
		if SNIP_KINDS.has(l.kind) and not l.broken and l.valid():
			var hit: Variant = _crossing_in(world, box, l.kind, l.world_a(), l.world_b(), l.rest, p0, p1)
			if hit != null:
				out.append([l, hit])
	return out


static func _crossing_in(world: World, box: Rect2, kind: String, a: Vector2, b: Vector2, rest: float, p0: Vector2, p1: Vector2) -> Variant:
	# (a quick look first: a link nowhere near the swipe is skipped)
	var reach := Rect2(a, Vector2.ZERO).expand(b).grow(maxf(16.0, rest))
	if not reach.intersects(box):
		return null
	return _crossing(link_path(world, kind, a, b, rest), p0, p1)


## ✂️ Snips just the ropes, springs and wires the swipe from `p0` to `p1`
## crosses, wherever they are (in mid-air too). Returns how many.
static func snip(world: World, p0: Vector2, p1: Vector2) -> int:
	var cut := swiped(world, p0, p1)
	if cut.is_empty() or world.puppet:
		return 0
	WorldSave.push_undo(world)
	for e: Array in cut:
		var l: Link = e[0]
		world.wake_resting(l.world_a(), 60.0)   # (whatever hung on it falls)
		world.wake_resting(l.world_b(), 60.0)
		l.destroy()
		world.fx_event("snip", {"p": e[1], "k": l.kind})
	world.links = world.links.filter(func(l): return not l.broken)
	return cut.size()


# ----------------------------------------------------------- 🪄 the wand
## A player's wand is at `at`, pulling ("pull") or blasting ("push"). Starting
## to blast throws everything near away at once; holding it down keeps blowing.
static func wand_at(world: World, pid: int, at: Vector2, mode: String) -> void:
	if not at.is_finite():
		return
	var wd: Dictionary = world.wands.get(pid, {})
	var was := String(wd.get("mode", ""))
	var now := Time.get_ticks_msec()
	if wd.is_empty():
		wd = {"fx_t": 0.0, "blast_at": -100000}
		world.wands[pid] = wd
	wd.p = at
	wd.mode = mode
	wd.seen = now
	if mode == "push" and was != "push" and now - int(wd.blast_at) > WAND_BLAST_GAP:
		wd.blast_at = now
		_blast(world, at)


static func wand_off(world: World, pid: int) -> void:
	world.wands.erase(pid)


static func drive_wands(world: World, dt: float) -> void:
	if world.paused:
		return
	var now := Time.get_ticks_msec()
	for pid in world.wands.keys():
		var wd: Dictionary = world.wands[pid]
		if pid != 0 and now - int(wd.seen) > WAND_LEFT_ON:
			world.wands.erase(pid)   # (a friend who went away mid-swirl)
			continue
		_wand(world, wd, dt)
		wd.fx_t = float(wd.fx_t) - dt
		if float(wd.fx_t) <= 0.0:
			wd.fx_t = 0.09
			world.fx_event("wand", {"p": wd.p, "m": 1 if wd.mode == "push" else 0, "r": WAND_R})


## One step of a wand: everything in reach is steered toward a swirl round
## the middle (or straight out, blasting). One look at each thing (most are
## skipped on the distance alone), so it's cheap even in a big battle.
static func _wand(world: World, wd: Dictionary, dt: float) -> void:
	var c: Vector2 = wd.p
	var push := String(wd.mode) == "push"
	var r2 := WAND_R * WAND_R
	var g := world.gravity_vec() * dt
	for o in world.all_things():
		var p: Vector2 = world._pos_of(o)
		var dsq := c.distance_squared_to(p)
		if dsq > r2:
			continue
		var dist := sqrt(dsq)
		var k := 1.0 - dist / WAND_R             # 0 at the edge, 1 in the middle
		var inward := (c - p) / dist if dist > 1.0 else Vector2.ZERO
		var want: Vector2
		if push:
			want = -inward * WAND_PUSH * (0.4 + 0.6 * k)
		else:
			# drawn in (slowing right at the middle, so things gather there
			# instead of flying through) and swirling round
			want = inward * WAND_PULL * minf(1.0, dist / 70.0) * (0.35 + 0.65 * k) \
				+ inward.orthogonal() * WAND_SWIRL * (0.3 + 0.7 * k)
		if o is Toy:
			if o.freeze or o.extra.has("held_by"):
				continue
			var grip := clampf(2.5 / maxf(0.05, o.mass), 0.12, 1.0)
			o.linear_velocity = o.linear_velocity.lerp(want, minf(1.0, dt * 5.0 * grip))
			if not push:
				o.linear_velocity -= g * k   # (held up in the swirl)
		elif o is Wiggly:
			if o.frozen_t > 0.0 or o.points.is_empty():
				continue
			for jp: JellyPoint in o.points:
				jp.linear_velocity = jp.linear_velocity.lerp(want, minf(1.0, dt * 4.0))
				if not push:
					jp.linear_velocity -= g * k
			if k > 0.55 and not push:
				o.dizzy_t = maxf(o.dizzy_t, 0.6)   # round and round: wheee
		elif o is Fighter:
			_no_bruises(world, o)
			if o.state == "stand":
				# like a strong wind: close to the middle it sweeps them off
				# their feet (a soft, cartoon tumble: see Fighter.blow)
				o.blow(want * 1.25, dt)
			elif not o.puppet and o.frozen_t <= 0.0:
				o.blow(Vector2.ZERO, dt)   # (wakes one lying still, and it lands softly)
				for b: RigidBody2D in o.all_bodies():
					b.linear_velocity = b.linear_velocity.lerp(want, minf(1.0, dt * 3.0))
					if not push:
						b.linear_velocity -= g * k


## The burst when a wand starts blasting: everything near is thrown away from
## it (people tumble over softly: no hurting).
static func _blast(world: World, c: Vector2) -> void:
	WorldPowers.push_away(world, c, WAND_R, WAND_BLAST)
	var up := -world.gravity_dir() if world.gravity_dir() != Vector2.ZERO else Vector2.UP
	for f: Fighter in world.fighters():
		var d := f.center() - c
		var dist := d.length()
		if dist > WAND_R:
			continue
		var k := pow(1.0 - dist / WAND_R, 0.7)
		var dir := d / dist if dist > 1.0 else up
		_no_bruises(world, f, 2.5)   # (a long way to fly)
		f.shove((dir + up * 0.35) * WAND_BLAST * k)
	world.fx_event("wand_blast", {"p": c, "r": WAND_R})


## The wand is just for fun: someone swirled about or blown away by it (and
## landing a moment later) gets no bruises from the bumps. (A knocked-over
## fighter's soft bumps only hurt once each Fighter._thud_t + 0.5 s.)
static func _no_bruises(world: World, f: Fighter, secs := 0.8) -> void:
	f._thud_t = maxf(f._thud_t, world.vision_time + secs)


# ------------------------------------------------------- 🤝 weapons
## Who would take weapon or armor toy `t` if it were let go of right where it
## is: a person standing right there (WorldCommands.grab_end gives it to them,
## and the hover shows "🤝 Equip" on them). Null if nobody.
static func equip_target(world: World, t) -> Fighter:
	if not (t is Toy) or not (t.def.has("weapon") or t.def.has("armor")):
		return null
	var hat: bool = t.def.has("armor") and String(t.def.armor.slot) == "helmet"   # (a beast can wear a helmet)
	for f: Fighter in world.fighters():
		if f.state == "stand" and (not f.beast or hat) and f.hit_test(t.global_position, 18.0):
			return f
	return null
