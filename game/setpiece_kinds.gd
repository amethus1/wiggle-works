class_name SetpieceKinds
extends RefCounted
## Every world's 🎪 World toys (SetPiece kinds, made by Setpieces.make):
##
##   🧸 Toy Room       floor piano, jack-in-the-box
##   ❄️ Frosty Peaks   ski lift gondola, snowball pile (they grow as they roll)
##   🌼 Sunny Meadow   windmill (its sails lift things), apple trees
##   🏝️ Splash Lagoon  diving board, the current, a friendly whale geyser
##   🏰 Battle Valley  drawbridge with levers, battlements, tower catapults (all mirror-fair)
##   🧪 Acid Factory   magnet crane, crusher press, crate chute
##   🦕 Dino Valley    egg nests (tap them or warm them), tar pit
##   ☁️ Cloud Kingdom  updraft and wind lane, rainbow slide, poof clouds
##   🍭 Candy Canyon   peppermint pinwheels, gumball machine
##   🌙 Moon Garden    crater updrafts, drifting asteroid pads
##   🌋 Volcano        thermals and lava vents, obsidian stepping stones
##   📐 Blank Canvas   distance flags, speed-trap radar
##
## Moving parts follow the world toys' clock (so a friend's copy moves along
## by itself); what happens because of a player or a thing is an "sp" event
## (SetPiece.fx), which every screen hears.


static func add_all(sp: Setpieces, id: String) -> void:
	match id:
		"toyroom":
			sp.add(Piano.new(), "piano")
			sp.add(JackBox.new(), "jack")
		"frosty":
			sp.add(Gondola.new(), "lift")
			sp.add(SnowPile.new(), "snow")
		"meadow":
			sp.add(Windmill.new(), "mill")
			sp.add(AppleTrees.new(), "apples")
		"lagoon":
			sp.add(DivingBoard.new(), "board")
			sp.add(Current.new(), "current")
			sp.add(Whale.new(), "whale")
		"battle":
			sp.add(Drawbridge.new(), "bridge")
			sp.add(Battlements.new(), "merlons")
			sp.add(Catapult.new(-1.0), "cat_red")
			sp.add(Catapult.new(1.0), "cat_blue")
		"factory":
			sp.add(Crane.new(), "crane")
			sp.add(Crusher.new(), "press")
			sp.add(Chute.new(), "chute")
		"dino":
			sp.add(Nest.new(-1450.0, ["triceratops", "stego", "brachio"]), "nest_l")
			sp.add(Nest.new(1550.0, ["trex", "raptor", "raptor"]), "nest_r")
			sp.add(TarPit.new(), "tar")
		"clouds":
			sp.add(Updraft.new(Rect2(-1210, -300, 180, 1400), 1.5, 1.1, 420.0, 0.0, 0.0, 0.0, 0.0, "air"), "updraft")
			sp.add(Updraft.new(Rect2(-1210, -470, 780, 170), 1.0, 1.0, 200.0, 260.0, 0.0, 0.0, 0.0, "air"), "wind")
			sp.add(RainbowSlide.new(), "slide")
			sp.add(PoofCloud.new(Vector2(500, -40)), "poof_a")
			sp.add(PoofCloud.new(Vector2(1110, 200), -400.0), "poof_b")   # (on the right island: it throws you over to the middle one)
		"candy":
			sp.add(Gumballs.new(), "gumballs")
			sp.add(Pinwheel.new(Vector2(-900, 60), 2.2), "pin_a")
			sp.add(Pinwheel.new(Vector2(700, 20), -2.2), "pin_b")
		"moon":
			var i := 0
			for x: float in [-700.0, 150.0, 900.0]:
				sp.add(Updraft.new(Rect2(x - 100, -700, 200, 1060), 1.6, 0.6, 260.0, 0.0, 12.0, 5.0, i * 4.0, "moon"), "crater_%d" % i)
				i += 1
			sp.add(Asteroid.new(Vector2(-350, -120), 160.0, 60.0, 0.0), "rock_a")
			sp.add(Asteroid.new(Vector2(520, -200), 140.0, 70.0, PI), "rock_b")
		"volcano":
			sp.add(Updraft.new(Rect2(840, -700, 120, 640), 1.3, 0.5, 300.0, 0.0, 0.0, 0.0, 0.0, "heat"), "thermal")
			sp.add(Updraft.new(Rect2(-800, -300, 80, 640), 1.4, 0.6, 360.0, 0.0, 12.0, 6.0, 0.0, "heat"), "vent_a")
			sp.add(Updraft.new(Rect2(-480, -300, 80, 640), 1.4, 0.6, 360.0, 0.0, 12.0, 6.0, 6.0, "heat"), "vent_b")
			sp.add(ObsidianBridge.new(), "obsidian")
		"canvas":
			sp.add(DistanceFlags.new(), "flags")
			sp.add(SpeedTrap.new(), "radar")


## How many toys with this id there are (the caps on what world toys make).
static func count_toys(w: World, id: String, min_size := 0.0) -> int:
	var n := 0
	for t: Toy in w.toys():
		if t.id == id and t.size_scale >= min_size:
			n += 1
	return n


# =============================================================== 🧸 Toy Room
## 🎹 A giant floor piano: whatever lands on a key (or walks, rolls or
## bounces along it) plays its note. Click a key to play it too.
class Piano extends SetPiece:
	const X0 := 260.0
	const KEY_W := 64.0
	const TOP := 320.0
	const NOTES := [0, 2, 4, 5, 7, 9, 11, 12]
	const COLS := [Color("ff5a5a"), Color("ff9f43"), Color("ffd43b"), Color("5cc94a"), Color("4aa8ff"), Color("5b6cff"), Color("b06cff"), Color("ff6bd6")]
	var _on := {}                       # uid -> the key it's on
	var _last := PackedFloat64Array()   # when each key last played
	var _lit := PackedFloat32Array()    # how lit up each key is
	var _n := 0

	func build() -> void:
		z_index = -1
		_last.resize(8)
		_last.fill(-10.0)
		_lit.resize(8)

	func step(_dt: float) -> void:
		_n += 1
		if _n % 2:
			return
		var now := clock()
		var seen := {}
		for o in world.all_things():
			var p := pos_of(o)
			if p.x < X0 or p.x >= X0 + KEY_W * 8.0 or p.y < TOP - 220.0 or p.y > TOP + 10.0:
				continue
			if p.y + low_of(o) < TOP - 16.0:
				continue
			var uid: int = o.uid
			var k := clampi(int((p.x - X0) / KEY_W), 0, 7)
			seen[uid] = k
			if int(_on.get(uid, -1)) != k and now - _last[k] > 0.12:
				_last[k] = now
				fx("note", {"p": Vector2(X0 + KEY_W * (k + 0.5), TOP - 10.0), "n": k})
		_on = seen

	func clickable(p: Vector2) -> bool:
		return Rect2(X0, TOP - 30.0, KEY_W * 8.0, 44.0).has_point(p)

	func click(p: Vector2) -> bool:
		var k := clampi(int((p.x - X0) / KEY_W), 0, 7)
		fx("note", {"p": Vector2(X0 + KEY_W * (k + 0.5), TOP - 10.0), "n": k})
		return true

	func on_fx(k: String, a: Dictionary) -> void:
		if k == "note":
			var i := clampi(int(a.get("n", 0)), 0, 7)
			_lit[i] = 1.0
			queue_redraw()

	func animate(d: float) -> void:
		var any := false
		for i in 8:
			if _lit[i] > 0.0:
				_lit[i] = maxf(0.0, _lit[i] - d * 3.0)
				any = true
		if any:
			queue_redraw()

	func _draw() -> void:
		for i in 8:
			var down := _lit[i] * 3.0
			var r := Rect2(X0 + i * KEY_W + 2.0, TOP - 7.0 + down, KEY_W - 4.0, 16.0)
			var c: Color = COLS[i]
			draw_rect(Rect2(r.position + Vector2(0, 4), r.size), c.darkened(0.45))
			draw_colored_polygon(Art.rr(r, 5.0), c.lightened(0.15 + _lit[i] * 0.5))
			draw_rect(Rect2(r.position + Vector2(5, 3), Vector2(r.size.x - 10, 3)), Color(1, 1, 1, 0.45))
			if _lit[i] > 0.0:
				draw_circle(r.get_center() + Vector2(0, -10), 30.0 * _lit[i], Color(c.r, c.g, c.b, 0.25 * _lit[i]))
		# the black keys
		for i: int in [0, 1, 3, 4, 5]:
			var x := X0 + KEY_W * (i + 1)
			draw_colored_polygon(Art.rr(Rect2(x - 11, TOP - 9.0, 22, 9), 3.0), Color("2d3436"))


## 🤡 A jack-in-the-box: wind its handle (click) and POP! The clown springs
## up and throws whatever is on the lid high into the air. Landing hard on
## the lid pops it too.
class JackBox extends SetPiece:
	const AT := Vector2(-760, 320)       # (out from under the shelf, so what it throws flies free)
	const W := 90.0
	const WIND := 1.2       # seconds of winding (and music) before it pops
	const UP := 2.6         # seconds the clown stays up
	var state := 0          # 0 shut, 1 winding, 2 popped up
	var _t0 := -10.0        # clock when that started
	var _n := 0

	func build() -> void:
		var b := make_body("static", 0.8, 0.1)
		add_box(b, Rect2(AT.x - W * 0.5, AT.y - W, W, W))

	func step(_dt: float) -> void:
		var t := clock() - _t0
		if state == 1 and t >= WIND:
			_pop()
		elif state == 2 and t >= UP:
			state = 0
		_n += 1
		if state != 0 or _n % 3:
			return
		# (looked at every third step: something falling fast counts if it'll
		# reach the lid before the next look)
		var lid := AT.y - W
		for o in things_in(world, Rect2(AT.x - W * 0.5, lid - 140.0, W, 150.0)):
			var vy := vel_of(o).y
			if vy > 380.0 and pos_of(o).y + low_of(o) + vy * 0.03 > lid - 8.0:
				_pop()
				return

	func _pop() -> void:
		var lid := AT.y - W
		for o in things_in(world, Rect2(AT.x - W * 0.5 - 12.0, lid - 160.0, W + 24.0, 160.0)):
			# (on the lid, or about to land on it)
			if pos_of(o).y + low_of(o) + maxf(0.0, vel_of(o).y) * 0.03 > lid - 30.0:
				launch(o, Vector2(randf_range(-120.0, 120.0), -1150.0))
		fx("pop", {"p": Vector2(AT.x, lid)})

	func clickable(p: Vector2) -> bool:
		return Rect2(AT.x - W * 0.5, AT.y - W - 10.0, W + 40.0, W + 10.0).has_point(p)

	func click(_p: Vector2) -> bool:
		if state == 0:
			fx("crank", {"p": AT + Vector2(W * 0.5, -W * 0.5)})
		return true

	func on_fx(k: String, _a: Dictionary) -> void:
		if k == "crank":
			state = 1
			_t0 = clock()
		elif k == "pop":
			state = 2
			_t0 = clock()

	func animate(_d: float) -> void:
		if puppet and state == 2 and clock() - _t0 >= UP:
			state = 0
		if state != 0 or _t0 > clock() - UP - 0.5:
			queue_redraw()

	func _draw() -> void:
		var t := clock() - _t0
		var lid := AT.y - W
		var box := Rect2(AT.x - W * 0.5, lid, W, W)
		# the clown on its spring
		if state == 2:
			var h := 120.0 * minf(1.0, t / 0.12) + sin(t * 18.0) * 14.0 * exp(-t * 2.5)
			var top := Vector2(AT.x, lid - h)
			var coil := PackedVector2Array()
			for i in 13:
				coil.append(Vector2(AT.x + (10.0 if i % 2 else -10.0), lid - h * i / 12.0))
			draw_polyline(coil, Color("b2bec3"), 4.0, true)
			draw_circle(top + Vector2(0, -6), 26.0, Color("fff3e0"), true, -1.0, true)
			draw_circle(top + Vector2(0, 2), 7.0, Color("ff4757"), true, -1.0, true)
			draw_circle(top + Vector2(-9, -12), 3.5, Color("2d3436"))
			draw_circle(top + Vector2(9, -12), 3.5, Color("2d3436"))
			draw_arc(top + Vector2(0, 6), 11.0, 0.3, PI - 0.3, 10, Color("e84118"), 3.0, true)
			for i in 5:
				draw_circle(top + Vector2(-26 + i * 13, -28 - (i % 2) * 6), 9.0, [Color("ff9f43"), Color("4aa8ff"), Color("5cc94a")][i % 3], true, -1.0, true)
			draw_colored_polygon(PackedVector2Array([top + Vector2(-16, -30), top + Vector2(16, -30), top + Vector2(0, -62)]), Color("8c6cff"))
			draw_circle(top + Vector2(0, -64), 6.0, Color("ffd43b"))
		# the box
		var cols := [Color("ff5a5a"), Color("ffd43b"), Color("4aa8ff")]
		draw_colored_polygon(Art.rr(box, 6.0), Color("ff5a5a"))
		for i in 3:
			draw_rect(Rect2(box.position.x + 8 + i * 26, box.position.y + 12, 20, 20), cols[(i + 1) % 3])
			draw_rect(Rect2(box.position.x + 8 + i * 26, box.position.y + 50, 20, 20), cols[i % 3])
		# the lid: open when popped
		if state == 2:
			draw_line(box.position, box.position + Vector2(-20, -84), Color("c0392b"), 9.0, true)
		else:
			var wob := sin(t * 40.0) * 2.0 if state == 1 else 0.0
			draw_rect(Rect2(box.position.x - 4, lid - 8 + wob, W + 8, 10), Color("c0392b"))
		# the handle (it turns while winding)
		var hub := Vector2(box.end.x + 8, AT.y - W * 0.5)
		var a := t * 12.0 if state == 1 else 0.6
		draw_line(Vector2(box.end.x, hub.y), hub, Color("636e72"), 5.0)
		var tip := hub + Vector2.from_angle(a) * 18.0
		draw_line(hub, tip, Color("636e72"), 5.0, true)
		draw_circle(tip, 6.0, Color("ffd43b"), true, -1.0, true)


# ============================================================ ❄️ Frosty Peaks
## 🚡 A ski lift gondola: it waits at the bottom by the snowman, carries
## whatever climbs in (Wigglies, karts, toys, people) up the mountain, tips
## them out at the top and comes back down. It goes round every 36 seconds.
class Gondola extends SetPiece:
	const BOTTOM := Vector2(1115, 206)     # where the cable holds the car (its floor is 100 below)
	const TOP := Vector2(-1350, -615)
	const CYCLE := 36.0
	var car: AnimatableBody2D
	var walls: Array = []
	var _walls_on := true
	var _tilt := 0.0

	func build() -> void:
		z_index = 1
		car = make_body("moving", 0.9, 0.0) as AnimatableBody2D
		add_box(car, Rect2(-62, -6, 124, 12), true)
		# low walls that only stop things getting out (in is always fine)
		walls.append(add_box(car, Rect2(-58 - 27, -33 - 4, 54, 8), true, PI * 0.5))
		walls.append(add_box(car, Rect2(58 - 27, -33 - 4, 54, 8), true, -PI * 0.5))
		art(car, _draw_car)
		_pose()

	## Where the car is at clock time `t`: [how far up (0..1), tilt, walls up].
	static func at_time(t: float) -> Array:
		var tc := fmod(t, CYCLE)
		if tc < 5.0:
			return [0.0, 0.0, false]
		if tc < 19.0:
			return [smoothstep(5.0, 19.0, tc), 0.0, true]
		if tc < 26.0:
			var tilt := 0.0
			if tc >= 20.0 and tc < 21.5:
				tilt = 0.7 * smoothstep(20.0, 21.5, tc)
			elif tc >= 21.5 and tc < 23.0:
				tilt = 0.7
			elif tc >= 23.0 and tc < 24.5:
				tilt = 0.7 * (1.0 - smoothstep(23.0, 24.5, tc))
			return [1.0, tilt, tc < 19.6]
		return [1.0 - smoothstep(26.0, 36.0, tc), 0.0, true]

	func _pose() -> void:
		var s := at_time(clock())
		var u: float = s[0]
		_tilt = s[1]
		car.position = BOTTOM.lerp(TOP, u) + Vector2(0, 100)
		car.rotation = _tilt
		var on: bool = s[2]
		if on != _walls_on and not puppet:
			_walls_on = on
			for w: CollisionShape2D in walls:
				w.set_deferred("disabled", not on)
		queue_redraw()

	func step(_dt: float) -> void:
		_pose()

	func animate(_d: float) -> void:
		if puppet:
			_pose()

	func _draw() -> void:
		# the cable and its stations
		var col := Color("4a4a5a")
		for a: Vector2 in [TOP, BOTTOM]:
			var gy := ground_at(a.x) + 6.0
			draw_line(Vector2(a.x - 70, gy), a + Vector2(-70, -20), Color("8d6e63"), 8.0)
			draw_line(Vector2(a.x + 70, gy), a + Vector2(70, -20), Color("8d6e63"), 8.0)
			draw_line(a + Vector2(-78, -20), a + Vector2(78, -20), Color("6d4c41"), 10.0)
			draw_circle(a + Vector2(0, -14), 14.0, Color("b2bec3"), true, -1.0, true)
			draw_circle(a + Vector2(0, -14), 5.0, col)
		draw_line(TOP + Vector2(0, -28), BOTTOM + Vector2(0, -28), col, 3.0, true)
		draw_line(TOP, BOTTOM, col, 3.0, true)
		# the arm down to the car
		var hang := car.position + Vector2(0, -64).rotated(_tilt)
		var wheel := car.position - Vector2(0, 100)
		draw_line(wheel, hang, Color("636e72"), 5.0, true)
		draw_circle(wheel, 8.0, Color("2d3436"), true, -1.0, true)

	func _draw_car(ci: CanvasItem) -> void:
		var red := Color("e84118")
		ci.draw_colored_polygon(Art.rr(Rect2(-64, -6, 128, 14), 4.0), red.darkened(0.2))
		ci.draw_rect(Rect2(-64, -62, 8, 58), red)
		ci.draw_rect(Rect2(56, -62, 8, 58), red)
		ci.draw_colored_polygon(Art.rr(Rect2(-70, -70, 140, 12), 5.0), red.lightened(0.1))
		ci.draw_line(Vector2(0, -70), Vector2(0, -64), Color("636e72"), 5.0)
		ci.draw_rect(Rect2(-56, -6, 112, 3), Color(1, 1, 1, 0.3))


## ⛄ A pile of snow at the top of the mountain: click it for a snowball. They
## grow as they roll down the hill (and go SPLAT when they hit something hard).
class SnowPile extends SetPiece:
	const MAX := 4
	var at := Vector2(-1500, 0)
	var _n := 0
	var _cool := 0.0

	func build() -> void:
		at.y = ground_at(at.x) + 6.0

	func clickable(p: Vector2) -> bool:
		return p.distance_to(at + Vector2(0, -30)) < 75.0

	func click(_p: Vector2) -> bool:
		if _cool > 0.0:
			return true
		_cool = 0.4
		if SetpieceKinds.count_toys(world, "snowball") >= MAX:
			fx("full", {"p": at + Vector2(0, -40)})
			return true
		var b := world.spawn_toy("snowball", at + Vector2(40, -60), 0.0, 0.7)
		if b:
			b.linear_velocity = Vector2(160, -60)
		fx("scoop", {"p": at + Vector2(20, -40)})
		return true

	func step(dt: float) -> void:
		_cool -= dt
		_n += 1
		if _n % 6:
			return
		var splat: Array = []
		for t: Toy in world.toys():
			if t.id != "snowball" or t.freeze:
				continue
			var v := t.linear_velocity.length()
			var was: float = t.extra.get("sv", 0.0)
			t.extra["sv"] = v
			if was > 650.0 and v < was * 0.35:
				splat.append(t)
				continue
			if v > 80.0 and t.size_scale < 2.4 and t.get_contact_count() > 0:
				var g: float = float(t.extra.get("grow", 0.0)) + v * 0.0005 * dt * 6.0
				if g >= 0.1:
					g -= 0.1
					t.set_size(t.size_scale + 0.1)
				t.extra["grow"] = g
		for t: Toy in splat:
			fx("splat", {"p": t.global_position, "s": t.size_scale})
			world.remove(t.uid, false)

	func _draw() -> void:
		var pts := PackedVector2Array()
		for i in 17:
			var a := PI + PI * i / 16.0
			pts.append(at + Vector2(cos(a) * 80.0, sin(a) * 52.0 + 6.0))
		draw_colored_polygon(pts, Color("f5faff"))
		for c: Vector2 in [Vector2(-30, -26), Vector2(12, -38), Vector2(40, -16)]:
			draw_circle(at + c, 18.0, Color.WHITE, true, -1.0, true)
			draw_arc(at + c, 18.0, PI * 1.1, PI * 1.9, 8, Color("c7d6ea"), 2.0, true)
		draw_line(at + Vector2(-50, -6), at + Vector2(-70, -70), Color("8d6e63"), 4.0, true)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-70, -70), at + Vector2(-40, -62), at + Vector2(-66, -52)]), Color("ff5a5a"))


# ============================================================ 🌼 Sunny Meadow
## 🌬️ A windmill whose sails turn all day: they bat along whatever is
## underneath, and whatever lands on a sail coming up on the left gets a
## ride up high and tumbles off over the top.
class Windmill extends SetPiece:
	const HUB := Vector2(200, 34)
	const SPIN := 0.75
	var rotor: AnimatableBody2D
	var blades: Array = []     # [shaft, paddle] for each sail
	var _on := [true, true, true, true]

	func build() -> void:
		rotor = make_body("moving", 0.9, 0.05) as AnimatableBody2D
		rotor.position = HUB
		for i in 4:
			var a := i * PI * 0.5
			var d := Vector2.from_angle(a)
			var m := Vector2(-d.y, d.x)       # the way it turns
			var shaft := add_box(rotor, Rect2(d * 113.0 - Vector2(77, 7), Vector2(154, 14)), true, a + PI)
			var paddle := add_box(rotor, Rect2(d * 183.0 + m * 14.0 - Vector2(15, 7), Vector2(30, 14)), true, a - PI * 0.5)
			blades.append([shaft, paddle])
		art(rotor, _draw_sails, 1)
		_pose()

	## Is a sail pointing at angle `a` solid? The ones sweeping along the
	## bottom and rising on the left (they scoop things up), not the ones
	## coming down on the right (they'd only squash things into the ground).
	static func solid_at(a: float) -> bool:
		var c := cos(a)
		return c < -0.08 or (sin(a) > 0.0 and c < 0.5)

	func _pose() -> void:
		rotor.rotation = fmod(clock() * SPIN, TAU)
		if puppet:
			return
		for i in 4:
			var on := solid_at(rotor.rotation + i * PI * 0.5)
			if on != _on[i]:
				_on[i] = on
				for cs: CollisionShape2D in blades[i]:
					cs.set_deferred("disabled", not on)

	func step(_dt: float) -> void:
		_pose()

	func animate(_d: float) -> void:
		if puppet:
			_pose()

	func _draw() -> void:
		var gy := ground_at(HUB.x) + 10.0
		draw_colored_polygon(PackedVector2Array([Vector2(HUB.x - 46, gy), Vector2(HUB.x + 46, gy), Vector2(HUB.x + 26, HUB.y + 10), Vector2(HUB.x - 26, HUB.y + 10)]), Color("f2e2c4"))
		draw_colored_polygon(PackedVector2Array([Vector2(HUB.x - 34, HUB.y + 14), Vector2(HUB.x + 34, HUB.y + 14), Vector2(HUB.x, HUB.y - 34)]), Color("c0392b"))
		draw_colored_polygon(Art.rr(Rect2(HUB.x - 14, gy - 44, 28, 44), 10.0), Color("8b5a2b"))
		draw_circle(Vector2(HUB.x, HUB.y + 60), 10.0, Color("74b9ff"))
		draw_arc(Vector2(HUB.x, HUB.y + 60), 10.0, 0, TAU, 16, Color("8b5a2b"), 3.0)

	func _draw_sails(ci: CanvasItem) -> void:
		for i in 4:
			var a := i * PI * 0.5
			var d := Vector2.from_angle(a)
			var m := Vector2(-d.y, d.x)
			ci.draw_line(d * 20.0, d * 190.0, Color("8b5a2b"), 8.0, true)
			var sail := PackedVector2Array([d * 40.0 + m * 7.0, d * 176.0 + m * 7.0, d * 176.0 + m * 34.0, d * 40.0 + m * 26.0])
			ci.draw_colored_polygon(sail, Color(1, 0.98, 0.92, 0.95))
			for k in 4:
				var x := 40.0 + k * 45.0
				ci.draw_line(d * x + m * 7.0, d * x + m * 30.0, Color("b08968"), 2.0)
			ci.draw_line(d * 183.0 + m * 4.0, d * 183.0 + m * 29.0, Color("8b5a2b"), 12.0)
		ci.draw_circle(Vector2.ZERO, 18.0, Color("6d4526"), true, -1.0, true)
		ci.draw_circle(Vector2.ZERO, 7.0, Color("ffd43b"), true, -1.0, true)


## 🍎 The meadow's apple trees: click one (or bump it hard, or set off a boom
## nearby) and apples fall. They grow back every so often.
class AppleTrees extends SetPiece:
	const MOST_APPLES := 14     # in the whole meadow, on the ground
	var trees: Array = []       # Decor
	var apples := PackedInt32Array()
	var _bumped := PackedFloat64Array()
	var _n := 0
	var _grow := 0.0

	func build() -> void:
		for d in world.decor.get_children():
			if d is Decor and d.kind == "tree" and not d.is_queued_for_deletion():
				trees.append(d)
		apples.resize(trees.size())
		apples.fill(4)
		_bumped.resize(trees.size())
		_bumped.fill(-10.0)
		_show()

	func _show() -> void:
		for i in trees.size():
			if is_instance_valid(trees[i]):
				(trees[i] as Decor).extra["apples"] = apples[i]

	func _canopy(i: int) -> Vector2:
		var d := trees[i] as Decor
		return d.position + Vector2(0, -150) * d.scale_f

	func _drop(i: int, n: int) -> void:
		var d := trees[i] as Decor
		var dropped := 0
		while dropped < n and apples[i] > 0:
			apples[i] -= 1
			var k := apples[i]
			var at := d.position + Vector2(-40 + k * 26, -150 + (k % 2) * 30) * d.scale_f
			var a := world.spawn_toy("apple", at)
			if a:
				a.linear_velocity = Vector2(randf_range(-60, 60), -40)
			dropped += 1
		_show()
		fx("shake", {"i": i, "p": _canopy(i), "n": apples[i]})

	func clickable(p: Vector2) -> bool:
		for i in trees.size():
			if is_instance_valid(trees[i]) and p.distance_to(_canopy(i)) < 95.0 * (trees[i] as Decor).scale_f:
				return true
		return false

	func click(p: Vector2) -> bool:
		for i in trees.size():
			if is_instance_valid(trees[i]) and p.distance_to(_canopy(i)) < 95.0 * (trees[i] as Decor).scale_f:
				_drop(i, 1)
				return true
		return false

	func blast(p: Vector2, r: float, _dmg: float) -> void:
		for i in trees.size():
			if is_instance_valid(trees[i]) and p.distance_to((trees[i] as Decor).position) < r + 120.0:
				_drop(i, 2)

	func step(dt: float) -> void:
		_grow += dt
		if _grow >= 15.0:
			_grow = 0.0
			if SetpieceKinds.count_toys(world, "apple") < MOST_APPLES:
				for i in trees.size():
					if apples[i] < 4:
						apples[i] += 1
						_show()
						fx("grow", {"i": i, "n": apples[i], "p": _canopy(i)})
						break
		_n += 1
		if _n % 12:
			return
		var now := clock()
		for i in trees.size():
			if not is_instance_valid(trees[i]) or now - _bumped[i] < 1.0:
				continue
			var d := trees[i] as Decor
			for o in things_in(world, Rect2(d.position.x - 34, d.position.y - 130 * d.scale_f, 68, 130 * d.scale_f)):
				if vel_of(o).length() > 260.0:
					_bumped[i] = now
					_drop(i, 1)
					break

	func on_fx(k: String, a: Dictionary) -> void:
		var i := int(a.get("i", -1))
		if i < 0 or i >= trees.size() or not is_instance_valid(trees[i]):
			return
		if puppet:
			apples[i] = clampi(int(a.get("n", apples[i])), 0, 4)
			_show()
		if k == "shake":
			(trees[i] as Decor).shake = 1.0

	func save() -> Variant:
		return Array(apples)

	func load_state(d: Variant) -> void:
		if d is Array:
			for i in mini(apples.size(), (d as Array).size()):
				apples[i] = clampi(int(d[i]), 0, 4)
			_show()

	func net() -> int:
		var v := 0
		for i in apples.size():
			v += apples[i] * int(pow(5, i))
		return v

	func apply_net(v: int) -> void:
		for i in apples.size():
			apples[i] = (v / int(pow(5, i))) % 5
		_show()


# ============================================================= 🍭 Candy Canyon
## 🍬 A gumball machine: click it for a gumball (a big bouncy ball).
class Gumballs extends SetPiece:
	const MAX := 16             # bouncy balls in the world
	var at := Vector2(-40, 300)
	var _cool := 0.0
	var _t0 := -10.0

	func build() -> void:
		at.y = ground_at(at.x) + 8.0
		var b := make_body("static", 0.6, 0.4)
		add_poly(b, PackedVector2Array([at + Vector2(-55, 0), at + Vector2(55, 0), at + Vector2(38, -110), at + Vector2(-38, -110)]))
		add_circle(b, at + Vector2(0, -172), 62.0)

	func step(dt: float) -> void:
		_cool -= dt

	func clickable(p: Vector2) -> bool:
		return Rect2(at.x - 70, at.y - 240, 140, 240).has_point(p)

	func click(_p: Vector2) -> bool:
		if _cool > 0.0:
			return true
		_cool = 0.35
		if SetpieceKinds.count_toys(world, "bouncy_ball") >= MAX:
			fx("full", {"p": at + Vector2(0, -172)})
			return true
		var g := world.spawn_toy("bouncy_ball", at + Vector2(64, -66), 0.0, 1.25)
		if g:
			g.paint = Catalog.PAINT[randi() % Catalog.PAINT.size()]
			g.linear_velocity = Vector2(240, -80)
		fx("gumball", {"p": at + Vector2(50, -70)})
		return true

	func on_fx(k: String, _a: Dictionary) -> void:
		if k == "gumball":
			_t0 = clock()

	func animate(_d: float) -> void:
		if clock() - _t0 < 0.8:
			queue_redraw()

	func _draw() -> void:
		var g := at + Vector2(0, -172)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-55, 0), at + Vector2(55, 0), at + Vector2(38, -110), at + Vector2(-38, -110)]), Color("e84118"))
		draw_colored_polygon(Art.rr(Rect2(at.x - 46, at.y - 122, 92, 16), 6.0), Color("c0392b"))
		draw_colored_polygon(Art.rr(Rect2(at.x + 30, at.y - 82, 30, 22), 4.0), Color("2d3436"))
		var knob := clampf((clock() - _t0) / 0.5, 0.0, 1.0) * TAU
		draw_circle(at + Vector2(0, -60), 15.0, Color("dfe6e9"), true, -1.0, true)
		draw_line(at + Vector2(0, -60) - Vector2.from_angle(knob) * 12.0, at + Vector2(0, -60) + Vector2.from_angle(knob) * 12.0, Color("636e72"), 5.0, true)
		draw_circle(g, 62.0, Color(0.85, 0.95, 1.0, 0.35), true, -1.0, true)
		var cols := [Color("ff5a5a"), Color("ffd43b"), Color("5cc94a"), Color("4aa8ff"), Color("ff6bd6"), Color("ff9f43"), Color("b06cff")]
		for i in 22:
			var a := float(i) * 2.39996
			var rr := 50.0 * sqrt(float(i + 1) / 22.0)
			var c := g + Vector2(cos(a) * rr, absf(sin(a)) * rr * 0.8 + 6.0)
			draw_circle(c, 10.0, cols[i % cols.size()], true, -1.0, true)
			draw_circle(c + Vector2(-3, -3), 3.0, Color(1, 1, 1, 0.6))
		draw_arc(g, 62.0, 0, TAU, 40, Color(1, 1, 1, 0.8), 3.0, true)
		Art.shine(self, g, 62.0, 0.5)
		draw_colored_polygon(Art.rr(Rect2(g.x - 16, g.y - 74, 32, 14), 5.0), Color("e84118"))


## 🍥 A spinning peppermint pinwheel: whatever lands on it gets flicked away.
class Pinwheel extends SetPiece:
	var at := Vector2.ZERO
	var spin := 2.2
	var wheel: AnimatableBody2D

	func _init(p: Vector2, s: float) -> void:
		at = p
		spin = s

	func build() -> void:
		wheel = make_body("moving", 1.0, 0.6) as AnimatableBody2D
		wheel.position = at
		add_circle(wheel, Vector2.ZERO, 20.0)
		for i in 4:
			add_circle(wheel, Vector2.from_angle(i * PI * 0.5 + PI * 0.25) * 62.0, 14.0)
		art(wheel, _draw_wheel, 1)
		_pose()

	func _pose() -> void:
		wheel.rotation = fmod(clock() * spin, TAU)

	func step(_dt: float) -> void:
		_pose()

	func animate(_d: float) -> void:
		if puppet:
			_pose()

	func _draw() -> void:
		var gy := ground_at(at.x, at.y) + 8.0
		draw_line(at, Vector2(at.x, gy), Color.WHITE, 12.0)
		var y := at.y + 20.0
		while y < gy - 10.0:
			draw_line(Vector2(at.x - 6, y), Vector2(at.x + 6, y + 10), Color("ff4757"), 5.0)
			y += 24.0

	func _draw_wheel(ci: CanvasItem) -> void:
		for i in 8:
			var a0 := i * TAU / 8.0
			var pts := PackedVector2Array([Vector2.ZERO])
			for k in 5:
				pts.append(Vector2.from_angle(a0 + k * TAU / 32.0) * 76.0)
			ci.draw_colored_polygon(pts, Color("ff4757") if i % 2 == 0 else Color.WHITE)
		ci.draw_arc(Vector2.ZERO, 76.0, 0, TAU, 40, Color("c0392b"), 3.0, true)
		for i in 4:
			var c := Vector2.from_angle(i * PI * 0.5 + PI * 0.25) * 62.0
			ci.draw_circle(c, 14.0, Color("ff6bd6"), true, -1.0, true)
			ci.draw_circle(c + Vector2(-4, -4), 4.0, Color(1, 1, 1, 0.7))
		ci.draw_circle(Vector2.ZERO, 20.0, Color("ffd43b"), true, -1.0, true)


# =========================================================== 🏝️ Splash Lagoon
## 🤸 A bouncy diving board at the end of the pier: land on it and BOING,
## off you go into the sea. Click it to make it boing.
class DivingBoard extends SetPiece:
	const PIVOT := Vector2(770, 230)
	const LEN := 120.0
	var _t0 := -10.0
	var _power := 0.0
	var _pending := false
	var _n := 0

	func build() -> void:
		z_index = 1
		var b := make_body("static", 0.7, 0.0)
		add_box(b, Rect2(PIVOT.x, PIVOT.y, LEN, 10), true)

	func step(_dt: float) -> void:
		if _pending and clock() - _t0 >= 0.2:
			_pending = false
			for o in things_in(world, Rect2(PIVOT.x - 10, PIVOT.y - 180, LEN + 30, 186)):
				if pos_of(o).y + low_of(o) > PIVOT.y - 30.0:
					launch(o, Vector2(220, -minf(650.0 + _power * 0.5, 1400.0)))
		_n += 1
		if _n % 2 or clock() - _t0 < 0.5:
			return
		for o in things_in(world, Rect2(PIVOT.x + 5, PIVOT.y - 130, LEN, 130)):
			var v := vel_of(o)
			if v.y > 120.0 and pos_of(o).y + low_of(o) > PIVOT.y - 24.0:
				_boing(v.y)
				return

	func _boing(power: float) -> void:
		_power = power
		_pending = true
		fx("boing", {"p": PIVOT + Vector2(LEN, 0), "s": clampf(power / 700.0, 0.4, 1.4)})

	func clickable(p: Vector2) -> bool:
		return Rect2(PIVOT.x, PIVOT.y - 30, LEN + 10, 50).has_point(p)

	func click(_p: Vector2) -> bool:
		if clock() - _t0 > 0.4:
			_boing(700.0)
		return true

	func on_fx(k: String, _a: Dictionary) -> void:
		if k == "boing":
			_t0 = clock()

	func animate(_d: float) -> void:
		if clock() - _t0 < 1.4:
			queue_redraw()

	func _bend() -> float:
		var t := clock() - _t0
		if t < 0.0 or t > 1.4:
			return 0.0
		if t < 0.14:
			return 0.3 * t / 0.14
		return 0.3 * cos((t - 0.14) * 22.0) * exp(-(t - 0.14) * 5.0)

	func _draw() -> void:
		var b := _bend()
		var pts := PackedVector2Array()
		for i in 9:
			var u := float(i) / 8.0
			pts.append(PIVOT + Vector2(LEN * u, LEN * u * u * b * 1.2 + 5.0))
		draw_polyline(pts, Color("1e90ff"), 10.0, true)
		draw_polyline(pts, Color(1, 1, 1, 0.5), 3.0, true)
		var coil := PackedVector2Array()
		for i in 7:
			coil.append(PIVOT + Vector2(22.0 + (6.0 if i % 2 else -6.0), 12.0 + i * 3.0))
		draw_polyline(coil, Color("b2bec3"), 3.0, true)


## 🌊 A gentle sea current: whatever floats in the water drifts out toward
## the whale and the island.
class Current extends SetPiece:
	const AREA := Rect2(300, 300, 1550, 420)
	var _in: Array = []
	var _n := 0

	func step(dt: float) -> void:
		_n += 1
		if _n % 6 == 0:
			_in = []
			for o in world.all_things():
				var p := pos_of(o)
				if AREA.has_point(p) and world.in_water(p).has_area() and movable(o):
					_in.append(o)
		for o in _in:
			if is_instance_valid(o) and movable(o) and vel_of(o).x < 70.0:
				push(o, Vector2(60, 0), dt)

	func animate(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var t := clock()
		for i in 9:
			var x := AREA.position.x + fmod(t * 40.0 + i * 172.0, AREA.size.x)
			var y := 340.0 + (i % 3) * 22.0
			var a := 0.35 * sin(fmod(t * 40.0 + i * 172.0, AREA.size.x) / AREA.size.x * PI)
			draw_arc(Vector2(x, y), 9.0, PI * 1.1, PI * 1.9, 8, Color(1, 1, 1, a), 2.0, true)
			draw_arc(Vector2(x + 14, y), 9.0, PI * 1.1, PI * 1.9, 8, Color(1, 1, 1, a), 2.0, true)


## 🐋 A friendly whale: every so often (or when you click it) it spouts a
## geyser that throws whatever is above its blowhole sky-high.
class Whale extends SetPiece:
	const C := Vector2(1020, 342)
	const HOLE := Vector2(1045, 300)
	const EVERY := 12.0
	const GUSH := 1.1
	var _t0 := -10.0
	var _k := -1
	var _n := 0

	func build() -> void:
		z_index = 7
		var b := make_body("static", 0.8, 0.2)
		var pts := PackedVector2Array()
		for i in 13:
			var a := PI + PI * i / 12.0
			pts.append(C + Vector2(cos(a) * 110.0, sin(a) * 42.0))
		add_poly(b, pts)

	func step(_dt: float) -> void:
		var k := int(clock() / EVERY)
		if _k < 0:
			_k = k
		if k != _k:
			_k = k
			if clock() - _t0 > 3.0:
				_spout()
		if clock() - _t0 > GUSH:
			return
		_n += 1
		if _n % 2:
			return
		for o in things_in(world, Rect2(HOLE.x - 60, HOLE.y - 300, 120, 336)):
			launch(o, Vector2(0, -1300))

	func _spout() -> void:
		fx("spout", {"p": HOLE})

	func clickable(p: Vector2) -> bool:
		return Rect2(C.x - 120, C.y - 50, 240, 60).has_point(p)

	func click(_p: Vector2) -> bool:
		if clock() - _t0 > 1.5:
			_spout()
		return true

	func on_fx(k: String, _a: Dictionary) -> void:
		if k == "spout":
			_t0 = clock()

	func animate(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var t := clock()
		var body := Color("5b7fd6")
		# the tail, waving
		var tail := C + Vector2(-125, -14 + sin(t * 1.6) * 8.0)
		draw_colored_polygon(PackedVector2Array([C + Vector2(-100, 0), tail + Vector2(-10, 6), tail + Vector2(-40, -26), tail + Vector2(-6, -6), tail + Vector2(10, -34), tail + Vector2(4, 4)]), body.darkened(0.1))
		draw_colored_polygon(Art.ellipse(C, 112.0, 46.0, 36), body)
		draw_colored_polygon(Art.ellipse(C + Vector2(10, 22), 90.0, 22.0, 28), Color("cfe3ff"))
		draw_circle(C + Vector2(62, -10), 6.0, Color.WHITE, true, -1.0, true)
		draw_circle(C + Vector2(64, -10), 3.5, Color("1e272e"), true, -1.0, true)
		draw_arc(C + Vector2(70, 6), 14.0, 0.2, 1.4, 8, Color("1e272e"), 2.5, true)
		draw_circle(C + Vector2(78, 6), 5.0, Color(1, 0.5, 0.6, 0.5))
		draw_colored_polygon(Art.ellipse(HOLE + Vector2(0, 4), 8.0, 3.0, 10), Color("2f3f7a"))
		# the geyser
		var g := t - _t0
		if g >= 0.0 and g < 1.6:
			var h := 300.0 * minf(1.0, g / 0.15) * (1.0 - smoothstep(1.0, 1.6, g))
			var w := 16.0 + sin(g * 30.0) * 3.0
			draw_colored_polygon(PackedVector2Array([HOLE + Vector2(-8, 0), HOLE + Vector2(8, 0), HOLE + Vector2(w, -h), HOLE + Vector2(-w, -h)]), Color(0.75, 0.9, 1.0, 0.85))
			for i in 6:
				draw_circle(HOLE + Vector2.from_angle(PI + PI * i / 5.0) * 26.0 + Vector2(0, -h), 14.0, Color(0.85, 0.95, 1.0, 0.85), true, -1.0, true)


# =========================================================== 🏰 Battle Valley
## 🌉 The river's drawbridge: pull either lever and both halves lift (anyone
## on them slides off into the river), pull it again and they come down.
## The same for both armies, so the battle stays fair.
class Drawbridge extends SetPiece:
	const Y := 287.0
	const UP := 1.45
	const SOLID := 1.2          # raised further than this, it's just a picture
	const LEVERS := [-250.0, 250.0]
	var up := false
	var ang := 0.0
	var leaves: Array = []      # [AnimatableBody2D, CollisionShape2D, side]
	var _solid := true
	var _lever_y := [0.0, 0.0]

	func build() -> void:
		z_index = 1
		_drop_plain_bridge()
		for side: float in [-1.0, 1.0]:
			var b := make_body("moving", 0.9, 0.0) as AnimatableBody2D
			b.position = Vector2(side * 200.0, Y)
			var cs := add_box(b, Rect2(-200.0 if side > 0.0 else 0.0, -7, 200, 14), true)
			art(b, _draw_leaf.bind(side))
			leaves.append([b, cs, side])
		for i in 2:
			_lever_y[i] = ground_at(LEVERS[i]) + 4.0

	## The plain wooden bridge (World group -5) is what's there without world toys.
	func _drop_plain_bridge() -> void:
		if puppet:
			return
		var keep: Array = []
		for pl: Dictionary in world.platforms:
			if int(pl.group) == -5:
				if is_instance_valid(pl.node):
					pl.node.queue_free()
			else:
				keep.append(pl)
		world.platforms = keep

	func teardown() -> void:
		if puppet:
			return
		for pl: Dictionary in world.platforms:
			if int(pl.group) == -5:
				return
		world.add_platform(World.rect_poly(Rect2(-200, 280, 400, 14)), "wood", -5)

	func restored() -> void:
		_drop_plain_bridge()

	func _move(dt: float) -> void:
		var want := UP if up else 0.0
		if is_equal_approx(ang, want):
			return
		ang = move_toward(ang, want, UP / 2.5 * dt)
		_pose()

	func _pose() -> void:
		for l: Array in leaves:
			(l[0] as Node2D).rotation = ang * float(l[2])
		var solid := ang < SOLID
		if solid != _solid and not puppet:
			_solid = solid
			for l: Array in leaves:
				(l[1] as CollisionShape2D).set_deferred("disabled", not solid)
		queue_redraw()

	func step(dt: float) -> void:
		_move(dt)

	func animate(d: float) -> void:
		if puppet:
			_move(d)

	func clickable(p: Vector2) -> bool:
		for i in 2:
			if Rect2(LEVERS[i] - 26, _lever_y[i] - 70, 52, 74).has_point(p):
				return true
		return false

	func click(_p: Vector2) -> bool:
		up = not up
		fx("lever", {"up": up, "p": Vector2(0, Y)})
		return true

	func on_fx(k: String, a: Dictionary) -> void:
		if k == "lever":
			up = bool(a.get("up", up))
			queue_redraw()

	func save() -> Variant:
		return {"up": up}

	func load_state(d: Variant) -> void:
		if d is Dictionary:
			up = bool((d as Dictionary).get("up", false))
			ang = UP if up else 0.0
			_pose()

	func net() -> int:
		return 1 if up else 0

	func apply_net(v: int) -> void:
		up = v == 1

	func _draw() -> void:
		for i in 2:
			var x: float = LEVERS[i]
			var base := Vector2(x, _lever_y[i])
			draw_colored_polygon(Art.rr(Rect2(x - 16, base.y - 16, 32, 16), 4.0), Color("7f8c8d"))
			var tip := base + Vector2(0, -12) + Vector2.from_angle(-PI * 0.5 + (0.6 if up else -0.6) * signf(x)) * 50.0
			draw_line(base + Vector2(0, -12), tip, Color("6d4526"), 6.0, true)
			draw_circle(tip, 8.0, Color("ff5a5a") if up else Color("5cc94a"), true, -1.0, true)
		# chains from the posts to the ends of the halves
		for l: Array in leaves:
			var side: float = l[2]
			var post := Vector2(side * 212.0, Y - 110.0)
			draw_line(Vector2(side * 212.0, Y + 6), post, Color("8b5a2b"), 10.0)
			var end := Vector2(side * 200.0, Y) + Vector2(-side * 190.0, -4).rotated(ang * side)
			draw_line(post, end, Color("95a5a6"), 3.0, true)

	func _draw_leaf(ci: CanvasItem, side: float) -> void:
		var r := Rect2(-200.0 if side > 0.0 else 0.0, -7, 200, 14)
		ci.draw_rect(r, Color("a0663a"))
		for i in 8:
			ci.draw_line(Vector2(r.position.x + i * 25.0, -7), Vector2(r.position.x + i * 25.0, 7), Color("7a4523"), 2.0)
		ci.draw_rect(Rect2(r.position, Vector2(200, 4)), Color("c48a50"))


## 🧱 Battlements on top of both towers: blasts knock them down brick by
## brick. They're back when the world is picked again.
class Battlements extends SetPiece:
	const SPOTS := [Vector2(-1180, 6), Vector2(-1060, 6), Vector2(1060, 6), Vector2(1180, 6)]
	const HP := 120.0
	var hp := PackedFloat32Array()
	var broken := 0
	var shapes: Array = []

	func build() -> void:
		hp.resize(SPOTS.size())
		hp.fill(HP)
		var b := make_body("static", 0.8, 0.05)
		for s: Vector2 in SPOTS:
			shapes.append(add_box(b, Rect2(s + Vector2(-10, -22), Vector2(20, 22))))

	func blast(p: Vector2, r: float, dmg: float) -> void:
		for i in SPOTS.size():
			if broken & (1 << i):
				continue
			var d := p.distance_to(SPOTS[i] + Vector2(0, -11))
			if d < r:
				hp[i] -= dmg * 2.2 * (1.0 - d / r)
				if hp[i] <= 0.0:
					var b := world.spawn_toy("brick", SPOTS[i] + Vector2(0, -40))
					if b:
						b.linear_velocity = (SPOTS[i] - p).normalized() * 260.0 + Vector2(0, -200)
					fx("crumble", {"i": i, "p": SPOTS[i] + Vector2(0, -11)})

	func on_fx(k: String, a: Dictionary) -> void:
		if k == "crumble":
			_set_broken(broken | (1 << clampi(int(a.get("i", 0)), 0, 3)))

	func _set_broken(mask: int) -> void:
		broken = mask
		for i in SPOTS.size():
			var gone := (broken & (1 << i)) != 0
			if gone:
				hp[i] = 0.0
			if not puppet and shapes[i].disabled != gone:
				(shapes[i] as CollisionShape2D).set_deferred("disabled", gone)
		queue_redraw()

	func save() -> Variant:
		return broken

	func load_state(d: Variant) -> void:
		if d is float or d is int:
			_set_broken(int(d) & 15)

	func net() -> int:
		return broken

	func apply_net(v: int) -> void:
		if v != broken:
			_set_broken(v & 15)

	func _draw() -> void:
		for i in SPOTS.size():
			if broken & (1 << i):
				continue
			var r := Rect2(SPOTS[i] + Vector2(-10, -22), Vector2(20, 22))
			draw_rect(r, Color("95a5a6"))
			draw_line(r.position + Vector2(0, 11), r.position + Vector2(20, 11), Color("7f8c8d"), 2.0)
			draw_line(r.position + Vector2(10, 0), r.position + Vector2(10, 11), Color("7f8c8d"), 2.0)
			if hp[i] < HP * 0.6:
				draw_line(r.position + Vector2(4, 2), r.position + Vector2(13, 18), Color("2d3436"), 1.5)


## 🪨 A catapult behind each fort: click it and it flings whatever is in its
## cup (or a stone, if the cup is empty) at the other army. It only ever
## fires when someone clicks it.
class Catapult extends SetPiece:
	const MOST_STONES := 6
	var side := -1.0
	var at := Vector2.ZERO
	var _t0 := -10.0

	func _init(s: float) -> void:
		side = s

	func build() -> void:
		at = Vector2(side * 1270.0, 10.0)

	func _cup() -> Vector2:
		return at + Vector2(side * 62.0, -34.0)

	func clickable(p: Vector2) -> bool:
		return Rect2(at.x - 85, at.y - 110, 170, 115).has_point(p)

	func click(_p: Vector2) -> bool:
		if clock() - _t0 < 1.5:
			return true
		var cup := _cup()
		var flung: Array = []
		for o in things_in(world, Rect2(cup.x - 45, cup.y - 70, 90, 90)):
			if movable(o):
				flung.append(o)
		if flung.is_empty() and SetpieceKinds.count_toys(world, "bowling_ball") < MOST_STONES:
			var s := world.spawn_toy("bowling_ball", cup + Vector2(0, -20))
			if s:
				s.paint = Color("8a8f98")
				flung.append(s)
		for o in flung:
			var to := Vector2(-side * randf_range(560.0, 760.0), 270.0)
			launch(o, SetpieceKinds.toss(cup + Vector2(0, -60), to, world.gravity_vec().y))
		fx("fling", {"p": cup})
		return true

	func on_fx(k: String, _a: Dictionary) -> void:
		if k == "fling":
			_t0 = clock()

	func animate(_d: float) -> void:
		if clock() - _t0 < 2.0:
			queue_redraw()

	func _draw() -> void:
		var wood := Color("8b5a2b")
		var pivot := at + Vector2(0, -40)
		draw_colored_polygon(Art.rr(Rect2(at.x - 70, at.y - 18, 140, 16), 4.0), wood.darkened(0.15))
		for x: float in [-56.0, 56.0]:
			draw_circle(at + Vector2(x, -4), 13.0, Color("5d4037"), true, -1.0, true)
			draw_circle(at + Vector2(x, -4), 4.0, Color("bcaaa4"))
		draw_line(at + Vector2(-26, -16), pivot, wood, 8.0)
		draw_line(at + Vector2(26, -16), pivot, wood, 8.0)
		# the arm: resting back (cup behind), swinging over to the front when it fires
		var t := clock() - _t0
		var rest := PI * 0.5 + side * 1.25       # pointing back and down a bit
		var fired := PI * 0.5 - side * 1.1
		var a := rest
		if t >= 0.0 and t < 0.22:
			a = lerpf(rest, fired, smoothstep(0.0, 0.22, t))
		elif t >= 0.22 and t < 1.5:
			a = lerpf(fired, rest, smoothstep(0.5, 1.5, t))
		var dir := Vector2(cos(a), -sin(a))
		var cup := pivot + dir * 70.0
		draw_line(pivot - dir * 18.0, cup, wood.lightened(0.1), 7.0, true)
		draw_arc(cup, 14.0, 0, TAU, 14, wood.darkened(0.3), 5.0, true)
		draw_circle(pivot, 6.0, Color("636e72"))


## A throw from `from` that comes down at `to` (45 degrees up, gravity `g`).
static func toss(from: Vector2, to: Vector2, g: float) -> Vector2:
	var dx := absf(to.x - from.x)
	var h := from.y - to.y        # how much higher it starts
	var v := sqrt(maxf(1.0, g) * dx * dx / maxf(1.0, dx + h))
	return Vector2(signf(to.x - from.x) * v * 0.7071, -v * 0.7071)


# ========================================================== 🧪 Acid Factory
## 🧲 An overhead magnet crane: it lowers its magnet at one end of the
## factory, grabs whatever metal is there (steel balls, beams, a soldier's
## sword...), carries it across and drops it at the other end. Round and
## round, every 40 seconds.
class Crane extends SetPiece:
	const RAIL_Y := -330.0
	const A := -1380.0
	const B := 1330.0
	const HIGH := -270.0
	const LOW := 250.0
	const LEG := 20.0
	const MOST := 4
	var held: Array = []      # [toy, offset from the magnet]
	var _phase := -1
	var _n := 0
	var _was := Vector2.ZERO

	## The magnet at clock time `t`: [where, magnet on, phase (0 lower, 1 drop, 2 grab, 3 raise, 4 travel)].
	static func at_time(t: float) -> Array:
		var tc := fmod(t, LEG * 2.0)
		var leg := 0 if tc < LEG else 1
		var u := tc - leg * LEG
		var x0 := A if leg == 0 else B
		var x1 := B if leg == 0 else A
		if u < 2.0:
			return [Vector2(x0, lerpf(HIGH, LOW, smoothstep(0.0, 2.0, u))), true, 0]
		if u < 3.0:
			return [Vector2(x0, LOW), false, 1]
		if u < 5.0:
			return [Vector2(x0, LOW), true, 2]
		if u < 7.0:
			return [Vector2(x0, lerpf(LOW, HIGH, smoothstep(5.0, 7.0, u))), true, 3]
		return [Vector2(lerpf(x0, x1, smoothstep(7.0, LEG, u)), HIGH), true, 4]

	func build() -> void:
		z_index = 2
		_was = at_time(clock())[0]

	func step(dt: float) -> void:
		var s := at_time(clock())
		var head: Vector2 = s[0]
		var vel := (head - _was) / maxf(dt, 0.001)
		_was = head
		var ph: int = s[2]
		if ph != _phase:
			if ph == 1 and not held.is_empty():
				fx("drop", {"p": head})
			elif ph == 4:
				fx("whirr", {"p": head})
			_phase = ph
		if not s[1]:
			held.clear()
		# carry what it holds
		var keep: Array = []
		for h: Array in held:
			var t = h[0]
			if is_instance_valid(t) and movable(t):
				var to: Vector2 = head + (h[1] as Vector2)
				(t as Toy).linear_velocity = (to - (t as Toy).global_position) * 12.0 + vel
				keep.append(h)
		held = keep
		if ph != 2:
			return
		_n += 1
		if _n % 3:
			return
		var mag := head + Vector2(0, 30)
		for t: Toy in world.toys():
			if held.size() >= MOST:
				break
			if not t.def.get("metal", false) or not movable(t) or _holds(t):
				continue
			var to := mag - t.global_position
			var d := to.length()
			if d < 60.0:
				held.append([t, Vector2(clampf(-to.x, -40.0, 40.0), 34.0 + held.size() * 6.0)])
				fx("clang", {"p": mag})
			elif d < 170.0:
				t.linear_velocity += to.normalized() * 2400.0 * dt * 3.0
		for f: Fighter in world.fighters():
			if f.center().distance_to(mag) < 260.0:
				f.magnetize(mag, 1.0, dt * 3.0)

	func _holds(t: Toy) -> bool:
		for h: Array in held:
			if h[0] == t:
				return true
		return false

	func animate(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var s := at_time(clock())
		var head: Vector2 = s[0]
		var on: bool = s[1]
		# the rail
		draw_rect(Rect2(-1460, RAIL_Y - 10, 2920, 20), Color("f1c40f"))
		for i in 30:
			var x := -1460.0 + i * 100.0
			draw_line(Vector2(x, RAIL_Y - 10), Vector2(x + 50, RAIL_Y + 10), Color("2d3436"), 6.0)
		# the trolley, the cable and the magnet
		draw_colored_polygon(Art.rr(Rect2(head.x - 40, RAIL_Y - 4, 80, 34), 6.0), Color("e67e22"))
		draw_circle(Vector2(head.x - 22, RAIL_Y + 30), 9.0, Color("2d3436"))
		draw_circle(Vector2(head.x + 22, RAIL_Y + 30), 9.0, Color("2d3436"))
		draw_line(Vector2(head.x, RAIL_Y + 30), head, Color("636e72"), 3.0)
		draw_colored_polygon(Art.rr(Rect2(head.x - 38, head.y, 76, 26), 6.0), Color("e74c3c"))
		draw_rect(Rect2(head.x - 38, head.y + 18, 76, 8), Color("b2bec3"))
		if on:
			var glow := 0.25 + 0.15 * sin(clock() * 12.0)
			draw_arc(head + Vector2(0, 30), 46.0, 0.3, PI - 0.3, 16, Color(0.6, 0.8, 1.0, glow), 3.0, true)
			draw_arc(head + Vector2(0, 30), 66.0, 0.5, PI - 0.5, 16, Color(0.6, 0.8, 1.0, glow * 0.6), 3.0, true)


## 🔨 A big press that slams down every 7 seconds (its light blinks first):
## whatever is under it gets squished out to the side. Watch out!
class Crusher extends SetPiece:
	const X := 290.0
	const HALF := 55.0
	const UP_Y := -40.0
	const DOWN_Y := 300.0
	const CYCLE := 7.0
	var _k := -1

	static func plate_y(t: float) -> float:
		var tc := fmod(t, CYCLE)
		if tc < 5.5:
			return UP_Y
		if tc < 5.65:
			return lerpf(UP_Y, DOWN_Y, pow((tc - 5.5) / 0.15, 2.0))
		if tc < 6.25:
			return DOWN_Y
		return lerpf(DOWN_Y, UP_Y, smoothstep(6.25, 7.0, tc))

	func step(_dt: float) -> void:
		var k := int(clock() / CYCLE)
		if _k < 0:
			_k = k
		if fmod(clock(), CYCLE) >= 5.62 and k != _k:
			_k = k
			_slam()

	func _slam() -> void:
		for o in things_in(world, Rect2(X - HALF - 8, UP_Y, HALF * 2.0 + 16, DOWN_Y - UP_Y + 30)):
			if not movable(o):
				continue
			var dir := signf(pos_of(o).x - X)
			if dir == 0.0:
				dir = 1.0
			if o is Fighter:
				(o as Fighter).hurt(15.0)
				kick(o, Vector2(dir * 600, -250))
			elif o is Wiggly:
				kick(o, Vector2(dir * 420, -260))
			else:
				kick(o, Vector2(dir * 520, -200))
		fx("slam", {"p": Vector2(X, 320)})

	func animate(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var t := clock()
		var y := plate_y(t)
		var tc := fmod(t, CYCLE)
		var shake := sin(t * 60.0) * 2.0 if tc > 4.5 and tc < 5.5 else 0.0
		for x: float in [X - HALF - 14, X + HALF + 14]:
			draw_rect(Rect2(x - 8, -120, 16, 440), Color("7f8c8d"))
		draw_rect(Rect2(X - HALF - 22, -140, HALF * 2 + 44, 24), Color("34495e"))
		draw_rect(Rect2(X - 8, -116, 16, y - 40 + 116), Color("b2bec3"))
		var plate := Rect2(X - HALF + shake, y - 40, HALF * 2, 40)
		draw_colored_polygon(Art.rr(plate, 5.0), Color("e67e22"))
		for i in 4:
			draw_line(plate.position + Vector2(10 + i * 26, 6), plate.position + Vector2(22 + i * 26, 34), Color("2d3436"), 6.0)
		var blink := tc > 4.5 and tc < 5.6 and fmod(t, 0.3) < 0.15
		draw_circle(Vector2(X, -128), 9.0, Color(2.0, 0.3, 0.2) if blink else Color("7f1d1d"), true, -1.0, true)


## 📦 A crate chute from the catwalk: a crate drops onto the conveyor every
## 9 seconds (or when you click the chute).
class Chute extends SetPiece:
	const MOUTH := Vector2(-150, 140)
	const EVERY := 9.0
	const MOST := 6
	var _k := -1
	var _cool := 0.0

	func step(dt: float) -> void:
		_cool -= dt
		var k := int(clock() / EVERY)
		if _k < 0:
			_k = k
		if k != _k:
			_k = k
			_drop()

	func _drop() -> void:
		if SetpieceKinds.count_toys(world, "wood_block", 1.25) >= MOST:
			return
		var c := world.spawn_toy("wood_block", MOUTH + Vector2(0, 24), randf_range(-0.2, 0.2), 1.3)
		if c:
			c.linear_velocity = Vector2(0, 120)
		fx("crate", {"p": MOUTH})

	func clickable(p: Vector2) -> bool:
		return Rect2(MOUTH.x - 40, -104, 80, MOUTH.y + 110).has_point(p)

	func click(_p: Vector2) -> bool:
		if _cool <= 0.0:
			_cool = 1.0
			_drop()
		return true

	func _draw() -> void:
		draw_rect(Rect2(MOUTH.x - 36, -102, 72, MOUTH.y + 102), Color("95a5a6"))
		draw_rect(Rect2(MOUTH.x - 36, -102, 10, MOUTH.y + 102), Color("7f8c8d"))
		draw_rect(Rect2(MOUTH.x - 44, MOUTH.y - 14, 88, 14), Color("f1c40f"))
		for i in 4:
			draw_line(Vector2(MOUTH.x - 44 + i * 24, MOUTH.y - 14), Vector2(MOUTH.x - 32 + i * 24, MOUTH.y), Color("2d3436"), 5.0)


# ============================================================ 🦕 Dino Valley
## 🥚 A dino nest: tap an egg three times (or keep it warm: Blaze, a fire,
## something burning close by) and out pops a baby dino. At most six babies
## at once; new eggs turn up after a while.
class Nest extends SetPiece:
	const MOST_BABIES := 6
	const SIZES := {"trex": 0.35, "raptor": 0.6, "triceratops": 0.38, "stego": 0.38, "brachio": 0.3}
	var at := Vector2.ZERO
	var kinds: Array = []
	var eggs := 3
	var taps := 0
	var warm := 0.0
	var _regrow := 0.0
	var _n := 0
	var _wob := -10.0

	func _init(x: float, k: Array) -> void:
		at.x = x
		kinds = k

	func build() -> void:
		at.y = ground_at(at.x) + 4.0

	func clickable(p: Vector2) -> bool:
		return p.distance_to(at + Vector2(0, -24)) < 64.0

	func click(_p: Vector2) -> bool:
		if eggs <= 0:
			return false
		taps += 1
		if taps >= 3:
			_hatch()
		else:
			fx("tap", {"p": at + Vector2(0, -24)})
		return true

	func step(dt: float) -> void:
		if eggs < 3:
			_regrow += dt
			if _regrow >= 40.0:
				_regrow = 0.0
				eggs += 1
				fx("egg", {"p": at + Vector2(0, -24), "n": eggs})
		_n += 1
		if _n % 30 or eggs <= 0:
			return
		if _hot():
			warm += 0.25
			if warm >= 2.0:
				warm = 0.0
				_hatch()
		else:
			warm = maxf(0.0, warm - 0.25)

	func _hot() -> bool:
		for w: Wiggly in world.wigglies():
			if w.kind == "blaze" and w.com.distance_to(at) < 160.0:
				return true
		for f: Dictionary in world.fires:
			if (f.p as Vector2).distance_to(at) < 160.0:
				return true
		for f: Fighter in world.fighters():
			if f.burning > 0.0 and f.center().distance_to(at) < 160.0:
				return true
		return false

	static func babies(w: World) -> int:
		var n := 0
		for f: Fighter in w.fighters():
			if String(f.def.get("cat", "")) == "Dinos" and f.size <= 0.62:
				n += 1
		return n

	func _hatch() -> void:
		taps = 0
		if babies(world) >= MOST_BABIES:
			fx("full", {"p": at + Vector2(0, -24)})
			return
		eggs -= 1
		var type: String = kinds[eggs % kinds.size()]
		var f := world.spawn_fighter(type, at + Vector2(0, -60), "wild", "peaceful", float(SIZES.get(type, 0.4)), false)
		if f:
			f.home = f.center()
		fx("hatch", {"p": at + Vector2(0, -24), "n": eggs})

	func on_fx(k: String, a: Dictionary) -> void:
		if puppet and a.has("n"):
			eggs = clampi(int(a.n), 0, 3)
		if k == "tap" or k == "hatch" or k == "full":
			_wob = clock()
		queue_redraw()

	func animate(_d: float) -> void:
		if clock() - _wob < 0.8:
			queue_redraw()

	func save() -> Variant:
		return eggs

	func load_state(d: Variant) -> void:
		if d is float or d is int:
			eggs = clampi(int(d), 0, 3)
			queue_redraw()

	func net() -> int:
		return eggs

	func apply_net(v: int) -> void:
		if v != eggs:
			eggs = clampi(v, 0, 3)
			queue_redraw()

	func _draw() -> void:
		var wob := sin((clock() - _wob) * 30.0) * 0.25 * maxf(0.0, 1.0 - (clock() - _wob) / 0.8)
		for i in eggs:
			var c := at + Vector2(-26 + i * 26, -26)
			draw_set_transform(c, wob * (1.0 if i % 2 else -1.0), Vector2.ONE)
			draw_colored_polygon(Art.ellipse(Vector2.ZERO, 15.0, 20.0, 18), Color("fff4d6"))
			for s in 4:
				draw_circle(Vector2(-6 + s * 4, -8 + (s % 2) * 10), 2.5, [Color("a1887f"), Color("81c784"), Color("ffb74d")][i % 3])
			draw_set_transform(Vector2.ZERO)
		draw_colored_polygon(Art.ellipse(at + Vector2(0, -6), 64.0, 16.0, 24), Color("8d6e63"))
		for i in 9:
			var x := -56.0 + i * 14.0
			draw_line(at + Vector2(x, -14 + (i % 3) * 4), at + Vector2(x + 22, -2 - (i % 2) * 6), Color("6d4c41"), 3.0, true)


## ⚫ A sticky tar pit: whatever goes in gets slow and gloopy (people get stuck).
class TarPit extends SetPiece:
	const X0 := -720.0
	const X1 := -480.0
	var top := PackedVector2Array()
	var _in := {}
	var _n := 0
	var _gloop := -10.0

	func build() -> void:
		z_index = -1
		for i in 13:
			var x := lerpf(X0, X1, i / 12.0)
			top.append(Vector2(x, ground_at(x)))

	func surface(x: float) -> float:
		var u := clampf((x - X0) / (X1 - X0) * 12.0, 0.0, 12.0)
		var i := mini(int(u), 11)
		return lerpf(top[i].y, top[i + 1].y, u - i)

	func step(dt: float) -> void:
		_n += 1
		if _n % 6:
			return
		var seen := {}
		for o in world.all_things():
			var p := pos_of(o)
			if p.x < X0 or p.x > X1:
				continue
			var gy := surface(p.x)
			if p.y + low_of(o) < gy - 14.0 or p.y > gy + 40.0:
				continue
			var uid: int = o.uid
			seen[uid] = true
			if not _in.has(uid) and clock() - _gloop > 0.3:
				_gloop = clock()
				fx("gloop", {"p": Vector2(p.x, gy)})
			if o is Fighter:
				(o as Fighter).stick(0.5)
			else:
				drag(o, 0.08, dt * 6.0)
		_in = seen

	func animate(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var pts := PackedVector2Array()
		for p: Vector2 in top:
			pts.append(p + Vector2(0, -3))
		for i in range(top.size() - 1, -1, -1):
			pts.append(top[i] + Vector2(0, 14 + 6.0 * sin(i * 0.5)))
		draw_colored_polygon(pts, Color("1e1a24"))
		var hl := PackedVector2Array()
		for i in range(2, top.size() - 2):
			hl.append(top[i] + Vector2(0, 1))
		draw_polyline(hl, Color(0.55, 0.5, 0.75, 0.35), 2.0, true)
		var t := clock()
		for i in 4:
			var ph := fmod(t * 0.7 + i * 0.37, 1.0)
			var x := lerpf(X0 + 20, X1 - 20, fmod(i * 0.61 + floorf(t * 0.7 + i * 0.37) * 0.29, 1.0))
			var gy := surface(x)
			draw_arc(Vector2(x, gy), 3.0 + ph * 7.0, PI, TAU, 8, Color(0.3, 0.28, 0.38, 1.0 - ph), 2.0, true)


# ====================================================== ☁️ 🌙 🌋 updrafts
## 🌬️ Rising air: lifts whatever is inside (gravity times `k0` at the bottom,
## `k1` at the top, no faster than `max_up`), and either blows it sideways
## (`wind` px/s, holding it at its height) or keeps it in the middle. Can
## come and go: on for `on_for` seconds of every `period`.
class Updraft extends SetPiece:
	var area := Rect2()
	var k0 := 1.4
	var k1 := 0.6
	var max_up := 300.0
	var wind := 0.0
	var period := 0.0
	var on_for := 0.0
	var offset := 0.0
	var look := "air"            # air | heat | moon
	var _in: Array = []
	var _n := 0

	func _init(r: Rect2, lift0: float, lift1: float, up_max: float, side: float, per: float, on: float, off: float, kind: String) -> void:
		area = r
		k0 = lift0
		k1 = lift1
		max_up = up_max
		wind = side
		period = per
		on_for = on
		offset = off
		look = kind

	func is_on(t: float) -> bool:
		return period <= 0.0 or fmod(t + offset, period) < on_for

	func step(dt: float) -> void:
		_n += 1
		if _n % 4 == 0:
			_in = []
			if is_on(clock()):
				for o in world.all_things():
					if area.has_point(pos_of(o)) and movable(o):
						_in.append(o)
		if _in.is_empty():
			return
		var g := world.gravity_vec().y
		for o in _in:
			if not is_instance_valid(o) or not movable(o):
				continue
			var p := pos_of(o)
			if not area.has_point(p):
				continue
			var v := vel_of(o)
			var acc := Vector2.ZERO
			if wind != 0.0:
				acc.x = (wind - v.x) * 2.0
				acc.y = -g - v.y * 4.0
			else:
				var k := lerpf(k0, k1, clampf((area.end.y - p.y) / area.size.y, 0.0, 1.0))
				acc.y = -g * k if v.y > -max_up else -g * minf(k, 1.0)
				acc.x = (area.get_center().x - p.x) * 1.2 - v.x * 0.8
			push(o, acc, dt)

	func animate(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var t := clock()
		var fade := 1.0
		if period > 0.0:
			var ph := fmod(t + offset, period)
			fade = clampf(minf(ph / 0.5, (on_for - ph) / 0.5), 0.0, 1.0) if ph < on_for else 0.0
			if ph > period - 1.0:
				fade = 0.25 * (1.0 - (period - ph))      # a little shimmer before it starts
		if fade <= 0.0:
			return
		var col := {"air": Color(1, 1, 1, 0.55), "heat": Color(1.0, 0.6, 0.25, 0.45), "moon": Color(0.75, 0.6, 1.0, 0.5)}.get(look, Color(1, 1, 1, 0.5)) as Color
		col.a *= fade
		var n := 14
		for i in n:
			var f := fmod(i * 0.618, 1.0)
			if wind != 0.0:
				var x := area.position.x + fmod(t * wind * 0.8 + i * 97.0, area.size.x)
				var y := area.position.y + 14.0 + f * (area.size.y - 28.0)
				draw_line(Vector2(x, y), Vector2(x - 40.0 * signf(wind), y), col, 2.0, true)
			else:
				var y := area.end.y - fmod(t * 160.0 + i * 131.0, area.size.y)
				var x := area.position.x + 10.0 + f * (area.size.x - 20.0) + sin(t * 2.0 + i) * 8.0
				draw_line(Vector2(x, y), Vector2(x + sin(t * 3.0 + i) * 4.0, y + 34.0), col, 2.0, true)
		if look == "moon":
			draw_rect(area, Color(0.7, 0.55, 1.0, 0.05 * fade))


## 🪨 A small asteroid drifting round and round in the low gravity: hop on
## for a ride.
class Asteroid extends SetPiece:
	const PTS := [Vector2(-65, -10), Vector2(-40, -18), Vector2(0, -20), Vector2(40, -17), Vector2(65, -8), Vector2(50, 14), Vector2(10, 22), Vector2(-45, 16)]
	var c := Vector2.ZERO
	var rx := 150.0
	var ry := 60.0
	var phase := 0.0
	var period := 22.0
	var rock: AnimatableBody2D

	func _init(center: Vector2, ax: float, ay: float, ph: float) -> void:
		c = center
		rx = ax
		ry = ay
		phase = ph

	func build() -> void:
		rock = make_body("moving", 1.0, 0.1) as AnimatableBody2D
		add_poly(rock, PackedVector2Array(PTS), true)
		art(rock, _draw_rock)
		_pose()

	func _pose() -> void:
		var a := TAU * clock() / period + phase
		rock.position = c + Vector2(cos(a) * rx, sin(a) * ry)

	func step(_dt: float) -> void:
		_pose()

	func animate(_d: float) -> void:
		if puppet:
			_pose()

	func _draw_rock(ci: CanvasItem) -> void:
		ci.draw_colored_polygon(PackedVector2Array(PTS), Color("7d7fa6"))
		ci.draw_polyline(PackedVector2Array([PTS[0], PTS[1], PTS[2], PTS[3], PTS[4]]), Color("b8bbe0"), 4.0, true)
		ci.draw_circle(Vector2(-20, 4), 7.0, Color("5b5d86"), true, -1.0, true)
		ci.draw_circle(Vector2(24, 6), 5.0, Color("5b5d86"), true, -1.0, true)


# ========================================================== ☁️ Cloud Kingdom
## 🌈 A rainbow slide from the top of the wind lane down onto the middle
## island (nothing slows you down on it).
class RainbowSlide extends SetPiece:
	const A := Vector2(-470, -262)
	const B := Vector2(-40, 56)
	const COLS := [Color("ff5a5a"), Color("ff9f43"), Color("ffd43b"), Color("5cc94a"), Color("4aa8ff"), Color("b06cff")]
	var pts := PackedVector2Array()

	func build() -> void:
		var b := make_body("static", 0.0, 0.0)
		for i in 25:
			var u := i / 24.0
			pts.append(Vector2(lerpf(A.x, B.x, u), A.y + (B.y - A.y) * (0.5 - 0.5 * cos(u * PI))))
		for i in 24:
			add_poly(b, PackedVector2Array([pts[i], pts[i + 1], pts[i + 1] + Vector2(0, 18), pts[i] + Vector2(0, 18)]))

	func _draw() -> void:
		for k in COLS.size():
			var band := PackedVector2Array()
			for p: Vector2 in pts:
				band.append(p + Vector2(0, 1.5 + k * 3.0))
			draw_polyline(band, COLS[k], 3.4, true)
		for c: Vector2 in [A + Vector2(-8, 18), B + Vector2(6, 10)]:
			for k in 3:
				draw_circle(c + Vector2(-18 + k * 18, -(k % 2) * 8), 16.0, Color.WHITE, true, -1.0, true)


## 🫧 A bouncy poof cloud: land on it and POOF, it throws you high (and
## over to somewhere else, if it has a `toss`).
class PoofCloud extends SetPiece:
	var at := Vector2.ZERO
	var toss := 0.0          # how fast it throws you sideways (px/s)
	var _t0 := -10.0
	var _n := 0

	func _init(p: Vector2, sideways := 0.0) -> void:
		at = p
		toss = sideways

	func build() -> void:
		var b := make_body("static", 0.6, 0.3)
		add_box(b, Rect2(at.x - 70, at.y - 10, 140, 20), true)

	func step(_dt: float) -> void:
		_n += 1
		if _n % 2:
			return
		var hit := false
		for o in things_in(world, Rect2(at.x - 78, at.y - 130, 156, 124)):
			var v := vel_of(o)
			if v.y > 100.0 and pos_of(o).y + low_of(o) > at.y - 28.0:
				var vx := toss + randf_range(-40.0, 40.0) if toss != 0.0 else 0.0
				launch(o, Vector2(0, -1000))
				if vx != 0.0:
					kick(o, Vector2(vx - vel_of(o).x, 0.0))
				hit = true
		if hit and clock() - _t0 > 0.15:
			fx("poof", {"p": at + Vector2(0, -10)})

	func on_fx(k: String, _a: Dictionary) -> void:
		if k == "poof":
			_t0 = clock()

	func animate(_d: float) -> void:
		if clock() - _t0 < 0.6:
			queue_redraw()

	func _draw() -> void:
		var t := clock() - _t0
		var sq := 0.25 * sin(minf(t, 0.6) / 0.6 * PI * 3.0) * maxf(0.0, 1.0 - t / 0.6)
		draw_set_transform(at, 0.0, Vector2(1.0 + sq, 1.0 - sq))
		for b: Array in [[Vector2(-44, 0), 26.0], [Vector2(0, -12), 34.0], [Vector2(44, 0), 26.0], [Vector2(-20, 8), 24.0], [Vector2(22, 8), 24.0]]:
			draw_circle(b[0] + Vector2(0, 4), b[1], Color("cfdcff"), true, -1.0, true)
			draw_circle(b[0], b[1], Color.WHITE, true, -1.0, true)
		draw_circle(Vector2(-12, -10), 3.0, Color("2d3436"))
		draw_circle(Vector2(12, -10), 3.0, Color("2d3436"))
		draw_arc(Vector2(0, -4), 7.0, 0.3, PI - 0.3, 8, Color("2d3436"), 2.0, true)
		draw_set_transform(Vector2.ZERO)


# ================================================================= 🌋 Volcano
## 🖤 Obsidian stepping stones across the lava lake (mind the gaps: the
## lava is still there to fall in). Booms break them, stone by stone, and
## they grow back after a while (once nothing's in the way).
class ObsidianBridge extends SetPiece:
	const X0 := -844.0
	const N := 4
	const W := 80.0
	const STEP := 136.0      # stone to stone (56 px gaps)
	const TOP := 300.0
	const HP := 90.0
	var hp := PackedFloat32Array()
	var broken := 0
	var regrow := PackedFloat32Array()
	var shapes: Array = []
	var _n := 0

	func build() -> void:
		hp.resize(N)
		hp.fill(HP)
		regrow.resize(N)
		var b := make_body("static", 0.8, 0.05)
		for i in N:
			shapes.append(add_box(b, _slab(i)))

	func _slab(i: int) -> Rect2:
		return Rect2(X0 + i * STEP, TOP, W, 18)

	func blast(p: Vector2, r: float, dmg: float) -> void:
		for i in N:
			if broken & (1 << i):
				continue
			var d := p.distance_to(_slab(i).get_center())
			if d < r:
				hp[i] -= dmg * 2.2 * (1.0 - d / r)
				if hp[i] <= 0.0:
					regrow[i] = 20.0
					fx("crack", {"i": i, "p": _slab(i).get_center()})

	func step(_dt: float) -> void:
		if broken == 0:
			return
		_n += 1
		if _n % 30:
			return
		for i in N:
			if not (broken & (1 << i)):
				continue
			regrow[i] -= 0.25
			if regrow[i] <= 0.0 and things_in(world, _slab(i).grow(30.0)).is_empty():
				hp[i] = HP
				fx("mend", {"i": i, "p": _slab(i).get_center()})

	func on_fx(k: String, a: Dictionary) -> void:
		var i := clampi(int(a.get("i", 0)), 0, N - 1)
		if k == "crack":
			_set_broken(broken | (1 << i))
		elif k == "mend":
			_set_broken(broken & ~(1 << i))

	func _set_broken(mask: int) -> void:
		broken = mask
		for i in N:
			var gone := (broken & (1 << i)) != 0
			if gone:
				hp[i] = 0.0
			elif hp[i] <= 0.0:
				hp[i] = HP
			if not puppet and shapes[i].disabled != gone:
				(shapes[i] as CollisionShape2D).set_deferred("disabled", gone)
		queue_redraw()

	func save() -> Variant:
		return broken

	func load_state(d: Variant) -> void:
		if d is float or d is int:
			_set_broken(int(d) & 15)
			for i in N:
				regrow[i] = 20.0

	func net() -> int:
		return broken

	func apply_net(v: int) -> void:
		if v != broken:
			_set_broken(v & 15)

	func _draw() -> void:
		for i in N:
			if broken & (1 << i):
				continue
			var r := _slab(i)
			draw_colored_polygon(Art.rr(r, 4.0), Color("1c1426"))
			draw_line(r.position + Vector2(8, 3), r.position + Vector2(W - 20, 3), Color(0.7, 0.45, 1.0, 0.6), 2.0)
			draw_line(r.position + Vector2(20, 9), r.position + Vector2(36, 14), Color(0.55, 0.35, 0.85, 0.5), 2.0)
			if hp[i] < HP * 0.6:
				draw_line(r.position + Vector2(50, 0), r.position + Vector2(58, 18), Color(1.0, 0.55, 0.2), 2.0)


# ============================================================ 📐 Blank Canvas
## 🚩 Little flags every 2 metres along the floor (100 px is a metre).
class DistanceFlags extends SetPiece:
	func build() -> void:
		z_index = -1

	func _draw() -> void:
		for i in range(-7, 8):
			var x := i * 200.0
			draw_line(Vector2(x, 300), Vector2(x, 252), Color("dfe6e9"), 3.0)
			draw_colored_polygon(PackedVector2Array([Vector2(x, 252), Vector2(x + 26, 259), Vector2(x, 266)]), Color("ff5a5a") if i % 5 == 0 else Color("ffd43b"))
			Art.text(self, "%d m" % (i * 2), Vector2(x, 286), 16, Color(1, 1, 1, 0.85))


## 📡 A speed-trap radar sign: shows how fast things zoom past it.
class SpeedTrap extends SetPiece:
	const X := 500.0
	var shown := 0            # km/h on the sign
	var best := 0
	var _side := {}
	var _n := 0
	var _t0 := -10.0

	func step(_dt: float) -> void:
		_n += 1
		if _n % 3:
			return
		var seen := {}
		for o in world.all_things():
			var p := pos_of(o)
			if absf(p.x - X) > 220.0:
				continue
			var uid: int = o.uid
			var s := signf(p.x - X)
			seen[uid] = s
			var was: float = _side.get(uid, 0.0)
			if was != 0.0 and s != 0.0 and s != was:
				var v := vel_of(o).length()
				if v > 30.0:
					fx("radar", {"v": int(round(v * 0.036)), "p": Vector2(X, 150)})
		_side = seen

	func on_fx(k: String, a: Dictionary) -> void:
		if k == "radar":
			shown = clampi(int(a.get("v", 0)), 0, 9999)
			best = maxi(best, shown)
			_t0 = clock()
			queue_redraw()

	func net() -> int:
		return shown

	func apply_net(v: int) -> void:
		if v != shown:
			shown = v
			best = maxi(best, v)
			queue_redraw()

	func animate(_d: float) -> void:
		if clock() - _t0 < 1.0:
			queue_redraw()

	func _draw() -> void:
		draw_line(Vector2(X, 300), Vector2(X, 150), Color("b2bec3"), 6.0)
		var r := Rect2(X - 62, 80, 124, 74)
		draw_colored_polygon(Art.rr(r, 8.0), Color("2d3436"))
		draw_colored_polygon(Art.rr(r.grow(-6.0), 5.0), Color("111418"))
		var fresh := clock() - _t0 < 1.0 and fmod(clock() - _t0, 0.2) < 0.1
		var col := Color(2.0, 1.6, 0.3) if fresh else Color("ffd43b")
		Art.text(self, str(shown), Vector2(X, 108), 30, col)
		Art.text(self, "km/h", Vector2(X, 136), 14, Color(1, 1, 1, 0.7))
		Art.text(self, "best %d" % best, Vector2(X, 66), 14, Color(1, 1, 1, 0.8))
		for i in 3:
			draw_arc(Vector2(X + 70, 96), 8.0 + i * 7.0, -0.6, 0.6, 6, Color(1, 0.4, 0.4, 0.6), 2.0, true)
