class_name CharmArt
## Draws FighterCharm's cartoon charm for FighterArt and BeastArt: 👀 eyes
## that blink, look about and squint, a 🎉 cheering face, 💦 panic sweat,
## the 🎩 hats, a 🧣 scarf or 🦸 cape flowing behind (its points move in
## FighterCharm._rope_step) and the 💨 speed trail. Here or on a friend's copy
## (the style and the pose come with the snapshot). Not in the toy-box
## pictures (FighterArt.canvas): those stay as they are.

const INK := Color("1e1b2e")
const SWEAT := Color(0.6, 0.85, 1.0)
const GOLD := Color("f7c948")
const CREAM := Color("fff3d6")   # a scarf's knit, striped in the team's colour

## What's been drawn, for the tests (only while `counting`): name -> how many times.
static var counting := false
static var tally := {}
# (points to draw with, kept to use again: nothing new made each frame)
static var _quad := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
static var _quad_c := PackedColorArray([Color.WHITE])
static var _tri := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
static var _left := PackedVector2Array()    # (a cape's two edges)
static var _right := PackedVector2Array()
static var _mouth := PackedVector2Array()
static var _mouth_rim := PackedVector2Array()
static var _lid := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])

# The hats, round a head of radius 1 at (0, 0) facing right (y down).
const TOP_BRIM := [Vector2(-1.0, -0.94), Vector2(1.0, -0.94), Vector2(1.04, -0.74), Vector2(-1.04, -0.74)]
const TOP_CROWN := [Vector2(-0.62, -2.0), Vector2(0.62, -2.0), Vector2(0.58, -0.86), Vector2(-0.58, -0.86)]
const TOP_BAND := [Vector2(-0.59, -1.12), Vector2(0.59, -1.12), Vector2(0.58, -0.88), Vector2(-0.58, -0.88)]
const CROWN := [Vector2(-0.8, -0.7), Vector2(-0.92, -1.6), Vector2(-0.46, -1.12), Vector2(0.0, -1.75), Vector2(0.46, -1.12),
	Vector2(0.92, -1.6), Vector2(0.8, -0.7)]
const CAP_BRIM := [Vector2(0.3, -0.5), Vector2(1.62, -0.42), Vector2(1.56, -0.26), Vector2(0.24, -0.32)]
const BOW_L := [Vector2(0.0, 0.0), Vector2(-0.62, -0.36), Vector2(-0.56, 0.34)]
const BOW_R := [Vector2(0.0, 0.0), Vector2(0.62, -0.36), Vector2(0.56, 0.34)]
const PARTY := [Vector2(-0.6, -0.74), Vector2(0.6, -0.74), Vector2(0.16, -2.25)]


static func _count(k: String) -> void:
	if counting:
		tally[k] = int(tally.get(k, 0)) + 1


## Drawn for real in the playground (not a toy-box picture or a ghost)?
static func live(f) -> bool:
	return FighterArt.canvas == null and f.world != null


# ------------------------------------------------------------------ faces
## A person's eyes, in its head's space (facing right; `eye`: the front one,
## `rot`: how the head's turned): 👀 looking where FighterCharm._gaze says,
## shut a moment blinking, a determined squint angry, happily shut cheering.
static func eyes(ci: CanvasItem, f, eye: Vector2, r: float, s: float, mood: String, rot: float) -> void:
	var back := eye + Vector2(-r * 0.42, 0.0)
	var g := Vector2.ZERO
	var sp = null
	if FighterArt.canvas == null and f.world != null:   # (live)
		if f._cheer:
			ci.draw_arc(eye + Vector2(0.0, 1.2 * s), 2.4 * s, PI * 1.15, PI * 1.85, 6, INK, 1.8 * s, true)
			ci.draw_arc(back + Vector2(0.0, 1.2 * s), 2.2 * s, PI * 1.15, PI * 1.85, 6, INK, 1.8 * s, true)
			return
		if FighterCharm.blinking(f) and mood != "zapped" and mood != "scared":
			ci.draw_line(eye + Vector2(-2.3, 0.5) * s, eye + Vector2(2.3, 0.5) * s, INK, 1.6 * s, true)
			ci.draw_line(back + Vector2(-2.1, 0.5) * s, back + Vector2(2.1, 0.5) * s, INK, 1.6 * s, true)
			return
		var lk: Vector2 = f._look
		if rot != 0.0:
			lk = lk.rotated(-rot)
		g = Vector2(lk.x * float(f.facing) * 1.5, lk.y * 1.4) * s
		sp = f.world.charm
	if mood == "angry":
		# half shut under the frown, the tops cut off slanting down to the
		# nose: determined
		_half_eye(ci, eye + g, 2.6 * s)
		_half_eye(ci, back + g, 2.4 * s)
		_count("squint")
		return
	var big := 1.25 if mood == "scared" else 1.0   # (wide-eyed)
	ci.draw_circle(eye + g, 2.2 * s * big, INK, true, -1.0, true)
	ci.draw_circle(back + g, 2.0 * s * big, INK, true, -1.0, true)
	if sp != null and not sp.big:   # (a twinkle: not in a big fight, everyone's tiny there)
		ci.draw_circle(eye + g + Vector2(-0.75, -0.8) * s, 0.75 * s, Color(1, 1, 1, 0.9), true, -1.0, true)


## The bottom half of an eye at `p`, its top cut off slanting down to the front.
static func _half_eye(ci: CanvasItem, p: Vector2, rr: float) -> void:
	for i in _lid.size():
		var a := 0.24 + PI * float(i) / float(_lid.size() - 1)
		_lid[i] = p + Vector2(cos(a), sin(a)) * rr
	ci.draw_colored_polygon(_lid, INK)


## A beast's eye (at `eye`, radius `er`) half shut: an eyelid of colour `col`.
static func lid(ci: CanvasItem, eye: Vector2, er: float, col: Color) -> void:
	for i in _lid.size():
		var a := PI + PI * float(i) / float(_lid.size() - 1)
		_lid[i] = eye + Vector2(cos(a) * er * 1.08, sin(a) * er * 1.08 + er * 0.25)
	ci.draw_colored_polygon(_lid, col)


## A big open happy mouth (🎉 cheering), in the head's space.
static func cheer_mouth(ci: CanvasItem, r: float) -> void:
	var c := Vector2(r * 0.36, r * 0.24)
	if _mouth.size() != 9:
		_mouth.resize(9)
		_mouth_rim.resize(10)
	for i in 9:
		var a := PI * float(i) / 8.0
		_mouth[i] = c + Vector2(cos(a) * r * 0.34, sin(a) * r * 0.38)
	_mouth_rim[9] = _mouth[0]
	ci.draw_colored_polygon(_mouth, Color("6b1d2a"))
	ci.draw_circle(c + Vector2(0.0, r * 0.24), r * 0.12, Color("ff8095"), true, -1.0, true)
	for i in 9:
		_mouth_rim[i] = _mouth[i]
	ci.draw_polyline(_mouth_rim, INK, 1.5, true)
	_count("cheer")


## A shivering mouth (🥶 brrr), in the head's space.
static func cold_mouth(ci: CanvasItem, r: float, tm: float) -> void:
	var w := sin(tm * 60.0) * r * 0.04
	ci.draw_polyline(PackedVector2Array([Vector2(r * 0.05, r * 0.45 + w), Vector2(r * 0.2, r * 0.38 - w), Vector2(r * 0.35, r * 0.45 + w),
		Vector2(r * 0.5, r * 0.38 - w), Vector2(r * 0.65, r * 0.45 + w)]), INK, 1.6, true)


## 💦 Panic sweat, in the head's space round `o` (a head of radius `r`,
## facing right): a drop running down the forehead, and little ones flying off.
static func sweat(ci: CanvasItem, f, o: Vector2, r: float, s: float) -> void:
	if not live(f):
		return
	var tm: float = f.t
	var k := fposmod(tm * 1.3, 1.0)
	_drop(ci, o + Vector2(r * 0.92, -r * 0.62 + k * r * 0.55), 2.4 * s, 1.0 - k * 0.6)
	for i in 2:
		var q := fposmod(tm * 2.0 + float(i) * 0.5, 1.0)
		_drop(ci, o + Vector2(-r * (0.75 + q * 0.9), -r * (0.75 + sin(q * PI) * 0.55) + q * q * r * 0.9), 1.8 * s, 1.0 - q)
	_count("sweat")


static func _drop(ci: CanvasItem, p: Vector2, rr: float, a: float) -> void:
	var col := Color(SWEAT.r, SWEAT.g, SWEAT.b, 0.95 * a)
	ci.draw_circle(p, rr, col, true, -1.0, true)
	_tri[0] = p + Vector2(-rr * 0.92, -rr * 0.35)
	_tri[1] = p + Vector2(0.0, -rr * 2.3)
	_tri[2] = p + Vector2(rr * 0.92, -rr * 0.35)
	ci.draw_colored_polygon(_tri, col)
	ci.draw_circle(p + Vector2(-rr * 0.35, -rr * 0.2), rr * 0.3, Color(1, 1, 1, 0.8 * a), true, -1.0, true)


# ------------------------------------------------------------------ 🎩 hats
## Hat `id` on a head of radius `r` round (0, 0), facing right (a person's
## head space, or a beast's: see beast_front). `team`: its team's colour (a cap).
static func hat(ci: CanvasItem, id: String, r: float, team: Color) -> void:
	_count("hat")
	match id:
		"top":
			var piv := Vector2(0.0, -0.85)
			var tilt := -0.14
			_shape(ci, TOP_CROWN, r, piv, tilt, Color("2b2838"), INK)
			_shape(ci, TOP_BAND, r, piv, tilt, Color("d63c4a"))
			_shape(ci, TOP_BRIM, r, piv, tilt, Color("2b2838"), INK)
			var a := _at(Vector2(-0.42, -1.85), r, piv, tilt)
			var b := _at(Vector2(-0.42, -1.2), r, piv, tilt)
			ci.draw_line(a, b, Color(1, 1, 1, 0.3), maxf(1.0, r * 0.12), true)
		"crown":
			var piv := Vector2(0.0, -0.8)
			var tilt := 0.1
			_shape(ci, CROWN, r, piv, tilt, GOLD, Color("a87412"))
			for p: Vector2 in [Vector2(-0.92, -1.6), Vector2(0.0, -1.75), Vector2(0.92, -1.6)]:
				ci.draw_circle(_at(p, r, piv, tilt), r * 0.12, Color("fff3b0"), true, -1.0, true)
			ci.draw_circle(_at(Vector2(0.0, -0.95), r, piv, tilt), r * 0.15, Color("e63946"), true, -1.0, true)
			ci.draw_circle(_at(Vector2(-0.5, -0.88), r, piv, tilt), r * 0.1, Color("4dabf7"), true, -1.0, true)
			ci.draw_circle(_at(Vector2(0.5, -0.88), r, piv, tilt), r * 0.1, Color("51cf66"), true, -1.0, true)
		"cap":
			# the top of the head, in the team's colour, and a peak out the front
			var dome := PackedVector2Array()
			var a0 := PI + 0.36
			var a1 := TAU - 0.36
			for i in 11:
				var a := lerpf(a0, a1, float(i) / 10.0)
				dome.append(Vector2(cos(a), sin(a)) * r * 1.07)
			ci.draw_colored_polygon(dome, team)
			dome.append(dome[0])
			ci.draw_polyline(dome, team.darkened(0.45), 1.5, true)
			_shape(ci, CAP_BRIM, r, Vector2.ZERO, 0.0, team.darkened(0.25), team.darkened(0.5))
			ci.draw_circle(Vector2(0.0, -r * 1.06), r * 0.13, team.lightened(0.3), true, -1.0, true)
		"bow":
			var piv := Vector2(-0.3, -0.92)
			var pink := Color("ff6fb5")
			_shape(ci, BOW_L, r * 0.85, Vector2.ZERO, -0.35, pink, Color("b8336f"), piv * r)
			_shape(ci, BOW_R, r * 0.85, Vector2.ZERO, -0.35, pink, Color("b8336f"), piv * r)
			ci.draw_circle(piv * r, r * 0.16, Color("e0458f"), true, -1.0, true)
		"party":
			var piv := Vector2(0.0, -0.8)
			var tilt := 0.2
			var cone := _shape(ci, PARTY, r, piv, tilt, Color("ffd43b"), INK)
			# stripes round it, and a pom-pom on top
			for k: float in [0.35, 0.65]:
				ci.draw_line(cone[0].lerp(cone[2], k), cone[1].lerp(cone[2], k), Color("ff5fa2") if k < 0.5 else Color("4dabf7"), maxf(1.5, r * 0.16), true)
			ci.draw_circle(cone[2], r * 0.22, Color.WHITE, true, -1.0, true)
			ci.draw_arc(cone[2], r * 0.22, 0.0, TAU, 10, Color(0.7, 0.7, 0.75), 1.0, true)


## Unit point `p` of a hat, `r` big, tilted `tilt` about unit point `piv`.
static func _at(p: Vector2, r: float, piv: Vector2, tilt: float) -> Vector2:
	return piv * r + ((p - piv) * r).rotated(tilt)


## A hat's piece: unit points `pts`, `r` big, tilted about `piv`, filled
## `col` and edged `edge` (if it has any alpha), moved by `off`.
static func _shape(ci: CanvasItem, pts: Array, r: float, piv: Vector2, tilt: float, col: Color, edge := Color(0, 0, 0, 0), off := Vector2.ZERO) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(pts.size())
	for i in pts.size():
		out[i] = off + _at(pts[i], r, piv, tilt)
	ci.draw_colored_polygon(out, col)
	if edge.a > 0.0:
		var ring := out.duplicate()
		ring.append(out[0])
		ci.draw_polyline(ring, edge, 1.4, true)
	return out


# ----------------------------------------------------- 🧣 scarves and capes
## Behind the body (in the world's space): a cape, or a person's scarf's
## flowing end (a beast's goes over its shoulder: beast_scarf).
static func wrap_behind(ci: CanvasItem, f) -> void:
	var r: PackedVector2Array = f._rope
	var n := r.size()
	if n < 2 or not live(f) or (f.beast and f.style_wrap != "cape"):
		return
	_count("wrap")
	var s: float = f.size * (1.5 if f.beast else 1.0)
	var col: Color = f.team_color()
	if f.style_wrap != "cape":
		_scarf_tail(ci, r, col, s)
		return
	var cloth := col.darkened(0.12)
	var lining := col.darkened(0.5)
	if _left.size() != n:
		_left.resize(n)
		_right.resize(n)
	for i in n:
		var nrm := (r[mini(i + 1, n - 1)] - r[maxi(i - 1, 0)]).normalized().orthogonal()
		var w := lerpf(4.5, 13.0, float(i) / float(n - 1)) * s
		_left[i] = r[i] + nrm * w
		_right[i] = r[i] - nrm * w
	_quad_c[0] = cloth
	for i in range(1, n):
		# (quads, drawn as they are: a cape folded over on itself can't trip
		# up the triangulating that draw_colored_polygon does)
		_quad[0] = _left[i - 1]
		_quad[1] = _left[i]
		_quad[2] = _right[i]
		_quad[3] = _right[i - 1]
		ci.draw_primitive(_quad, _quad_c, PackedVector2Array())
	ci.draw_polyline(_left, lining, 1.6, true)
	ci.draw_polyline(_right, lining, 1.6, true)
	ci.draw_line(_left[n - 1], _right[n - 1], GOLD, 2.2 * s, true)


## A scarf's end along points `r`: cream knit with stripes of the team's
## colour.
static func _scarf_tail(ci: CanvasItem, r: PackedVector2Array, col: Color, s: float) -> void:
	var n := r.size()
	var w := 6.0 * s
	ci.draw_polyline(r, col.darkened(0.45), w + 2.0, true)
	ci.draw_polyline(r, CREAM, w, true)
	for i in range(1, n - 1, 2):
		ci.draw_line(r[i], r[i].lerp(r[i + 1], 0.5), col, w, true)
	ci.draw_line(r[n - 1].lerp(r[n - 2], 0.3), r[n - 1], col, w, true)   # (and at the end)


## In front: a scarf wound round the neck, or a cape's gold clasp. `at`: the
## neck (in the body's own drawn space), `rot`: how far the body's turned.
static func wrap_front(ci: CanvasItem, f, at: Vector2, rot: float) -> void:
	if f.style_wrap == "" or not live(f):
		return
	var s: float = f.size
	if f.style_wrap == "cape":
		ci.draw_circle(at, 2.8 * s, INK, true, -1.0, true)
		ci.draw_circle(at, 2.2 * s, GOLD, true, -1.0, true)
		return
	var side := Vector2(1.0, 0.0).rotated(rot) * 6.0 * s
	var down := Vector2(0.0, 1.0).rotated(rot) * 1.6 * s
	_band(ci, at - side + down, at + side - down, f.team_color(), 7.0 * s)


## A scarf's band round a neck, from `a` to `b`: cream, with a stripe.
static func _band(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, w: float) -> void:
	ci.draw_line(a, b, col.darkened(0.45), w + 2.0, true)
	ci.draw_line(a, b, CREAM, w, true)
	ci.draw_line(a.lerp(b, 0.38), a.lerp(b, 0.62), col, w, true)


# ------------------------------------------------------------------ beasts
## A beast's 🧣 scarf: wound round its neck, the end flapping over its
## shoulder (in the world's space: its points are where they're drawn).
static func beast_scarf(ci: CanvasItem, f) -> void:
	var r: PackedVector2Array = f._rope
	if f.style_wrap != "scarf" or r.size() < 2 or not live(f):
		return
	_count("wrap")
	var s: float = f.size
	var col: Color = f.team_color()
	_scarf_tail(ci, r, col, s * 1.2)
	var d: Dictionary = f.def
	var thick := maxf(5.0, float(d.get("head", 20.0)) * s * (0.55 if d.get("long_neck", false) else 0.8))
	var along := FighterCharm.beast_head(f) - r[0]
	if along.length_squared() < 1.0:
		along = Vector2.UP
	var side := along.normalized().orthogonal() * (thick * 0.5 + 2.5 * s)
	_band(ci, r[0] - side, r[0] + side, col, 7.0 * s)


## A beast's 🎩 hat, on its head, standing or a ragdoll (in the current
## FighterArt.outer: hopping along).
static func beast_front(ci: CanvasItem, f) -> void:
	if not live(f) or not FighterCharm.hat_shows(f):
		return
	var s: float = f.size
	var d: Dictionary = f.def
	var hr := float(d.get("head", 20.0)) * s
	var xf: Transform2D
	var standing: bool = (f.puppet and String(f.net.get("st", "stand")) == "stand") or (not f.puppet and f.state == "stand")
	if standing:
		var bob := sin(float(f.walk) * 2.0) * 2.0 * s * clampf(absf(float(f.move)), 0.0, 1.0)
		var at: Vector2 = BeastParts.body_mid(f, f.center()) + f.flipped(BeastParts.head_spot(f) + Vector2(0.0, bob))
		xf = Transform2D(0.0, Vector2(f.facing, 1.0), 0.0, at)
	else:
		xf = Transform2D(float(f.limb_xform("head").get_rotation()), Vector2(f.facing, 1.0), 0.0, f.limb_xform("head").origin)
	# (on top of the head's oval: forward a little, and a bit up)
	ci.draw_set_transform_matrix(FighterArt.outer * xf * Transform2D(0.0, Vector2(hr * 0.3, -hr * 0.12)))
	hat(ci, String(f.style_hat), hr * 0.62, f.team_color())
	ci.draw_set_transform_matrix(FighterArt.outer)


# ------------------------------------------------------------------ 💨
## The speed trail: fading copies of a ragdoll flying fast, oldest first
## (FighterCharm._record), in the world's space.
static func trail(ci: CanvasItem, f) -> void:
	var n: int = f._ghost_n
	if n <= 0 or not live(f):
		return
	_count("trail")
	var base_col: Color = f.def.get("color", Color("8e6e53")) if f.beast else f.team_color()
	if f.paint.a > 0.0:
		base_col = f.paint
	var col := base_col.lightened(0.35)
	var gw: PackedFloat32Array = f._ghost_w
	var gp: PackedVector2Array = f._ghosts
	for j in n:
		var slot := posmod(int(f._ghost_i) - n + j, FighterCharm.GHOSTS)
		var c := Color(col.r, col.g, col.b, 0.1 + 0.32 * float(j + 1) / float(n))
		var at := slot * FighterCharm.MAX_SEGS
		for i in FighterCharm.MAX_SEGS:
			var w := gw[at + i]
			if w == 0.0:
				continue
			var p := gp[(at + i) * 2]
			if w < 0.0:
				ci.draw_circle(p, -w, c, true, -1.0, true)
			else:
				ci.draw_line(p, gp[(at + i) * 2 + 1], c, w, true)
