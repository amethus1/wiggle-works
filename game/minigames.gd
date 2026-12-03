class_name MiniGames
## 🏆 Drop-in mini-games for the playground: ⚽ Soccer Goals (and the
## scoreboard sign they put up), the 🏀 Basketball Hoop, 🏁 Race Flags (a
## stopwatch, or the 📏 Launch Meter) and 🎳 Bowling Pins.
##
## Hooked in like ToyKit's gadgets: ToyLogic hands these toys over (on_spawn,
## step, use, on_remove), ToyKit passes on their pills (options, set_option),
## saves (save_state, load_state, renumbered) and Wi-Fi looks (net_state,
## apply_net), and MiniArt draws them and their cheers ("game" effects).
##
## Only balls score (any toy from the Balls tab, or the 🏀 Basketball). A goal,
## hoop or flag looks around itself with one small physics query: every few
## steps while nothing is near, every step while something is. A game nobody
## is playing costs next to nothing, and with none put down, nothing at all.
## Goals, the hoop, the flags and the pinsetter are see-through to everything
## (like Portals); a goal's roof and back net and the hoop's backboard and rim
## are solid for balls only (_bump), so a ball can't sneak in from behind.
##
## Scores live in the toys' `extra` and show on them as little signs (MiniArt):
## the scoreboard keeps each team's goals, the hoop its baskets and streak,
## the finish flag the last and best times, the start flag the Launch Meter's
## numbers, the pinsetter the bowling score. save_state keeps them (plain
## values only, so a 📦 build with a game in it still checks out), and so they
## undo, load and show on a friend's screen like any gadget's settings.

const IDS := {"soccer_goal": true, "scoreboard": true, "hoop": true, "race_start": true, "race_finish": true, "bowling_set": true}
## Setting kinds of their pills (ToyKit has its own: none the same).
const KINDS := {"side": true, "mid": true, "race": true, "reset": true, "pins": true}
const SIDES := ["red", "blue", "green", "yellow"]
const OPPONENT := {"red": "blue", "blue": "red", "green": "yellow", "yellow": "green"}
const SIDE_EMOJI := {"red": "🔴", "blue": "🔵", "green": "🟢", "yellow": "🟡"}
const MARGIN := 120.0          # px around a goal or hoop where balls are watched
const IDLE_EVERY := 4          # steps between looks while nothing is near
const BAR := 8.0               # a goal's roof (crossbar) and...
const NET := 6.0               # ...back net: how thick (solid for balls)
const BACK_WAIT := 1.4         # s after a goal before the ball goes back to the middle
const FLASH := 1.4             # s a sign lights up after a score
const BOARD_REACH := 3000.0    # px: a goal's scoreboard is the nearest one this close
const BOARD_UP := 190.0        # px a new scoreboard floats above the goals
# the hoop (toy units, its front is +x, its middle is 0, 0: w 120, h 300)
const RIM_DOWN := 70.0         # the rim is this far down from its top...
const RIM_W := 76.0            # ...this wide, out from the backboard
const BOARD_T := 12.0          # the backboard: this thick...
const BOARD_H := 96.0          # ...and this tall
const RIM_R := 4.0
const UNDER_FOR := 4.0         # s a ball that went up through the rim doesn't count coming back down
# the race flags
const GATE_H := 420.0          # px up from a flag's foot that crossing its line counts
const GATE_W := 120.0          # px each side of the line we look (wide: a fast kart is seen before it's across)
const RACE_LEN := 700.0        # px from a new start flag to its finish flag
const MOST_RUNS := 12          # clocks running at once on one start flag
const MOST_FLIGHTS := 6        # things the Launch Meter follows at once
const LAUNCH_FAST := 250.0     # px/s: slower than this across the line isn't a launch
const PX_PER_M := 100.0        # 📏 100 px is a meter
const WHO_MOST := 20           # letters of who finished, on the finish flag's sign
# bowling
const PINS := 10
const PIN_H := 40.0
const PIN_OFF := 34.0          # px from the pinsetter to the first pin
const PIN_GAP := 40.0          # px between pins
const SETTLE := 0.8            # s of every pin keeping still: the roll is over
const RESET_WAIT := 2.4        # s after a roll before the pins are set up again
const ROLL_MOST := 8.0         # s: a roll is counted by then, still or not

static var looks := 0          # physics queries made so far (the tests check a game left alone barely looks)


static func _frame() -> int:
	return Engine.get_physics_frames()


## A ball: anything from the Balls tab, or the 🏀 Basketball.
static func is_ball(t: Toy) -> bool:
	return String(t.def.get("cat", "")) == "Balls" or bool(t.def.get("ball", false))


static func side(t: Toy) -> String:
	return String(t.extra.get("side", "red"))


## `p` in toy `t`'s own frame (its front is +x, whichever way it faces).
static func _local(t: Toy, p: Vector2) -> Vector2:
	var l := (p - t.global_position).rotated(-t.rotation)
	l.x *= t.facing
	return l


static func _to_world(t: Toy, l: Vector2) -> Vector2:
	return t.global_position + Vector2(l.x * t.facing, l.y).rotated(t.rotation)


static func _dir(t: Toy, d: Vector2) -> Vector2:
	return Vector2(d.x * t.facing, d.y).rotated(t.rotation)


## The toy's look changed: Toy._process redraws it (and a friend sees it).
static func _mark(t: Toy) -> void:
	t.extra.art = net_state(t)


static func _count_down(t: Toy, key: String, dt: float) -> void:
	if not t.extra.has(key):
		return
	var left := float(t.extra[key]) - dt
	if left <= 0.0:
		t.extra.erase(key)
		_mark(t)
	else:
		t.extra[key] = left


## The balls within `size` of local point `c` of `t`.
static func _balls_near(world: World, t: Toy, c: Vector2, size: Vector2) -> Array:
	var out: Array = []
	looks += 1
	for h: Dictionary in ToyKit._in_box(world, _to_world(t, c), size, t.rotation, 16, [t.get_rid()], Toy.LAYER_TOYS):
		var o: Variant = ToyKit._owner(world, h.collider)
		if o is Toy and is_ball(o) and not (o as Toy).freeze and not out.has(o):
			out.append(o)
	return out


## A ball overlapping box `box` (in `t`'s own frame) is pushed out of it and
## bounces off (`e`: how bouncy). True if it hit it moving in.
static func _bump(t: Toy, ball: Toy, box: Rect2, e: float) -> bool:
	var r := ball.bound_radius()
	var l := _local(t, ball.global_position)
	var q := Vector2(clampf(l.x, box.position.x, box.end.x), clampf(l.y, box.position.y, box.end.y))
	var d := l - q
	var n := Vector2.ZERO
	var push := 0.0
	if d.length_squared() > 0.0001:
		var dist := d.length()
		if dist >= r:
			return false
		n = d / dist
		push = r - dist
	else:
		# its middle is inside: out of the nearest side
		var outs := [l.x - box.position.x, box.end.x - l.x, l.y - box.position.y, box.end.y - l.y]
		var dirs := [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]
		var best := 0
		for i in 4:
			if float(outs[i]) < float(outs[best]):
				best = i
		n = dirs[best]
		push = float(outs[best]) + r
	return _push_out(t, ball, n, push, e)


## The same round a point (the hoop's rim): a ball touching it bounces off.
static func _bump_point(t: Toy, ball: Toy, at: Vector2, rad: float, e: float) -> bool:
	var l := _local(t, ball.global_position)
	var d := l - at
	var reach := ball.bound_radius() + rad
	if d.length_squared() >= reach * reach or d.length_squared() < 0.0001:
		return false
	var dist := d.length()
	return _push_out(t, ball, d / dist, reach - dist, e)


static func _push_out(t: Toy, ball: Toy, n_local: Vector2, push: float, e: float) -> bool:
	var n := _dir(t, n_local)
	ball.global_position += n * push
	var v := ball.linear_velocity - t.linear_velocity
	var vn := v.dot(n)
	if vn < 0.0:
		ball.linear_velocity -= n * vn * (1.0 + e)
		return -vn > 60.0
	return false


# ------------------------------------------------------------ spawning
static func on_spawn(world: World, t: Toy) -> void:
	# see-through: only the ground holds them up (balls get _bump instead)
	t.collision_layer = 0
	t.collision_mask = Toy.LAYER_GROUND
	match t.id:
		"soccer_goal":
			t.extra.side = _free_side(world, t)
			t.extra.mid = true
		"race_start":
			t.extra.mode = "race"
		"scoreboard":
			t.gravity_scale = 0.0     # (it floats, like a portal)
			t.linear_damp = 6.0
			t.angular_damp = 6.0
	# at the back: drawn behind the game, and a ball in a goal is the one clicked
	var p := t.get_parent()
	if p:
		p.move_child(t, 0)
	_mark(t)


## Taken away: race flags go as a pair, the pins with their pinsetter.
static func on_remove(world: World, t: Toy) -> void:
	if world.puppet:
		return
	match t.id:
		"race_start", "race_finish":
			var o: Variant = world.things.get(int(t.extra.get("pair", 0)))
			if o is Toy and int((o as Toy).extra.get("pair", 0)) == t.uid:
				(o as Toy).extra.pair = 0
				world.remove((o as Toy).uid, true)
		"bowling_set":
			for u: Variant in t.extra.get("made", []):
				var p: Variant = world.things.get(int(u))
				if p is Toy and (p as Toy).id == "bowling_pin":
					world.remove(int(u), false)


## A new goal's colour: the first one nobody has yet.
static func _free_side(world: World, t: Toy) -> String:
	var used := {}
	for o: Toy in world.toys():
		if o != t and o.id == "soccer_goal":
			used[side(o)] = true
	for s: String in SIDES:
		if not used.has(s):
			return s
	return "red"


# ------------------------------------------------------------ every step
static func step(world: World, t: Toy, dt: float) -> void:
	if world.things.get(t.uid) != t:
		return
	_count_down(t, "flash", dt)
	match t.id:
		"soccer_goal":
			_goal(world, t, dt)
		"scoreboard":
			if t.bubble_t <= 0.0 and t.gravity_scale != 0.0:
				t.gravity_scale = 0.0
			if (_frame() + t.uid) % 60 == 0 or not t.extra.has("teams"):
				_board_teams(world, t)
		"hoop":
			_hoop(world, t)
		"race_start":
			_start(world, t, dt)
		"race_finish":
			_finish(world, t)
		"bowling_set":
			_bowling(world, t, dt)


## Use (F, the ⚡ button): a scoreboard starts over, a pinsetter sets up.
static func use(world: World, t: Toy) -> void:
	match t.id:
		"scoreboard":
			set_option(t, "reset", "go")
			world.fx_event("click", {"p": t.global_position, "on": true})
		"bowling_set":
			set_option(t, "pins", "go")


# ------------------------------------------------------------ ⚽ soccer
static func _goal(world: World, t: Toy, dt: float) -> void:
	if not t.extra.has("set"):
		_set_up_goal(world, t)
	if t.extra.has("back"):
		_back_to_middle(world, t, dt)
	var s := t.size_scale
	var hw := t.w * 0.5 * s
	var hh := t.h * 0.5 * s
	var seen: Dictionary = t.extra.get("seen", {})
	if seen.is_empty() and (_frame() + t.uid) % IDLE_EVERY != 0:
		return   # (nothing near: a look every few steps)
	var balls := _balls_near(world, t, Vector2.ZERO, Vector2(hw, hh) * 2.0 + Vector2(MARGIN, MARGIN) * 2.0)
	if balls.is_empty():
		if not seen.is_empty():
			t.extra.seen = {}
			t.extra.got = {}
		return
	var now := {}
	var got: Dictionary = t.extra.get("got", {})
	var roof := Rect2(-hw, -hh, hw * 2.0, BAR * s)
	var back := Rect2(-hw, -hh, NET * s, hh * 2.0)
	for ball: Toy in balls:
		var r := ball.bound_radius()
		# the roof and the back net are solid (a ball from behind bounces off)
		if _bump(t, ball, roof, 0.5) or _bump(t, ball, back, 0.15):
			world.fx_event("thud", {"p": ball.global_position, "v": 260.0})
		var l := _local(t, ball.global_position)
		now[ball.uid] = l
		if l.x > -hw and l.x < hw and l.y > -hh and l.y < hh:
			ball.linear_velocity *= 0.985     # (the net catches it)
		if l.x > hw + r:
			got.erase(ball.uid)            # (back out in front: it can score again)
		var was: Variant = seen.get(ball.uid)
		if was is Vector2 and (was as Vector2).x > hw and l.x <= hw and l.y > -hh + BAR * s and l.y < hh + r \
				and not got.has(ball.uid):
			got[ball.uid] = true
			_score_goal(world, t, ball)
	for u: Variant in got.keys():
		if not now.has(u):
			got.erase(u)
	t.extra.seen = now
	t.extra.got = got


## Just put down: its mouth toward the other goal (or the middle of the
## world), and a scoreboard up above (the one the first goal put up moves to
## the middle once there are two).
static func _set_up_goal(world: World, t: Toy) -> void:
	t.extra.set = true
	var other := _other_goal(world, t)
	var aim_x: float = other.global_position.x if other else world.view_rect.get_center().x
	var want := 1.0 if aim_x >= t.global_position.x else -1.0
	if t.facing != want:
		t.set_facing(want)
	var sb := _board_for(world, t, false)
	if sb == null:
		sb = world.spawn_toy("scoreboard", _board_spot(t, other))
		if sb:
			sb.extra.auto = other == null
	elif bool(sb.extra.get("auto", false)) and other:
		sb.global_position = _board_spot(t, other)
		sb.linear_velocity = Vector2.ZERO
		sb.extra.erase("auto")
	if sb:
		_board_teams(world, sb)
	_mark(t)


static func _board_spot(t: Toy, other: Toy) -> Vector2:
	var top := t.global_position.y - t.h * 0.5 * t.size_scale
	if other == null:
		return Vector2(t.global_position.x, top - BOARD_UP)
	top = minf(top, other.global_position.y - other.h * 0.5 * other.size_scale)
	return Vector2((t.global_position.x + other.global_position.x) * 0.5, top - BOARD_UP)


static func _other_goal(world: World, t: Toy) -> Toy:
	var best: Toy = null
	var bd := INF
	for o: Toy in world.toys():
		if o != t and o.id == "soccer_goal" and not o.puppet:
			var d := o.global_position.distance_squared_to(t.global_position)
			if d < bd:
				bd = d
				best = o
	return best


## The nearest scoreboard (a new one if there's none and `make`).
static func _board_for(world: World, t: Toy, make: bool) -> Toy:
	var best: Toy = null
	var bd := BOARD_REACH * BOARD_REACH
	for o: Toy in world.toys():
		if o.id == "scoreboard":
			var d := o.global_position.distance_squared_to(t.global_position)
			if d < bd:
				bd = d
				best = o
	if best == null and make:
		best = world.spawn_toy("scoreboard", _board_spot(t, _other_goal(world, t)))
	return best


## Who a ball in goal `g` is a point for: the team of the nearest goal of
## another colour (the team at the other end), or its usual rival.
static func scorer(world: World, g: Toy) -> String:
	var mine := side(g)
	var best := ""
	var bd := INF
	for o: Toy in world.toys():
		if o != g and o.id == "soccer_goal" and side(o) != mine:
			var d := o.global_position.distance_squared_to(g.global_position)
			if d < bd:
				bd = d
				best = side(o)
	return best if best != "" else String(OPPONENT.get(mine, "blue"))


static func _score_goal(world: World, t: Toy, ball: Toy) -> void:
	var who := scorer(world, t)
	var sb := _board_for(world, t, true)
	var pts := 1
	if sb:
		var score: Dictionary = sb.extra.get("score", {})
		pts = int(score.get(who, 0)) + 1
		score[who] = pts
		sb.extra.score = score
		sb.extra.hot = who
		sb.extra.flash = FLASH
		_board_teams(world, sb)
	t.extra.flash = FLASH
	_mark(t)
	var mouth := _to_world(t, Vector2(t.w * 0.5 * t.size_scale, 0.0))
	world.fx_event("game", {"k": "goal", "p": mouth, "team": who, "n": pts})
	if bool(t.extra.get("mid", true)):
		t.extra.back = [ball.uid, BACK_WAIT]


## ↩️ After a goal: the ball back to the middle of the pitch, dropped in.
static func _back_to_middle(world: World, t: Toy, dt: float) -> void:
	var b: Array = t.extra.back
	var left := float(b[1]) - dt
	if left > 0.0:
		b[1] = left
		return
	t.extra.erase("back")
	var ball: Variant = world.things.get(int(b[0]))
	if not (ball is Toy) or (ball as Toy).freeze or ToyKit._held(world, (ball as Toy).uid) or (ball as Toy).extra.has("held_by"):
		return
	var bt := ball as Toy
	var at := middle(world, t)
	world.fx_event("poof", {"p": bt.global_position})
	bt.global_position = world.lift_out_of_ground(at, bt.bound_radius())
	bt.linear_velocity = Vector2.ZERO
	bt.angular_velocity = 0.0
	world.fx_event("game", {"k": "kickoff", "p": bt.global_position})


## The middle of the pitch: halfway to the goal at the other end, a little
## up (or in front of a goal on its own).
static func middle(world: World, t: Toy) -> Vector2:
	var other := _other_goal(world, t)
	var up := t.h * 0.5 * t.size_scale + 60.0
	if other == null:
		return t.global_position + _dir(t, Vector2.RIGHT) * 420.0 + Vector2(0, -up)
	return (t.global_position + other.global_position) * 0.5 + Vector2(0, -up)


## The teams the scoreboard shows: those of its goals, left to right (and
## anyone else with goals).
static func _board_teams(world: World, sb: Toy) -> void:
	var goals: Array = []
	for o: Toy in world.toys():
		if o.id == "soccer_goal" and o.global_position.distance_to(sb.global_position) < BOARD_REACH:
			goals.append(o)
	goals.sort_custom(func(a: Toy, b: Toy) -> bool: return a.global_position.x < b.global_position.x)
	var teams: Array = []
	for g: Toy in goals:
		if not teams.has(side(g)):
			teams.append(side(g))
	var score: Dictionary = sb.extra.get("score", {})
	for k: Variant in score:
		if int(score[k]) > 0 and not teams.has(String(k)):
			teams.append(String(k))
	if teams.size() > 4:
		teams.resize(4)
	if teams != sb.extra.get("teams", []):
		sb.extra.teams = teams
		_mark(sb)


# ------------------------------------------------------------ 🏀 the hoop
static func _hoop(world: World, t: Toy) -> void:
	var s := t.size_scale
	var hw := t.w * 0.5 * s
	var hh := t.h * 0.5 * s
	var rim_y := -hh + RIM_DOWN * s
	var x0 := -hw + BOARD_T * s           # the rim, from the backboard...
	var x1 := x0 + RIM_W * s              # ...out to its front edge
	var seen: Dictionary = t.extra.get("seen", {})
	var c := Vector2((x0 - hw) * 0.5 + (x1 - x0) * 0.5, rim_y - 100.0 * s)
	var size := Vector2(x1 + hw + MARGIN * 2.0, 320.0 * s)
	if seen.is_empty() and (_frame() + t.uid) % IDLE_EVERY != 0:
		return
	var balls := _balls_near(world, t, c, size)
	var under: Dictionary = t.extra.get("under", {})
	for u: Variant in under.keys():
		if world.vision_time - float(under[u]) > UNDER_FOR:
			under.erase(u)
	if balls.is_empty():
		if not seen.is_empty():
			t.extra.seen = {}
		return
	var now := {}
	var board := Rect2(-hw, -hh, BOARD_T * s, BOARD_H * s)
	for ball: Toy in balls:
		if _bump(t, ball, board, 0.6):
			world.fx_event("thud", {"p": ball.global_position, "v": 300.0})
		if _bump_point(t, ball, Vector2(x1, rim_y), RIM_R * s, 0.5):
			world.fx_event("clink", {"p": ball.global_position, "v": 300.0})
		var l := _local(t, ball.global_position)
		now[ball.uid] = l
		if l.x > x0 and l.x < x1 and l.y > rim_y and l.y < rim_y + 40.0 * s:
			ball.linear_velocity *= 0.93      # (through the net: swish)
		if l.y > rim_y + 80.0 * s:
			under.erase(ball.uid)
		var was: Variant = seen.get(ball.uid)
		if not (was is Vector2):
			continue
		var p0 := was as Vector2
		if p0.y < rim_y and l.y >= rim_y:
			# down past the rim: through it is a basket, beside it a miss
			var k := (rim_y - p0.y) / maxf(0.001, l.y - p0.y)
			var xc := lerpf(p0.x, l.x, k)
			if xc > x0 and xc < x1:
				if not under.has(ball.uid):
					_basket(world, t)
			elif xc > x0 - 40.0 * s and xc < x1 + 60.0 * s:
				_miss(world, t)
		elif p0.y >= rim_y and l.y < rim_y:
			var k := (rim_y - p0.y) / minf(-0.001, l.y - p0.y)
			var xc := lerpf(p0.x, l.x, k)
			if xc > x0 and xc < x1:
				under[ball.uid] = world.vision_time    # up through it from below: coming back down isn't a basket
	t.extra.seen = now
	t.extra.under = under


static func _basket(world: World, t: Toy) -> void:
	var n := int(t.extra.get("n", 0)) + 1
	var streak := int(t.extra.get("streak", 0)) + 1
	t.extra.n = n
	t.extra.streak = streak
	t.extra.best = maxi(int(t.extra.get("best", 0)), streak)
	t.extra.flash = FLASH
	_mark(t)
	var s := t.size_scale
	var rim := _to_world(t, Vector2(-t.w * 0.5 * s + (BOARD_T + RIM_W * 0.5) * s, -t.h * 0.5 * s + RIM_DOWN * s))
	world.fx_event("game", {"k": "swish", "p": rim, "n": n, "streak": streak})


static func _miss(world: World, t: Toy) -> void:
	if int(t.extra.get("streak", 0)) <= 0:
		return
	var was := int(t.extra.streak)
	t.extra.streak = 0
	_mark(t)
	var s := t.size_scale
	world.fx_event("game", {"k": "miss", "p": _to_world(t, Vector2(0, -t.h * 0.5 * s + RIM_DOWN * s)), "n": was})


# ------------------------------------------------------- 🏁 race flags
## The flag `t` makes a pair with (null if it's on its own).
static func partner(world: World, t: Toy) -> Toy:
	var o: Variant = world.things.get(int(t.extra.get("pair", 0)))
	var want := "race_finish" if t.id == "race_start" else "race_start"
	if o is Toy and (o as Toy).id == want and int((o as Toy).extra.get("pair", 0)) == t.uid:
		return o
	return null


static func pair(start: Toy, fin: Toy) -> void:
	start.extra.pair = fin.uid
	fin.extra.pair = start.uid
	start.extra.linked = true
	fin.extra.linked = true
	_mark(start)
	_mark(fin)


## Still paired? On its own, it looks for a flag of the other kind on its own
## now and then.
static func _keep_pair(world: World, t: Toy) -> Toy:
	var o := partner(world, t)
	if o == null and (_frame() + t.uid) % 60 == 0:
		var want := "race_finish" if t.id == "race_start" else "race_start"
		var bd := INF
		for c: Toy in world.toys():
			if c.id == want and not c.puppet and partner(world, c) == null:
				var d := c.global_position.distance_squared_to(t.global_position)
				if d < bd:
					bd = d
					o = c
		if o:
			if t.id == "race_start":
				pair(t, o)
			else:
				pair(o, t)
	if (o != null) != bool(t.extra.get("linked", false)):
		t.extra.linked = o != null
		_mark(t)
	return o


static func _start(world: World, t: Toy, dt: float) -> void:
	if not t.extra.has("pair"):
		_set_up_race(world, t)
	var fin := _keep_pair(world, t)
	var launch := String(t.extra.get("mode", "race")) == "launch"
	for o: Variant in _crossings(world, t, launch):
		if launch:
			_launch_begin(world, t, o)
		elif fin:
			_race_begin(world, t, o)
	if launch:
		if t.extra.has("flights"):
			_flights(world, t)
	elif t.extra.has("runs"):
		_clock(world, t)
	if t.extra.has("go"):
		_count_down(t, "go", dt)


## Just put down: it faces the middle of the world, with its finish flag a
## good way off that way.
static func _set_up_race(world: World, t: Toy) -> void:
	t.extra.pair = 0
	var dir := 1.0 if world.view_rect.get_center().x >= t.global_position.x else -1.0
	if t.facing != dir:
		t.set_facing(dir)
	var at := t.global_position + Vector2(dir * RACE_LEN * t.size_scale, -20.0)
	at.x = clampf(at.x, world.bounds.position.x + 80.0, world.bounds.end.x - 80.0)
	var fin := world.spawn_toy("race_finish", at, t.rotation, t.size_scale)
	if fin:
		fin.set_facing(dir)
		pair(t, fin)


static func _finish(world: World, t: Toy) -> void:
	var st := _keep_pair(world, t)
	var launch := st != null and String(st.extra.get("mode", "race")) == "launch"
	var crossed := _crossings(world, t, false)
	if st == null or launch or crossed.is_empty():
		return
	var runs: Dictionary = st.extra.get("runs", {})
	for o: Variant in crossed:
		var uid: int = o.uid
		if not runs.has(uid):
			continue
		var secs: float = world.vision_time - float(runs[uid])
		runs.erase(uid)
		var best := float(t.extra.get("best_t", 0.0))
		var record := best <= 0.0 or secs < best
		t.extra.last_t = secs
		t.extra.who = who_name(o)
		if record:
			t.extra.best_t = secs
		t.extra.flash = FLASH
		_mark(t)
		world.fx_event("game", {"k": "finish", "p": world._pos_of(o), "t": secs, "best": record, "who": String(t.extra.who)})
	if int(st.extra.get("lead", 0)) != 0 and not runs.has(int(st.extra.lead)):
		st.extra.erase("lead")
		st.extra.tick = -1
		_mark(st)


## What to call whoever finished (on the finish flag's sign).
static func who_name(o: Variant) -> String:
	var n := ""
	if o is Toy:
		n = String((o as Toy).def.get("name", (o as Toy).id))
	elif o is Wiggly or o is Fighter:
		n = String(o.display_name())
	n = n.replace("|", "/")
	return n.left(WHO_MOST)


## Things whose middle went across the flag's line since the last look (in
## either direction), up to GATE_H above its foot. In a race only racers
## count: Wigglies, fighters, rides and balls (`any`: any loose thing).
static func _crossings(world: World, t: Toy, any: bool) -> Array:
	var out: Array = []
	var sides: Dictionary = t.extra.get("sides", {})
	if sides.is_empty() and (_frame() + t.uid) % IDLE_EVERY != 0:
		return out
	var s := t.size_scale
	var foot := t.h * 0.5 * s
	var gh := GATE_H * s
	looks += 1
	var hits := ToyKit._in_box(world, _to_world(t, Vector2(0.0, foot - gh * 0.5)), Vector2(GATE_W * 2.0, gh), t.rotation, 48, [t.get_rid()])
	var now := {}
	for h: Dictionary in hits:
		var o: Variant = racer(world, h.collider, any)
		if o == null or now.has(o.uid):
			continue
		var x := _local(t, world._pos_of(o)).x
		var sd := 1 if x >= 0.0 else -1
		now[o.uid] = sd
		if sides.has(o.uid) and int(sides[o.uid]) != sd:
			out.append(o)
	t.extra.sides = now
	return out


## Who a body hit by a flag's look belongs to, if it races: a Wiggly, a
## fighter, a ride (its wheels count as it) or a ball.
static func racer(world: World, body: Variant, any: bool) -> Variant:
	var o: Variant = ToyKit._owner(world, body)
	if o is Toy:
		var toy := o as Toy
		if toy.parent_uid != 0:
			var p: Variant = world.things.get(toy.parent_uid)
			if not (p is Toy):
				return null
			toy = p
		if toy.freeze or toy.puppet or IDS.has(toy.id) or toy.extra.has("held_by"):
			return null
		if not any and not (is_ball(toy) or String(toy.def.get("cat", "")) == "Rides"):
			return null
		return toy
	return o


static func _race_begin(world: World, t: Toy, o: Variant) -> void:
	var runs: Dictionary = t.extra.get("runs", {})
	if not runs.has(o.uid) and runs.size() >= MOST_RUNS:
		var oldest: Variant = null
		for k: Variant in runs:
			if oldest == null or float(runs[k]) < float(runs[oldest]):
				oldest = k
		runs.erase(oldest)
	runs[o.uid] = world.vision_time
	t.extra.runs = runs
	t.extra.lead = o.uid
	t.extra.go = 0.6
	t.extra.tick = 0
	_mark(t)
	world.fx_event("game", {"k": "go", "p": _to_world(t, Vector2(0, -t.h * 0.5 * t.size_scale))})


## The start flag's sign shows the clock of whoever crossed it last, in
## tenths (a clock left running for two minutes stops).
static func _clock(world: World, t: Toy) -> void:
	var runs: Dictionary = t.extra.runs
	for k: Variant in runs.keys():
		if world.vision_time - float(runs[k]) > 120.0 or not world.things.has(int(k)):
			runs.erase(k)
	var lead := int(t.extra.get("lead", 0))
	var tick := -1
	if runs.has(lead):
		tick = int((world.vision_time - float(runs[lead])) * 10.0)
	if tick != int(t.extra.get("tick", -1)):
		t.extra.tick = tick
		_mark(t)
	if runs.is_empty():
		t.extra.erase("runs")


# ----------------------------------------------------- 📏 the Launch Meter
static func _launch_begin(world: World, t: Toy, o: Variant) -> void:
	var v := ToyKit._vel_of(o)
	if v.length() < LAUNCH_FAST:
		return
	var flights: Dictionary = t.extra.get("flights", {})
	if not flights.has(o.uid) and flights.size() >= MOST_FLIGHTS:
		return
	var p: Vector2 = world._pos_of(o)
	flights[o.uid] = {"x": p.x, "t": world.vision_time, "top": v.length(), "vy": v.y, "air": absf(v.y) > 150.0}
	t.extra.flights = flights
	t.extra.go = 0.6
	_mark(t)
	world.fx_event("game", {"k": "launch", "p": p})


## Everyone flying: their top speed, and where they come down (falling fast,
## then suddenly not: they hit the ground or something).
static func _flights(world: World, t: Toy) -> void:
	var flights: Dictionary = t.extra.flights
	for k: Variant in flights.keys():
		var o: Variant = world.things.get(int(k))
		var f: Dictionary = flights[k]
		if o == null:
			flights.erase(k)
			continue
		var v := ToyKit._vel_of(o)
		f.top = maxf(float(f.top), v.length())
		if absf(v.y) > 150.0:
			f.air = true
		var age: float = world.vision_time - float(f.t)
		var landed: bool = bool(f.air) and float(f.vy) > 120.0 and v.y < float(f.vy) * 0.35
		f.vy = v.y
		if not (landed and age > 0.1) and age < 12.0:
			continue
		flights.erase(k)
		if not bool(f.air):
			continue
		var p: Vector2 = world._pos_of(o)
		var far: float = absf(p.x - float(f.x)) / PX_PER_M
		if far < 0.3:
			continue
		var kmh: float = float(f.top) / PX_PER_M * 3.6
		var record := far > float(t.extra.get("best_far", 0.0))
		t.extra.far = snappedf(far, 0.1)
		t.extra.top = roundf(kmh)
		if record:
			t.extra.best_far = snappedf(far, 0.1)
		t.extra.flash = FLASH
		_mark(t)
		world.fx_event("game", {"k": "landed", "p": p, "m": far, "kmh": kmh, "best": record})
	if flights.is_empty():
		t.extra.erase("flights")


# ------------------------------------------------------------ 🎳 bowling
## Where pin `i` stands: in a row out in front of the pinsetter, on the ground
## at its foot.
static func pin_home(t: Toy, i: int) -> Vector2:
	var s := t.size_scale
	return _to_world(t, Vector2((t.w * 0.5 + PIN_OFF + PIN_GAP * i) * s, (t.h * 0.5 - PIN_H * 0.5) * s))


static func _pin(world: World, t: Toy, i: int) -> Toy:
	var made: Array = t.extra.get("made", [])
	if i >= made.size():
		return null
	var p: Variant = world.things.get(int(made[i]))
	return p if p is Toy and (p as Toy).id == "bowling_pin" else null


## Knocked over (or carried off, or gone).
static func pin_down(world: World, t: Toy, i: int) -> bool:
	var p := _pin(world, t, i)
	if p == null:
		return true
	if absf(wrapf(p.rotation - t.rotation, -PI, PI)) > 0.6:
		return true
	var rest: Array = t.extra.get("rest", [])
	var home: Vector2 = t.to_global(rest[i]) if i < rest.size() and rest[i] is Vector2 else pin_home(t, i)
	return p.global_position.distance_to(home) > PIN_H * 0.75 * p.size_scale


## Any of the standing pins moved (a ball's coming through).
static func _pins_stirred(world: World, t: Toy) -> bool:
	var rest: Array = t.extra.get("rest", [])
	for i: Variant in _up(t):
		var p := _pin(world, t, int(i))
		if p == null:
			return true
		if absf(wrapf(p.rotation - t.rotation, -PI, PI)) > 0.15 or p.linear_velocity.length() > 60.0:
			return true
		if int(i) < rest.size() and rest[int(i)] is Vector2 and p.global_position.distance_to(t.to_global(rest[int(i)])) > 8.0:
			return true
	return false


static func _pins_still(world: World, t: Toy) -> bool:
	for i in PINS:
		var p := _pin(world, t, i)
		if p and (p.linear_velocity.length() > 20.0 or absf(p.angular_velocity) > 1.0):
			return false
	return true


## The pins still standing when this roll began.
static func _up(t: Toy) -> Array:
	var out: Array = []
	for ch in String(t.extra.get("up", "0123456789")):
		out.append(int(ch))
	return out


static func _bowling(world: World, t: Toy, dt: float) -> void:
	if not t.extra.has("made"):
		set_up_pins(world, t, true)    # (just put down)
	var st := String(t.extra.get("st", "settle"))
	match st:
		"settle":
			# the pins just set up settle a moment: then that's where they stand
			t.extra.wt = float(t.extra.get("wt", 0.5)) - dt
			if float(t.extra.wt) <= 0.0:
				for i: Variant in _up(t):
					if _pin(world, t, int(i)) == null:
						set_up_pins(world, t, false)    # (one went missing: a new one)
						return
				var rest: Array = []
				for i in PINS:
					var p := _pin(world, t, i)
					rest.append(t.to_local(p.global_position) if p else Vector2.INF)
				t.extra.rest = rest
				t.extra.st = "ready"
		"ready":
			if (_frame() + t.uid) % IDLE_EVERY == 0 and _pins_stirred(world, t):
				t.extra.st = "roll"
				t.extra.rt = 0.0
				t.extra.calm = 0.0
				world.fx_event("game", {"k": "clatter", "p": pin_home(t, 5)})
		"roll":
			t.extra.rt = float(t.extra.get("rt", 0.0)) + dt
			if (_frame() + t.uid) % IDLE_EVERY == 0:
				t.extra.calm = (float(t.extra.get("calm", 0.0)) + dt * IDLE_EVERY) if _pins_still(world, t) else 0.0
			if float(t.extra.get("calm", 0.0)) >= SETTLE or float(t.extra.rt) > ROLL_MOST:
				_tally(world, t)
		"wait":
			t.extra.wt = float(t.extra.get("wt", 0.0)) - dt
			if float(t.extra.wt) <= 0.0:
				if String(t.extra.get("next", "full")) == "sweep":
					_sweep(world, t)
				else:
					set_up_pins(world, t, true)


## A roll is over: how many went down, a ⭐ strike or ✨ spare, and the score.
static func _tally(world: World, t: Toy) -> void:
	var down := 0
	for i: Variant in _up(t):
		if pin_down(world, t, int(i)):
			down += 1
	var roll := int(t.extra.get("roll", 1))
	var msg := ""
	t.extra.score = int(t.extra.get("score", 0)) + down
	t.extra.last = down
	if roll == 1 and down >= PINS:
		msg = "strike"
		t.extra.strikes = int(t.extra.get("strikes", 0)) + 1
		t.extra.frames = int(t.extra.get("frames", 0)) + 1
		t.extra.next = "full"
	elif roll == 1:
		t.extra.first = down
		t.extra.next = "sweep"
	else:
		if int(t.extra.get("first", 0)) + down >= PINS:
			msg = "spare"
			t.extra.spares = int(t.extra.get("spares", 0)) + 1
		t.extra.frames = int(t.extra.get("frames", 0)) + 1
		t.extra.next = "full"
	t.extra.msg = msg
	t.extra.st = "wait"
	t.extra.wt = RESET_WAIT
	t.extra.flash = RESET_WAIT
	_mark(t)
	world.fx_event("game", {"k": msg if msg != "" else "pins", "p": _to_world(t, Vector2(0, -t.h * 0.5 * t.size_scale - 30.0)), "n": down,
		"score": int(t.extra.score)})


## After a first roll that wasn't a strike: the pins that fell are cleared
## away, the rest stood up straight again, for the second roll.
static func _sweep(world: World, t: Toy) -> void:
	var up := ""
	var made: Array = t.extra.get("made", [])
	for i: Variant in _up(t):
		var k := int(i)
		if pin_down(world, t, k):
			var p := _pin(world, t, k)
			if p:
				world.remove(p.uid, true)
			if k < made.size():
				made[k] = 0
		else:
			_stand(world, t, k)
			up += str(k)
	t.extra.made = made
	t.extra.up = up
	t.extra.roll = 2
	t.extra.st = "settle"
	t.extra.wt = 0.5
	t.extra.msg = ""
	_mark(t)
	if up == "":
		set_up_pins(world, t, true)


static func _stand(world: World, t: Toy, i: int) -> void:
	var p := _pin(world, t, i)
	if p == null:
		return
	p.global_position = world.lift_out_of_ground(pin_home(t, i), PIN_H * 0.4 * p.size_scale)
	p.rotation = t.rotation
	p.linear_velocity = Vector2.ZERO
	p.angular_velocity = 0.0


## All ten pins up again, in their spots (new ones for any that went
## missing): `fresh`, a new frame (roll 1). Not fresh: just the ones standing
## for this roll.
static func set_up_pins(world: World, t: Toy, fresh: bool) -> void:
	var made: Array = t.extra.get("made", [])
	while made.size() < PINS:
		made.append(0)
	t.extra.made = made
	if fresh:
		t.extra.up = "0123456789"
		t.extra.roll = 1
	for i: Variant in _up(t):
		var p := _pin(world, t, int(i))
		if p and (ToyKit._held(world, p.uid) or p.freeze):
			continue
		if p:
			_stand(world, t, int(i))
		else:
			var np := world.spawn_toy("bowling_pin", pin_home(t, int(i)), t.rotation, t.size_scale)
			made[int(i)] = np.uid if np else 0
	t.extra.made = made
	t.extra.st = "settle"
	t.extra.wt = 0.5
	t.extra.msg = ""
	t.extra.erase("rest")
	_mark(t)
	if world.things.has(t.uid) and not world.puppet:
		world.fx_event("game", {"k": "pinset", "p": pin_home(t, 5)})


# ------------------------------------------------------------- settings
## Settings for the selection bar's pills: [kind, now, every choice] (an
## action pill has "" now: none lit).
static func options(t: Toy) -> Array:
	match t.id:
		"soccer_goal":
			return [["side", side(t), SIDES], ["mid", "on" if bool(t.extra.get("mid", true)) else "off", ["on", "off"]]]
		"scoreboard", "hoop", "race_finish":
			return [["reset", "", ["go"]]]
		"race_start":
			return [["race", String(t.extra.get("mode", "race")), ["race", "launch"]], ["reset", "", ["go"]]]
		"bowling_set":
			return [["pins", "", ["go"]], ["reset", "", ["go"]]]
	return []


static func option_text(kind: String, v: String) -> String:
	match kind:
		"side":
			return "%s %s" % [SIDE_EMOJI.get(v, "⚽"), v.capitalize()]
		"mid":
			return "↩️ Ball to middle" if v == "on" else "⚽ Ball stays"
		"race":
			return "🏁 Race" if v == "race" else "📏 Launch Meter"
		"reset":
			return "🔄 Start over"
		"pins":
			return "🎳 Set up pins"
	return v


static func option_tip(kind: String, v: String) -> String:
	match kind:
		"side":
			return "The %s team's goal: a ball in here is a point for the other team" % v.capitalize()
		"mid":
			return "After a goal the ball goes back to the middle" if v == "on" else "After a goal the ball stays in the net"
		"race":
			return "Times things from the green flag to the checkered one" if v == "race" \
				else "Shows how far things fly past the green flag, and how fast"
		"reset":
			return "Scores back to zero"
		"pins":
			return "Stands all ten pins up again"
	return ""


static func option_ok(kind: String, v: String) -> bool:
	match kind:
		"side":
			return SIDES.has(v)
		"mid":
			return v in ["on", "off"]
		"race":
			return v in ["race", "launch"]
		"reset", "pins":
			return v == "go"
	return false


## The "kit" command (a pill on the selection bar).
static func set_option(t: Toy, kind: String, v: String) -> void:
	if not option_ok(kind, v) or not options(t).any(func(o: Array) -> bool: return String(o[0]) == kind):
		return
	match kind:
		"side":
			t.extra.side = v
		"mid":
			t.extra.mid = v == "on"
		"race":
			t.extra.mode = v
			t.extra.erase("runs")
			t.extra.erase("flights")
			t.extra.tick = -1
		"reset":
			start_over(t)
		"pins":
			if t.world is World and not (t.world as World).puppet:
				set_up_pins(t.world as World, t, true)
	_mark(t)


## 🔄 Scores back to zero.
static func start_over(t: Toy) -> void:
	match t.id:
		"scoreboard":
			t.extra.score = {}
			t.extra.erase("hot")
		"hoop":
			for k in ["n", "streak", "best"]:
				t.extra.erase(k)
		"race_start":
			for k in ["far", "top", "best_far", "runs", "flights"]:
				t.extra.erase(k)
			t.extra.tick = -1
		"race_finish":
			for k in ["last_t", "who", "best_t"]:
				t.extra.erase(k)
		"bowling_set":
			for k in ["score", "last", "strikes", "spares", "frames", "first", "msg"]:
				t.extra.erase(k)
			if t.world is World and not (t.world as World).puppet:
				set_up_pins(t.world as World, t, true)
	t.extra.erase("flash")


# ------------------------------------------------------------ saving
## What a save (or undo) keeps: plain values (Blueprints._kit_ok), the pins as
## "made" and a flag's other half as "pair" (a 📦 build renumbers those).
static func save_state(t: Toy) -> Dictionary:
	var d := {}
	match t.id:
		"soccer_goal":
			d.side = side(t)
			d.mid = bool(t.extra.get("mid", true))
		"scoreboard":
			var score: Dictionary = t.extra.get("score", {})
			for k: Variant in score:
				if SIDES.has(String(k)) and int(score[k]) > 0:
					d["s_" + String(k)] = int(score[k])
		"hoop":
			d.n = int(t.extra.get("n", 0))
			d.streak = int(t.extra.get("streak", 0))
			d.best = int(t.extra.get("best", 0))
		"race_start":
			d.pair = int(t.extra.get("pair", 0))
			d.mode = String(t.extra.get("mode", "race"))
			for k in ["far", "top", "best_far"]:
				if t.extra.has(k):
					d[k] = float(t.extra[k])
		"race_finish":
			d.pair = int(t.extra.get("pair", 0))
			for k in ["last_t", "best_t"]:
				if t.extra.has(k):
					d[k] = float(t.extra[k])
			if t.extra.has("who"):
				d.who = String(t.extra.who)
		"bowling_set":
			d.made = (t.extra.get("made", []) as Array).duplicate()
			d.up = String(t.extra.get("up", "0123456789"))
			for k in ["roll", "first", "score", "last", "strikes", "spares", "frames"]:
				if t.extra.has(k):
					d[k] = int(t.extra[k])
	return d


## Puts back what save_state kept (numbers from a JSON save come back as floats).
static func load_state(_world: World, t: Toy, d: Dictionary) -> void:
	match t.id:
		"soccer_goal":
			if SIDES.has(String(d.get("side", ""))):
				t.extra.side = String(d.side)
			t.extra.mid = bool(d.get("mid", true))
			t.extra.set = true
		"scoreboard":
			var score := {}
			for s: String in SIDES:
				if d.has("s_" + s):
					score[s] = clampi(int(d["s_" + s]), 0, 9999)
			t.extra.score = score
		"hoop":
			t.extra.n = clampi(int(d.get("n", 0)), 0, 99999)
			t.extra.streak = clampi(int(d.get("streak", 0)), 0, 99999)
			t.extra.best = clampi(int(d.get("best", 0)), 0, 99999)
		"race_start":
			t.extra.pair = int(d.get("pair", 0))
			t.extra.mode = "launch" if String(d.get("mode", "race")) == "launch" else "race"
			for k in ["far", "top", "best_far"]:
				if d.has(k):
					t.extra[k] = clampf(float(d[k]), 0.0, 1.0e5)
		"race_finish":
			t.extra.pair = int(d.get("pair", 0))
			for k in ["last_t", "best_t"]:
				if d.has(k):
					t.extra[k] = clampf(float(d[k]), 0.0, 1.0e5)
			if d.has("who"):
				t.extra.who = String(d.who).left(WHO_MOST)
		"bowling_set":
			var made: Array = []
			for u: Variant in d.get("made", []):
				if made.size() < PINS:
					made.append(int(u))
			t.extra.made = made
			var up := ""
			for ch in String(d.get("up", "0123456789")):
				if ch >= "0" and ch <= "9" and not up.contains(ch):
					up += ch
			t.extra.up = up
			for k in ["roll", "first", "score", "last", "strikes", "spares", "frames"]:
				if d.has(k):
					t.extra[k] = clampi(int(d[k]), 0, 99999)
			t.extra.st = "settle"
			t.extra.wt = 0.5
	_mark(t)


## A 📦 build put down again (everything has a new number): a flag's other
## half, and the pins.
static func renumbered(t: Toy, made: Dictionary) -> void:
	match t.id:
		"race_start", "race_finish":
			var o: Variant = made.get(int(t.extra.get("pair", 0)))
			t.extra.pair = (o as Toy).uid if o is Toy else 0
			if t.id == "race_start" and not (o is Toy):
				t.extra.erase("pair")     # (copied without its finish flag: it puts down a new one)
		"bowling_set":
			var out: Array = []
			for u: Variant in t.extra.get("made", []):
				out.append((made[int(u)] as Toy).uid if made.get(int(u)) is Toy else 0)
			if out.size() < PINS or out.has(0):
				# (a build without all ten: the pins it has and new ones, all standing)
				while out.size() < PINS:
					out.append(0)
				t.extra.up = "0123456789"
				t.extra.roll = 1
			t.extra.made = out


# ------------------------------------------------------------ Wi-Fi
## What a friend's copy needs to draw it ("" for any other toy).
static func net_state(t: Toy) -> String:
	var fl := int(float(t.extra.get("flash", 0.0)) > 0.0)
	match t.id:
		"soccer_goal":
			return "%s|%d|%d" % [side(t), int(bool(t.extra.get("mid", true))), fl]
		"scoreboard":
			var score: Dictionary = t.extra.get("score", {})
			var parts: Array = []
			for k: Variant in t.extra.get("teams", []):
				parts.append("%s:%d" % [String(k), int(score.get(k, 0))])
			return "%s|%s|%d" % [",".join(parts), String(t.extra.get("hot", "")), fl]
		"hoop":
			return "%d|%d|%d" % [int(t.extra.get("n", 0)), int(t.extra.get("streak", 0)), fl]
		"race_start":
			return "%s|%d|%d|%d|%s|%s|%s" % [String(t.extra.get("mode", "race")), int(bool(t.extra.get("linked", false))),
				int(t.extra.has("go")), int(t.extra.get("tick", -1)), str(float(t.extra.get("far", -1.0))),
				str(float(t.extra.get("top", -1.0))), str(float(t.extra.get("best_far", -1.0)))]
		"race_finish":
			return "%d|%s|%s|%s|%d" % [int(bool(t.extra.get("linked", false))), str(snappedf(float(t.extra.get("last_t", -1.0)), 0.01)),
				String(t.extra.get("who", "")), str(snappedf(float(t.extra.get("best_t", -1.0)), 0.01)), fl]
		"bowling_set":
			return "%d|%d|%d|%d|%d|%s|%d" % [int(t.extra.get("score", 0)), int(t.extra.get("last", -1)), int(t.extra.get("roll", 1)),
				int(t.extra.get("strikes", 0)), int(t.extra.get("spares", 0)), String(t.extra.get("msg", "")), fl]
	return ""


## A friend's copy takes the host's net_state.
static func apply_net(t: Toy, s: String) -> void:
	var p := s.split("|")
	var at := func(i: int) -> String: return p[i] if i < p.size() else ""
	var flash := func(i: int) -> void:
		if at.call(i) == "1":
			t.extra.flash = 1.0
		else:
			t.extra.erase("flash")
	match t.id:
		"soccer_goal":
			t.extra.side = String(at.call(0)) if SIDES.has(at.call(0)) else "red"
			t.extra.mid = at.call(1) != "0"
			flash.call(2)
		"scoreboard":
			var teams: Array = []
			var score := {}
			for e: String in String(at.call(0)).split(",", false):
				var kv := e.split(":")
				if kv.size() == 2 and SIDES.has(kv[0]) and teams.size() < 4:
					teams.append(kv[0])
					score[kv[0]] = kv[1].to_int()
			t.extra.teams = teams
			t.extra.score = score
			t.extra.hot = String(at.call(1)) if SIDES.has(at.call(1)) else ""
			flash.call(2)
		"hoop":
			t.extra.n = String(at.call(0)).to_int()
			t.extra.streak = String(at.call(1)).to_int()
			flash.call(2)
		"race_start":
			t.extra.mode = "launch" if at.call(0) == "launch" else "race"
			t.extra.linked = at.call(1) == "1"
			if at.call(2) == "1":
				t.extra.go = 0.6
			else:
				t.extra.erase("go")
			t.extra.tick = String(at.call(3)).to_int() if at.call(3) != "" else -1
			for e in [["far", 4], ["top", 5], ["best_far", 6]]:
				var v := String(at.call(int(e[1]))).to_float()
				if v >= 0.0 and at.call(int(e[1])) != "":
					t.extra[e[0]] = v
				else:
					t.extra.erase(e[0])
		"race_finish":
			t.extra.linked = at.call(0) == "1"
			for e in [["last_t", 1], ["best_t", 3]]:
				var v := String(at.call(int(e[1]))).to_float()
				if v > 0.0:
					t.extra[e[0]] = v
				else:
					t.extra.erase(e[0])
			if at.call(2) != "":
				t.extra.who = String(at.call(2))
			else:
				t.extra.erase("who")
			flash.call(4)
		"bowling_set":
			t.extra.score = String(at.call(0)).to_int()
			t.extra.last = String(at.call(1)).to_int() if at.call(1) != "" else -1
			t.extra.roll = clampi(String(at.call(2)).to_int(), 1, 2)
			t.extra.strikes = String(at.call(3)).to_int()
			t.extra.spares = String(at.call(4)).to_int()
			t.extra.msg = String(at.call(5)) if at.call(5) in ["strike", "spare"] else ""
			flash.call(6)


# -------------------------------------------------------------- the look
## Drawn moving every frame right now (Art.animates): a sign lighting up.
static func animates(t: Toy) -> bool:
	return t.extra.has("flash") or t.extra.has("go") or (t.id == "race_start" and int(t.extra.get("tick", -1)) >= 0)
