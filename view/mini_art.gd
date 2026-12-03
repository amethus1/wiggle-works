class_name MiniArt
## The pictures of the 🏆 mini-games (MiniGames), for Art.draw_toy: the ⚽
## Soccer Goal and its scoreboard sign, the 🏀 Basketball Hoop and ball, the
## 🏁 Race Flags (and the 📏 Launch Meter), and the 🎳 pinsetter and its pins.
## And their cheers (fx: the "game" effects, for Effects).
##
## Drawn like every toy: in its own space (w × h around 0, 0), mirrored when
## it faces left, its front on the right (+x); words are never mirrored. The
## scores come from `t.extra` (MiniGames keeps them there, and a friend's copy
## gets them from MiniGames.apply_net); a toy-box picture has none and shows
## the toy on its own.

const IDS := {"soccer_goal": true, "scoreboard": true, "hoop": true, "race_start": true, "race_finish": true,
	"bowling_set": true, "bowling_pin": true, "basketball": true}
const DARK := Color("2f3542")
const INK := Color("1e1b2e")
const GOLD := Color("ffd43b")
const TEAM := {"red": Color("e74c3c"), "blue": Color("3d8bfd"), "green": Color("27ae60"), "yellow": Color("f1c40f")}


static func draw(ci: CanvasItem, t, col: Color, s: float, f: float, tm: float) -> void:
	match String(t.id):
		"soccer_goal":
			_goal(ci, t, s, f, tm)
		"scoreboard":
			_board(ci, t, s, f, tm)
		"hoop":
			_hoop(ci, t, col, s, f, tm)
		"race_start", "race_finish":
			_flag(ci, t, s, f, tm)
		"bowling_set":
			_pinsetter(ci, t, col, s, f, tm)
		"bowling_pin":
			_pin(ci, col, t.w, t.h)
		"basketball":
			_basketball(ci, col, t.r)


## Words, the right way round however the toy faces.
static func _txt(ci: CanvasItem, s: String, at: Vector2, size: int, col: Color, sc: float, f: float) -> void:
	ci.draw_set_transform(Art._o, 0.0, Vector2(sc, sc) * Art._k)
	Art.text(ci, s, Vector2(at.x * f, at.y), size, col)
	ci.draw_set_transform(Art._o, 0.0, Vector2(sc * f, sc) * Art._k)


## A little sign: a dark board with a gold rim (lit up while `lit`).
static func _sign(ci: CanvasItem, r: Rect2, lit: bool, tm: float) -> void:
	ci.draw_colored_polygon(Art.rr(r.grow(2.0), 7.0), GOLD.lerp(Color(2.2, 1.9, 0.6), 0.5 + 0.5 * sin(tm * 18.0)) if lit else Color("c9900a"))
	ci.draw_colored_polygon(Art.rr(r, 6.0), INK)
	ci.draw_colored_polygon(Art.rr(Rect2(r.position + Vector2(3, 3), Vector2(r.size.x - 6.0, r.size.y * 0.35)), minf(4.0, r.size.y * 0.14)), Color(1, 1, 1, 0.06))


static func _team(sd: String) -> Color:
	return TEAM.get(sd, Color("95a5a6"))


# ----------------------------------------------------------------- ⚽ goal
static func _goal(ci: CanvasItem, t, s: float, f: float, tm: float) -> void:
	var hw: float = t.w * 0.5
	var hh: float = t.h * 0.5
	var tc := _team(String(t.extra.get("side", "red")))
	var lit: bool = t.extra.has("flash")
	# the net: a mesh over the back and the roof (it bulges when a ball goes in)
	var bulge := (6.0 + 4.0 * sin(tm * 26.0)) if lit else 0.0
	var net := Color(1, 1, 1, 0.5)
	for i in 7:
		var y := lerpf(-hh + 4.0, hh, i / 6.0)
		var sag := sin(float(i) / 6.0 * PI) * bulge
		ci.draw_line(Vector2(-hw + 2.0 - sag, y), Vector2(hw - 3.0, y), net, 1.0, true)
	for i in 7:
		var x := lerpf(-hw + 2.0, hw - 3.0, i / 6.0)
		var sag := bulge * (1.0 - i / 6.0)
		ci.draw_line(Vector2(x - sag, -hh + 4.0), Vector2(x - sag * 0.6, hh), net, 1.0, true)
	# the ground line in the team's colour
	ci.draw_line(Vector2(-hw, hh - 1.5), Vector2(hw, hh - 1.5), tc, 3.0, true)
	# the frame: back post, roof bar, and the front post striped in the team's colour
	ci.draw_line(Vector2(-hw + 1.0, -hh), Vector2(-hw + 1.0, hh), Color("dfe4ea"), 4.0, true)
	ci.draw_line(Vector2(-hw, -hh + 3.0), Vector2(hw, -hh + 3.0), Color.WHITE, 6.0, true)
	var n := 6
	for i in n:
		var y0 := lerpf(-hh, hh, float(i) / n)
		var y1 := lerpf(-hh, hh, float(i + 1) / n)
		ci.draw_line(Vector2(hw - 2.0, y0), Vector2(hw - 2.0, y1), Color.WHITE if i % 2 == 0 else tc, 6.0)
	ci.draw_circle(Vector2(hw - 2.0, -hh + 3.0), 4.0, Color.WHITE, true, -1.0, true)
	# a pennant on top, waving
	var wave := sin(tm * 5.0) * 3.0
	var pole := Vector2(hw - 2.0, -hh)
	ci.draw_line(pole, pole + Vector2(0, -26), Color("747d8c"), 2.0, true)
	ci.draw_colored_polygon(PackedVector2Array([pole + Vector2(0, -26), pole + Vector2(-24, -20 + wave), pole + Vector2(0, -13)]), tc)
	if lit:
		for i in 3:
			Art._star(ci, Vector2(lerpf(-hw * 0.6, hw * 0.6, i / 2.0), -hh - 18.0 - 6.0 * sin(tm * 9.0 + i)), 6.0, Color(2.2, 1.9, 0.6))


# ------------------------------------------------------------ the scoreboard
static func _board(ci: CanvasItem, t, s: float, f: float, tm: float) -> void:
	var w: float = t.w
	var h: float = t.h
	var lit: bool = t.extra.has("flash")
	# it floats on two balloons
	for k in [-1.0, 1.0]:
		var bx: float = k * w * 0.34
		var bob := sin(tm * 2.0 + k) * 3.0
		ci.draw_line(Vector2(bx, -h * 0.5), Vector2(bx, -h * 0.5 - 30.0 + bob), Color(1, 1, 1, 0.7), 1.0, true)
		Art.ball(ci, Vector2(bx, -h * 0.5 - 44.0 + bob), 14.0, Color("ff6b9a") if k < 0.0 else Color("74b9ff"))
		Art.shine(ci, Vector2(bx, -h * 0.5 - 44.0 + bob), 14.0, 0.6)
	var box := Rect2(-w * 0.5, -h * 0.5, w, h)
	_sign(ci, box, lit, tm)
	# light bulbs round the edge (chasing while it lights up)
	var bulbs := 14
	for i in bulbs:
		var u := float(i) / bulbs
		var p := _round(box.grow(-3.0), u)
		var on := (not lit and i % 2 == 0) or (lit and (i + int(tm * 14.0)) % 3 == 0)
		ci.draw_circle(p, 2.2, Color(2.4, 2.0, 0.8) if on else Color("57606f"), true, -1.0, true)
	var teams: Array = t.extra.get("teams", [])
	var score: Dictionary = t.extra.get("score", {})
	var hot := String(t.extra.get("hot", ""))
	if teams.is_empty():
		_txt(ci, "0 : 0", Vector2(0, 2), 26, Color("a4b0be"), s, f)
		return
	var n := teams.size()
	var gap := 18.0 if n == 2 else 6.0
	var bw := (w - 20.0 - gap * (n - 1)) / n
	for i in n:
		var team := String(teams[i])
		var x := -w * 0.5 + 10.0 + i * (bw + gap)
		var cell := Rect2(x, -h * 0.5 + 10.0, bw, h - 20.0)
		if lit and team == hot:
			cell = cell.grow(1.5 + 1.5 * sin(tm * 20.0))
		ci.draw_colored_polygon(Art.rr(cell, 6.0), _team(team))
		ci.draw_colored_polygon(Art.rr(Rect2(cell.position + Vector2(3, 3), Vector2(cell.size.x - 6.0, cell.size.y * 0.3)), minf(4.0, cell.size.y * 0.12)), Color(1, 1, 1, 0.2))
		# (a left-facing sign draws its first team on the right: so does the number)
		_txt(ci, str(int(score.get(team, 0))), cell.get_center() + Vector2(0, 1), 30 if n <= 2 else 22, Color.WHITE, s, f)
	if n == 2:
		_txt(ci, ":", Vector2(0, 0), 26, GOLD, s, f)


## The point a share `u` of the way round rectangle `r`'s edge.
static func _round(r: Rect2, u: float) -> Vector2:
	var per := 2.0 * (r.size.x + r.size.y)
	var d := fmod(u * per, per)
	if d < r.size.x:
		return r.position + Vector2(d, 0)
	d -= r.size.x
	if d < r.size.y:
		return Vector2(r.end.x, r.position.y + d)
	d -= r.size.y
	if d < r.size.x:
		return Vector2(r.end.x - d, r.end.y)
	d -= r.size.x
	return Vector2(r.position.x, r.end.y - d)


## A low, flat foot (too thin for Art.panel's shading).
static func _foot(ci: CanvasItem, r: Rect2, col: Color) -> void:
	var pts := Art.rr(r, minf(3.0, r.size.y * 0.4))
	ci.draw_colored_polygon(pts, col)
	ci.draw_polyline(Art.closed(pts), col.darkened(0.5), 2.0, true)


# ------------------------------------------------------------------ 🏀 hoop
static func _hoop(ci: CanvasItem, t, col: Color, s: float, f: float, tm: float) -> void:
	var hw: float = t.w * 0.5
	var hh: float = t.h * 0.5
	var lit: bool = t.extra.has("flash")
	var rim_y := -hh + MiniGames.RIM_DOWN
	var x0 := -hw + MiniGames.BOARD_T
	var x1 := x0 + MiniGames.RIM_W
	# the stand: a heavy foot and a pole up to the backboard
	_foot(ci, Rect2(-hw, hh - 14.0, 74.0, 14.0), Color("576574"))
	ci.draw_line(Vector2(-hw + 6.0, hh - 12.0), Vector2(-hw + 6.0, -hh + MiniGames.BOARD_H), Color("8395a7"), 8.0, true)
	ci.draw_line(Vector2(-hw + 4.0, hh - 12.0), Vector2(-hw + 4.0, -hh + MiniGames.BOARD_H), Color(1, 1, 1, 0.3), 2.0)
	# the backboard (side on), with its orange edge
	Art.panel(ci, Rect2(-hw, -hh, MiniGames.BOARD_T, MiniGames.BOARD_H), 3.0, Color.WHITE)
	ci.draw_line(Vector2(-hw + MiniGames.BOARD_T - 2.0, -hh + 4.0), Vector2(-hw + MiniGames.BOARD_T - 2.0, -hh + MiniGames.BOARD_H - 4.0), col, 2.0)
	# the net under the rim (it stretches and swings after a swish)
	var stretch := (8.0 + 5.0 * sin(tm * 22.0)) if lit else 0.0
	var swing := sin(tm * 14.0) * 4.0 if lit else 0.0
	var bot0 := Vector2(lerpf(x0, x1, 0.15) + swing, rim_y + 38.0 + stretch)
	var bot1 := Vector2(lerpf(x0, x1, 0.85) + swing, rim_y + 38.0 + stretch)
	var nc := Color(1, 1, 1, 0.85)
	for i in 6:
		var u := i / 5.0
		var top := Vector2(lerpf(x0 + 2.0, x1 - 2.0, u), rim_y)
		var bot := bot0.lerp(bot1, u)
		ci.draw_line(top, bot, nc, 1.2, true)
		if i < 5:
			ci.draw_line(top, bot0.lerp(bot1, (i + 1) / 5.0), Color(1, 1, 1, 0.45), 1.0, true)
	for k in 3:
		var y := rim_y + (k + 1) * (38.0 + stretch) / 4.0
		var l := Vector2(x0 + 2.0, rim_y).lerp(bot0, (k + 1) / 4.0)
		var r := Vector2(x1 - 2.0, rim_y).lerp(bot1, (k + 1) / 4.0)
		ci.draw_line(Vector2(l.x, y), Vector2(r.x, y), Color(1, 1, 1, 0.55), 1.0, true)
	# the rim
	ci.draw_line(Vector2(x0 - 2.0, rim_y), Vector2(x1, rim_y), col.darkened(0.25), 5.0, true)
	ci.draw_line(Vector2(x0 - 2.0, rim_y - 1.0), Vector2(x1, rim_y - 1.0), Color(2.0, 1.1, 0.5) if lit else col, 2.5, true)
	ci.draw_circle(Vector2(x1, rim_y), MiniGames.RIM_R, col.darkened(0.2), true, -1.0, true)
	# the score sign on the pole: baskets, and the 🔥 streak
	if t.world == null:
		return
	var n := int(t.extra.get("n", 0))
	var streak := int(t.extra.get("streak", 0))
	var sign := Rect2(-hw - 4.0, 0.0, 76.0, 46.0)
	_sign(ci, sign, lit, tm)
	_basketball(ci, col, 8.0, sign.position + Vector2(14.0, 15.0))
	_txt(ci, str(n), sign.position + Vector2(46.0, 15.0), 22, Color.WHITE, s, f)
	if streak >= 2:
		var fc := sign.position + Vector2(18.0, 34.0)
		_flame(ci, fc, 7.0, tm)
		_txt(ci, "%d in a row" % streak, sign.position + Vector2(48.0, 34.0), 11, GOLD, s, f)
	elif n == 0:
		_txt(ci, "Shoot!", sign.position + Vector2(38.0, 34.0), 11, Color("a4b0be"), s, f)


static func _flame(ci: CanvasItem, c: Vector2, r: float, tm: float) -> void:
	var fl := sin(tm * 16.0) * r * 0.12
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.7, r * 0.4), c + Vector2(-r * 0.5, -r * 0.4), c + Vector2(-r * 0.1, -r * 0.1),
		c + Vector2(r * 0.05, -r * 1.2 + fl), c + Vector2(r * 0.45, -r * 0.3), c + Vector2(r * 0.7, r * 0.4), c + Vector2(0, r * 0.75)]), Color("ff7f27"))
	ci.draw_colored_polygon(Art.ellipse(c + Vector2(0, r * 0.2), r * 0.32, r * 0.45, 10), GOLD)


static func _basketball(ci: CanvasItem, col: Color, r: float, c := Vector2.ZERO) -> void:
	Art.ball(ci, c, r, col)
	var seam := Color("5a2a0a")
	var wd := maxf(1.0, r * 0.07)
	ci.draw_line(c + Vector2(-r, 0), c + Vector2(r, 0), seam, wd, true)
	ci.draw_line(c + Vector2(0, -r), c + Vector2(0, r), seam, wd, true)
	ci.draw_arc(c + Vector2(-r * 1.15, 0), r * 0.85, -0.95, 0.95, 12, seam, wd, true)
	ci.draw_arc(c + Vector2(r * 1.15, 0), r * 0.85, PI - 0.95, PI + 0.95, 12, seam, wd, true)
	Art.outline_circle(ci, c, r, col)
	Art.shine(ci, c, r, 0.45)


# ----------------------------------------------------------- 🏁 race flags
static func _flag(ci: CanvasItem, t, s: float, f: float, tm: float) -> void:
	var hh: float = t.h * 0.5
	var start: bool = t.id == "race_start"
	var launch: bool = start and String(t.extra.get("mode", "race")) == "launch"
	var linked: bool = bool(t.extra.get("linked", t.world == null)) or launch
	var lit: bool = t.extra.has("flash") or t.extra.has("go")
	var line_col := Color("2ed573") if start and not launch else (GOLD if launch else Color.WHITE)
	# its line: straight up from its foot (where crossing counts)
	if t.world != null:
		var top := hh - MiniGames.GATE_H
		var y := hh
		var k := 0
		while y > top:
			var y2 := maxf(top, y - 14.0)
			var c := line_col if (start or k % 2 == 0) else DARK
			ci.draw_line(Vector2(0, y), Vector2(0, y2), Color(c.r, c.g, c.b, 0.55 if lit else 0.3), 3.0)
			y -= 22.0
			k += 1
	# the stand and pole
	_foot(ci, Rect2(-13.0, hh - 8.0, 26.0, 8.0), Color("576574"))
	ci.draw_line(Vector2(0, hh - 6.0), Vector2(0, -hh), Color("c8d6e5"), 4.0, true)
	ci.draw_circle(Vector2(0, -hh), 3.5, GOLD, true, -1.0, true)
	# the flag, waving
	var wv := func(u: float) -> float: return sin(tm * 6.0 - u * 4.0) * 3.0 * u
	var fw := 40.0
	var fh := 26.0
	var y0 := -hh + 2.0
	if not linked:
		ci.draw_colored_polygon(PackedVector2Array([Vector2(2, y0), Vector2(fw, y0 + 2.0), Vector2(fw, y0 + fh - 2.0), Vector2(2, y0 + fh)]), Color("a4b0be"))
		_txt(ci, "?", Vector2(fw * 0.5 + 2.0, y0 + fh * 0.5), 16, DARK, s, f)
	elif start:
		var fc := GOLD if launch else Color("2ed573")
		var pts := PackedVector2Array()
		for i in 5:
			var u := i / 4.0
			pts.append(Vector2(2.0 + u * fw, y0 + wv.call(u)))
		for i in range(4, -1, -1):
			var u := i / 4.0
			pts.append(Vector2(2.0 + u * fw, y0 + fh + wv.call(u)))
		ci.draw_colored_polygon(pts, fc.lightened(0.3) if lit else fc)
		if launch:
			for i in 5:
				var x := 6.0 + i * 8.0
				ci.draw_line(Vector2(x, y0 + wv.call(x / fw)), Vector2(x, y0 + (10.0 if i % 2 == 0 else 6.0) + wv.call(x / fw)), DARK, 1.5)
		else:
			_txt(ci, "GO", Vector2(fw * 0.5 + 2.0, y0 + fh * 0.5 + wv.call(0.5)), 13, Color.WHITE, s, f)
	else:
		# checkered
		var cols := 5
		var rows := 3
		for i in cols:
			for j in rows:
				var u0 := float(i) / cols
				var u1 := float(i + 1) / cols
				var ya := y0 + fh * j / rows
				var yb := y0 + fh * (j + 1) / rows
				var q := PackedVector2Array([Vector2(2.0 + u0 * fw, ya + wv.call(u0)), Vector2(2.0 + u1 * fw, ya + wv.call(u1)),
					Vector2(2.0 + u1 * fw, yb + wv.call(u1)), Vector2(2.0 + u0 * fw, yb + wv.call(u0))])
				ci.draw_colored_polygon(q, DARK if (i + j) % 2 == 0 else Color.WHITE)
	if t.world == null:
		return
	# the sign above: the clock, the times, or how far and fast
	var lines: Array = []
	if launch:
		if t.extra.has("far"):
			lines.append(["%.1f m" % float(t.extra.far), Color.WHITE, 18])
			lines.append(["%d km/h" % int(t.extra.get("top", 0.0)), Color("74b9ff"), 12])
		else:
			lines.append(["Launch!", Color("a4b0be"), 14])
		if t.extra.has("best_far"):
			lines.append(["Best %.1f m" % float(t.extra.best_far), GOLD, 12])
	elif start:
		var tick := int(t.extra.get("tick", -1))
		if tick >= 0:
			lines.append(["%d.%d s" % [int(tick / 10.0), tick % 10], Color.WHITE, 18])
	else:
		if t.extra.has("last_t"):
			lines.append([String(t.extra.get("who", "")), Color("a4b0be"), 11])
			lines.append(["%.2f s" % float(t.extra.last_t), Color.WHITE, 18])
		if t.extra.has("best_t"):
			lines.append(["Best %.2f s" % float(t.extra.best_t), GOLD, 12])
	if lines.is_empty():
		return
	var lh := 0.0
	var bw := 92.0
	for l: Array in lines:
		lh += float(l[2]) + 4.0
		bw = maxf(bw, String(l[0]).length() * float(l[2]) * 0.6 + 14.0)    # (a long name: a wider sign)
	var box := Rect2(-bw * 0.5, -hh - 14.0 - lh - 8.0, bw, lh + 8.0)
	_sign(ci, box, lit, tm)
	var y := box.position.y + 4.0
	for l: Array in lines:
		y += (float(l[2]) + 4.0) * 0.5
		_txt(ci, String(l[0]), Vector2(0, y), int(l[2]), l[1], s, f)
		y += (float(l[2]) + 4.0) * 0.5


# -------------------------------------------------------------- 🎳 bowling
static func _pinsetter(ci: CanvasItem, t, col: Color, s: float, f: float, tm: float) -> void:
	var hw: float = t.w * 0.5
	var hh: float = t.h * 0.5
	var lit: bool = t.extra.has("flash")
	# the lane the pins stand on (a wooden strip on the ground)
	if t.world != null:
		var lane_end := hw + MiniGames.PIN_OFF + MiniGames.PIN_GAP * (MiniGames.PINS - 1) + 24.0
		ci.draw_colored_polygon(Art.rr(Rect2(hw - 4.0, hh - 3.0, lane_end - hw + 4.0, 4.0), 1.5), Color("e1b382"))
		for i in MiniGames.PINS:
			ci.draw_circle(Vector2(hw + MiniGames.PIN_OFF + MiniGames.PIN_GAP * i, hh - 1.0), 2.0, Color("c0392b"), true, -1.0, true)
	# the post and the sign on top
	_foot(ci, Rect2(-16.0, hh - 8.0, 32.0, 8.0), Color("576574"))
	ci.draw_line(Vector2(0, hh - 6.0), Vector2(0, -hh + 50.0), Color("8395a7"), 6.0, true)
	var box := Rect2(-48.0, -hh, 96.0, 56.0)
	ci.draw_colored_polygon(Art.rr(box.grow(2.0), 8.0), GOLD.lerp(Color(2.2, 1.9, 0.6), 0.5 + 0.5 * sin(tm * 18.0)) if lit else col.darkened(0.2))
	ci.draw_colored_polygon(Art.rr(box, 7.0), col.darkened(0.55))
	# a pin and a ball
	_pin(ci, Color.WHITE, 9.0, 26.0, box.position + Vector2(13.0, 20.0))
	Art.ball(ci, box.position + Vector2(13.0, 44.0), 6.0, Color("5b3fbf"))
	if t.world == null:
		return
	var msg := String(t.extra.get("msg", ""))
	if lit and msg == "strike":
		_txt(ci, "STRIKE!", box.position + Vector2(56.0, 18.0), 15, GOLD, s, f)
		Art._star(ci, box.position + Vector2(56.0, 40.0), 9.0 + sin(tm * 12.0), Color(2.2, 1.9, 0.6))
		return
	if lit and msg == "spare":
		_txt(ci, "SPARE!", box.position + Vector2(56.0, 18.0), 15, Color("81ecec"), s, f)
		_sparkle(ci, box.position + Vector2(56.0, 40.0), 8.0, tm)
		return
	_txt(ci, str(int(t.extra.get("score", 0))), box.position + Vector2(56.0, 18.0), 24, Color.WHITE, s, f)
	var strikes := int(t.extra.get("strikes", 0))
	var spares := int(t.extra.get("spares", 0))
	if strikes > 0 or spares > 0:
		Art._star(ci, box.position + Vector2(32.0, 43.0), 5.0, GOLD)
		_txt(ci, str(strikes), box.position + Vector2(44.0, 43.0), 11, GOLD, s, f)
		_sparkle(ci, box.position + Vector2(62.0, 43.0), 5.0, 0.0)
		_txt(ci, str(spares), box.position + Vector2(74.0, 43.0), 11, Color("81ecec"), s, f)
	else:
		_txt(ci, "Roll %d" % int(t.extra.get("roll", 1)), box.position + Vector2(56.0, 43.0), 11, Color("dfe4ea"), s, f)


static func _sparkle(ci: CanvasItem, c: Vector2, r: float, tm: float) -> void:
	var k := 1.0 + 0.15 * sin(tm * 10.0)
	for a in [0.0, PI * 0.5]:
		var d := Vector2.from_angle(a) * r * k
		var e := d.orthogonal() * 0.25
		ci.draw_colored_polygon(PackedVector2Array([c - d, c + e, c + d, c - e]), Color("81ecec"))


## A bowling pin, `w` × `h`, standing on its bottom.
static func _pin(ci: CanvasItem, col: Color, w: float, h: float, c := Vector2.ZERO) -> void:
	var u := h / 40.0
	var body := Art.ellipse(c + Vector2(0, 7.0 * u), w * 0.5, 13.0 * u, 18)
	var neck := Art.rr(Rect2(c + Vector2(-w * 0.2, -11.0 * u), Vector2(w * 0.4, 12.0 * u)), 2.0)
	var head := Art.ellipse(c + Vector2(0, -14.0 * u), w * 0.34, 6.0 * u, 14)
	var edge := col.darkened(0.45)
	for p in [body, neck, head]:
		ci.draw_colored_polygon(p, col)
	ci.draw_polyline(Art.closed(body), edge, 1.0, true)
	ci.draw_polyline(Art.closed(head), edge, 1.0, true)
	ci.draw_rect(Rect2(c + Vector2(-w * 0.22, -8.0 * u), Vector2(w * 0.44, 2.0 * u)), Color("e74c3c"))
	ci.draw_rect(Rect2(c + Vector2(-w * 0.24, -4.5 * u), Vector2(w * 0.48, 2.0 * u)), Color("e74c3c"))
	ci.draw_colored_polygon(Art.ellipse(c + Vector2(-w * 0.18, 4.0 * u), w * 0.1, 6.0 * u, 10), Color(1, 1, 1, 0.5))
	ci.draw_line(c + Vector2(-w * 0.35, 19.5 * u), c + Vector2(w * 0.35, 19.5 * u), edge, 1.5)


# ------------------------------------------------------------ the cheers
## The "game" effects (Effects.handle): goals, swishes, the race clock, the
## Launch Meter landing, pins clattering, strikes and spares.
static func fx(e: Effects, k: String, p: Vector2, a: Dictionary) -> void:
	match k:
		"goal":
			var tc := _team(String(a.get("team", "")))
			_confetti(e, p + Vector2(0, -40), 36, [tc, Color.WHITE, GOLD])
			e.ring(p, 70.0, Color(tc.r * 1.6, tc.g * 1.6, tc.b * 1.6), 0.5, 6.0)
			e.pop(p + Vector2(0, -110), "GOAL! ⚽", tc.lightened(0.25), 52)
			e.pops[e.pops.size() - 1]["life"] = 1.8
			e.pops[e.pops.size() - 1]["max"] = 1.8
			e.add_shake(5.0)
			Sfx.play("buzzer", p, 0.9)
			Sfx.play("cheer", p, 1.0)
		"kickoff":
			e.ring(p, 40.0, Color(1.6, 1.6, 1.6), 0.4, 4.0)
			e.burst(p, 10, Vector2(40, 140), Vector2(0.3, 0.5), Vector2(3, 6), Color(1, 1, 1, 0.7), "soft", -0.1)
			Sfx.play("whistle", p, 0.5)
		"swish":
			var streak := int(a.get("streak", 1))
			e.ring(p, 34.0, Color(2.2, 1.3, 0.5), 0.35, 4.0)
			Sfx.play("swish", p, 1.0)
			if streak >= 2:
				e.pop(p + Vector2(0, -70), "🔥 %d in a row!" % streak, Color("ff9f43"), 30 + mini(streak, 8) * 2)
			else:
				e.pop(p + Vector2(0, -60), "Swish! +1", Color("ff9f43"), 28)
			if streak >= 3:
				_confetti(e, p, 22, [Color("ff9f43"), GOLD, Color.WHITE])
				Sfx.play("cheer", p, 0.8, 1.08)
		"miss":
			e.pop(p + Vector2(0, -60), "So close!", Color("a4b0be"), 22)
		"go":
			e.ring(p, 36.0, Color(0.6, 2.2, 0.9), 0.35, 4.0)
			e.pop(p + Vector2(0, -40), "GO!", Color("2ed573"), 30)
			Sfx.play("beep", p, 0.6)
		"launch":
			e.ring(p, 30.0, Color(2.2, 2.0, 0.7), 0.3, 3.0)
			Sfx.play("whoosh", p, 0.4, 1.2)
		"finish":
			var secs := float(a.get("t", 0.0))
			e.pop(p + Vector2(0, -70), "🏁 %.2f s" % secs, Color.WHITE, 34)
			Sfx.play("ding", p, 0.8)
			if bool(a.get("best", false)):
				e.pop(p + Vector2(0, -120), "🏆 New best!", GOLD, 30)
				_confetti(e, p + Vector2(0, -40), 26, [GOLD, Color("2ed573"), Color.WHITE])
				Sfx.play("cheer", p, 0.8)
		"landed":
			e.ring(p, 30.0, Color(2.2, 2.0, 0.7), 0.35, 4.0)
			e.pop(p + Vector2(0, -60), "📏 %.1f m!" % float(a.get("m", 0.0)), GOLD, 32)
			Sfx.play("ding", p, 0.7, 1.1)
			if bool(a.get("best", false)):
				e.pop(p + Vector2(0, -105), "🏆 Farthest yet!", GOLD, 26)
				Sfx.play("cheer", p, 0.7)
		"clatter":
			Sfx.play("pin_clatter", p, 0.9)
		"strike":
			e.pop(p + Vector2(0, -20), "STRIKE! ⭐", GOLD, 50)
			e.pops[e.pops.size() - 1]["life"] = 1.6
			e.pops[e.pops.size() - 1]["max"] = 1.6
			_confetti(e, p, 40, [GOLD, Color("ff6b9a"), Color("74b9ff"), Color.WHITE])
			e.add_shake(3.0)
			Sfx.play("cheer", p, 1.0)
		"spare":
			e.pop(p + Vector2(0, -20), "SPARE! ✨", Color("81ecec"), 44)
			_confetti(e, p, 24, [Color("81ecec"), Color.WHITE, GOLD])
			Sfx.play("cheer", p, 0.8, 1.1)
		"pins":
			var n := int(a.get("n", 0))
			var txt := "Oops! 0 pins" if n == 0 else ("1 pin!" if n == 1 else "%d pins!" % n)
			e.pop(p + Vector2(0, -20), txt, Color.WHITE, 30)
			Sfx.play("ding", p, 0.5, 0.9 + n * 0.03)
		"pinset":
			Sfx.play("clunk", p, 0.3, 1.2)


static func _confetti(e: Effects, p: Vector2, n: int, cols: Array) -> void:
	for i in n:
		var ang := randf_range(-PI * 0.95, -PI * 0.05)
		e._p(p, Vector2.from_angle(ang) * randf_range(160.0, 460.0), randf_range(0.9, 1.6), randf_range(3.0, 5.0), cols[i % cols.size()], "confetti", 0.45, false, 1.4)
