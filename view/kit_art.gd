class_name KitArt
## The pictures of the 🎛️ contraption kit (ToyKit), for Art.draw_toy: sensors,
## logic gates, the Wireless Remote and Receiver, the Piston and its head,
## the Decoupler, Toy Dispenser, Circus Cannon, Portals, Wide Trampoline,
## Gravity Vortex and Grow/Shrink Gate.
##
## Drawn like every toy: in its own space (w × h around 0, 0), mirrored when
## it faces left, its front on the right (+x). What it's doing comes from
## `t.extra` (ToyKit keeps it there, and a friend's copy gets it from
## ToyKit.apply_net); a toy-box picture has none of it and shows the usual.

const IDS := {"tripwire": true, "motion_sensor": true, "bullseye": true, "delay_box": true, "inverter": true,
	"toggle": true, "remote": true, "receiver": true, "piston": true, "piston_head": true, "piston_glove": true,
	"decoupler": true, "dispenser": true, "circus_cannon": true, "portal": true, "trampoline": true, "vortex": true,
	"size_gate": true}
const DARK := Color("2f3542")
const METAL := Color("a4b0be")
const LIT_IN := Color(2.0, 1.7, 0.5)     # power at a gate's IN plug
const LIT_OUT := Color(0.5, 2.0, 0.9)    # power out of its OUT plug


static func draw(ci: CanvasItem, t, col: Color, s: float, f: float, tm: float) -> void:
	var w: float = t.w
	var h: float = t.h
	var r: float = t.r
	var x: Dictionary = t.extra
	var out := bool(x.get("out", false))
	match String(t.id):
		"tripwire":
			_tripwire(ci, t, col, w, h, s, tm, out)
		"motion_sensor":
			_motion(ci, col, w, h, tm, out, String(x.get("team", "")), t.world != null)
		"bullseye":
			_bullseye(ci, t, r, s, f, tm, int(x.get("hits", 0)))
		"delay_box", "inverter", "toggle":
			_gate(ci, t, col, w, h, s, f, tm, bool(x.get("inp", false)), out)
		"remote":
			_remote(ci, col, w, h, tm, out or t.is_on(), String(x.get("ch", "red")))
		"receiver":
			_receiver(ci, col, w, h, tm, out, String(x.get("ch", "red")))
		"piston":
			_piston(ci, t, col, w, h, s)
		"piston_head":
			Art.panel(ci, Rect2(-w * 0.5, -h * 0.5, w, h), 3.0, col)
			for k in [-1.0, 1.0]:
				ci.draw_circle(Vector2(0, k * h * 0.32), 2.2, col.darkened(0.45), true, -1.0, true)
		"piston_glove":
			_glove(ci, col, r)
		"decoupler":
			_decoupler(ci, col, w, h, x.has("pop"))
		"dispenser":
			_dispenser(ci, col, w, h, s, f, x.get("rec", {}))
		"circus_cannon":
			_circus(ci, t, col, w, h, tm)
		"portal":
			_portal(ci, t, w, h, tm)
		"trampoline":
			_trampoline(ci, col, w, h, x.has("sag"))
		"vortex":
			_vortex(ci, col, r, tm, t.is_on() or out, t.world != null)
		"size_gate":
			_size_gate(ci, col, w, h, s, tm, String(x.get("mode", "grow")) == "grow")


# --------------------------------------------------------------- sensors
static func _tripwire(ci: CanvasItem, t, col: Color, w: float, h: float, s: float, tm: float, out: bool) -> void:
	# the laser: from the lens to the first wall (in world px: shrink it by our size)
	var beam: float = float(t.extra.get("beam", 16.0 if t.world == null else 0.0)) / maxf(0.1, s)
	if beam > 0.0:
		var a := 0.55 + 0.25 * sin(tm * 23.0)
		var c := Color(2.6, 0.3, 0.4, a) if out else Color(2.0, 0.2, 0.3, a * 0.8)
		var x0 := w * 0.5
		ci.draw_line(Vector2(x0, 0), Vector2(x0 + beam, 0), Color(c.r, c.g, c.b, c.a * 0.3), 6.0, true)
		ci.draw_line(Vector2(x0, 0), Vector2(x0 + beam, 0), c, 2.0, true)
		ci.draw_circle(Vector2(x0 + beam, 0), 3.0 + sin(tm * 17.0), Color(2.6, 0.6, 0.6, 0.9), true, -1.0, true)
	Art.panel(ci, Rect2(-w * 0.5, -h * 0.5, w * 0.8, h), 5.0, DARK)
	ci.draw_colored_polygon(Art.rr(Rect2(w * 0.1, -h * 0.32, w * 0.4, h * 0.64), 4.0), col)
	ci.draw_circle(Vector2(w * 0.38, 0), h * 0.2, Color(2.4, 0.4, 0.5) if out else Color("ff6b81"), true, -1.0, true)
	ci.draw_circle(Vector2(w * 0.34, -h * 0.06), h * 0.06, Color(1, 1, 1, 0.8), true, -1.0, true)
	ci.draw_circle(Vector2(-w * 0.28, -h * 0.22), 2.5, LIT_OUT if out else Color("57606f"), true, -1.0, true)


static func _motion(ci: CanvasItem, col: Color, w: float, h: float, tm: float, out: bool, team: String, t_world: bool) -> void:
	# the cone it watches (faint), brighter when it sees someone
	var reach := ToyKit.SEES
	var half := acos(ToyKit.SEE_COS)
	var cone := PackedVector2Array([Vector2(w * 0.3, 0)])
	for i in 9:
		cone.append(Vector2.from_angle(lerpf(-half, half, i / 8.0)) * reach)
	var tint: Color = (Catalog.TEAMS[team].color as Color) if Catalog.TEAMS.has(team) else Color(0.75, 0.6, 1.0)
	if t_world:
		ci.draw_colored_polygon(cone, Color(tint.r, tint.g, tint.b, 0.16 if out else 0.06))
	Art.panel(ci, Rect2(-w * 0.5, -h * 0.3, w, h * 0.8), 6.0, col)
	# a big eye looking forward (it blinks now and then)
	var c := Vector2(w * 0.05, -h * 0.05)
	var blink := fmod(tm, 3.7) < 0.12
	if blink:
		ci.draw_line(c + Vector2(-h * 0.3, 0), c + Vector2(h * 0.3, 0), DARK, 2.5, true)
	else:
		ci.draw_colored_polygon(Art.ellipse(c, h * 0.34, h * 0.3, 20), Color.WHITE)
		ci.draw_circle(c + Vector2(h * 0.12, 0), h * 0.16, Color(2.2, 0.5, 0.6) if out else tint.darkened(0.2), true, -1.0, true)
		ci.draw_circle(c + Vector2(h * 0.14, 0), h * 0.07, DARK, true, -1.0, true)
		ci.draw_circle(c + Vector2(h * 0.08, -h * 0.07), h * 0.04, Color.WHITE, true, -1.0, true)
	# which team it's watching for: a colored band (none: anyone)
	if Catalog.TEAMS.has(team):
		ci.draw_colored_polygon(Art.rr(Rect2(-w * 0.45, h * 0.32, w * 0.9, h * 0.16), 3.0), tint)


static func _bullseye(ci: CanvasItem, t, r: float, s: float, f: float, tm: float, hits: int) -> void:
	var wob: float = sin(tm * 40.0) * 0.06 * clampf(float(t.cooldown) / 0.35, 0.0, 1.0)
	ci.draw_set_transform(Art._o, wob, Vector2(s * f, s) * Art._k)
	var ring_cols := [Color("ff4757"), Color.WHITE, Color("ff4757"), Color.WHITE]
	for i in 4:
		ci.draw_circle(Vector2.ZERO, r * (1.0 - i * 0.22), ring_cols[i], true, -1.0, true)
	ci.draw_circle(Vector2.ZERO, r * 0.16, Color(2.0, 1.7, 0.4) if t.cooldown > 0.0 else Color("ffd43b"), true, -1.0, true)
	Art.outline_circle(ci, Vector2.ZERO, r, Color("ff4757"))
	Art.shine(ci, Vector2.ZERO, r, 0.4)
	if hits > 0:
		ci.draw_set_transform(Art._o, 0.0, Vector2(s, s) * Art._k)
		var b := Vector2(r * 0.72, -r * 0.72)
		ci.draw_circle(b, 11.0, Color("ffd43b"), true, -1.0, true)
		ci.draw_circle(b, 11.0, Color("e1b12c"), false, 1.5, true)
		Art.text(ci, str(mini(hits, 99)), b, 12, DARK)
	ci.draw_set_transform(Art._o, 0.0, Vector2(s * f, s) * Art._k)


# ------------------------------------------------------------ logic gates
static func _gate(ci: CanvasItem, t, col: Color, w: float, h: float, s: float, f: float, tm: float, inp: bool, out: bool) -> void:
	var box := Rect2(-w * 0.38, -h * 0.5, w * 0.76, h)
	Art.panel(ci, box, 6.0, col)
	# the plugs: IN on the left, OUT on the right (ToyKit.port)
	for k in [-1.0, 1.0]:
		var lit: bool = inp if k < 0.0 else out
		var pc := Vector2(k * w * 0.43, 0)
		ci.draw_colored_polygon(Art.rr(Rect2(pc - Vector2(w * 0.07, h * 0.22), Vector2(w * 0.14, h * 0.44)), 2.0), DARK)
		ci.draw_circle(pc, h * 0.11, (LIT_IN if k < 0.0 else LIT_OUT) if lit else Color("57606f"), true, -1.0, true)
	# a little arrow: power goes this way
	var ay := h * 0.36
	ci.draw_line(Vector2(-w * 0.2, ay), Vector2(w * 0.2, ay), col.darkened(0.45), 1.5, true)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(w * 0.24, ay), Vector2(w * 0.17, ay - 3.0), Vector2(w * 0.17, ay + 3.0)]), col.darkened(0.45))
	var c := Vector2(0, -h * 0.06)
	match String(t.id):
		"delay_box":
			# an hourglass, its sand running while it's waiting
			c.x -= w * 0.1
			var busy: bool = not (t.extra.get("q", []) as Array).is_empty() or bool(t.extra.get("busy", false))
			var hw := h * 0.22
			var hh := h * 0.3
			var glass := PackedVector2Array([c + Vector2(-hw, -hh), c + Vector2(hw, -hh), c + Vector2(hw * 0.15, 0),
				c + Vector2(hw, hh), c + Vector2(-hw, hh), c + Vector2(-hw * 0.15, 0)])
			ci.draw_colored_polygon(glass, Color(1, 1, 1, 0.75))
			var sand := Color("e1b12c")
			var k := fmod(tm * 0.8, 1.0) if busy else 1.0
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-hw * (1.0 - k) * 0.85, -hh * (1.0 - k) * 0.9), c + Vector2(hw * (1.0 - k) * 0.85, -hh * (1.0 - k) * 0.9), c]), sand)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-hw * 0.9, hh * 0.92), c + Vector2(hw * 0.9, hh * 0.92), c + Vector2(0, hh * (0.92 - k * 0.7))]), sand)
			if busy:
				ci.draw_line(c, c + Vector2(0, hh * 0.8), sand, 1.5)
			ci.draw_polyline(Art.closed(glass), DARK, 1.5, true)
			ci.draw_set_transform(Art._o, 0.0, Vector2(s, s) * Art._k)
			Art.text(ci, "%ds" % int(float(t.extra.get("dl", 1.0))), Vector2(w * 0.22 * f, -h * 0.05), 10, DARK)
			ci.draw_set_transform(Art._o, 0.0, Vector2(s * f, s) * Art._k)
		"inverter":
			# a NOT: a triangle with a little circle on its nose
			var tri := PackedVector2Array([c + Vector2(-h * 0.26, -h * 0.26), c + Vector2(h * 0.2, 0), c + Vector2(-h * 0.26, h * 0.26)])
			ci.draw_colored_polygon(tri, Color.WHITE)
			ci.draw_polyline(Art.closed(tri), DARK, 1.5, true)
			ci.draw_circle(c + Vector2(h * 0.27, 0), h * 0.07, Color.WHITE, true, -1.0, true)
			ci.draw_arc(c + Vector2(h * 0.27, 0), h * 0.07, 0, TAU, 12, DARK, 1.5, true)
		"toggle":
			# a rocker switch: tipped one way off, the other way on
			var plate := Rect2(c - Vector2(h * 0.34, h * 0.2), Vector2(h * 0.68, h * 0.4))
			ci.draw_colored_polygon(Art.rr(plate, 3.0), DARK)
			var tip := 0.3 if out else -0.3
			var rock := PackedVector2Array([c + Vector2(-h * 0.3, -h * 0.05).rotated(tip), c + Vector2(h * 0.3, -h * 0.05).rotated(tip),
				c + Vector2(h * 0.3, h * 0.12).rotated(tip), c + Vector2(-h * 0.3, h * 0.12).rotated(tip)])
			ci.draw_colored_polygon(rock, LIT_OUT if out else Color("dfe4ea"))
			ci.draw_polyline(Art.closed(rock), DARK, 1.2, true)


# ------------------------------------------------------- remote, receiver
static func _remote(ci: CanvasItem, col: Color, w: float, h: float, tm: float, on: bool, ch: String) -> void:
	var cc: Color = ToyKit.CHANNEL_COLOR.get(ch, Color.RED)
	# the aerial, its tip blinking while it sends
	ci.draw_line(Vector2(w * 0.2, -h * 0.4), Vector2(w * 0.3, -h * 0.72), METAL, 2.0, true)
	ci.draw_circle(Vector2(w * 0.3, -h * 0.74), 3.0, Color(cc.r * 2.0, cc.g * 2.0, cc.b * 2.0) if on and int(tm * 10.0) % 2 == 0 else cc.darkened(0.3), true, -1.0, true)
	Art.panel(ci, Rect2(-w * 0.5, -h * 0.45, w, h * 0.95), 7.0, col)
	# the big button, in its channel's color (pushed in while sending)
	var bc := Vector2(0, -h * 0.12)
	ci.draw_circle(bc, w * 0.34, DARK, true, -1.0, true)
	ci.draw_circle(bc + (Vector2(0, 1.5) if on else Vector2(0, -1.0)), w * 0.28, Color(cc.r * 1.6, cc.g * 1.6, cc.b * 1.6) if on else cc, true, -1.0, true)
	for i in 2:
		ci.draw_circle(Vector2(lerpf(-w * 0.2, w * 0.2, float(i)), h * 0.25), w * 0.09, Color("ced6e0"), true, -1.0, true)


static func _receiver(ci: CanvasItem, col: Color, w: float, h: float, tm: float, out: bool, ch: String) -> void:
	var cc: Color = ToyKit.CHANNEL_COLOR.get(ch, Color.RED)
	# a little dish on top
	ci.draw_line(Vector2(-w * 0.15, -h * 0.4), Vector2(-w * 0.15, -h * 0.62), METAL, 2.0, true)
	ci.draw_arc(Vector2(-w * 0.15, -h * 0.75), h * 0.22, 0.2, PI - 0.2, 10, METAL, 3.0, true)
	if out:
		for i in 2:
			var rr := h * (0.35 + 0.18 * i + fmod(tm * 1.5, 0.18))
			ci.draw_arc(Vector2(-w * 0.15, -h * 0.75), rr, -PI * 0.85, -PI * 0.15, 10, Color(cc.r * 1.8, cc.g * 1.8, cc.b * 1.8, 0.7), 1.5, true)
	Art.panel(ci, Rect2(-w * 0.5, -h * 0.4, w, h * 0.9), 6.0, col)
	ci.draw_colored_polygon(Art.rr(Rect2(-w * 0.4, -h * 0.22, w * 0.5, h * 0.55), 3.0), DARK)
	for i in 3:
		ci.draw_line(Vector2(-w * 0.34, -h * 0.1 + i * h * 0.15), Vector2(w * 0.04, -h * 0.1 + i * h * 0.15), Color("747d8c"), 1.5)
	ci.draw_circle(Vector2(w * 0.28, h * 0.05), h * 0.17, Color(cc.r * 2.0, cc.g * 2.0, cc.b * 2.0) if out else cc.darkened(0.35), true, -1.0, true)
	ci.draw_circle(Vector2(w * 0.25, -h * 0.0), h * 0.05, Color(1, 1, 1, 0.7), true, -1.0, true)


# ------------------------------------------------------------- moving parts
static func _piston(ci: CanvasItem, t, col: Color, w: float, h: float, s: float) -> void:
	# the rod, out to the head (a toy-box picture: the head right on the end)
	var ext: float = float(t.extra.get("ext", 0.0)) / maxf(0.1, s)
	ci.draw_rect(Rect2(w * 0.2, -h * 0.13, w * 0.3 + ext, h * 0.26), Color("dfe4ea"))
	ci.draw_line(Vector2(w * 0.2, -h * 0.05), Vector2(w * 0.5 + ext, -h * 0.05), Color(1, 1, 1, 0.8), 1.5)
	Art.panel(ci, Rect2(-w * 0.5, -h * 0.5, w * 0.78, h), 5.0, col)
	for i in 3:
		var xx := lerpf(-w * 0.36, w * 0.12, i / 2.0)
		ci.draw_line(Vector2(xx, -h * 0.42), Vector2(xx, h * 0.42), col.darkened(0.25), 2.0)
	ci.draw_circle(Vector2(-w * 0.42, 0), h * 0.12, Color(0.5, 2.0, 0.9) if t.is_on() else Color("57606f"), true, -1.0, true)
	if t.world == null:
		Art.panel(ci, Rect2(w * 0.5, -h * 0.7, 10.0, h * 1.4), 3.0, Color("576574"))


static func _glove(ci: CanvasItem, col: Color, r: float) -> void:
	# a big cartoon boxing glove, its cuff toward the piston (left)
	ci.draw_colored_polygon(Art.rr(Rect2(-r * 1.0, -r * 0.55, r * 0.55, r * 1.1), 4.0), Color.WHITE)
	ci.draw_colored_polygon(Art.ellipse(Vector2(r * 0.1, 0), r * 0.9, r * 0.95, 24), col)
	ci.draw_colored_polygon(Art.ellipse(Vector2(-r * 0.05, -r * 0.62), r * 0.42, r * 0.3, 16, -0.3), col.lightened(0.1))
	ci.draw_arc(Vector2(r * 0.1, 0), r * 0.9, -0.9, 0.9, 12, col.darkened(0.35), 2.0, true)
	ci.draw_line(Vector2(-r * 0.75, -r * 0.3), Vector2(-r * 0.6, r * 0.3), Color("dfe4ea"), 1.5, true)
	ci.draw_circle(Vector2(r * 0.35, -r * 0.4), r * 0.15, Color(1, 1, 1, 0.55), true, -1.0, true)


static func _decoupler(ci: CanvasItem, col: Color, w: float, h: float, popped: bool) -> void:
	Art.panel(ci, Rect2(-w * 0.5, -h * 0.5, w, h), 5.0, col)
	# clamps on each side
	for k in [-1.0, 1.0]:
		var cx: float = k * w * (0.62 if popped else 0.5)
		ci.draw_colored_polygon(Art.rr(Rect2(cx - 3.0, -h * 0.3, 6.0, h * 0.6), 2.0), METAL)
	# a padlock, open just after it lets go
	var c := Vector2(0, h * 0.08)
	ci.draw_arc(c + Vector2(0, -h * (0.28 if popped else 0.16)), w * 0.17, PI, TAU, 10, DARK, 3.0, true)
	ci.draw_colored_polygon(Art.rr(Rect2(c - Vector2(w * 0.24, h * 0.14), Vector2(w * 0.48, h * 0.34)), 3.0), Color("ffd43b"))
	ci.draw_circle(c + Vector2(0, h * 0.02), 2.0, DARK, true, -1.0, true)


static func _dispenser(ci: CanvasItem, col: Color, w: float, h: float, s: float, f: float, rec: Variant) -> void:
	# the hopper on top, the chute out the front
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-w * 0.5, -h * 0.62), Vector2(w * 0.5, -h * 0.62), Vector2(w * 0.32, -h * 0.4), Vector2(-w * 0.32, -h * 0.4)]), col.darkened(0.2))
	Art.panel(ci, Rect2(-w * 0.45, -h * 0.42, w * 0.9, h * 0.92), 6.0, col)
	ci.draw_colored_polygon(Art.rr(Rect2(w * 0.3, h * 0.12, w * 0.24, h * 0.26), 3.0), DARK)
	# a window showing what it makes (a "?" until a toy is dropped in)
	var win := Rect2(-w * 0.3, -h * 0.3, w * 0.6, h * 0.4)
	ci.draw_colored_polygon(Art.rr(win, 5.0), Color(1, 1, 1, 0.85))
	var c := win.get_center()
	var d: Dictionary = Catalog.toy(String((rec as Dictionary).get("id", ""))) if rec is Dictionary else {}
	if d.is_empty():
		ci.draw_set_transform(Art._o, 0.0, Vector2(s, s) * Art._k)
		Art.text(ci, "?", Vector2(c.x * f, c.y), int(h * 0.32), col.darkened(0.4))
		ci.draw_set_transform(Art._o, 0.0, Vector2(s * f, s) * Art._k)
	else:
		var pc := Color(String((rec as Dictionary).get("paint", ""))) if Color.html_is_valid(String((rec as Dictionary).get("paint", ""))) else (d.get("color", Color.WHITE) as Color)
		var m := minf(win.size.x, win.size.y) * 0.4
		if String(d.get("shape", "box")) == "circle":
			Art.ball(ci, c, m, pc)
		else:
			var dw := float(d.get("w", 24))
			var dh := float(d.get("h", 24))
			var k := m * 2.0 / maxf(dw, dh)
			Art.panel(ci, Rect2(c - Vector2(dw, dh) * k * 0.5, Vector2(dw, dh) * k), 3.0, pc)
	ci.draw_polyline(Art.closed(Art.rr(win, 5.0)), col.darkened(0.4), 1.5, true)


static func _circus(ci: CanvasItem, t, col: Color, w: float, h: float, tm: float) -> void:
	var stripe := Color("ffd43b")
	# the wheeled cart under it
	ci.draw_colored_polygon(Art.rr(Rect2(-w * 0.36, h * 0.1, w * 0.56, h * 0.3), 4.0), Color("8e44ad"))
	for k in [-1.0, 1.0]:
		var wc := Vector2(-w * 0.08 + k * w * 0.2, h * 0.36)
		ci.draw_circle(wc, h * 0.16, Color("6c3483"), true, -1.0, true)
		ci.draw_circle(wc, h * 0.06, stripe, true, -1.0, true)
	# the big barrel, wider at the mouth (+x)
	var barrel := PackedVector2Array([Vector2(-w * 0.5, -h * 0.28), Vector2(w * 0.36, -h * 0.4), Vector2(w * 0.36, h * 0.2), Vector2(-w * 0.5, h * 0.08)])
	ci.draw_colored_polygon(barrel, col)
	ci.draw_colored_polygon(Art.ellipse(Vector2(-w * 0.5, -h * 0.1), h * 0.08, h * 0.19, 14), col.darkened(0.25))
	for i in 2:
		var bx := lerpf(-w * 0.28, w * 0.1, float(i))
		ci.draw_line(Vector2(bx, -h * 0.31 - i * h * 0.04), Vector2(bx, h * 0.12 + i * h * 0.03), stripe, 4.0, true)
	Art._star(ci, Vector2(-w * 0.09, -h * 0.1), h * 0.17, Color.WHITE)
	ci.draw_polyline(Art.closed(barrel), col.darkened(0.4), 2.0, true)
	# the mouth, and whoever's inside peeking out
	var mc := Vector2(w * 0.4, -h * 0.1)
	ci.draw_colored_polygon(Art.ellipse(mc, h * 0.12, h * 0.33, 18), stripe)
	ci.draw_colored_polygon(Art.ellipse(mc + Vector2(1.5, 0), h * 0.08, h * 0.26, 18), Color("1e1b2e"))
	var n := (t.extra.get("belly", []) as Array).size()
	if n == 0:
		n = (t.extra.get("in_uids", []) as Array).size()
	for i in mini(n, 3):
		var ec := mc + Vector2(1.5, (float(i) - float(mini(n, 3) - 1) * 0.5) * h * 0.18)
		var look := 1.0 if int(tm * 0.8 + i) % 3 != 0 else -1.0
		for k in [-1.0, 1.0]:
			ci.draw_circle(ec + Vector2(0, k * 2.6), 2.2, Color.WHITE, true, -1.0, true)
			ci.draw_circle(ec + Vector2(look * 0.6, k * 2.6), 1.0, Color.BLACK, true, -1.0, true)


static func _portal(ci: CanvasItem, t, w: float, h: float, tm: float) -> void:
	var orange := bool(t.extra.get("orange", false))
	var linked := bool(t.extra.get("linked", t.world == null))
	var base: Color = Color("ff9f1a") if orange else Color("3d8bfd")
	if t.paint.a > 0.0:
		base = t.paint
	var glow := Color(base.r * 1.8, base.g * 1.8, base.b * 1.8) if linked else base.darkened(0.35).lerp(Color("808e9b"), 0.5)
	var rx := w * 0.5
	var ry := h * 0.5
	ci.draw_colored_polygon(Art.ellipse(Vector2.ZERO, rx, ry, 32), Color(0.05, 0.03, 0.15, 0.85))
	if linked:
		# a swirl going round inside
		for i in 4:
			var a0 := tm * 3.0 + TAU * i / 4.0
			var pts := PackedVector2Array()
			for k in 8:
				var a := a0 + k * 0.28
				var rr := 1.0 - k * 0.1
				pts.append(Vector2(cos(a) * rx * rr * 0.8, sin(a) * ry * rr * 0.8))
			ci.draw_polyline(pts, Color(glow.r, glow.g, glow.b, 0.5), 2.0, true)
	var ring := Art.ellipse(Vector2.ZERO, rx, ry, 32)
	ci.draw_polyline(Art.closed(ring), glow, 5.0, true)
	ci.draw_polyline(Art.closed(Art.ellipse(Vector2.ZERO, rx + 3.0, ry + 3.0, 32)), Color(glow.r, glow.g, glow.b, 0.35), 3.0, true)
	# which way is the front: a little arrow out of it
	ci.draw_colored_polygon(PackedVector2Array([Vector2(rx + 4.0, -5.0), Vector2(rx + 11.0, 0), Vector2(rx + 4.0, 5.0)]), Color(glow.r, glow.g, glow.b, 0.7))


static func _trampoline(ci: CanvasItem, col: Color, w: float, h: float, sag: bool) -> void:
	# legs, the springy frame, and the bed (dipping as something boings)
	for k in [-1.0, 1.0]:
		ci.draw_line(Vector2(k * w * 0.42, -h * 0.1), Vector2(k * w * 0.48, h * 0.5), DARK, 4.0, true)
	ci.draw_line(Vector2(-w * 0.5, -h * 0.15), Vector2(w * 0.5, -h * 0.15), col.darkened(0.3), 5.0, true)
	var dip := h * 0.45 if sag else 0.0
	var bed := PackedVector2Array()
	for i in 13:
		var u := float(i) / 12.0
		bed.append(Vector2(lerpf(-w * 0.46, w * 0.46, u), -h * 0.3 + sin(u * PI) * dip))
	ci.draw_polyline(bed, Color("2f3542"), 5.0, true)
	ci.draw_polyline(bed, col, 3.0, true)
	for i in 7:
		var xx := lerpf(-w * 0.44, w * 0.44, i / 6.0)
		ci.draw_line(Vector2(xx, -h * 0.15), Vector2(xx, -h * 0.28 + sin((xx / w + 0.5) * PI) * dip), METAL, 1.5)


static func _vortex(ci: CanvasItem, col: Color, r: float, tm: float, on: bool, big: bool) -> void:
	var spin := tm * 5.0 if on else 0.0
	if on and big:
		ci.draw_arc(Vector2.ZERO, ToyKit.VORTEX_R, 0, TAU, 48, Color(col.r, col.g, col.b, 0.12), 2.0, true)
	ci.draw_circle(Vector2.ZERO, r, Color(0.08, 0.04, 0.2), true, -1.0, true)
	for i in 3:
		var pts := PackedVector2Array()
		for k in 12:
			var a := spin + TAU * i / 3.0 + k * 0.42
			pts.append(Vector2.from_angle(a) * r * (1.0 - k / 13.0))
		ci.draw_polyline(pts, Color(col.r * 1.6, col.g * 1.6, col.b * 1.6) if on else col.darkened(0.3), 3.0, true)
	ci.draw_arc(Vector2.ZERO, r, 0, TAU, 28, col if on else col.darkened(0.4), 3.0, true)
	ci.draw_circle(Vector2.ZERO, r * 0.15, Color(2.0, 1.6, 2.4) if on else DARK, true, -1.0, true)


static func _size_gate(ci: CanvasItem, col: Color, w: float, h: float, s: float, tm: float, grow: bool) -> void:
	var field := Rect2(-w * 0.34, -h * 0.4, w * 0.68, h * 0.88)
	var fc := Color(0.4, 1.0, 0.7, 0.22) if grow else Color(1.0, 0.45, 0.8, 0.22)
	ci.draw_colored_polygon(Art.rr(field, 6.0), fc)
	for i in 4:
		var yy := field.position.y + fmod(tm * 40.0 * (1.0 if grow else -1.0) + i * field.size.y / 4.0, field.size.y)
		if yy < field.position.y:
			yy += field.size.y
		ci.draw_line(Vector2(field.position.x + 3.0, yy), Vector2(field.end.x - 3.0, yy), Color(fc.r * 2.0, fc.g * 2.0, fc.b * 2.0, 0.45), 1.5)
	# the arch: two posts and a top with an arrow on it
	for k in [-1.0, 1.0]:
		Art.panel(ci, Rect2(k * w * 0.42 - w * 0.08, -h * 0.4, w * 0.16, h * 0.9), 4.0, col)
	Art.panel(ci, Rect2(-w * 0.5, -h * 0.5, w, h * 0.16), 5.0, col)
	var ac := Vector2(0, -h * 0.42)
	var dir := -1.0 if grow else 1.0
	ci.draw_colored_polygon(PackedVector2Array([ac + Vector2(0, dir * h * 0.06), ac + Vector2(-h * 0.06, -dir * h * 0.03), ac + Vector2(h * 0.06, -dir * h * 0.03)]), Color.WHITE)
