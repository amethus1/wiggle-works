class_name BeastAI
## What beasts do with their jaws, trunks and tails, for Fighter (all the
## state stays in Fighter.beast_job; FighterAI is the fighting everyone does):
##   🐕 a dog fetches: a ball thrown near it, it runs after, carries it back
##      in its mouth and drops it by whoever threw it (or the player);
##   🦖 a T-Rex chomps someone (or a go-kart), shakes them about, and tosses
##      them sky-high: they come down seeing stars (no worse than its bite);
##   🐘 an elephant's trunk grabs a toy or a fighter and yeets it, and a wet
##      elephant sprays water that puts out fires and makes things wet;
##   🦕 a stegosaurus turns its back and whips its spiky tail: blocks and
##      squads go flying;
##   🦕 a Brachiosaurus has a saddle on its back: a fighter or a Wiggly can ride.
## Only beasts that have something to do come here at all, and they only look
## round a few times a second (BeastAI.busy), so big battles stay quick.

const JOB_TYPES := ["dog", "trex", "elephant", "stego", "brachio"]
const FETCH := ["beach_ball", "bouncy_ball", "soccer_ball", "marble", "bone", "stick"]
const THINK := 0.25            # s: how often a beast with nothing to do looks round
const THROWN := 220.0          # px/s: a ball moving this fast was thrown (or kicked)
const FETCH_SEE := 900.0       # px: how far a dog notices a thrown ball
const FETCH_GIVE_UP := 9.0     # s
const CHOMP_T := 0.8           # s: a T-Rex shakes what it chomped this long...
const TOSS := 1250.0           # px/s: ...then tosses it this fast, up
const CHOMP_MAX := 0.4         # it can chomp fighters up to this share of its weight
const CHOMP_CD := 3.0          # s between chomps
const TRUNK_T := 0.55          # s: an elephant holds what its trunk grabbed this long...
const TRUNK_MAX := 0.35        # ...(fighters up to this share of its weight)
const TRUNK_CD := 2.5
const SPRAY_SPEED := 820.0     # px/s: the water jet
const SPRAY_R := 38.0          # px: how wide it splashes
const WET_SPRAY := 0.3         # wetter than this, an elephant can spray
const WHIP_T := 0.5            # s: a stegosaurus's tail whip
const WHIP_FIRM := 40.0        # rad/s: an awake stegosaurus's tail muscle (stronger than the others: FighterRig.FIRM)
const WHIP_STRONG := 4000.0    # rad/s²
const BAT := 1250.0            # px/s: the fastest a whip bats a block
const SEAT_R := 70.0           # px: let go of someone this close to a saddle and they sit in it


## Every physics step for a standing beast that isn't frozen, floating or
## zapped (Fighter._step, before its fighting): true while it's busy doing
## something (fetching, chomping...) instead of the fighting. (`move` is
## then ours: Fighter._locomote walks it.)
static func busy(f: Fighter, dt: float) -> bool:
	if f.puppet or not JOB_TYPES.has(f.type):
		return false
	if f.body.has_meta("fc") and float(f.body.get_meta("fc")) != f.facing:
		BeastParts.turn_shapes(f, f.body)
	if f.has_meta("riders"):
		_carry_riders(f, dt)
	var job := String(f.beast_job.get("job", ""))
	if job != "" and int(f.beast_job.get("body", 0)) != f.body.get_instance_id():
		end_job(f)   # (it fell over and got up again in the meantime)
		job = ""
	if job == "":
		f.beast_t -= dt
		if f.beast_t > 0.0:
			return false
		f.beast_t = THINK * randf_range(0.8, 1.2)
		if f.player_id >= 0 or not f.alive():
			return false
		_think(f)
		job = String(f.beast_job.get("job", ""))
		if job == "":
			return false
	f.beast_job.t = float(f.beast_job.get("t", 0.0)) + dt
	match job:
		"fetch":
			return _fetch(f, dt)
		"chomp":
			return _chomp(f, dt)
		"trunk":
			return _trunk(f, dt)
		"spray":
			return _spray(f, dt)
		"whip":
			return _whip(f, dt)
	end_job(f)
	return false


static func _start(f: Fighter, job: Dictionary) -> void:
	job.body = f.body.get_instance_id()
	job.t = 0.0
	f.beast_job = job
	f._show_status()


## Stops whatever it was doing, letting go of what it held.
static func end_job(f: Fighter) -> void:
	var held = f.world.things.get(int(f.beast_job.get("uid", 0)))
	if held is Toy and int(held.extra.get("mouth", 0)) == f.uid:
		release_toy(f, held)
	f.beast_job = {}
	if f.mood.contains("+"):
		f.mood = f.mood.get_slice("+", 0)


## What a friend's screen needs to draw what it's doing (see Fighter._show_status).
static func flags(f: Fighter) -> String:
	match String(f.beast_job.get("job", "")):
		"fetch":
			return "+jaw" if String(f.beast_job.get("phase", "")) == "carry" else ""
		"chomp":
			return "+jaw+shake"
		"trunk":
			return "+trunk"
		"spray":
			return "+spray"
	return ""


## Looking round for something to do (every THINK seconds).
static func _think(f: Fighter) -> void:
	match f.type:
		"dog":
			_think_fetch(f)
		"trex":
			if f.cool <= 0.0 and f.world.vision_time >= float(f.get_meta("chomp_at", -99.0)):
				var car := _car_near(f)
				if car:
					chomp(f, car)
		"elephant":
			if f.wet > WET_SPRAY and _think_spray(f):
				return
			if f.world.vision_time >= float(f.get_meta("trunk_at", -99.0)):
				_think_trunk(f)
		"brachio":
			_check_saddle(f)


# ------------------------------------------------------------ where things are
## A spot on a standing beast (`local`: from the middle of its body, facing right), in the world.
static func spot(f: Fighter, local: Vector2) -> Vector2:
	var bc := BeastParts.body_mid(f, f.center())
	return bc + Vector2(local.x * f.facing, local.y)


## How much a T-Rex's head is shaking (from the middle of its body, facing right).
static func shake(f) -> Vector2:
	var hr: float = float(f.def.head) * f.size
	return Vector2(cos(f.t * 21.0) * 0.15, sin(f.t * 42.0) * 0.35) * hr


## Where a standing beast's mouth is (what it carries goes here).
static func mouth_point(f: Fighter) -> Vector2:
	var hr := float(f.def.head) * f.size
	var at := BeastParts.head_spot(f) + Vector2(1.0, 0.3) * hr
	if f.shows("shake"):
		at += shake(f)
	return spot(f, at)


## Where an elephant's trunk holds what it grabbed, `k` (0..1) of the way
## through lifting it up.
static func trunk_point(f: Fighter, k: float) -> Vector2:
	var hr := float(f.def.head) * f.size
	var hp := BeastParts.head_spot(f)
	return spot(f, hp + Vector2(0.85, 1.6).lerp(Vector2(1.3, -1.1), clampf(k, 0.0, 1.0)) * hr)


## The tip of the trunk, for spraying.
static func trunk_tip(f: Fighter) -> Vector2:
	var hr := float(f.def.head) * f.size
	return spot(f, BeastParts.head_spot(f) + Vector2(1.2, -0.5) * hr)


# ------------------------------------------------------------ holding things
## Something in its jaws or trunk goes to `at` (a push, as a grab does:
## it still bumps into things).
static func _hold_toy(t: Toy, at: Vector2, carrier_v: Vector2) -> void:
	t.linear_velocity = ((at - t.global_position) * 18.0 + carrier_v).limit_length(1800.0)
	t.angular_velocity *= 0.5


static func _hold_fighter(o: Fighter, at: Vector2, carrier_v: Vector2) -> void:
	o.down_t = 0.0
	o.lift_t = 0.2      # (kicking, and not getting up in mid-air)
	o._soft = true      # a soft landing when it's let go
	var tor = o.parts.get("torso")
	if tor == null or not is_instance_valid(tor):
		return
	tor.linear_velocity = ((at - (tor as FighterPart).global_position) * 16.0 + carrier_v).limit_length(1800.0)


## A toy goes into a beast's mouth or trunk: no bumping into its own body.
static func take_toy(f: Fighter, t: Toy) -> void:
	t.extra.mouth = f.uid
	if is_instance_valid(f.body):
		t.add_collision_exception_with(f.body)
	FighterRagdoll.wake(f)


static func release_toy(f: Fighter, t: Toy, vel := Vector2.ZERO) -> void:
	t.extra.erase("mouth")
	if is_instance_valid(f.body):
		t.remove_collision_exception_with(f.body)
	t.linear_velocity = vel


## Is a player holding toy `uid` (or fighter, or Wiggly)?
static func _grabbed(world, uid: int) -> bool:
	for g in world.grabs.values():
		if int(g.get("uid", -1)) == uid:
			return true
	return false


## Something it held is free to hold: still there, not frozen or held by someone else.
static func _gone(f: Fighter, t) -> bool:
	if t == null or not is_instance_valid(t) or f.world.things.get(t.uid) != t:
		return true
	if t is Toy:
		return t.freeze or t.frozen_t > 0.0 or t.bubble_t > 0.0 or t.extra.has("held_by") or _grabbed(f.world, t.uid) \
			or int(t.extra.get("mouth", f.uid)) != f.uid
	if t is Fighter:
		return t.puppet or t.frozen_t > 0.0 or t.bubble_t > 0.0 or not t.held_by.is_empty() or t.state == "stand" or t.parts.is_empty()
	return true


# ------------------------------------------------------------ 🐕 fetch
static func _think_fetch(f: Fighter) -> void:
	var c := f.center()
	var best: Toy = null
	var bd := FETCH_SEE
	for g in f.world.grabs.values():
		# who's holding a ball: that's who it goes back to
		var t = f.world.things.get(int(g.get("uid", -1)))
		if t is Toy and FETCH.has(t.id):
			t.extra.thrower_at = g.get("target", t.global_position)
	for t in f.world.toys():
		if not FETCH.has(t.id) or t.freeze or t.extra.has("mouth") or t.extra.has("held_by") or t.parent_uid != 0:
			continue
		var d: float = t.global_position.distance_to(c)
		if d < bd and t.linear_velocity.length() > THROWN and not _grabbed(f.world, t.uid) and f.world.links_of(t.uid).is_empty():
			bd = d
			best = t
	if best == null:
		return
	f.target = null   # (a ball! the fight can wait)
	_start(f, {"job": "fetch", "uid": best.uid, "phase": "chase", "home": _fetch_home(f, best)})
	f.world.fx_event("voice", {"p": c, "v": "bark"})


## Where a fetched ball goes back to: whoever threw it (an elephant), the
## player who let go of it, someone being played, or where the dog was.
static func _fetch_home(f: Fighter, t: Toy) -> Vector2:
	var by = f.world.things.get(int(t.extra.get("thrower", 0)))
	if by is Fighter and by != f:
		return by.center()
	if t.extra.has("thrower_at"):
		return t.extra.thrower_at
	for o in f.world.fighters():
		if o.player_id >= 0 and o != f:
			return o.center()
	return f.center()


static func _fetch(f: Fighter, _dt: float) -> bool:
	var j := f.beast_job
	var t = f.world.things.get(int(j.uid))
	if not (t is Toy) or _gone(f, t) or float(j.t) > FETCH_GIVE_UP:
		end_job(f)
		return false
	var c := f.center()
	var mouth := mouth_point(f)
	if String(j.phase) == "chase":
		var dx: float = t.global_position.x - c.x
		f.move = clampf(dx / 40.0, -1.0, 1.0)
		if absf(dx) < 6.0:
			f.move = 0.0
		var r: float = (t as Toy).bound_radius() + 16.0 * f.size
		if t.global_position.distance_to(mouth) < r and t.linear_velocity.length() < 700.0:
			take_toy(f, t)
			j.phase = "carry"
			j.t = 0.0
			f._show_status()
		return true
	# carrying it back
	if t.global_position.distance_to(mouth) > 160.0 * f.size:
		end_job(f)   # (knocked out of its mouth)
		return false
	_hold_toy(t, mouth, f.body.linear_velocity)
	var home: Vector2 = j.home
	var hx: float = home.x - c.x
	f.move = clampf(hx / 50.0, -1.0, 1.0)
	if absf(hx) < 60.0 * maxf(1.0, f.size):
		f.move = 0.0
		release_toy(f, t, f.body.linear_velocity + Vector2(f.facing * 60.0, -80.0))
		t.extra.erase("thrower_at")
		f.beast_job = {}
		f.world.fx_event("beast", {"k": "fetch", "p": mouth})
		return false
	return true


# ------------------------------------------------------------ 🦖 chomp
## Can T-Rex `f` chomp fighter `o`?
static func can_chomp(f: Fighter, o) -> bool:
	return o is Fighter and o != f and not o.puppet and o.frozen_t <= 0.0 and o.bubble_t <= 0.0 \
		and o.held_by.is_empty() and o.weight() <= f.weight() * CHOMP_MAX and f.beast_job.is_empty() \
		and f.state == "stand" and f.world.vision_time >= float(f.get_meta("chomp_at", -99.0))


## A go-kart (or monster truck) right in front of a T-Rex's mouth.
static func _car_near(f: Fighter) -> Toy:
	var m := mouth_point(f)
	var r := 70.0 * f.size
	for t in f.world.toys():
		if t.parent_uid == 0 and String(t.def.get("build", "")) == "car" and not t.freeze and not t.extra.has("mouth") \
				and t.global_position.distance_to(m) < r + t.bound_radius() and not _grabbed(f.world, t.uid):
			return t
	return null


## CHOMP: it gets `o` (a fighter or a go-kart) in its jaws.
static func chomp(f: Fighter, o) -> void:
	if o is Fighter:
		if o.state == "stand":
			if not (FighterRig.scramble_ok(o) and o.activate("dangle")):
				o.ragdoll(Vector2(0, -100), true)
		if o.state == "stand" or o.parts.is_empty():
			return
		o._soft = true
	elif o is Toy:
		take_toy(f, o)
		for p in f.world.ride_parts(o.uid):
			if is_instance_valid(f.body):
				p.add_collision_exception_with(f.body)
	else:
		return
	f.move = 0.0
	f.swing = 0.0
	f.set_meta("chomp_at", f.world.vision_time + CHOMP_CD)
	_start(f, {"job": "chomp", "uid": o.uid})
	f.world.fx_event("beast", {"k": "chomp", "p": mouth_point(f)})


static func _chomp(f: Fighter, _dt: float) -> bool:
	var j := f.beast_job
	var o = f.world.things.get(int(j.uid))
	f.move = 0.0
	if _gone(f, o):
		end_job(f)
		return false
	var m := mouth_point(f)
	if o is Fighter:
		_hold_fighter(o, m, Vector2.ZERO)
	else:
		_hold_toy(o, m, Vector2.ZERO)
	if float(j.t) < CHOMP_T:
		return true
	# ...and up it goes!
	var up: Vector2 = -f.world.gravity_dir() if f.world.gravity_dir() != Vector2.ZERO else Vector2.UP
	var v := up * TOSS + Vector2(_side(f, m, f.facing * randf_range(260.0, 420.0), TOSS), 0.0)   # (up, and away from those jaws)
	if o is Fighter:
		o.lift_t = 0.0
		o.down_t = 0.0
		for b in o.all_bodies():
			b.linear_velocity = v * randf_range(0.95, 1.05)
			b.angular_velocity = randf_range(-8.0, 8.0)
		if o.alive():
			o.mood = "scared"
			o.dizzy_t = maxf(o.dizzy_t, 4.0)   # (up, down, and seeing stars: FighterTricks)
			o.tricks = true
	else:
		release_toy(f, o, v * 0.85)
		o.angular_velocity = randf_range(-6.0, 6.0)
		for p in f.world.ride_parts(o.uid):
			p.linear_velocity = v * 0.85
			if is_instance_valid(f.body):
				p.remove_collision_exception_with(f.body)
	f.beast_job = {}
	f.cool = f._rate()
	f.world.fx_event("beast", {"k": "toss", "p": m, "uid": o.uid})
	return false


## How fast sideways to throw something from `from` (`vx`, thrown up at
## `vy`): back the other way if it would land off the edge of the world.
static func _side(f: Fighter, from: Vector2, vx: float, vy: float) -> float:
	var g: Vector2 = f.world.gravity_vec()
	if g.y < 1.0 or absf(g.x) > 1.0:
		return vx   # (Upside-Down, sideways or no gravity: never mind)
	var land := from.x + vx * 2.0 * vy / g.y
	var wb: Rect2 = f.world.bounds.grow(-150.0)
	if land < wb.position.x or land > wb.end.x:
		return -vx
	return vx


# ------------------------------------------------------------ 🐘 trunk
static func _think_trunk(f: Fighter) -> void:
	var tip := trunk_point(f, 0.0)
	var r := 75.0 * f.size
	var pick = null
	if is_instance_valid(f.target) and f.target is Fighter:
		var o: Fighter = f.target
		if o.center().distance_to(tip) < r + o.radius() * 0.5 and _trunk_ok(f, o) and randf() < 0.6:
			pick = o
	if pick == null and f.target == null:
		# nothing to fight: it plays with the toys lying about
		for t in f.world.toys():
			if t.global_position.distance_to(tip) < r + t.bound_radius() and _toy_ok(t) and t.mass <= 6.0:
				if randf() < 0.35:
					pick = t
				break
	if pick != null:
		_trunk_grab(f, pick)


## The trunk takes hold of `pick` (a fighter or a toy). False if it can't.
static func _trunk_grab(f: Fighter, pick) -> bool:
	if pick is Fighter:
		if pick.state == "stand" and not (FighterRig.scramble_ok(pick) and pick.activate("dangle")):
			pick.ragdoll(Vector2(0, -80), true)
		if pick.state == "stand" or pick.parts.is_empty():
			return false
		pick._soft = true
	else:
		take_toy(f, pick)
	f.move = 0.0
	f.set_meta("trunk_at", f.world.vision_time + TRUNK_CD)
	_start(f, {"job": "trunk", "uid": pick.uid})
	f.world.fx_event("beast", {"k": "trunk", "p": trunk_point(f, 0.0)})
	return true


static func _trunk_ok(f: Fighter, o: Fighter) -> bool:
	return not o.puppet and o.frozen_t <= 0.0 and o.bubble_t <= 0.0 and o.held_by.is_empty() and o.weight() <= f.weight() * TRUNK_MAX


## A toy lying about that a trunk (or a dog) can pick up.
static func _toy_ok(t: Toy) -> bool:
	return not t.freeze and not t.nailed and t.parent_uid == 0 and not t.extra.has("held_by") and not t.extra.has("mouth") \
		and not t.extra.has("proj") and not t.def.get("part", false) and t.world != null and t.world.links_of(t.uid).is_empty() \
		and not _grabbed(t.world, t.uid)


static func _trunk(f: Fighter, _dt: float) -> bool:
	var j := f.beast_job
	var o = f.world.things.get(int(j.uid))
	f.move = 0.0
	if _gone(f, o):
		end_job(f)
		return false
	var k := float(j.t) / TRUNK_T
	var at := trunk_point(f, k)
	if o is Fighter:
		_hold_fighter(o, at, Vector2.ZERO)
	else:
		_hold_toy(o, at, Vector2.ZERO)
	if k < 1.0:
		return true
	# YEET
	var up: Vector2 = -f.world.gravity_dir() if f.world.gravity_dir() != Vector2.ZERO else Vector2.UP
	var v := Vector2(_side(f, at, f.facing * 760.0, 640.0), 0.0) + up * 640.0
	if o is Fighter:
		o.lift_t = 0.0
		var wd := f._wdef()
		o.hurt(float(wd.get("dmg", 20.0)) * 0.4, Vector2.ZERO, f)
		for b in o.all_bodies():
			b.linear_velocity = v
			b.angular_velocity = randf_range(-6.0, 6.0)
	else:
		release_toy(f, o, v * clampf(2.5 / maxf(0.1, o.mass), 0.5, 1.3))
		o.angular_velocity = randf_range(-8.0, 8.0)
		o.extra.thrower = f.uid   # (a dog brings it back here)
	f.beast_job = {}
	f.cool = f._rate()
	f.world.fx_event("beast", {"k": "yeet", "p": at, "v": "trumpet"})
	return false


# ------------------------------------------------------------ 🐘 spray
## A wet elephant looks for a fire (on the ground, or someone burning) to put
## out, or in a fight, someone to soak.
static func _think_spray(f: Fighter) -> bool:
	var c := f.center()
	var best = null
	var bd := 560.0
	for z: Dictionary in f.world.fires:
		var d: float = (z.p as Vector2).distance_to(c)
		if d < bd:
			bd = d
			best = z.p
	var who := 0
	for o in f.world.fighters():
		if o.burning > 0.0 and o != f and o.alive():
			var d: float = o.center().distance_to(c)
			if d < bd:
				bd = d
				best = o.center()
				who = o.uid
	if best == null and is_instance_valid(f.target) and f.target is Fighter and f.world.battle_on:
		var d: float = f.target.center().distance_to(c)
		if d < 420.0 and d > 60.0 and randf() < 0.35:
			best = f.target.center()
			who = f.target.uid
	if best == null:
		return false
	_start(f, {"job": "spray", "at": best, "who": who, "tick": 0.0})
	return true


## The water jet's path from the trunk: points along it (where it splashes).
static func spray_arc(f, from: Vector2, aim: float, n := 12, secs := 0.75) -> PackedVector2Array:
	var g: Vector2 = Vector2(0, 980.0)
	if f.world != null and f.world.has_method("gravity_vec"):
		g = f.world.gravity_vec()
	var v := Vector2.from_angle(aim) * SPRAY_SPEED
	var out := PackedVector2Array()
	for i in n + 1:
		var tt := secs * float(i) / n
		out.append(from + v * tt + g * 0.5 * tt * tt)
	return out


## The angle to aim the jet at so it lands on `to` (a lob, as a bow aims).
static func spray_aim(f: Fighter, from: Vector2, to: Vector2) -> float:
	var d := to - from
	var g := maxf(1.0, (f.world.gravity_vec() as Vector2).length())
	var x := absf(d.x)
	var y := -d.y
	var v2 := SPRAY_SPEED * SPRAY_SPEED
	var disc := v2 * v2 - g * (g * x * x + 2.0 * y * v2)
	if disc >= 0.0 and x > 1.0:
		var ang := atan((v2 - sqrt(disc)) / (g * x))
		return -ang if d.x >= 0.0 else PI + ang
	return -PI * 0.25 if d.x >= 0.0 else -PI * 0.75


static func _spray(f: Fighter, dt: float) -> bool:
	var j := f.beast_job
	f.move = 0.0
	if f.wet < 0.12 or float(j.t) > 2.2:
		end_job(f)
		return false
	var who = f.world.things.get(int(j.get("who", 0)))
	if who is Fighter:
		j.at = who.center()
	var at: Vector2 = j.at
	if absf(at.x - f.center().x) > 8.0:
		f.facing = signf(at.x - f.center().x)
	var tip := trunk_tip(f)
	f.aim = spray_aim(f, tip, at)
	f.wet = maxf(0.0, f.wet - dt * 0.12)
	j.tick = float(j.tick) - dt
	if float(j.tick) > 0.0:
		return true
	j.tick = 0.1
	# (every tenth of a second: everything in the jet gets wet, fires go out)
	var arc := spray_arc(f, tip, f.aim)
	var reach := tip.distance_to(at) + 80.0
	var r := SPRAY_R * maxf(1.0, f.size)
	var pts := PackedVector2Array()
	for p in arc:
		if p.distance_to(tip) > 30.0 and p.distance_to(tip) < reach:
			pts.append(p)
	if pts.is_empty():
		return true
	var put_out := false
	for z: Dictionary in f.world.fires:
		for p in pts:
			if (z.p as Vector2).distance_to(p) < float(z.r) + r:
				z.t = float(z.t) - 1.2
				put_out = true
				break
	for o in f.world.fighters():
		if o == f or o.puppet:
			continue
		var oc: Vector2 = o.center()
		for p in pts:
			if oc.distance_to(p) < r + o.radius() * 0.6:
				if o.burning > 0.0:
					put_out = true
				o.wet = 1.0
				if o.burning > 0.0:
					o.burning = 0.0
					o._steam()
				break
	for t in f.world.all_things():
		if t is Toy and not t.freeze and not t.extra.has("held_by"):
			for p in pts:
				if t.global_position.distance_to(p) < r + t.bound_radius():
					t.wet = 1.0
					t.linear_velocity += Vector2.from_angle(f.aim) * 60.0 * clampf(1.5 / maxf(0.1, t.mass), 0.1, 1.0)
					break
		elif t is Wiggly:
			for p in pts:
				if t.com.distance_to(p) < r + t.radius():
					t.wet = 1.0
					break
	var land: Vector2 = pts[pts.size() - 1]
	if put_out or randf() < 0.3:
		f.world.fx_event("beast", {"k": "splash", "p": land, "out": put_out})
	return true


# ------------------------------------------------------------ 🦕 whip
## A beast attacking (FighterAI.attack): a stegosaurus turns its back on what
## it's after and whips its tail at it; an elephant, half the time, grabs it
## with its trunk instead of stomping (true: no stomp).
static func attacking(f: Fighter) -> bool:
	if f.puppet:
		return false
	if f.type == "elephant" and f.player_id < 0 and f.state == "stand" and is_instance_valid(f.target) and f.target is Fighter \
			and f.world.vision_time >= float(f.get_meta("trunk_at", -99.0)) and randf() < 0.5:
		var o: Fighter = f.target
		if o.center().distance_to(trunk_point(f, 0.0)) < 75.0 * f.size + o.radius() * 0.5 and _trunk_ok(f, o):
			return _trunk_grab(f, o)
	if String(f.def.get("attack", "")) != "tail":
		return false
	if f.target != null and is_instance_valid(f.target) and f.player_id < 0:
		var dx: float = f.target.center().x - f.center().x
		if absf(dx) > 4.0:
			f.facing = -signf(dx)
	if f.state == "stand" and is_instance_valid(f.body):
		_start(f, {"job": "whip", "hit": {}})
	return false


## How far into its tail whip a standing stegosaurus is (0..1; -1: not whipping),
## from its swing (so a friend's copy whips too).
static func whip_k(f) -> float:
	if String(f.def.get("attack", "")) != "tail" or f.swing <= 0.0:
		return -1.0
	return clampf(1.0 - f.swing / maxf(0.01, f._swing_time()), 0.0, 1.0)


## The tail's two bends `k` (0..1) through a whip (from rest, facing right):
## down and under, then up and over hard, and wobbling back.
static func whip_curve(k: float) -> Array:
	var a1 := _a1_at(k)
	var a0 := _a1_at(maxf(0.0, k - 0.08))
	return [a1, clampf((a0 - a1) * 0.8, -1.0, 1.0)]


static func _a1_at(k: float) -> float:
	if k < 0.22:
		return -0.9 * smoothstep(0.0, 1.0, k / 0.22)   # (down low, to scoop up what's on the ground)
	if k < 0.45:
		return lerpf(-0.9, 1.15, smoothstep(0.0, 1.0, (k - 0.22) / 0.23))
	var u := (k - 0.45) / 0.55
	return 1.15 * exp(-3.5 * u) * cos(6.0 * u)


## The tail's bends now (an awake ragdoll's tail whip: see BeastParts.targets), or [].
static func whip_angles(f) -> Array:
	if String(f.beast_job.get("job", "")) != "whip" or f.state == "stand":
		return []
	return whip_curve(clampf(float(f.beast_job.get("t", 0.0)) / WHIP_T, 0.0, 1.0))


## A standing stegosaurus's tail, whipping (`k`): [base, joint, tip] in the world.
static func tail_points(f: Fighter, k: float) -> Array:
	var tb := BeastParts.bone(f, "tail")
	var t2 := BeastParts.bone(f, "tail2")
	if tb.is_empty():
		return []
	var w := whip_curve(k)
	var base: Vector2 = tb[2]
	var l1 := (tb[3] as Vector2).distance_to(base)
	var a1 := float(tb[8]) + float(w[0])
	var joint := base + Vector2(0, l1).rotated(a1)
	var tip := joint
	if not t2.is_empty():
		var l2 := (t2[3] as Vector2).distance_to(t2[2])
		tip = joint + Vector2(0, l2).rotated(a1 + float(t2[9]) + float(w[1]))
	return [spot(f, base), spot(f, joint), spot(f, tip)]


static func _whip(f: Fighter, dt: float) -> bool:
	var j := f.beast_job
	f.move = 0.0
	var k := whip_k(f)
	if k < 0.0 or float(j.t) > WHIP_T + 0.2:
		f.beast_job = {}
		return false
	if k < 0.2 or k > 0.7:
		return true
	# the tail sweeps round: what it meets gets batted away
	var now := tail_points(f, k)
	var was := tail_points(f, maxf(0.0, k - dt / maxf(0.01, f._swing_time())))
	if now.is_empty():
		return true
	var tip_v: float = ((now[2] as Vector2) - (was[2] as Vector2)).length() / maxf(dt, 0.001)
	var speed := clampf(tip_v * 0.8, 600.0, BAT)
	var hit: Dictionary = j.hit
	var c := f.center()
	var up: Vector2 = -f.world.gravity_dir() if f.world.gravity_dir() != Vector2.ZERO else Vector2.UP
	var tw := maxf(14.0, float(f.def.body.y) * f.size * 0.2)
	for t in f.world.all_things():
		if hit.has(t.uid):
			continue
		var at: Vector2
		var r: float
		if t is Toy:
			if t.freeze or t.extra.has("held_by") or t.extra.has("mouth"):
				continue
			at = t.global_position
			r = t.bound_radius()
		elif t is Wiggly:
			at = t.com
			r = t.radius()
		else:
			continue
		if at.distance_to(c) > 400.0 * f.size:
			continue
		var near := false
		for i in 2:
			var q := Geometry2D.get_closest_point_to_segment(at, now[i], now[i + 1])
			if q.distance_to(at) < r + tw:
				near = true
				break
		if not near:
			continue
		hit[t.uid] = true
		var away := Vector2(signf(at.x - c.x) if absf(at.x - c.x) > 1.0 else -f.facing, 0.0)
		var v := (away * 0.85 + up * 0.55).normalized() * speed
		if t is Toy:
			t.linear_velocity = v * clampf(3.0 / maxf(0.1, t.mass), 0.35, 1.0) + t.linear_velocity * 0.2
			t.angular_velocity = randf_range(-12.0, 12.0)
			if t.def.has("breaks"):
				ToyLogic.impact(f.world, t, null, 9999.0, t.global_position)
		else:
			t.add_velocity(v * 0.8)
		f.world.fx_event("beast", {"k": "bat", "p": at})
	return true


## An awake stegosaurus (dangling, getting up) lashes its tail now and then,
## with a muscle stronger than its others (FighterRig.step: before the joints'
## own springs in Fighter._solve_limits, which leave the tail to this).
static func rig_step(f: Fighter, dt: float) -> void:
	if String(f.def.get("attack", "")) != "tail" or not f.parts.has("tail"):
		return
	var job := String(f.beast_job.get("job", ""))
	if job == "":
		if f.rig_mode == "dangle" and f.alive():
			f.beast_t -= dt
			if f.beast_t <= 0.0:
				f.beast_t = randf_range(0.9, 1.5)
				f.beast_job = {"job": "whip", "t": 0.0, "body": 0}
				f._tgt_at = -100
		return
	if job != "whip":
		return
	f.beast_job.t = float(f.beast_job.get("t", 0.0)) + dt
	if float(f.beast_job.t) > WHIP_T:
		f.beast_job = {}
		f._tgt_at = -100
		return
	var w := whip_angles(f)
	var rest := BeastParts.rest_bends(f)
	var kp := WHIP_FIRM * WHIP_FIRM * dt
	var kv := 2.0 * 0.6 * WHIP_FIRM * dt + WHIP_FIRM * WHIP_FIRM * dt * dt
	var most := WHIP_STRONG * dt
	for i in 2:
		var cn := "tail" if i == 0 else "tail2"
		var pn := "torso" if i == 0 else "tail"
		var a = f.parts.get(pn)
		var b = f.parts.get(cn)
		if a == null or b == null or not is_instance_valid(a) or not is_instance_valid(b):
			continue
		var sa := PhysicsServer2D.body_get_direct_state(a.get_rid())
		var sb := PhysicsServer2D.body_get_direct_state(b.get_rid())
		if sa == null or sb == null or sa.inverse_inertia + sb.inverse_inertia <= 0.0:
			continue
		var tg := (float(rest.get(cn, 0.0)) + float(w[i])) * f.facing
		var e := wrapf(wrapf(b.rotation - a.rotation, -PI, PI) - tg, -PI, PI)
		var wrel := sb.angular_velocity - sa.angular_velocity
		var dw := clampf(-(kp * e + wrel * kv) / (1.0 + kv) * f.muscle, -most, most)
		var mi := dw / (sa.inverse_inertia + sb.inverse_inertia)
		sa.angular_velocity -= mi * sa.inverse_inertia
		sb.angular_velocity += mi * sb.inverse_inertia


# ------------------------------------------------------------ 🦕 the saddle
## Where the saddle is on a standing beast, in the world.
static func saddle_point(f: Fighter) -> Vector2:
	return spot(f, BeastParts.saddle_spot(f))


## The saddled beast whose saddle is by `p`, or null.
static func saddle_near(world, p: Vector2, r := SEAT_R):
	for o in world.fighters():
		if o.beast and BeastParts.has_saddle(o) and o.state == "stand" and not o.puppet and is_instance_valid(o.body):
			var sp := saddle_point(o)
			var d := p - sp
			if absf(d.x) < r * o.size and d.y > -r * 2.5 * o.size and d.y < r * 0.6 * o.size:
				return o
	return null


## Let go of (WorldCommands.grab_end): someone dropped onto a saddle sits in it.
static func dropped(world, t) -> void:
	if world.puppet:
		return
	if t is Fighter:
		if t.beast or not t.alive() or t.puppet:
			return
		var b = saddle_near(world, t.center())
		if b == null:
			return
		if t.state != "stand":
			t.stand_up()
		if t.state == "stand":
			seat(b, t)
	elif t is Wiggly:
		var b = saddle_near(world, t.com, SEAT_R + t.radius())
		if b != null:
			seat(b, t)


## `rider` (a fighter or a Wiggly) sits in beast `b`'s saddle.
static func seat(b: Fighter, rider) -> void:
	var riders: Array = b.get_meta("riders", [])
	if riders.has(rider.uid):
		return
	for o in b.world.fighters():
		# (one rider at a time in the saddle)
		if o.seat == b.uid and o != rider:
			o.seat = 0
	if rider is Fighter:
		rider.seat = b.uid
		rider.move = 0.0
	else:
		riders.append(rider.uid)
	b.set_meta("riders", riders)
	b.world.fx_event("beast", {"k": "saddle", "p": saddle_point(b)})


## A brachiosaurus now and then: someone lying in its saddle (slid down its
## neck, say) sits up in it.
static func _check_saddle(f: Fighter) -> void:
	var sp := saddle_point(f)
	for o in f.world.fighters():
		if o.beast or o.puppet or not o.alive() or o.state != "ragdoll" or not o.held_by.is_empty() or o.seat != 0:
			continue
		var tor = o.parts.get("torso")
		if tor == null or not is_instance_valid(tor):
			continue
		if o.center().distance_to(sp) < SEAT_R * 1.6 * f.size and (tor.linear_velocity as Vector2).length() < 160.0 \
				and not FighterRig.held_down(o):
			o.stand_up()
			if o.state == "stand":
				seat(f, o)
				return


## A rider in a saddle (Fighter._locomote, every step it's standing): it
## goes where the saddle goes. False (and off it gets) once it can't ride.
static func ride(r: Fighter, _dt: float) -> bool:
	var b = r.world.things.get(r.seat)
	if not (b is Fighter) or b.state != "stand" or not is_instance_valid(b.body) or not b.alive() \
			or not r.held_by.is_empty() or r.state != "stand" or not is_instance_valid(r.body):
		r.seat = 0
		return false
	var want: Vector2 = saddle_point(b) - Vector2(0, r.half_size().y)
	var err: Vector2 = want - r.body.global_position
	if err.length() > 160.0 * maxf(1.0, b.size):
		r.seat = 0   # (pulled off it)
		return false
	r.body.linear_velocity = (b.body.linear_velocity + err * 20.0).limit_length(2000.0)
	r.move = 0.0
	if r.player_id < 0 and r.target == null:
		r.facing = b.facing
	return true


## Wigglies sitting in a saddle go along with it.
static func _carry_riders(f: Fighter, dt: float) -> void:
	var riders: Array = f.get_meta("riders", [])
	var keep: Array = []
	var sp := saddle_point(f)
	for u in riders:
		var w = f.world.things.get(u)
		if not (w is Wiggly) or w.points.is_empty() or not w.grabbed_by.is_empty() or w.frozen_t > 0.0:
			continue
		var want: Vector2 = sp - Vector2(0, w.radius() * 0.9)
		var err: Vector2 = want - w.com
		if err.length() > 140.0 * f.size + w.radius():
			continue   # (it hopped off)
		var dv: Vector2 = (f.body.linear_velocity + err * 6.0) - w.com_vel
		w.add_velocity(dv * minf(1.0, dt * 10.0))
		keep.append(u)
	if keep.is_empty():
		f.remove_meta("riders")
	else:
		f.set_meta("riders", keep)
