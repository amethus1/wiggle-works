class_name FighterArt
## Draws people (chunky stick figures in team colors, with helmets, armor and
## shields) and beasts (animals and dinosaurs), standing or as ragdolls.

const INK := Color("1e1b2e")
const ICE := Color(0.72, 0.92, 1.0)

## For drawing a fighter somewhere other than itself (toy-box pictures and the
## placing ghost): where to draw, and an extra transform on top.
static var canvas: CanvasItem = null
static var outer := Transform2D.IDENTITY


static func _tf(ci: CanvasItem, p: Vector2, rot: float, sc: Vector2) -> void:
	ci.draw_set_transform_matrix(outer * Transform2D(rot, sc, 0.0, p))


static func draw(f) -> void:
	var ci: CanvasItem = canvas if canvas != null else f
	if canvas == null and f._ghost_n > 0:
		CharmArt.trail(ci, f)   # 💨 a speed trail behind a ragdoll flying fast
	if f.beast:
		CharmArt.wrap_behind(ci, f)   # (🦸 a cape)
		_beast(f)
		if f.style_wrap == "scarf":
			CharmArt.beast_scarf(ci, f)   # 🧣 (its points are where they're drawn already)
		# (squashed landing, hopping: the helmet and hat go along)
		var keep := outer
		if canvas == null and f._charm_on:
			outer = outer * FighterCharm.body_xf(f)
		if f.helmet != "" or f.tricks:
			TrickArt.beast_bits(f)   # (a T-Rex in a Knight's helmet, dizzy stars)
		if f.style_hat != "":
			CharmArt.beast_front(ci, f)   # 🎩 (a T-Rex in a top hat)
		outer = keep
		ci.draw_set_transform_matrix(outer)
	else:
		_person(f)
	_nails(f)
	_status(f)


# ------------------------------------------------------------------ people
static func _person(f) -> void:
	var ci: CanvasItem = canvas if canvas != null else f
	var s: float = f.size
	var shirt: Color = f.team_color()
	var pants: Color = shirt.darkened(0.55)
	var skin: Color = f.def.get("skin", Color("f6d7b0"))
	if f.state == "dead":
		shirt = shirt.lerp(Color(0.55, 0.55, 0.6), 0.45)
		skin = skin.lerp(Color(0.7, 0.7, 0.72), 0.35)
	if f.flash > 0.0:
		shirt = shirt.lerp(Color.WHITE, f.flash * 0.6)
		skin = skin.lerp(Color.WHITE, f.flash * 0.6)
	if f.shows("ice"):
		shirt = shirt.lerp(ICE, 0.45)
		skin = skin.lerp(ICE, 0.5)
	elif f.shows("zap") and int(f.t * 20.0) % 2 == 0:
		shirt = shirt.lerp(Color(1.0, 0.95, 0.5), 0.5)   # flickers yellow
		skin = skin.lerp(Color(1.0, 0.95, 0.5), 0.5)
	var limb := 7.0 * s
	var standing: bool = (f.puppet and String(f.net.get("st", "stand")) == "stand") or (not f.puppet and f.state == "stand")
	# 🧩 limb tricks (popped-off limbs, band-aids, a jetpack...: FighterTricks.look)
	var lk: Dictionary = FighterTricks.look(f) if f.tricks else FighterTricks.NONE
	var miss: Dictionary = lk.get("miss", FighterTricks.NONE)
	if standing:
		var c: Vector2 = f.center()
		var o: Dictionary = f.pose()
		if canvas == null and f._cheer:
			FighterCharm.cheer_pose(f, o)   # 🎉 we won! arms up, waving (only drawn so)
		var P := func(k: String) -> Vector2: return c + f.flipped(o[k])
		var tp := TrickArt.stand_parts(f, c, o) if not lk.is_empty() else FighterTricks.NONE
		# shadow
		ci.draw_colored_polygon(Art.ellipse(c + Vector2(0, 46.0 * s), 16.0 * s, 3.5 * s, 16), Color(0, 0, 0, 0.18))
		if f.style_wrap != "":
			CharmArt.wrap_behind(ci, f)   # 🦸 a cape, a 🧣 scarf's end (they're where they're drawn already)
		# 😊 squashed landing, stretched jumping, a cheering hop, a shiver: the
		# whole picture (not its shadow), about its feet
		var keep := outer
		if canvas == null and f._charm_on:
			outer = outer * FighterCharm.body_xf(f)
			ci.draw_set_transform_matrix(outer)
		if not lk.is_empty():
			TrickArt.behind(f, ci, lk, tp)
		# back limbs
		if not miss.has("leg_b"):
			_line(ci, [P.call("hip"), P.call("knee_b"), P.call("foot_b")], pants.darkened(0.25), limb)
		if not miss.has("arm_b"):
			_line(ci, [P.call("shoulder"), P.call("elbow_b"), P.call("hand_b")], shirt.darkened(0.3), limb * 0.85)
		# torso
		_line(ci, [P.call("shoulder"), P.call("hip")], shirt, 14.0 * s)
		if f.body_armor:
			_line(ci, [P.call("shoulder") + Vector2(0, 3 * s), P.call("hip") - Vector2(0, 5 * s)], Color("95a5a6"), 15.0 * s)
			ci.draw_line(P.call("shoulder") + Vector2(-4 * s * f.facing, 6 * s), P.call("hip") + Vector2(-4 * s * f.facing, -8 * s), Color(1, 1, 1, 0.3), 2.0, true)
		# front leg
		if not miss.has("leg_f"):
			_line(ci, [P.call("hip"), P.call("knee_f"), P.call("foot_f")], pants, limb)
			ci.draw_circle(P.call("foot_f") + Vector2(2 * s * f.facing, 0), 4.0 * s, INK, true, -1.0, true)
		if not miss.has("leg_b"):
			ci.draw_circle(P.call("foot_b") + Vector2(2 * s * f.facing, 0), 4.0 * s, INK.lightened(0.15), true, -1.0, true)
		# head
		_head(f, ci, P.call("head"), 0.0, s, skin)
		if f.style_wrap != "":
			CharmArt.wrap_front(ci, f, P.call("neck") + Vector2(0, 4.0 * s), 0.0)   # (round the neck, under the chin)
		# front arm (in front of the body) and shield
		if not miss.has("arm_f"):
			_line(ci, [P.call("shoulder"), P.call("elbow_f"), P.call("hand_f")], shirt.lightened(0.05), limb * 0.85)
			ci.draw_circle(P.call("hand_f"), 3.6 * s, skin, true, -1.0, true)
		if f.shield:
			var sp: Vector2 = P.call("shoulder") + Vector2(f.facing * 13.0 * s, 14.0 * s)
			_shield(ci, sp, s, f.team_color(), 0.0)
		if not lk.is_empty():
			TrickArt.front(f, ci, lk, tp, true)
		if outer != keep:
			outer = keep
			ci.draw_set_transform_matrix(outer)
	else:
		var parts := _rag_parts(f)
		if parts.is_empty():
			return
		if lk.has("st"):
			parts = TrickArt.stretched(parts, lk.st, s)   # (pulled hard: stretched thin like rubber)
		if f.style_wrap != "":
			CharmArt.wrap_behind(ci, f)
		if not lk.is_empty():
			TrickArt.behind(f, ci, lk, parts)
		for k in ["thigh_b", "shin_b"]:
			_limb(ci, parts, k, pants.darkened(0.25), limb)
		for k in ["uarm_b", "larm_b"]:
			_limb(ci, parts, k, shirt.darkened(0.3), limb * 0.85)
		_limb(ci, parts, "torso", shirt, 14.0 * s, 1.0)
		if f.body_armor:
			_limb(ci, parts, "torso", Color("95a5a6"), 15.0 * s, 0.7)
		for k in ["thigh_f", "shin_f"]:
			_limb(ci, parts, k, pants, limb)
		if parts.has("head"):
			_head(f, ci, parts.head[0], parts.head[1], s, skin)
		if f.style_wrap != "" and parts.has("torso"):
			var tor: Array = parts.torso
			CharmArt.wrap_front(ci, f, (tor[0] as Vector2) - Vector2(0, float(tor[2]) * 0.85).rotated(float(tor[1])), float(tor[1]))
		for k in ["uarm_f", "larm_f"]:
			_limb(ci, parts, k, shirt.lightened(0.05), limb * 0.85)
		if f.shield and parts.has("larm_f"):
			_shield(ci, parts.larm_f[0], s, f.team_color(), parts.larm_f[1])
		if not lk.is_empty():
			TrickArt.front(f, ci, lk, parts, false)


static func _line(ci: CanvasItem, pts: Array, col: Color, w: float) -> void:
	var p := PackedVector2Array(pts)
	ci.draw_polyline(p, col.darkened(0.45), w + 3.0, true)
	ci.draw_polyline(p, col, w, true)
	for q in p:
		ci.draw_circle(q, w * 0.5, col, true, -1.0, true)


## Ragdoll part transforms: name -> [position, rotation, half length].
static func _rag_parts(f) -> Dictionary:
	var out := {}
	if f.puppet:
		for k in f.net.get("parts", {}):
			var e: Array = f.net.parts[k]
			out[k] = [e[0], e[1], e[2]]
		return out
	for k in f.parts:
		var p = f.parts[k]
		if is_instance_valid(p):
			out[k] = [p.global_position, p.rotation, p.half.y]
	return out


static func _limb(ci: CanvasItem, parts: Dictionary, k: String, col: Color, w: float, shrink := 1.0) -> void:
	if not parts.has(k):
		return
	var e: Array = parts[k]
	var up := Vector2(0, -1).rotated(float(e[1])) * float(e[2]) * shrink
	_line(ci, [e[0] + up, e[0] - up], col, w * (float(e[3]) if e.size() > 3 else 1.0))   # (a 4th: stretched thin, see TrickArt.stretched)


static func _head(f, ci: CanvasItem, c: Vector2, rot: float, s: float, skin: Color) -> void:
	var r := 11.0 * s
	var fc: float = f.facing
	_tf(ci, c, rot, Vector2(fc, 1.0))
	ci.draw_circle(Vector2.ZERO, r + 1.5, INK, true, -1.0, true)
	ci.draw_circle(Vector2.ZERO, r, skin, true, -1.0, true)
	var helm := String(f.helmet)
	if helm == "" and f.type == "stick":
		ci.draw_arc(Vector2(-1, -2), r * 0.95, PI * 1.05, PI * 1.95, 12, f.hair, 4.0 * s, true)
	if f.def.has("beard"):
		var b: Color = f.def.beard
		ci.draw_colored_polygon(PackedVector2Array([Vector2(-r * 0.2, r * 0.25), Vector2(r * 0.95, r * 0.2), Vector2(r * 0.4, r * 1.25)]), b)
	# face
	var mood: String = f.face()
	var eye := Vector2(r * 0.42, -r * 0.12)
	if mood == "ko":
		for e in [eye, eye + Vector2(-r * 0.42, 0)]:
			ci.draw_line(e + Vector2(-2.5, -2.5) * s, e + Vector2(2.5, 2.5) * s, INK, 2.0, true)
			ci.draw_line(e + Vector2(-2.5, 2.5) * s, e + Vector2(2.5, -2.5) * s, INK, 2.0, true)
		ci.draw_line(Vector2(r * 0.05, r * 0.45), Vector2(r * 0.6, r * 0.45), INK, 2.0, true)
	elif canvas == null and f._cheer:
		CharmArt.eyes(ci, f, eye, r, s, mood, rot)   # 🎉 happily shut...
		CharmArt.cheer_mouth(ci, r)                  # ...and a big open smile
	else:
		CharmArt.eyes(ci, f, eye, r, s, mood, rot)   # 👀 blinking, looking about, squinting
		if mood == "scared":
			CharmArt.sweat(ci, f, Vector2.ZERO, r, s)   # 💦
		match mood:
			"angry":
				ci.draw_line(eye + Vector2(-r * 0.62, -r * 0.32), eye + Vector2(r * 0.12, -r * 0.14), INK, 2.2, true)
				ci.draw_line(Vector2(r * 0.1, r * 0.42), Vector2(r * 0.65, r * 0.38), INK, 2.0, true)
			"scared":
				ci.draw_circle(Vector2(r * 0.38, r * 0.45), 3.0 * s, INK, true, -1.0, true)
			"frozen":
				# brrr: a wobbly frozen mouth
				ci.draw_polyline(PackedVector2Array([Vector2(r * 0.05, r * 0.45), Vector2(r * 0.2, r * 0.38), Vector2(r * 0.35, r * 0.45), Vector2(r * 0.5, r * 0.38), Vector2(r * 0.65, r * 0.45)]), INK, 1.6, true)
			"zapped":
				# hair-raising zigzag grin
				ci.draw_polyline(PackedVector2Array([Vector2(r * 0.0, r * 0.4), Vector2(r * 0.15, r * 0.55), Vector2(r * 0.3, r * 0.4), Vector2(r * 0.45, r * 0.55), Vector2(r * 0.6, r * 0.4)]), INK, 1.8, true)
				ci.draw_arc(eye, 3.6 * s, 0, TAU, 10, INK, 1.2, true)
			_:
				if f._shake != 0.0 and canvas == null:
					CharmArt.cold_mouth(ci, r, f.t)   # 🥶 brrr
				else:
					ci.draw_arc(Vector2(r * 0.35, r * 0.18), r * 0.32, 0.4, PI - 0.6, 8, INK, 2.0, true)
	# helmets
	if helm == "ninja":
		ci.draw_circle(Vector2.ZERO, r * 1.02, Color("2d3436"), true, -1.0, true)
		ci.draw_rect(Rect2(Vector2(-r * 0.1, -r * 0.32), Vector2(r * 1.05, r * 0.38)), skin)
		ci.draw_circle(eye, 2.2 * s, INK, true, -1.0, true)
		ci.draw_line(Vector2(-r * 1.0, -r * 0.55), Vector2(r * 1.0, -r * 0.55), f.team_color(), 3.0 * s, true)
		ci.draw_line(Vector2(-r * 1.0, -r * 0.55), Vector2(-r * 1.8, -r * 0.2), f.team_color(), 3.0 * s, true)
	else:
		helmet(ci, helm, r, s, f.team_color())
	if f.style_hat != "" and canvas == null and FighterCharm.hat_shows(f):
		CharmArt.hat(ci, String(f.style_hat), r, f.team_color())   # 🎩 (not under a real helmet)
	_tf(ci, Vector2.ZERO, 0.0, Vector2.ONE)


## Helmet `helm` (army, knight, viking, hood, beret, medic) on a head of
## radius `r` round (0, 0), facing right, in whatever space it's drawn in (a
## fighter's head, a beast's, or one knocked off lying about: TrickArt).
static func helmet(ci: CanvasItem, helm: String, r: float, s: float, team: Color) -> void:
	match helm:
		"army":
			ci.draw_colored_polygon(_dome(r * 1.12, 0.0), Color("556b2f"))
			ci.draw_line(Vector2(-r * 1.15, -r * 0.05), Vector2(r * 1.25, -r * 0.05), Color("3e4f22"), 3.0 * s, true)
		"knight":
			ci.draw_circle(Vector2.ZERO, r * 1.08, Color("bdc3c7"), true, -1.0, true)
			ci.draw_rect(Rect2(Vector2(0, -r * 0.25), Vector2(r * 1.05, r * 0.2)), INK)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(-r * 0.2, -r * 1.05), Vector2(r * 0.2, -r * 1.05), Vector2(-r * 0.6, -r * 1.7)]), team)
			ci.draw_arc(Vector2.ZERO, r * 1.08, 0, TAU, 20, Color("7f8c8d"), 2.0, true)
		"viking":
			ci.draw_colored_polygon(_dome(r * 1.1, 0.0), Color("95a5a6"))
			for sx in [-1.0, 1.0]:
				ci.draw_colored_polygon(PackedVector2Array([Vector2(sx * r * 0.8, -r * 0.4), Vector2(sx * r * 1.0, -r * 0.6), Vector2(sx * r * 1.4, -r * 1.5)]), Color("f5f5dc"))
		"hood":
			ci.draw_colored_polygon(_dome(r * 1.15, 0.25), Color("2e7d32"))
			ci.draw_colored_polygon(PackedVector2Array([Vector2(-r * 1.1, -r * 0.3), Vector2(-r * 1.9, r * 0.1), Vector2(-r * 1.0, r * 0.4)]), Color("2e7d32"))
		"beret":
			ci.draw_colored_polygon(Art.ellipse(Vector2(-r * 0.1, -r * 0.8), r * 1.0, r * 0.4, 16, -0.15), team.darkened(0.2))
		"medic":
			ci.draw_colored_polygon(_dome(r * 1.08, 0.0), Color.WHITE)
			ci.draw_rect(Rect2(Vector2(-r * 0.12, -r * 0.95), Vector2(r * 0.24, r * 0.6)), Color("e74c3c"))
			ci.draw_rect(Rect2(Vector2(-r * 0.3, -r * 0.77), Vector2(r * 0.6, r * 0.24)), Color("e74c3c"))


static func _dome(r: float, low: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 13:
		var a := PI + PI * float(i) / 12.0
		p.append(Vector2(cos(a) * r, sin(a) * r * 0.95 + r * low))
	return p


static func _shield(ci: CanvasItem, c: Vector2, s: float, col: Color, rot: float) -> void:
	_tf(ci, c, rot, Vector2.ONE)
	var p := Art.rr(Rect2(Vector2(-6, -24) * s, Vector2(12, 46) * s), 6.0 * s)
	ci.draw_colored_polygon(p, col.darkened(0.15))
	ci.draw_polyline(Art.closed(p), Color("7f8c8d"), 2.5, true)
	ci.draw_circle(Vector2.ZERO, 4.0 * s, Color("f1c40f"), true, -1.0, true)
	_tf(ci, Vector2.ZERO, 0.0, Vector2.ONE)


# ----------------------------------------------------------------- beasts
## (Beasts, standing or as ragdolls, are drawn by BeastArt.)
static func _beast(f) -> void:
	BeastArt.draw(f, canvas if canvas != null else f)


## Knocked out (here, or on the host when this is a friend's copy)?
static func _knocked_out(f) -> bool:
	return (String(f.net.get("st", "stand")) if f.puppet else String(f.state)) == "dead"


## How far a winged beast's wings are flapped up or down right now. Knocked
## out they lie spread out still.
static func wing_flap(f) -> float:
	return 1.1 if _knocked_out(f) else sin(f.t * 10.0) * 0.6


# ------------------------------------------------------------------ limbs
## Which part of fighter `f` (head, torso, uarm_f, larm_f, thigh_b, shin_f...;
## a beast's: its legs, neck, tail, jaw...: BeastParts) is at `p`, or nearest it: standing (where it's
## drawn), as a ragdoll, or a friend's copy over Wi-Fi.
static func hit_limb(f, p: Vector2) -> String:
	var segs := limb_segs(f)
	var best := "torso"
	var bd := INF
	for k in segs:
		var e: Array = segs[k]
		var q := Geometry2D.get_closest_point_to_segment(p, e[0], e[1])
		# (the front arm and leg are drawn on top: they win a near tie)
		var d := q.distance_to(p) - float(e[2]) + (1.5 if String(k).ends_with("_b") else 0.0) + (2.0 if k == "torso" else 0.0)
		if d < bd:
			bd = d
			best = k
	return best


## Each part of `f` as a fat line: name -> [joint end, far end, half width].
## (The joint end is where it hangs from: the shoulder for an upper arm, the
## elbow for a forearm, the neck for the head.)
static func limb_segs(f) -> Dictionary:
	if f.beast:
		return BeastParts.limb_segs(f)   # (legs, wings, neck, tail, jaw, trunk...)
	var out := {}
	var s: float = f.size
	var standing: bool = (f.puppet and String(f.net.get("st", "stand")) == "stand") or (not f.puppet and f.state == "stand")
	if standing:
		var c: Vector2 = f.center()
		var o: Dictionary = f.pose()
		var P := func(k: String) -> Vector2: return c + f.flipped(o[k])
		out.head = [P.call("neck"), P.call("head"), 11.0 * s]
		out.torso = [P.call("hip"), P.call("shoulder"), 7.0 * s]
		for side in ["f", "b"]:
			if not f.tricks or FighterTricks.has_limb(f, "arm_" + side):   # (🧩 popped off: not there to grab)
				out["uarm_" + side] = [P.call("shoulder"), P.call("elbow_" + side), 4.5 * s]
				out["larm_" + side] = [P.call("elbow_" + side), P.call("hand_" + side), 4.5 * s]
			if not f.tricks or FighterTricks.has_limb(f, "leg_" + side):
				out["thigh_" + side] = [P.call("hip"), P.call("knee_" + side), 5.0 * s]
				out["shin_" + side] = [P.call("knee_" + side), P.call("foot_" + side), 5.0 * s]
		return out
	var parts := _rag_parts(f)
	for k in parts:
		var e: Array = parts[k]
		var at: Vector2 = e[0]
		var rot := float(e[1])
		var half := float(e[2])
		match String(k):
			"head":
				var r := 11.0 * s
				out.head = [at + Vector2(0, r * 0.6).rotated(rot), at, r]
			"torso":
				out.torso = [at + Vector2(0, half).rotated(rot), at - Vector2(0, half).rotated(rot), 7.0 * s]
			_:
				out[k] = [at - Vector2(0, half).rotated(rot), at + Vector2(0, half).rotated(rot), (5.0 if String(k).begins_with("thigh") or String(k).begins_with("shin") else 4.5) * s]
	return out


## Shows which part of `f` the tool would take (the hover): the part lit up,
## and a dot on the joint it turns at. `zoom` keeps the lines the same on screen.
static func draw_hover(ci: CanvasItem, f, part: String, zoom: float) -> void:
	var segs := limb_segs(f)
	if not segs.has(part):
		return
	var e: Array = segs[part]
	var a: Vector2 = e[0]
	var b: Vector2 = e[1]
	var w := float(e[2])
	var inv := 1.0 / maxf(0.3, zoom)
	var glow := Color(1.0, 0.92, 0.45, 0.35)
	var edge := Color(1.0, 0.88, 0.3, 0.95)
	if a.distance_to(b) < 1.0 or part == "head" and not f.beast:
		ci.draw_circle(b, w + 3.0 * inv, glow, true, -1.0, true)
		ci.draw_arc(b, w + 3.0 * inv, 0, TAU, 28, edge, 2.5 * inv, true)
	else:
		var n := (b - a).normalized().orthogonal() * (w + 3.0 * inv)
		var poly := PackedVector2Array([a + n, b + n, b - n, a - n])
		ci.draw_colored_polygon(poly, glow)
		ci.draw_polyline(PackedVector2Array([a + n, b + n]), edge, 2.5 * inv, true)
		ci.draw_polyline(PackedVector2Array([a - n, b - n]), edge, 2.5 * inv, true)
		ci.draw_arc(b, w + 3.0 * inv, (b - a).angle() - PI * 0.5, (b - a).angle() + PI * 0.5, 10, edge, 2.5 * inv, true)
	if part != "torso":
		ci.draw_circle(a, 5.0 * inv, Color(1, 1, 1, 0.95), true, -1.0, true)
		ci.draw_circle(a, 3.0 * inv, Color("ff9f1a"), true, -1.0, true)


## 📌 Nail heads through nailed limbs (on a friend's copy too: from the snapshot).
static func _nails(f) -> void:
	var ci: CanvasItem = canvas if canvas != null else f
	if canvas != null:
		return
	var spots: Array = []
	if f.puppet:
		var mask := int(f.net.get("nails", 0))
		if mask == 0:
			return
		var parts := _rag_parts(f)
		for i in NAIL_PARTS.size():
			if mask & (1 << i) and parts.has(NAIL_PARTS[i]):
				var e: Array = parts[NAIL_PARTS[i]]
				var k := String(NAIL_PARTS[i])
				var local := Vector2(0.0, float(e[2]) * 0.7) if k.begins_with("larm_") or k.begins_with("shin_") else Vector2.ZERO
				spots.append((e[0] as Vector2) + local.rotated(float(e[1])))
	else:
		for n in f.nails:
			var p = f.parts.get(String(n.part))
			if p and is_instance_valid(p):
				spots.append(p.to_global(FighterRig.nail_spot(p)))
	for sp: Vector2 in spots:
		ci.draw_circle(sp, 5.5, INK, true, -1.0, true)
		ci.draw_circle(sp, 4.2, Color("c8ccd2"), true, -1.0, true)
		ci.draw_circle(sp + Vector2(-1.3, -1.3), 1.6, Color(1, 1, 1, 0.9), true, -1.0, true)


## The parts a nail can go through, in the order of the bits a snapshot sends
## them as (NetCommon: a fighter's nails).
const NAIL_PARTS := ["head", "torso", "uarm_b", "larm_b", "thigh_b", "shin_b", "thigh_f", "shin_f", "uarm_f", "larm_f", "tail",
	"jaw", "neck1", "neck2", "neck3", "tail2", "trunk1", "trunk2", "wing_f", "wing_b"]   # (a beast's too: BeastParts)


# ------------------------------------------------------------------ status
static func _status(f) -> void:
	var ci: CanvasItem = canvas if canvas != null else f
	var c: Vector2 = f.center()
	var top := c + Vector2(0, -f.half_size().y - 14.0)
	if canvas == null and f._charm_on:
		top = FighterCharm.warp(f, top)   # (hopping along with a cheer: clear of a hat)
	var st: String = f.net.get("st", "stand") if f.puppet else f.state
	var hp_ratio: float = float(f.net.get("hp", 1.0)) if f.puppet else f.hp / maxf(1.0, f.max_hp)
	var tm: float = f.t
	if canvas == null:
		_overlays(f, ci, c, st, tm)
	if st == "dead":
		return   # (its KO stars spin on their own layer: see KoStars)
	if hp_ratio < 0.999:
		var w := 34.0
		ci.draw_rect(Rect2(top + Vector2(-w * 0.5, 0), Vector2(w, 5)), Color(0, 0, 0, 0.5))
		var hc := Color("5ad66a") if hp_ratio > 0.5 else (Color("ffd43b") if hp_ratio > 0.25 else Color("ff6b6b"))
		ci.draw_rect(Rect2(top + Vector2(-w * 0.5, 0), Vector2(w * hp_ratio, 5)), hc)
	if f.team != "wild" and not f.beast:
		ci.draw_circle(top + Vector2(0, -8), 4.0, f.team_color(), true, -1.0, true)
	if f.burning > 0.0:
		for i in 3:
			var fp: Vector2 = c + Vector2(randf_range(-10, 10), randf_range(-20, 20)) * f.size
			ci.draw_colored_polygon(PackedVector2Array([fp + Vector2(-5, 4), fp + Vector2(0, -12), fp + Vector2(5, 4)]), Color(2.2, 1.0, 0.25))
	if f.player_id >= 0:
		Art._star(ci, top + Vector2(0, -22), 6.0, Color(2.0, 1.8, 0.5))


## The spinning KO stars over every knocked-out fighter, all on one layer above
## the fighters. A knocked-out fighter lying still isn't redrawn every frame
## (see Fighter._same_picture), but its stars keep going round.
class KoStars extends Node2D:
	var world: Node = null
	var _any := false

	func _process(_d: float) -> void:
		if _any or Engine.get_process_frames() % 6 == 0:
			queue_redraw()

	func _draw() -> void:
		_any = false
		if world == null:
			return
		for f in world.fighters():
			var st: String = String(f.net.get("st", "stand")) if f.puppet else f.state
			if st != "dead":
				continue
			_any = true
			var top: Vector2 = f.center() + Vector2(0, -f.half_size().y - 14.0)
			var tm: float = f.t
			for i in 3:
				var a := tm * 3.0 + TAU * i / 3.0
				FighterArt._ko_star(self, top + Vector2(cos(a) * 14.0, sin(a) * 4.0))


## A spinning KO star: Art._star(ci, c, 5.0, Color(2.0, 1.8, 0.6)), with its
## points worked out once instead of for every star in every frame.
static var _ko_pts := PackedVector2Array()


static func _ko_star(ci: CanvasItem, c: Vector2) -> void:
	if _ko_pts.is_empty():
		var rad := 5.0
		var rot := -PI * 0.5
		for i in 10:
			var a := rot + TAU * i / 10.0
			_ko_pts.append(Vector2.from_angle(a) * (rad if i % 2 == 0 else rad * 0.45))
	var p := PackedVector2Array()
	p.resize(10)
	for i in 10:
		p[i] = c + _ko_pts[i]
	ci.draw_colored_polygon(p, Color(2.0, 1.8, 0.6))


## What toys and Wiggly powers are doing to a fighter: an ice block, a bubble,
## sparks, gooey feet, drips. Drawn from the mood flags, so a friend's copy
## over Wi-Fi shows them too.
static func _overlays(f, ci: CanvasItem, c: Vector2, st: String, tm: float) -> void:
	var m: String = String(f.net.get("mood", f.mood)) if f.puppet else f.mood
	if not m.contains("+"):
		return   # no ice, bubble, sparks, goo or drips (see Fighter.shows)
	var hs: Vector2 = f.half_size()
	var s: float = f.size
	if st != "stand":
		var r: float = f.radius() * 0.8
		hs = Vector2(r, r)
	if f.shows("goo"):
		# green gummy blobs stuck round the feet
		var feet := c + Vector2(0, hs.y - 4.0 * s)
		for i in 5:
			var x := (float(i) / 4.0 - 0.5) * maxf(hs.x * 1.6, 24.0 * s)
			var blob := 4.5 * s + 2.0 * s * sin(tm * 3.0 + i)
			ci.draw_circle(feet + Vector2(x, 0), blob, Color(0.35, 0.84, 0.42, 0.85), true, -1.0, true)
		ci.draw_line(feet + Vector2(-hs.x * 0.6, 4.0 * s), feet + Vector2(-hs.x * 0.6, 4.0 * s + 6.0 * s + 3.0 * s * sin(tm * 2.0)), Color(0.35, 0.84, 0.42, 0.85), 3.0 * s, true)
	if f.shows("wet") and not f.shows("ice"):
		for i in 3:
			var ph := fposmod(tm * 1.3 + i * 0.37, 1.0)
			var dp := c + Vector2((float(i) - 1.0) * hs.x * 0.7, -hs.y * 0.4 + ph * hs.y * 1.3)
			var dc := Color(0.45, 0.75, 1.0, 0.8 * (1.0 - ph))
			ci.draw_circle(dp, 2.6 * s, dc, true, -1.0, true)
			ci.draw_colored_polygon(PackedVector2Array([dp + Vector2(-2.4, 0) * s, dp + Vector2(0, -5.5) * s, dp + Vector2(2.4, 0) * s]), dc)
	if f.shows("zap"):
		for i in 6:
			var a := randf() * TAU
			var p0 := c + Vector2(cos(a) * hs.x * 1.3, sin(a) * hs.y * 0.9)
			var p1 := p0 + Vector2(randf_range(-14, 14), randf_range(-14, 14)) * s
			var p2 := p1 + Vector2(randf_range(-10, 10), randf_range(-10, 10)) * s
			ci.draw_polyline(PackedVector2Array([p0, p1, p2]), Color(1.6, 1.9, 2.4), 2.0, true)
	if f.shows("ice"):
		# a see-through ice block with shiny edges, big enough for heads and tails
		var box := _ice_box(f, c, hs, st)
		var poly := Art.rr(box, 10.0 * s)
		ci.draw_colored_polygon(poly, Color(0.7, 0.93, 1.0, 0.42))
		ci.draw_polyline(Art.closed(poly), Color(0.88, 0.98, 1.0, 0.95), 2.5, true)
		ci.draw_line(box.position + Vector2(8, 10) * s, box.position + Vector2(box.size.x * 0.45, 6.0 * s), Color(1, 1, 1, 0.85), 3.0, true)
		ci.draw_line(box.position + Vector2(8, 22) * s, box.position + Vector2(8.0 * s, box.size.y * 0.35), Color(1, 1, 1, 0.6), 2.0, true)
		ci.draw_line(box.end - Vector2(10, 14) * s, box.end - Vector2(box.size.x * 0.35, 9.0 * s), Color(1, 1, 1, 0.5), 2.0, true)
	if f.shows("bubble"):
		var br: float = maxf(hs.x, hs.y) * 1.25 + 8.0
		ci.draw_circle(c, br, Color(0.7, 0.93, 1.0, 0.22), true, -1.0, true)
		ci.draw_arc(c, br, 0, TAU, 48, Color(0.35, 0.7, 0.95, 0.55), 4.0, true)
		ci.draw_arc(c, br - 2.0, 0, TAU, 48, Color(0.9, 1.0, 1.0, 0.9), 2.0, true)
		ci.draw_arc(c, br * 0.8, -2.4, -1.4, 12, Color(1, 1, 1, 0.95), 4.0, true)
		ci.draw_arc(c, br * 0.9, 0.3 + sin(tm) * 0.2, 1.2, 12, Color(1.0, 0.6, 1.0, 0.55), 2.5, true)


## The ice block round a frozen fighter: a beast's head, neck and tail go in too.
static func _ice_box(f, c: Vector2, hs: Vector2, st: String) -> Rect2:
	var s: float = f.size
	if st != "stand":
		var r: float = f.radius() * 1.05 + 8.0 * s
		return Rect2(c - Vector2(r, r * 0.8), Vector2(r, r * 0.8) * 2.0)
	if not f.beast:
		var half := Vector2(maxf(hs.x + 10.0 * s, 24.0 * s), hs.y + 10.0 * s)
		return Rect2(c - half, half * 2.0)
	var d: Dictionary = f.def
	var front := hs.x + (float(d.neck) * 0.7 + float(d.head) * 1.3) * s
	var back := hs.x + float(d.tail) * 0.6 * s
	var up := hs.y + (float(d.neck) * (0.95 if d.get("long_neck", false) else 0.5) + float(d.head) * 0.5) * s
	var fc: float = f.facing
	var x0 := c.x - (back if fc > 0.0 else front) - 6.0 * s
	var x1 := c.x + (front if fc > 0.0 else back) + 6.0 * s
	return Rect2(x0, c.y - up - 6.0 * s, x1 - x0, up + hs.y + 12.0 * s)
