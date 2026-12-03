class_name Highlight
## Soft glowing rims and little markers on the playground, drawn on top of
## things by any CanvasItem in world coordinates: the rim on whatever is under
## the mouse (red with the Eraser), the Wire tool's gold power sources and
## green things that take power, "🤝 Equip" on whoever would take a weapon
## you're dragging, the stretchy tether from what you drag to the mouse, the
## ↻ / ⤡ handles round the selected toy and the 🪄 wand's swirl (ToolKit
## decides what to show; this only draws).
##
## Shared: anyone can rim something the same way (FighterArt a fighter's limb:
## rim_rect with the limb's transform and half size, or rim_poly round any
## outline). `inv` is 1 / the camera's zoom, so a rim is as wide on screen
## at any zoom; `glow` (0-1) fades the soft outer part.

const HOVER := Color(1.0, 1.0, 1.0, 0.85)
const ERASE := Color(1.0, 0.32, 0.32)
const SOURCE := Color(1.0, 0.8, 0.2)       # makes power (Wire tool)
const TAKES := Color(0.35, 1.0, 0.45)      # takes power (Wire tool)
const EQUIP := Color(0.45, 1.0, 0.65)
const WAND := Color(0.75, 0.55, 1.0)


## A soft rim along the closed outline `pts`: a wide faint glow, a narrower
## brighter one and a crisp line on top.
static func rim_poly(ci: CanvasItem, pts: PackedVector2Array, col: Color, inv := 1.0, glow := 1.0) -> void:
	if pts.size() < 2:
		return
	var loop := pts.duplicate()
	loop.append(pts[0])
	ci.draw_polyline(loop, Color(col, col.a * 0.16 * glow), 12.0 * inv, true)
	ci.draw_polyline(loop, Color(col, col.a * 0.34 * glow), 6.5 * inv, true)
	ci.draw_polyline(loop, Color(col, col.a * 0.95), 2.4 * inv, true)


static func rim_circle(ci: CanvasItem, c: Vector2, r: float, col: Color, inv := 1.0, glow := 1.0) -> void:
	ci.draw_arc(c, r, 0.0, TAU, 40, Color(col, col.a * 0.16 * glow), 12.0 * inv, true)
	ci.draw_arc(c, r, 0.0, TAU, 40, Color(col, col.a * 0.34 * glow), 6.5 * inv, true)
	ci.draw_arc(c, r, 0.0, TAU, 40, Color(col, col.a * 0.95), 2.4 * inv, true)


## A rim round a turned box: `xf` places its middle (and turns it), `half` is
## its half size. A toy, a fighter, one limb of a fighter...
static func rim_rect(ci: CanvasItem, xf: Transform2D, half: Vector2, col: Color, inv := 1.0, glow := 1.0) -> void:
	rim_poly(ci, box_outline(xf, half), col, inv, glow)


static func box_outline(xf: Transform2D, half: Vector2) -> PackedVector2Array:
	return PackedVector2Array([xf * Vector2(-half.x, -half.y), xf * Vector2(half.x, -half.y), xf * Vector2(half.x, half.y), xf * Vector2(-half.x, half.y)])


## Toy `t`'s outline in the world (its shape, turned and sized like it), a
## little outside it (`grow` px).
static func toy_outline(t: Toy, grow := 2.0) -> PackedVector2Array:
	var xf := t.global_transform
	if t.shape_kind == "circle":
		var out := PackedVector2Array()
		var r := t.r * t.size_scale + grow
		for i in 24:
			out.append(xf.origin + Vector2.from_angle(TAU * i / 24.0) * r)
		return out
	if t.shape_kind == "tri":
		var tri := t.tri_points()
		var mid := (tri[0] + tri[1] + tri[2]) / 3.0
		var out := PackedVector2Array()
		for p in tri:
			out.append(xf * (p + (p - mid).normalized() * grow))
		return out
	return box_outline(xf, t.half_extents() + Vector2(grow, grow))


## A rim round a toy, Wiggly or fighter.
static func rim_thing(ci: CanvasItem, t, col: Color, inv := 1.0, glow := 1.0) -> void:
	if t is Toy:
		rim_poly(ci, toy_outline(t, 2.0 * inv), col, inv, glow)
	elif t is Wiggly:
		if t.pts.size() >= 3:
			var c := Vector2.ZERO
			for p in t.pts:
				c += p
			c /= t.pts.size()
			var out := PackedVector2Array()
			for p in t.pts:
				out.append(p + (p - c).normalized() * 5.0 * inv)   # (just outside its jelly)
			rim_poly(ci, out, col, inv, glow)
	elif t is Fighter:
		if t.puppet or t.state == "stand":
			rim_rect(ci, Transform2D(0.0, t.center()), t.half_size() + Vector2(6.0, 4.0), col, inv, glow)
		else:
			rim_circle(ci, t.center(), t.radius() * 0.8, col, inv, glow)


## A little name tag (a pill with words), its middle at `at`.
static func tag(ci: CanvasItem, at: Vector2, txt: String, col: Color, inv := 1.0) -> void:
	var fs := 16
	var w := Art.font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 18.0
	ci.draw_set_transform(at, 0.0, Vector2(inv, inv))
	ci.draw_colored_polygon(Art.rr(Rect2(-w * 0.5, -13, w, 26), 13.0), Color(0.08, 0.07, 0.18, 0.85))
	ci.draw_polyline(Art.closed(Art.rr(Rect2(-w * 0.5, -13, w, 26), 13.0)), col, 2.0, true)
	ci.draw_string(Art.font, Vector2(-w * 0.5 + 9.0, 6.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The stretchy band from what you're dragging (`a`) to the mouse (`b`):
## thicker and wobblier the harder you pull (`pull`, 0-1). `pop` (0-1): a
## Wiggly about to pop in two; it goes dotted and pulses, redder the closer.
static func tether(ci: CanvasItem, a: Vector2, b: Vector2, pull: float, pop: float, inv: float, tm: float) -> void:
	var d := b - a
	var length := d.length()
	if length < 4.0 * inv:
		return
	var side := (d / length).orthogonal()
	var w := (2.5 + 5.5 * pull) * inv
	var amp := (1.5 + 9.0 * pull) * inv * minf(1.0, length / (30.0 * inv))
	var col := Color(1.0, 0.95, 0.6).lerp(Color(1.0, 0.5, 0.25), pull)
	var pts := PackedVector2Array()
	for i in 25:
		var k := i / 24.0
		pts.append(a + d * k + side * sin(k * PI) * sin(tm * 17.0 + k * 9.0) * amp)
	if pop <= 0.0:
		ci.draw_polyline(pts, Color(0, 0, 0, 0.25), w + 2.5 * inv, true)
		ci.draw_polyline(pts, col, w, true)
	else:
		# about to pop: dashes running along it and a beat like a heart
		var beat := 0.5 + 0.5 * sin(tm * (10.0 + 10.0 * pop))
		col = col.lerp(Color(1.0, 0.28, 0.45), pop)
		var shift := int(tm * 14.0)
		for i in 24:
			if (i + shift) % 3 != 0:
				ci.draw_line(pts[i], pts[i + 1], col, w * (1.0 + 0.6 * beat * pop), true)
		for i in range(2, 24, 6):
			ci.draw_circle(pts[i], w * (0.9 + 0.9 * beat), Color(col, 0.35 + 0.4 * beat), true, -1.0, true)
	ci.draw_circle(a, w * 1.2, col, true, -1.0, true)
	ci.draw_circle(b, w * 0.9, col, true, -1.0, true)


## The handles round the selected toy: a ring of radius `r` round `c`, the
## ↻ knob at `rot_at` (turns it) and the ⤡ knob at `size_at` (grows or
## shrinks it). `hot`: "rot" or "size" for the one under the mouse or in use.
static func handles(ci: CanvasItem, c: Vector2, r: float, rot_at: Vector2, size_at: Vector2, hot: String, inv: float) -> void:
	ci.draw_arc(c, r, 0.0, TAU, 56, Color(1, 1, 1, 0.18), 6.0 * inv, true)
	ci.draw_arc(c, r, 0.0, TAU, 56, Color(1, 1, 1, 0.55), 1.8 * inv, true)
	ci.draw_line(c, rot_at, Color(1, 1, 1, 0.3), 1.5 * inv, true)
	# ↻ turn
	var kr := knob_r(inv) * (1.2 if hot == "rot" else 1.0)
	ci.draw_circle(rot_at, kr + 2.0 * inv, Color(0.08, 0.07, 0.18, 0.8), true, -1.0, true)
	ci.draw_circle(rot_at, kr, Color("74b9ff").lightened(0.25 if hot == "rot" else 0.0), true, -1.0, true)
	ci.draw_arc(rot_at, kr * 0.55, -PI * 0.15, PI * 1.35, 14, Color.WHITE, 2.2 * inv, true)
	var tip := rot_at + Vector2.from_angle(-PI * 0.15) * kr * 0.55
	ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(-4.5, -1.5) * inv, tip + Vector2(3.0, -4.0) * inv, tip + Vector2(1.5, 3.5) * inv]), Color.WHITE)
	# ⤡ size
	var sr := knob_r(inv) * (1.2 if hot == "size" else 1.0)
	var sq := Rect2(size_at - Vector2(sr, sr), Vector2(sr, sr) * 2.0)
	ci.draw_colored_polygon(Art.rr(sq.grow(2.0 * inv), 6.0 * inv), Color(0.08, 0.07, 0.18, 0.8))
	ci.draw_colored_polygon(Art.rr(sq, 5.0 * inv), Color("ffd43b").lightened(0.25 if hot == "size" else 0.0))
	var u := Vector2(sr, sr) * 0.5
	ci.draw_line(size_at - u, size_at + u, Color("2d3436"), 2.2 * inv, true)
	for s in [-1.0, 1.0]:
		var e: Vector2 = size_at + u * s
		ci.draw_line(e, e - Vector2(u.x * 0.7 * s, 0.0), Color("2d3436"), 2.2 * inv, true)
		ci.draw_line(e, e - Vector2(0.0, u.y * 0.7 * s), Color("2d3436"), 2.2 * inv, true)


## How big a handle's knob is (world px), the same on screen at any zoom.
static func knob_r(inv: float) -> float:
	return 12.0 * inv


## The 🪄 wand where the mouse is: three arms swirling in (or blowing out,
## `push`), and a faint ring as far as it reaches (`r`).
static func wand_swirl(ci: CanvasItem, c: Vector2, r: float, push: bool, inv: float, tm: float) -> void:
	ci.draw_arc(c, r, 0.0, TAU, 64, Color(WAND, 0.22), 3.0 * inv, true)
	var spin := tm * (-5.0 if push else 6.0)
	for arm in 3:
		var pts := PackedVector2Array()
		for i in 18:
			var k := i / 17.0
			pts.append(c + Vector2.from_angle(spin + TAU * arm / 3.0 + k * 2.6) * r * (0.12 + 0.88 * k))
		ci.draw_polyline(pts, Color(WAND, 0.55), 5.0 * inv, true)
		ci.draw_polyline(pts, Color(1, 1, 1, 0.7), 1.6 * inv, true)
	ci.draw_circle(c, 6.0 * inv, Color(1.6, 1.3, 2.0), true, -1.0, true)
