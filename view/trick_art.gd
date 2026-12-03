class_name TrickArt
## Draws the cartoon limb tricks (FighterTricks): wooden sockets where a limb
## popped off (and the popped limbs themselves, toys with a wooden peg),
## limbs stretched thin like rubber, band-aids and a Medic's glowing heart
## plasters, dizzy stars, a sore hand, what a fighter wears (🚀 jetpack and
## its flames, 🪂 parachute, 🟢 bouncy boots), a helmet knocked off (a toy
## that keeps its look) or on a beast's head; and their effects and sounds.
## Here or on a friend's copy: it all goes by FighterTricks.look.

const TOY_IDS := ["pop_arm", "pop_leg", "jetpack", "parachute", "bouncy_boots"]
const INK := Color("1e1b2e")
const WOOD := Color("d4a373")
const PLASTER := Color("e9c48f")
const BOOT := Color("2ecc71")


static func _ci(f) -> CanvasItem:
	return FighterArt.canvas if FighterArt.canvas != null else f


# ------------------------------------------------------------------ toys
## A popped limb, or something to wear lying about (Art.draw_toy, in the toy's
## own space: `s` its size, `f` which way it faces).
static func draw_toy(ci: CanvasItem, t, col: Color, _s: float, _f: float, tm: float) -> void:
	var w: float = t.w
	var h: float = t.h
	match String(t.id):
		"pop_arm", "pop_leg":
			var arm: bool = t.id == "pop_arm"
			var a := Vector2(-w * 0.5 + h * 0.5, 0)
			var b := Vector2(w * 0.5 - h * 0.6, 0)
			ci.draw_line(a, b, col.darkened(0.45), h + 3.0, true)
			ci.draw_line(a, b, col, h, true)
			if arm:
				ci.draw_circle(b, h * 0.62, Color("f6d7b0"), true, -1.0, true)   # the hand
				ci.draw_arc(b, h * 0.62, 0, TAU, 12, Color("f6d7b0").darkened(0.35), 1.2, true)
			else:
				ci.draw_circle(b + Vector2(1.0, 0), h * 0.62, INK, true, -1.0, true)   # the shoe
			# the wooden peg it pops back in by
			ci.draw_circle(Vector2(-w * 0.5 + h * 0.35, 0), h * 0.55, WOOD, true, -1.0, true)
			ci.draw_arc(Vector2(-w * 0.5 + h * 0.35, 0), h * 0.55, 0, TAU, 12, WOOD.darkened(0.4), 1.4, true)
			ci.draw_circle(Vector2(-w * 0.5 + h * 0.35, 0), h * 0.18, WOOD.darkened(0.3), true, -1.0, true)
			if t.extra.has("home"):
				# floating home: sparkling
				var k := 0.5 + 0.5 * sin(tm * 14.0)
				ci.draw_circle(Vector2.ZERO, w * 0.45, Color(1.8, 1.7, 0.9, 0.12 + 0.1 * k), true, -1.0, true)
		"jetpack":
			_pack(ci, Vector2.ZERO, 0.0, 1.0, false, tm)
		"parachute":
			_chute_pack(ci, Vector2.ZERO, 0.0, 1.0)
		"bouncy_boots":
			for k: float in [-1.0, 1.0]:
				_boot(ci, Vector2(k * w * 0.24, -h * 0.1), 1.2, 1.0)


## A helmet knocked off someone, keeping its look (`t.letter`: "knight"...).
static func hat_toy(ci: CanvasItem, t, col: Color) -> void:
	var r: float = t.w * 0.42
	var sc := Vector2(float(t.size_scale) * float(t.facing), float(t.size_scale)) * Art._k
	ci.draw_set_transform(Art._o + Vector2(0.0, t.h * 0.5) * sc, 0.0, sc)
	FighterArt.helmet(ci, String(t.letter), r, 1.0, col if t.paint.a > 0.0 else Color("c0392b"))
	ci.draw_set_transform(Art._o, 0.0, sc)


# ------------------------------------------------------------------ people
## Ragdoll part transforms (FighterArt._rag_parts: name -> [middle, rotation,
## half length]) with stretched limbs made longer and thinner (a 4th entry:
## how much thinner).
static func stretched(parts: Dictionary, st: Dictionary, s: float) -> Dictionary:
	var out := parts.duplicate()
	for k in st:
		if not out.has(k):
			continue
		var e: Array = out[k]
		var px := float(st[k])
		var rot := float(e[1])
		var axis := Vector2(0, 1).rotated(rot)
		out[k] = [(e[0] as Vector2) + axis * px * 0.5, rot, float(e[2]) + px * 0.5,
			clampf(1.0 - 0.55 * px / (FighterTricks.POP * s), 0.4, 1.0)]
	return out


## Standing: where each part is drawn, as ragdoll parts are (name ->
## [middle, rotation, half length]).
static func stand_parts(f, c: Vector2, o: Dictionary) -> Dictionary:
	var sg := FighterRagdoll.person_segs(f, c, o)
	var out := {}
	for k in sg:
		var e: Array = sg[k]
		out[k] = [e[0], e[1], float(e[2]) * 0.5]
	return out


## What goes behind the body: a jetpack or a parachute pack on its back.
static func behind(f, ci: CanvasItem, lk: Dictionary, parts: Dictionary) -> void:
	var gear: Dictionary = lk.get("gear", FighterTricks.NONE)
	var back := String(gear.get("back", ""))
	if back == "" or not parts.has("torso"):
		return
	var s: float = f.size
	var e: Array = parts.torso
	var rot := float(e[1])
	var at: Vector2 = (e[0] as Vector2) + Vector2(-f.facing * 9.0 * s, -3.0 * s).rotated(rot)
	if back == "jetpack":
		_pack(ci, at, rot, s, lk.has("jet"), f.t)
	elif back == "parachute" and not lk.has("chute"):
		_chute_pack(ci, at, rot, s)


## What goes on top: wooden sockets where a limb popped off, strain lines on
## a stretched limb, band-aids and heart plasters, boots, an open parachute,
## a sore hand, dizzy stars.
static func front(f, ci: CanvasItem, lk: Dictionary, parts: Dictionary, _standing: bool) -> void:
	var s: float = f.size
	var tm: float = f.t
	var tor: Array = parts.get("torso", [])
	if tor.is_empty():
		return
	var trot := float(tor[1])
	var miss: Dictionary = lk.get("miss", FighterTricks.NONE)
	for k in miss:
		var y := -14.0 if String(k).begins_with("arm") else 14.0
		var p: Vector2 = (tor[0] as Vector2) + Vector2(0, y * s).rotated(trot)
		ci.draw_circle(p, 4.6 * s, WOOD.darkened(0.45), true, -1.0, true)
		ci.draw_circle(p, 3.6 * s, WOOD, true, -1.0, true)
		ci.draw_circle(p, 1.4 * s, WOOD.darkened(0.3), true, -1.0, true)
	var st: Dictionary = lk.get("st", FighterTricks.NONE)
	for k in st:
		var e: Array = parts.get(k, [])
		if e.is_empty():
			continue
		var px := float(st[k])
		var axis := Vector2(0, 1).rotated(float(e[1]))
		var side := axis.orthogonal() * 6.0 * s
		var n := clampi(int(px / (10.0 * s)), 1, 5)
		var a: Vector2 = (e[0] as Vector2) - axis * float(e[2])
		var len := float(e[2]) * 2.0
		for i in n:
			var q := a + axis * len * (float(i) + 1.0) / (n + 1.0)
			ci.draw_line(q - side, q - side * 0.5, Color(1, 1, 1, 0.8), 1.5, true)
			ci.draw_line(q + side * 0.5, q + side, Color(1, 1, 1, 0.8), 1.5, true)
	var pl: Dictionary = lk.get("pl", FighterTricks.NONE)
	for k in pl:
		var e: Array = parts.get(k, [])
		if e.is_empty():
			continue
		var at: Vector2 = e[0]
		var rot := float(e[1])
		if k == "head":
			at += Vector2(-f.facing * 5.0 * s, -6.0 * s)
			rot = -0.6 * f.facing
		if int(pl[k]) == 2:
			_heart(ci, at, 5.5 * s, rot, tm)
		else:
			_bandaid(ci, at, s, rot + PI * 0.5)
	var gear: Dictionary = lk.get("gear", FighterTricks.NONE)
	if String(gear.get("feet", "")) == "bouncy_boots":
		for side in ["f", "b"]:
			var e: Array = parts.get("shin_" + side, [])
			if e.is_empty():
				continue
			var foot: Vector2 = (e[0] as Vector2) + Vector2(0, float(e[2])).rotated(float(e[1]))
			_boot(ci, foot + Vector2(f.facing * 1.5 * s, 0), s, f.facing)
	if lk.has("chute"):
		_canopy(ci, parts, s, tm)
	if lk.has("sore") and parts.has("larm_f"):
		var e: Array = parts.larm_f
		var hand: Vector2 = (e[0] as Vector2) + Vector2(0, float(e[2])).rotated(float(e[1]))
		for i in 2:
			var a := tm * 3.0 + i * PI
			ci.draw_arc(hand, (6.0 + i * 3.0) * s, a, a + 1.0, 6, Color(1, 1, 1, 0.75), 1.5, true)
	if lk.has("dizzy") and parts.has("head"):
		_stars(ci, (parts.head[0] as Vector2) + Vector2(0, -15.0 * s), 13.0 * s, tm)


## A beast's bits: a helmet on its head, dizzy stars.
static func beast_bits(f) -> void:
	var ci := _ci(f)
	var s: float = f.size
	var hp: Vector2 = beast_head(f)
	var hr := float(f.def.get("head", 20.0)) * s
	if String(f.helmet) != "":
		ci.draw_set_transform_matrix(FighterArt.outer * Transform2D(0.0, Vector2(f.facing, 1.0), 0.0, hp + Vector2(0, -hr * 0.25)))
		FighterArt.helmet(ci, String(f.helmet), hr * 0.55, s, f.team_color())
		ci.draw_set_transform_matrix(FighterArt.outer)
	var lk := FighterTricks.look(f)
	if lk.has("dizzy"):
		ci.draw_set_transform_matrix(FighterArt.outer)
		_stars(ci, hp + Vector2(0, -hr * 0.8), hr * 0.7, f.t)


## Where a beast's head is (standing, a ragdoll, or a friend's copy).
static func beast_head(f) -> Vector2:
	var standing: bool = (f.puppet and String(f.net.get("st", "stand")) == "stand") or (not f.puppet and f.state == "stand")
	if standing:
		return f.center() + f.flipped(BeastParts.head_spot(f))
	var xf: Transform2D = f.limb_xform("head")
	return xf.origin


# ------------------------------------------------------------------ pieces
static func _bandaid(ci: CanvasItem, at: Vector2, s: float, rot: float) -> void:
	var ax := Vector2.from_angle(rot)
	var up := ax.orthogonal()
	var hw := 6.5 * s
	var hh := 2.6 * s
	var poly := PackedVector2Array([at - ax * hw - up * hh, at + ax * hw - up * hh, at + ax * hw + up * hh, at - ax * hw + up * hh])
	ci.draw_colored_polygon(poly, PLASTER)
	ci.draw_polyline(PackedVector2Array([poly[0], poly[1], poly[2], poly[3], poly[0]]), PLASTER.darkened(0.35), 1.0, true)
	# the cross-hatched pad in the middle
	var ph := hh * 0.85
	var pw := hw * 0.38
	ci.draw_colored_polygon(PackedVector2Array([at - ax * pw - up * ph, at + ax * pw - up * ph, at + ax * pw + up * ph, at - ax * pw + up * ph]), PLASTER.lightened(0.3))
	for i in 3:
		var o := ax * pw * (-0.6 + i * 0.6)
		ci.draw_line(at + o - up * ph - ax * pw * 0.3, at + o + up * ph + ax * pw * 0.3, PLASTER.darkened(0.25), 0.8, true)
		ci.draw_line(at + o - up * ph + ax * pw * 0.3, at + o + up * ph - ax * pw * 0.3, PLASTER.darkened(0.25), 0.8, true)


static func _heart(ci: CanvasItem, at: Vector2, r: float, rot: float, tm: float) -> void:
	var glow := 0.6 + 0.4 * sin(tm * 6.0)
	ci.draw_circle(at, r * 1.8, Color(2.2, 0.7, 1.1, 0.18 * glow), true, -1.0, true)
	var col := Color(1.0 + glow, 0.35, 0.6)
	var ax := Vector2.from_angle(rot)
	var up := ax.orthogonal()
	ci.draw_circle(at - ax * r * 0.45 - up * r * 0.2, r * 0.55, col, true, -1.0, true)
	ci.draw_circle(at + ax * r * 0.45 - up * r * 0.2, r * 0.55, col, true, -1.0, true)
	ci.draw_colored_polygon(PackedVector2Array([at - ax * r * 0.98 - up * r * 0.05, at + ax * r * 0.98 - up * r * 0.05, at + up * r * 0.95]), col)


static func _stars(ci: CanvasItem, c: Vector2, rad: float, tm: float) -> void:
	for i in 3:
		var a := tm * 5.0 + TAU * i / 3.0
		var p := c + Vector2(cos(a) * rad, sin(a) * rad * 0.3)
		var r := rad * 0.28
		var pts := PackedVector2Array()
		for k in 10:
			var aa := -PI * 0.5 + TAU * k / 10.0 + tm * 2.0
			pts.append(p + Vector2.from_angle(aa) * (r if k % 2 == 0 else r * 0.45))
		ci.draw_colored_polygon(pts, Color(1.0, 0.86, 0.2) if sin(a) > 0.0 else Color(1.0, 0.95, 0.55, 0.8))


static func _pack(ci: CanvasItem, at: Vector2, rot: float, s: float, on: bool, tm: float) -> void:
	var ax := Vector2(0, 1).rotated(rot)
	var side := ax.orthogonal()
	for k: float in [-1.0, 1.0]:
		var c := at + side * k * 4.0 * s
		var poly := PackedVector2Array([c - side * 3.6 * s - ax * 11.0 * s, c + side * 3.6 * s - ax * 11.0 * s, c + side * 3.6 * s + ax * 10.0 * s, c - side * 3.6 * s + ax * 10.0 * s])
		ci.draw_colored_polygon(poly, Color("c0392b"))
		ci.draw_polyline(PackedVector2Array([poly[0], poly[1], poly[2], poly[3], poly[0]]), Color("7f1d14"), 1.2, true)
		ci.draw_circle(c - ax * 11.0 * s, 3.6 * s, Color("e74c3c"), true, -1.0, true)
		ci.draw_line(c - side * 3.0 * s - ax * 4.0 * s, c - side * 3.0 * s + ax * 6.0 * s, Color(1, 1, 1, 0.45), 1.4, true)
		var noz := c + ax * 10.0 * s
		ci.draw_colored_polygon(PackedVector2Array([noz - side * 2.2 * s, noz + side * 2.2 * s, noz + side * 3.2 * s + ax * 4.0 * s, noz - side * 3.2 * s + ax * 4.0 * s]), Color("7f8c8d"))
		if on:
			var fl := (9.0 + sin(tm * 50.0 + k) * 3.0) * s
			var tip := noz + ax * (4.0 * s + fl)
			ci.draw_colored_polygon(PackedVector2Array([noz + ax * 4.0 * s - side * 2.8 * s, noz + ax * 4.0 * s + side * 2.8 * s, tip]), Color(2.4, 1.3, 0.3))
			ci.draw_colored_polygon(PackedVector2Array([noz + ax * 4.0 * s - side * 1.4 * s, noz + ax * 4.0 * s + side * 1.4 * s, noz + ax * (4.0 * s + fl * 0.6)]), Color(2.6, 2.4, 1.2))


static func _chute_pack(ci: CanvasItem, at: Vector2, rot: float, s: float) -> void:
	var ax := Vector2(0, 1).rotated(rot)
	var side := ax.orthogonal()
	var poly := PackedVector2Array([at - side * 7.0 * s - ax * 11.0 * s, at + side * 7.0 * s - ax * 11.0 * s, at + side * 7.0 * s + ax * 10.0 * s, at - side * 7.0 * s + ax * 10.0 * s])
	ci.draw_colored_polygon(poly, Color("6b8e23"))
	ci.draw_polyline(PackedVector2Array([poly[0], poly[1], poly[2], poly[3], poly[0]]), Color("3e5214"), 1.4, true)
	ci.draw_line(at - side * 7.0 * s, at + side * 7.0 * s, Color("3e5214"), 1.2, true)
	ci.draw_circle(at + side * 5.0 * s + ax * 4.0 * s, 2.2 * s, Color("e74c3c"), true, -1.0, true)   # the ripcord


static func _boot(ci: CanvasItem, at: Vector2, s: float, fc: float) -> void:
	# a springy green boot: a coil under it
	var spring := PackedVector2Array()
	for i in 7:
		spring.append(at + Vector2((-2.5 if i % 2 == 0 else 2.5) * s, (2.0 + i * 1.3) * s))
	ci.draw_polyline(spring, Color("bdc3c7"), 1.6, true)
	var poly := PackedVector2Array([at + Vector2(-4.0 * fc, -4.0) * s, at + Vector2(3.0 * fc, -4.0) * s, at + Vector2(7.5 * fc, 0.0) * s, at + Vector2(7.5 * fc, 2.5) * s, at + Vector2(-4.0 * fc, 2.5) * s])
	ci.draw_colored_polygon(poly, BOOT)
	ci.draw_polyline(PackedVector2Array([poly[0], poly[1], poly[2], poly[3], poly[4], poly[0]]), BOOT.darkened(0.45), 1.2, true)


static func _canopy(ci: CanvasItem, parts: Dictionary, s: float, tm: float) -> void:
	var tor: Array = parts.torso
	var c: Vector2 = (tor[0] as Vector2) + Vector2(sin(tm * 1.8) * 4.0 * s, -66.0 * s)
	var rad := 38.0 * s
	var dome := PackedVector2Array()
	for i in 17:
		var a := PI + PI * float(i) / 16.0
		dome.append(c + Vector2(cos(a) * rad, sin(a) * rad * 0.62))
	dome.append(c + Vector2(rad, 0))
	ci.draw_colored_polygon(dome, Color("e74c3c"))
	# stripes
	for k: float in [-0.5, 0.0, 0.5]:
		var x := k * rad
		ci.draw_line(c + Vector2(x * 0.9, -sqrt(maxf(0.0, rad * rad - x * x)) * 0.6), c + Vector2(x, 0), Color.WHITE, 3.0 * s, true)
	ci.draw_polyline(dome, Color("7f1d14"), 1.5, true)
	var sh: Vector2 = (tor[0] as Vector2) + Vector2(0, -14.0 * s).rotated(float(tor[1]))
	for k: float in [-1.0, -0.33, 0.33, 1.0]:
		ci.draw_line(c + Vector2(k * rad, 0), sh, Color(0.95, 0.95, 0.9, 0.8), 1.0, true)


# ------------------------------------------------------------------ effects
## The tricks' effects and sounds (Effects.handle hands them over first).
## False: not one of ours.
static func fx(e, name: String, p: Vector2, a: Dictionary) -> bool:
	match name:
		"limb_pop":
			var s := float(a.get("s", 1.0))
			e.burst(p, 9, Vector2(80, 260), Vector2(0.4, 0.8), Vector2(3, 5), Color(2.0, 1.8, 0.6), "star", 0.3, true)
			e.burst(p, 16, Vector2(80, 280), Vector2(0.7, 1.2), Vector2(3, 5), Color(1, 1, 1), "confetti", 0.6, false, 1.0)
			e.ring(p, 30.0 * s, Color(1, 0.95, 0.7, 0.9), 0.3, 5.0)
			e.pop(p + Vector2(0, -40), "POP!", Color("ffd43b"), 34)
			Sfx.play("pop", p, 1.0, 0.85)
			Sfx.play("clunk", p, 0.5, 1.4)
			e.add_shake(3.0)
		"limb_home":
			e._p(p + Vector2(randf_range(-10, 10), randf_range(-10, 10)), Vector2(randf_range(-20, 20), -30), 0.5, randf_range(3, 5), Color(1.8, 1.7, 0.9), "star", 0.0, true)
		"limb_snap":
			e.burst(p, 7, Vector2(40, 160), Vector2(0.3, 0.5), Vector2(2.5, 4), Color(1.8, 1.7, 0.8), "star", 0.0, true)
			e.ring(p, 22.0 * float(a.get("s", 1.0)), Color(1, 1, 1, 0.8), 0.25, 3.0)
			e.pop(p + Vector2(0, -30), "CLICK!", Color("00cec9"), 24)
			Sfx.play("click", p, 0.9)
			Sfx.play("boing", p, 0.7, 1.2)
		"limb_stretch":
			var k := float(a.get("k", 0.5))
			Sfx.play("rubber", p, 0.35 + 0.5 * k, 0.85 + 0.35 * k)
		"head_bonk":
			e.burst(p, 7, Vector2(40, 140), Vector2(0.5, 0.9), Vector2(3, 5), Color(2.0, 1.8, 0.6), "star", -0.1, true)
			e.pop(p + Vector2(0, -24), "BONK!", Color("ffd43b"), 30 if a.get("big", false) else 24)
			Sfx.play("bonk", p, 0.9, 0.75)
			Sfx.play("dizzy", p, 0.5)
		"toy_whack":
			Sfx.play("thud", p, 0.8)
			e.burst(p, 4, Vector2(30, 120), Vector2(0.2, 0.4), Vector2(5, 9), Color(0.9, 0.85, 0.75, 0.5), "soft", -0.1)
		"helmet_pop":
			e.burst(p, 8, Vector2(60, 220), Vector2(0.15, 0.3), Vector2(1.5, 3), Color(2.2, 2.0, 1.2), "spark", 0.6, true)
			e.pop(p + Vector2(0, -26), "DING!", Color("dfe6e9"), 28)
			Sfx.play("ding", p, 0.9, 0.7)
			Sfx.play("metal_hit", p, 0.6)
		"weapon_clash":
			e.burst(p, 12, Vector2(100, 320), Vector2(0.1, 0.3), Vector2(1.5, 3), Color(2.4, 2.1, 1.0), "spark", 0.6, true)
			e.pop(p + Vector2(0, -28), "CLANG!", Color("f5f6fa"), 28)
			Sfx.play("clang", p, 0.9)
			e.add_shake(2.0)
		"plaster_heart":
			e.burst(p + Vector2(0, -20), 6, Vector2(30, 90), Vector2(0.6, 1.0), Vector2(5, 8), Color(2.2, 0.6, 1.0), "heart", -0.2, true)
			Sfx.play("heal", p, 0.7, 1.2)
		"jet_puff":
			var d: Vector2 = a.get("d", Vector2.DOWN)
			e._p(p, d.rotated(randf_range(-0.25, 0.25)) * randf_range(160, 260), randf_range(0.2, 0.35), randf_range(5, 8), Color(2.4, randf_range(1.0, 1.5), 0.3), "soft", -0.1, true)
			if randf() < 0.4:
				e._p(p + d * 10.0, d * 60.0 + Vector2(randf_range(-20, 20), 0), 0.8, 9.0, Color(0.7, 0.7, 0.72, 0.4), "soft", -0.2)
			if randf() < 0.12:
				Sfx.play("rocket", p, 0.25, 1.4)
		"chute_open":
			e.burst(p + Vector2(0, -60), 8, Vector2(30, 120), Vector2(0.3, 0.6), Vector2(6, 12), Color(1, 1, 1, 0.5), "soft", -0.1)
			e.pop(p + Vector2(0, -90), "FWUMP!", Color("e74c3c"), 24)
			Sfx.play("chute_open", p, 0.9)
		"hand_catch":
			e.burst(p, 5, Vector2(30, 100), Vector2(0.2, 0.35), Vector2(3, 5), Color(0.9, 0.85, 0.75, 0.5), "soft", -0.1)
			e.pop(p + Vector2(0, -24), "GOT IT!", Color("74b9ff"), 22)
			Sfx.play("grab", p, 0.8)
		_:
			return false
	return true
