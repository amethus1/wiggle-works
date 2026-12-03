class_name BeastArt
## Draws beasts (animals and dinosaurs) for FighterArt: standing (its legs
## walking, its tail wagging, a dog with a ball in its mouth, a T-Rex shaking
## what it chomped, an elephant's trunk lifting something or spraying water,
## a stegosaurus whipping its tail, a Brachiosaurus's saddle), or as a ragdoll
## from its parts (legs, wings, a long neck, a tail in pieces, a jaw, a trunk:
## see BeastParts), here or on a friend's screen.

const INK := Color("1e1b2e")
const WATER := Color(0.55, 0.82, 1.0, 0.85)


static func _tf(ci: CanvasItem, p: Vector2, rot: float, sc: Vector2) -> void:
	FighterArt._tf(ci, p, rot, sc)


static func _line(ci: CanvasItem, pts: Array, col: Color, w: float) -> void:
	FighterArt._line(ci, pts, col, w)


static func draw(f, ci: CanvasItem) -> void:
	var d: Dictionary = f.def
	var s: float = f.size
	var col: Color = d.get("color", Color("8e6e53"))
	if f.paint.a > 0.0:
		col = f.paint
	if f.state == "dead":
		col = col.lerp(Color(0.6, 0.6, 0.62), 0.45)
	if f.flash > 0.0:
		col = col.lerp(Color.WHITE, f.flash * 0.55)
	if f.shows("ice"):
		col = col.lerp(FighterArt.ICE, 0.45)
	elif f.shows("zap") and int(f.t * 20.0) % 2 == 0:
		col = col.lerp(Color(1.0, 0.95, 0.5), 0.45)
	var standing: bool = (f.puppet and String(f.net.get("st", "stand")) == "stand") or (not f.puppet and f.state == "stand")
	var b: Vector2 = d.body * s
	var legs: float = float(d.legs) * s
	var fc: float = f.facing
	if standing:
		var c: Vector2 = f.center()
		var bc := c + Vector2(0, -legs * 0.5)
		ci.draw_colored_polygon(Art.ellipse(c + Vector2(0, (b.y + legs) * 0.5), b.x * 0.45, 4.0 * s + b.y * 0.04, 18), Color(0, 0, 0, 0.18))
		# 😊 squashed landing, a cheering hop (FighterCharm): all but the shadow
		var keep := FighterArt.outer
		if FighterArt.canvas == null and f._charm_on:
			FighterArt.outer = keep * FighterCharm.body_xf(f)
		_tf(ci, bc, 0.0, Vector2(fc, 1.0))
		_standing(f, ci, d, b, legs, col)
		_tf(ci, Vector2.ZERO, 0.0, Vector2.ONE)
		if f.shows("spray"):
			_jet(f, ci)
		if FighterArt.outer != keep:
			FighterArt.outer = keep
			ci.draw_set_transform_matrix(keep)
	else:
		_ragdoll(f, ci, d, b, col)


# ------------------------------------------------------------------ standing
## Body, legs, neck, head and tail around the body centre (facing right).
static func _standing(f, ci: CanvasItem, d: Dictionary, b: Vector2, legs: float, col: Color) -> void:
	var s: float = f.size
	var moving := clampf(absf(f.move), 0.0, 1.0)
	var dark := col.darkened(0.3)
	var lw := maxf(4.0, b.y * 0.22)
	var biped: bool = d.get("biped", false)
	var leg_x: Array = [-b.x * 0.05, b.x * 0.05] if biped else [-b.x * 0.32, b.x * 0.3, -b.x * 0.26, b.x * 0.36]
	var attach_y := b.y * 0.3
	# far legs first
	for i in leg_x.size():
		var far := i % 2 == 1 if biped else i >= 2
		var ph: float = f.walk + float(i) * (PI if biped else PI * 0.5)
		var sw := sin(ph) * 0.5 * moving
		var hip := Vector2(leg_x[i], attach_y)
		var foot := hip + Vector2(sin(sw) * legs * 0.6, legs * 1.05 - maxf(0.0, cos(ph)) * legs * 0.18 * moving)
		var knee := (hip + foot) * 0.5 + Vector2((-1.0 if biped else 1.0) * legs * 0.12, 0)
		_line(ci, [hip, knee, foot], dark.darkened(0.15) if far else dark, lw)
	# knocked out: the wings lie spread out and the tail stops wagging (f.t
	# keeps going for the KO stars, here and on a friend's screen)
	var ko := FighterArt._knocked_out(f)
	if d.get("wings", false):
		var flap := FighterArt.wing_flap(f)
		for sgn in [1.0, -1.0]:
			var tip := Vector2(-b.x * 0.2, -b.y * 0.2) + Vector2(cos(-PI * 0.5 + flap * sgn), sin(-PI * 0.5 + flap * sgn)) * b.x * 1.4
			ci.draw_colored_polygon(PackedVector2Array([Vector2(-b.x * 0.3, 0), Vector2(b.x * 0.3, -b.y * 0.1), tip]), col.darkened(0.15 if sgn > 0 else 0.3))
	var wk := BeastAI.whip_k(f)
	if wk >= 0.0:
		_whip_tail(f, ci, d, b, col, wk)
	else:
		_tail(ci, d, float(d.tail) * s, b, col, 0.0 if ko else f.t, moving)
	_body(f, ci, d, b, col)
	# neck and head
	var neck_len := float(d.neck) * s
	var hr := float(d.head) * s
	var long_neck: bool = d.get("long_neck", false)
	var sh := Vector2(b.x * 0.4, -b.y * 0.2)
	var bob := sin(f.walk * 2.0) * 2.0 * s * moving
	var hpos := BeastParts.head_spot(f) + Vector2(0, bob)
	if f.shows("shake"):
		hpos += BeastAI.shake(f)
	if neck_len > 2.0:
		_line(ci, [sh, (sh + hpos) * 0.5 + Vector2(0, -neck_len * 0.08), hpos], col, maxf(5.0, hr * (0.55 if long_neck else 0.8)))
	if d.get("tiny_arms", false):
		_line(ci, [Vector2(b.x * 0.42, b.y * 0.05), Vector2(b.x * 0.52, b.y * 0.18), Vector2(b.x * 0.58, b.y * 0.12)], dark, 4.0 * s)
	var bite := 0.0
	if f.shows("jaw"):
		bite = 0.12   # (something in its mouth)
	elif f.swing > 0.0 and String(d.get("attack", "")) != "tail":
		bite = sin((1.0 - f.swing / maxf(0.01, f._swing_time())) * PI) * 0.7
	head_shape(f, ci, d, hpos, hr, col, bite, _trunk_pose(f, hr))


## The body: a round belly, a stegosaurus's plates, the team stripe and a
## Brachiosaurus's saddle (facing right, round its middle).
static func _body(f, ci: CanvasItem, d: Dictionary, b: Vector2, col: Color) -> void:
	var s: float = f.size
	var bp := Art.ellipse(Vector2.ZERO, b.x * 0.5, b.y * 0.5, 28)
	ci.draw_colored_polygon(bp, col)
	ci.draw_colored_polygon(Art.ellipse(Vector2(-b.x * 0.05, b.y * 0.18), b.x * 0.4, b.y * 0.22, 20), col.lightened(0.12))
	ci.draw_polyline(Art.closed(bp), col.darkened(0.45), 2.0, true)
	if d.get("plates", false):
		for i in 6:
			var x := lerpf(-b.x * 0.35, b.x * 0.3, i / 5.0)
			var y := -b.y * 0.45 + absf(x) * 0.05
			var hgt := b.y * (0.35 + 0.2 * sin(i / 5.0 * PI))
			ci.draw_colored_polygon(PackedVector2Array([Vector2(x - 9 * s, y + 4), Vector2(x, y - hgt), Vector2(x + 9 * s, y + 4)]), Color("e67e22"))
	if f.team != "wild":
		ci.draw_line(Vector2(b.x * 0.25, -b.y * 0.42), Vector2(b.x * 0.25, b.y * 0.42), f.team_color(), maxf(4.0, b.x * 0.06), true)
	if BeastParts.has_saddle(f):
		# a little red saddle on its back, to sit in
		var sp := BeastParts.saddle_spot(f)
		var pad := PackedVector2Array([sp + Vector2(-44, -4) * s, sp + Vector2(30, -4) * s, sp + Vector2(36, 16) * s, sp + Vector2(-50, 16) * s])
		ci.draw_colored_polygon(pad, Color("3d7ab8"))
		ci.draw_colored_polygon(Art.ellipse(sp + Vector2(-6, -6) * s, 34.0 * s, 9.0 * s, 16), Color("c0392b"))
		ci.draw_line(sp + Vector2(-44, -12) * s, sp + Vector2(-38, -22) * s, Color("8e2a1f"), 5.0 * s, true)
		ci.draw_circle(sp + Vector2(26, -12) * s, 4.5 * s, Color("8e2a1f"), true, -1.0, true)


## An elephant's trunk, in the head's own space (facing right): resting,
## lifting what it grabbed, or aimed up to spray. [] if it has none.
static func _trunk_pose(f, hr: float) -> Array:
	if not f.def.get("trunk", false):
		return []
	var base := Vector2(0.6, 0.1) * hr
	if f.shows("spray"):
		var dir := Vector2.from_angle(f.aim)
		dir.x *= f.facing
		var tip := base + dir * hr * 1.5
		return [base, (base + tip) * 0.5 + Vector2(0.1, -0.1) * hr, tip]
	if f.shows("trunk"):
		var k := 1.0
		if not f.puppet and String(f.beast_job.get("job", "")) == "trunk":
			k = clampf(float(f.beast_job.get("t", 0.0)) / BeastAI.TRUNK_T, 0.0, 1.0)
		var tip := Vector2(0.85, 1.6).lerp(Vector2(1.3, -1.1), k) * hr
		return [base, (base + tip) * 0.5 + Vector2(0.45, 0.15) * hr, tip]
	return [base, Vector2(0.95, 0.7) * hr, Vector2(0.85, 1.3) * hr]


## A stegosaurus's tail whipping round (`k` 0..1 through it).
static func _whip_tail(f, ci: CanvasItem, d: Dictionary, b: Vector2, col: Color, k: float) -> void:
	var tb := BeastParts.bone(f, "tail")
	var t2 := BeastParts.bone(f, "tail2")
	if tb.is_empty():
		return
	var w := BeastAI.whip_curve(k)
	var base: Vector2 = tb[2]
	var a1 := float(tb[8]) + float(w[0])
	var joint := base + Vector2(0, (tb[3] as Vector2).distance_to(base)).rotated(a1)
	var tip := joint
	if not t2.is_empty():
		tip = joint + Vector2(0, (t2[3] as Vector2).distance_to(t2[2])).rotated(a1 + float(t2[9]) + float(w[1]))
	_tail_poly(ci, d, [base, joint, tip], maxf(3.0, b.y * 0.22), col)
	if k > 0.25 and k < 0.6:
		# whoosh lines
		for i in 3:
			var p: Vector2 = tip.lerp(joint, i * 0.25)
			ci.draw_arc(p, 10.0 + i * 6.0, -PI * 0.2, PI * 0.6, 8, Color(1, 1, 1, 0.5), 2.0, true)


## A tail through `pts` (base to tip), `w` thick at the base, with a stegosaurus's spikes.
static func _tail_poly(ci: CanvasItem, d: Dictionary, pts: Array, w: float, col: Color) -> void:
	var n := pts.size()
	if n < 2:
		return
	# (a tapering piece per bend, round at the joints: a ragdoll's tail can
	# fold right back on itself, which one outline round it all can't draw)
	var tc := col.darkened(0.08)
	for i in n - 1:
		var a: Vector2 = pts[i]
		var e: Vector2 = pts[i + 1]
		if a.distance_squared_to(e) < 0.25:
			continue
		var nrm := (e - a).normalized().orthogonal()
		var wa := w * (1.0 - float(i) / float(n - 1))
		var we := w * (1.0 - float(i + 1) / float(n - 1))
		if we > 0.05:
			ci.draw_colored_polygon(PackedVector2Array([a + nrm * wa, e + nrm * we, e - nrm * we, a - nrm * wa]), tc)
		else:
			ci.draw_colored_polygon(PackedVector2Array([a + nrm * wa, e, a - nrm * wa]), tc)
		if i > 0:
			ci.draw_circle(a, wa, tc)
	if d.get("plates", false):
		var a: Vector2 = pts[n - 2]
		var e: Vector2 = pts[n - 1]
		var up := (e - a).normalized().orthogonal()
		if up.y > 0.0:
			up = -up
		for k in [0.5, 0.75, 0.92]:
			var sp := a.lerp(e, k)
			ci.draw_line(sp, sp + up * 14.0 + (e - a).normalized() * 4.0, Color("f5f5dc"), 3.0, true)


static func _tail(ci: CanvasItem, d: Dictionary, tl: float, b: Vector2, col: Color, tm := 0.0, moving := 0.0) -> void:
	if tl < 2.0:
		return
	var base := Vector2(-b.x * 0.45, -b.y * 0.05)
	var sway := sin(tm * 6.0) * 0.12 * (0.3 + moving)
	var dir := Vector2(-1, -0.12).normalized().rotated(sway)
	var tip := base + dir * tl
	var nrm := dir.orthogonal() * maxf(3.0, b.y * 0.22)
	ci.draw_colored_polygon(PackedVector2Array([base + nrm, tip, base - nrm]), col.darkened(0.08))
	if d.get("plates", false):
		for k in [0.75, 0.9]:
			var sp := base.lerp(tip, k)
			ci.draw_line(sp, sp + Vector2(-4, -14), Color("f5f5dc"), 3.0, true)


## A wet elephant's water jet (from the trunk, along its aim).
static func _jet(f, ci: CanvasItem) -> void:
	var tip: Vector2 = BeastAI.trunk_tip(f)
	var all := BeastAI.spray_arc(f, tip, f.aim, 14, 0.62)
	# (it splashes down on the ground it stands on, not on through it)
	var floor_y: float = f.center().y + f.half_size().y
	var down: bool = f.world != null and (f.world.gravity_vec() as Vector2).y > 1.0
	var arc := PackedVector2Array()
	for i in all.size():
		if down and i > 0 and all[i].y > floor_y:
			var a: Vector2 = all[i - 1]
			arc.append(a.lerp(all[i], clampf((floor_y - a.y) / maxf(0.01, all[i].y - a.y), 0.0, 1.0)))
			break
		arc.append(all[i])
	var wob := PackedVector2Array()
	for i in arc.size():
		var p: Vector2 = arc[i]
		wob.append(p + Vector2(0, sin(f.t * 30.0 + i * 1.3) * 2.0 * minf(1.0, i * 0.3)))
	ci.draw_polyline(wob, Color(WATER.r, WATER.g, WATER.b, 0.45), 11.0 * f.size, true)
	ci.draw_polyline(wob, WATER, 5.0 * f.size, true)
	for i in 6:
		var k := fposmod(f.t * 2.2 + i * 0.17, 1.0)
		var idx := mini(arc.size() - 1, int(k * (arc.size() - 1)))
		ci.draw_circle(arc[idx] + Vector2(sin(i * 7.0) * 6.0, cos(i * 5.0) * 6.0), 3.0 * f.size, Color(0.85, 0.95, 1.0, 0.9), true, -1.0, true)


# ------------------------------------------------------------------ the head
## A beast's head at `at` (the current transform: its body's, or its own
## ragdoll part's), its jaw open `bite` (radians), its trunk through `trunk`
## (points in the same space; [] for none).
static func head_shape(f, ci: CanvasItem, d: Dictionary, at: Vector2, hr: float, col: Color, bite: float, trunk: Array, rot := 0.0) -> void:
	var s: float = f.size
	var mood: String = f.face()
	var dark := col.darkened(0.3)
	if d.get("frill", false):
		ci.draw_colored_polygon(Art.ellipse(at + Vector2(-hr * 0.5, -hr * 0.2), hr * 0.75, hr * 1.0, 20), col.darkened(0.12))
		for i in 5:
			var a := -PI * 0.9 + i * 0.32
			ci.draw_circle(at + Vector2(-hr * 0.5, -hr * 0.2) + Vector2.from_angle(a) * hr * 0.9, hr * 0.12, Color("f5f5dc"), true, -1.0, true)
	if trunk.size() >= 3:
		_line(ci, [at + (trunk[0] as Vector2), at + (trunk[1] as Vector2), at + (trunk[2] as Vector2)], col, hr * 0.28)
	# jaw (hinged: opens when biting)
	var pivot := at + Vector2(-hr * 0.2, hr * 0.15)
	var jaw := PackedVector2Array([pivot, at + Vector2(hr * 1.2, hr * 0.15), at + Vector2(-hr * 0.1, hr * 0.5)])
	if absf(bite) > 0.01:
		for i in jaw.size():
			jaw[i] = pivot + (jaw[i] - pivot).rotated(bite)
	ci.draw_colored_polygon(jaw, dark)
	var head := Art.ellipse(at + Vector2(hr * 0.3, -hr * 0.1), hr * 0.95, hr * 0.62, 22)
	ci.draw_colored_polygon(head, col)
	ci.draw_polyline(Art.closed(head), col.darkened(0.45), 2.0, true)
	if bite > 0.15 and String(d.get("attack", "")) == "bite":
		for i in 4:
			var x := lerpf(hr * 0.1, hr * 1.1, i / 3.0)
			ci.draw_colored_polygon(PackedVector2Array([at + Vector2(x - 3 * s, hr * 0.3), at + Vector2(x + 3 * s, hr * 0.3), at + Vector2(x, hr * 0.45)]), Color.WHITE)
	# eye (😊 blinking, looking about, squinting, cheering: FighterCharm)
	var eye := at + Vector2(hr * 0.35, -hr * 0.3)
	var er := maxf(2.5, hr * 0.16)
	var live := CharmArt.live(f)
	if mood == "ko":
		ci.draw_line(eye + Vector2(-3, -3) * s, eye + Vector2(3, 3) * s, INK, 2.0, true)
		ci.draw_line(eye + Vector2(-3, 3) * s, eye + Vector2(3, -3) * s, INK, 2.0, true)
	elif live and f._cheer:
		ci.draw_arc(eye + Vector2(0, er * 0.5), er, PI * 1.15, PI * 1.85, 6, INK, 2.0, true)
	elif live and FighterCharm.blinking(f) and mood != "zapped" and mood != "scared":
		ci.draw_line(eye + Vector2(-er, er * 0.2), eye + Vector2(er, er * 0.2), INK, 2.0, true)
	else:
		var g := Vector2.ZERO
		if live:
			var lk: Vector2 = (f._look as Vector2).rotated(-rot)
			g = Vector2(lk.x * float(f.facing), lk.y) * er * 0.4
		ci.draw_circle(eye, er, Color.WHITE, true, -1.0, true)
		ci.draw_circle(eye + Vector2(hr * 0.04, 0) + g, maxf(1.6, hr * 0.09), INK, true, -1.0, true)
		if mood == "angry":
			if live:
				CharmArt.lid(ci, eye, er, col.darkened(0.1))   # a determined squint: the lid half down
			ci.draw_line(eye + Vector2(-hr * 0.2, -hr * 0.22), eye + Vector2(hr * 0.2, -hr * 0.1), INK, 2.0, true)
		elif mood == "zapped" or mood == "scared" or mood == "frozen":
			ci.draw_arc(eye, maxf(3.5, hr * 0.22), 0, TAU, 12, INK, 1.4, true)
		if mood == "scared":
			CharmArt.sweat(ci, f, at + Vector2(hr * 0.3, -hr * 0.1), hr * 0.75, s)   # 💦
	# extras
	if d.get("horns", false):
		for sx in [0.0, 0.3]:
			ci.draw_colored_polygon(PackedVector2Array([at + Vector2(hr * sx - 3, -hr * 0.6), at + Vector2(hr * sx + 3, -hr * 0.6), at + Vector2(hr * (sx + 0.4), -hr * 1.3)]), Color("f5f5dc"))
	if d.get("frill", false):
		ci.draw_colored_polygon(PackedVector2Array([at + Vector2(hr * 0.9, -hr * 0.2), at + Vector2(hr * 1.05, -hr * 0.05), at + Vector2(hr * 1.5, -hr * 0.35)]), Color("f5f5dc"))
		for sx in [0.1, 0.45]:
			ci.draw_colored_polygon(PackedVector2Array([at + Vector2(hr * sx - 3, -hr * 0.6), at + Vector2(hr * sx + 3, -hr * 0.6), at + Vector2(hr * (sx + 0.7), -hr * 1.35)]), Color("f5f5dc"))
	if d.get("comb", false):
		for i in 3:
			ci.draw_circle(at + Vector2(hr * (0.1 + i * 0.25), -hr * 0.75), hr * 0.22, Color("e74c3c"), true, -1.0, true)
		ci.draw_colored_polygon(PackedVector2Array([at + Vector2(hr * 1.1, -hr * 0.2), at + Vector2(hr * 1.7, 0), at + Vector2(hr * 1.1, hr * 0.15)]), Color("f1c40f"))
	match String(d.get("ears", "")):
		"flop":
			ci.draw_colored_polygon(Art.ellipse(at + Vector2(-hr * 0.2, -hr * 0.3), hr * 0.25, hr * 0.5, 12, 0.3), dark)
		"point":
			ci.draw_colored_polygon(PackedVector2Array([at + Vector2(-hr * 0.3, -hr * 0.5), at + Vector2(hr * 0.1, -hr * 0.55), at + Vector2(-hr * 0.15, -hr * 1.1)]), dark)
		"round":
			ci.draw_circle(at + Vector2(-hr * 0.2, -hr * 0.7), hr * 0.25, dark, true, -1.0, true)
	if d.get("trunk", false):
		ci.draw_colored_polygon(Art.ellipse(at + Vector2(-hr * 0.4, 0), hr * 0.55, hr * 0.75, 18), dark)


# ------------------------------------------------------------------ ragdoll
## A part's two ends (joint end, far end) from [where, angle, half length].
static func _ends(e: Array) -> Array:
	var up := Vector2(0, float(e[2])).rotated(float(e[1]))
	return [(e[0] as Vector2) - up, (e[0] as Vector2) + up]


## A leg from its thigh and shin parts (hip, knee, foot), moved by `off`.
static func _leg(ci: CanvasItem, parts: Dictionary, side: String, off: Vector2, col: Color, w: float) -> void:
	if not parts.has("thigh_" + side):
		return
	var th := _ends(parts["thigh_" + side])
	var pts: Array = [(th[0] as Vector2) + off, (th[1] as Vector2) + off]
	if parts.has("shin_" + side):
		pts.append((_ends(parts["shin_" + side])[1] as Vector2) + off)
	_line(ci, pts, col, w)


## A ragdoll beast (its parts here, or a friend's copy: FighterArt._rag_parts).
static func _ragdoll(f, ci: CanvasItem, d: Dictionary, b: Vector2, col: Color) -> void:
	var s: float = f.size
	var fc: float = f.facing
	var parts: Dictionary = FighterArt._rag_parts(f)
	if not parts.has("torso"):
		return
	var dark := col.darkened(0.3)
	var lw := maxf(4.0, b.y * 0.22)
	var tor: Array = parts.torso
	var trot := float(tor[1])
	var hr := float(d.head) * s
	# the far legs, then the near ones (two of each on four legs)
	if d.get("biped", false):
		_leg(ci, parts, "b", Vector2.ZERO, dark.darkened(0.15), lw)
		_leg(ci, parts, "f", Vector2.ZERO, dark, lw)
	else:
		var off := Vector2(b.x * 0.06 * fc, -b.y * 0.04).rotated(trot)
		for side in ["f", "b"]:
			_leg(ci, parts, side, off, dark.darkened(0.15), lw)
		for side in ["f", "b"]:
			_leg(ci, parts, side, Vector2.ZERO, dark, lw)
	# wings
	for side in ["b", "f"]:
		if parts.has("wing_" + side):
			var we := _ends(parts["wing_" + side])
			var along := Vector2(b.x * 0.3, 0).rotated(trot)
			ci.draw_colored_polygon(PackedVector2Array([(we[0] as Vector2) - along, (we[0] as Vector2) + along, we[1]]), col.darkened(0.15 if side == "f" else 0.3))
	# the tail (one piece or two)
	if parts.has("tail"):
		var te := _ends(parts.tail)
		var pts: Array = [te[0], te[1]]
		if parts.has("tail2"):
			pts.append(_ends(parts.tail2)[1])
		_tail_poly(ci, d, pts, maxf(3.0, b.y * 0.22), col)
	# the body
	_tf(ci, tor[0], trot, Vector2(fc, 1.0))
	_body(f, ci, d, b, col)
	if d.get("tiny_arms", false):
		_line(ci, [Vector2(b.x * 0.42, b.y * 0.05), Vector2(b.x * 0.52, b.y * 0.18), Vector2(b.x * 0.58, b.y * 0.12)], dark, 4.0 * s)
	_tf(ci, Vector2.ZERO, 0.0, Vector2.ONE)
	if not parts.has("head"):
		return
	var hp: Array = parts.head
	# the neck: three pieces, or from the shoulder to the head
	if parts.has("neck1"):
		var pts: Array = [_ends(parts.neck1)[0]]
		for k in ["neck1", "neck2", "neck3"]:
			if parts.has(k):
				pts.append(_ends(parts[k])[1])
		pts.append(hp[0])
		_line(ci, pts, col, maxf(5.0, hr * 0.55))
	else:
		var sh := Vector2(b.x * 0.4 * fc, -b.y * 0.2).rotated(trot) + (tor[0] as Vector2)
		ci.draw_line(sh, hp[0], col.darkened(0.15), maxf(6.0, hr * 0.5), true)
	# the head, its jaw open as far as the jaw part is, its trunk where the trunk parts are
	var hrot := float(hp[1])
	var bite := 0.0
	if parts.has("jaw"):
		var jb := BeastParts.bone(f, "jaw")
		var rest := float(jb[9]) if not jb.is_empty() else 0.0
		bite = clampf(wrapf((float(parts.jaw[1]) - hrot) * fc - rest, -PI, PI), -0.1, 1.0)
	var trunk: Array = []
	if parts.has("trunk1"):
		var to_head := func(w: Vector2) -> Vector2:
			var l: Vector2 = (w - (hp[0] as Vector2)).rotated(-hrot)
			return Vector2(l.x * fc, l.y)
		var e1 := _ends(parts.trunk1)
		trunk = [to_head.call(e1[0]), to_head.call(e1[1]), to_head.call(_ends(parts.trunk2)[1] if parts.has("trunk2") else e1[1])]
	_tf(ci, hp[0], hrot, Vector2(fc, 1.0))
	head_shape(f, ci, d, Vector2.ZERO, hr, col, bite, trunk, hrot)
	_tf(ci, Vector2.ZERO, 0.0, Vector2.ONE)
