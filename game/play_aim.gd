class_name PlayAim
## 🎮 Playing a fighter: the sums the aiming help (AimOverlay), the play bar
## (PlayBar) and FighterAI.player share, on the host and on a friend's
## screen. Where a lobbed shot (a 🏹 arrow, a 💣 grenade) leaves the hand, the
## angle that sends it through the aim point with the world's real gravity
## (🌙 Moon, 🙃 Upside Down...), the path it really takes, how far a blow
## reaches, how ready the weapon is, and telling a player their hit landed.

## How fast a lobbed shot leaves the hand (what FighterAI.attack launches it at).
const LOB_SPEED := {"bow": 900.0, "throw": 620.0}
## A thrown toy's own air drag (Toy.setup's linear_damp); the world adds its
## default damp on top (Godot "combine" mode).
const TOY_DAMP := 0.05
const GRENADE_FUSE := 1.8     # s: a thrown grenade goes off (Combat.launch)
const GRENADE_R := 9.0        # px: a grenade's size (the Catalog's "grenade")
const ARROW_R := 1.5          # px: half an arrow's thickness (Combat's "arrow")
const ARC_SECS := 3.0         # the dotted path goes this far ahead at most
## Weapons whose ready-again wait is too short to be worth showing (a machine
## gun, a flamethrower): only their reloading shows.
const QUICK := 0.2


## Lobbed: the dotted throw arc shows (and FighterAI.player aims it with lob_angle).
static func lobbed(wt: String) -> bool:
	return LOB_SPEED.has(wt)


## A swing or a bite: the faint reach arc shows.
static func melee(wt: String) -> bool:
	return wt == "melee" or wt == "beast"


## How big round a lobbed shot is: a grenade, or an arrow's thickness.
static func shot_r(wt: String) -> float:
	return GRENADE_R if wt == "throw" else ARROW_R


static func lob_speed(wt: String) -> float:
	return float(LOB_SPEED.get(wt, 900.0))


## Where a played fighter aims from (FighterAI.player: just above its middle).
static func eye(f: Fighter) -> Vector2:
	return f.center() + Vector2(0, -20.0 * f.size)


## Where a lobbed shot leaves from when thrown at angle `ang`: an arrow from
## the bow's tip, a grenade from the hand raised to throw (FighterAI.attack).
## (It works it out with the fighter's own pose, then puts it back.)
static func launch_point(f: Fighter, ang: float, wt: String) -> Vector2:
	var keep_aim := f.aim
	var keep_cool := f.cool
	f.aim = ang
	if wt == "throw":
		f.cool = f._rate()     # (the arm is up as it lets go: see Fighter.pose_from)
	var p: Vector2
	if wt != "bow":
		p = f._hand_world()
	elif f.weapon_toy and is_instance_valid(f.weapon_toy):
		p = FighterAI._muzzle(f)
	else:
		# (a friend's copy of the fighter: its bow isn't in its hand, so by the bow's size)
		var tip := float(Catalog.toy(f.weapon_id).get("w", 52.0)) * 0.5 if f.weapon_id != "" else 26.0
		p = f._hand_world() + Vector2.from_angle(ang) * tip
	f.aim = keep_aim
	f.cool = keep_cool
	if wt == "throw":
		p = f.world.lift_out_of_ground(p, GRENADE_R * 0.9)     # (as World.spawn_toy puts a grenade down)
	return p


static func _damp() -> float:
	return TOY_DAMP + float(ProjectSettings.get_setting("physics/2d/default_linear_damp", 0.1))


static func _step_dt() -> float:
	return 1.0 / float(maxi(1, Engine.physics_ticks_per_second))


## The angle a played fighter lobs at to land on `target`: aimed with the
## world's real gravity (whichever way it pulls), from where the shot really
## leaves the hand, and nudged a little for the air slowing it down. Too far
## away: as far as it can go, toward it. (A shot comes down with its
## bottom edge on the spot, so its middle aims a little above it.)
static func lob_angle(f: Fighter, target: Vector2, wt: String) -> float:
	var g: Vector2 = f.world.gravity_vec()
	var v := lob_speed(wt)
	var ang := (target - eye(f)).angle()
	if g.length() >= 1.0:
		target -= g.normalized() * shot_r(wt)
	if g.length() < 1.0:
		# 🌌 Zero-G: straight there
		for i in 2:
			ang = (target - launch_point(f, ang, wt)).angle()
		return ang
	var aim_pt := target
	for i in 3:
		var from := launch_point(f, ang, wt)
		ang = ballistic(from, aim_pt, v, g)
		var cross := crossing(from, ang, v, g, target)
		if not cross.is_finite():
			break      # (it never gets that far: out of reach)
		var miss := target - cross
		if miss.length() < 0.5:
			break
		aim_pt += miss
	return ang


## The flatter of the two angles that throw a shot at speed `v` from `a`
## through `b` with gravity `g` (any way round), not counting the air. Out of
## reach: halfway up, which goes furthest.
static func ballistic(a: Vector2, b: Vector2, v: float, g: Vector2) -> float:
	var gl := g.length()
	var down := g / gl
	var side := Vector2(-down.y, down.x)
	var d := b - a
	var x := d.dot(side)
	var y := -d.dot(down)          # how far up it is (against gravity)
	var ax := absf(x)
	if ax < 1.0:
		return d.angle()           # (straight up or down)
	var v2 := v * v
	var disc := v2 * v2 - gl * (gl * ax * ax + 2.0 * y * v2)
	var up := PI * 0.25
	if disc >= 0.0:
		up = atan((v2 - sqrt(disc)) / (gl * ax))
	var dir := side * signf(x) * cos(up) - down * sin(up)
	return dir.angle()


## Where a shot thrown from `from` at `ang` really goes past `target`
## sideways (across gravity): the spot on its path level with it. INF if it
## never gets that far.
static func crossing(from: Vector2, ang: float, v: float, g: Vector2, target: Vector2) -> Vector2:
	var down := g.normalized()
	var side := Vector2(-down.y, down.x)
	var want := (target - from).dot(side)
	var dt := _step_dt()
	var k := maxf(0.0, 1.0 - dt * _damp())
	var p := from
	var vel := Vector2.from_angle(ang) * v
	var x := 0.0
	for i in int(ARC_SECS / dt):
		vel = vel * k + g * dt
		var np := p + vel * dt
		var nx := (np - from).dot(side)
		if absf(nx) >= absf(want) and signf(nx) == signf(want):
			var t := (want - x) / (nx - x) if nx != x else 1.0
			return p.lerp(np, clampf(t, 0.0, 1.0))
		if absf(nx) < absf(x) - 0.01:
			return Vector2.INF    # (going back the other way: it'll never get there)
		p = np
		x = nx
	return Vector2.INF


## The path a lobbed shot really takes, the way Godot moves the toy each
## physics step (the air slows it a tiny bit, then gravity pulls), one point
## every `every` steps, for `secs` at most.
static func path(from: Vector2, ang: float, v: float, g: Vector2, secs: float, every := 1) -> PackedVector2Array:
	var out := PackedVector2Array([from])
	var dt := _step_dt()
	var k := maxf(0.0, 1.0 - dt * _damp())
	var p := from
	var vel := Vector2.from_angle(ang) * v
	for i in int(secs / dt):
		vel = vel * k + g * dt
		p += vel * dt
		if (i + 1) % every == 0:
			out.append(p)
	return out


## The dotted throw arc for fighter `f` lobbing at `target`: {"pts": the path
## up to where it lands (or a grenade goes off, or it leaves the world),
## "hit": where it lands (INF if it doesn't), "ang", "boom" (a grenade going
## off in the air)}. It stops at the ground, platforms, toys, Wigglies and
## other fighters (not `f` itself or what it holds).
static func arc(f: Fighter, target: Vector2, wt: String) -> Dictionary:
	var ang := lob_angle(f, target, wt)
	var from := launch_point(f, ang, wt)
	var secs := GRENADE_FUSE if wt == "throw" else ARC_SECS
	var pts := path(from, ang, lob_speed(wt), f.world.gravity_vec(), secs, 3)
	var space: PhysicsDirectSpaceState2D = f.world.get_world_2d().direct_space_state
	var skip: Array = Combat.bodies_of(f)
	var bounds: Rect2 = f.world.bounds.grow(400.0)
	var out := PackedVector2Array([from])
	for i in range(1, pts.size()):
		var b := pts[i]
		var hit := touch(space, pts[i - 1], b, skip, wt)
		if hit.is_finite():
			out.append(hit)
			return {"pts": out, "hit": hit, "ang": ang, "boom": false}
		out.append(b)
		if not bounds.has_point(b):
			break
	return {"pts": out, "hit": Vector2.INF, "ang": ang, "boom": wt == "throw"}


## Where a shot going from `a` to `b` first touches something (not the
## bodies in `skip`), or INF: its middle as it touches, swept along as a
## ball as big as a grenade or as thick as an arrow (an arrow flies tip
## first, so its tip's edge is what touches; the landing ring is drawn round it).
static func touch(space: PhysicsDirectSpaceState2D, a: Vector2, b: Vector2, skip: Array, wt: String) -> Vector2:
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = _ball(shot_r(wt))
	q.transform = Transform2D(0.0, a)
	q.motion = b - a
	q.collision_mask = Combat.MASK_ALL
	q.exclude = skip
	var f := space.cast_motion(q)
	if f.size() >= 2 and f[0] < 1.0:
		return a + (b - a) * f[0]
	return Vector2.INF


static var _balls := {}


## A ball `r` big, for sweeping along a shot's path.
static func _ball(r: float) -> CircleShape2D:
	if not _balls.has(r):
		var c := CircleShape2D.new()
		c.radius = r
		_balls[r] = c
	return _balls[r]


## How far a played fighter's blow reaches from its middle (FighterAI.melee_hit:
## a beast counts its own body too).
static func reach(f: Fighter) -> float:
	var wd := f._wdef()
	var r := float(wd.get("reach", 40.0)) * (1.0 if f.beast else f.size)
	if f.beast:
		r += f.radius() * 0.6
	return r


## How ready the weapon is: [still cooling down (1 = just used, 0 = ready),
## still reloading (the same), shots left before reloading (-1: it doesn't)].
## A friend's copy gets it in the snapshot (NetCommon, for played fighters only).
static func ready_state(f: Fighter) -> Array:
	if f.puppet:
		var h: Variant = f.net.get("hud")
		return h if h is Array and (h as Array).size() >= 3 else [0.0, 0.0, -1.0]
	var wd := f._wdef()
	var rate := float(wd.get("rate", 0.6))
	var cool := 0.0 if rate < QUICK else clampf(f.cool / maxf(0.05, rate), 0.0, 1.0)
	var rl := 0.0
	if f.reload_t > 0.0:
		rl = clampf(f.reload_t / maxf(0.1, float(wd.get("reload", 1.5))), 0.0, 1.0)
	var ammo := float(f.ammo) if int(wd.get("burst", 0)) > 0 else -1.0
	return [snappedf(cool, 0.01), snappedf(rl, 0.01), ammo]


## Fighter `f` was just hurt (Fighter.hurt), by `from` or by a boom: if
## someone was playing whoever did it, a "hitmark" for their screen (a tick
## where it landed: AimOverlay). Teammates caught in a blast don't count.
static func hit_mark(w: World, f: Fighter, from, dmg: float) -> void:
	if dmg <= 0.5:
		return
	var by = from
	if by == null or not is_instance_valid(by):
		var boom := WorldBattle.boom_now(w)
		if boom.is_empty():
			return
		by = w.things.get(int(boom.get("owner", 0)))
	if not (by is Fighter) or by == f or by.player_id < 0 or not by.enemy_of(f):
		return
	w.fx_event("hitmark", {"p": f.center(), "pid": by.player_id, "ko": f.hp <= 0.0})
