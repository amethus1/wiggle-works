class_name AimOverlay
extends Node2D
## 🎮 Aiming help while you play a fighter, drawn in the world on your own
## screen only (a friend playing one gets their own): a reticle where you aim
## (with a ring that fills up as the weapon gets ready again), the dotted
## path a 🏹 arrow or 💣 grenade will really take and where it lands, a faint
## arc showing how far a sword, hammer or bite reaches, and little ticks
## where your hits land. It sleeps (no work at all) when you aren't playing.

const TICK_SECS := 0.35       # how long a hit tick shows (real time: slow-mo too)
const DOT_GAP := 16.0         # screen px between the throw arc's dots

var game = null               # Game
var marks: Array = []         # hit ticks: [where, when (msec), a knock-out?]
var last_arc := {}            # the throw arc drawn last (PlayAim.arc), for the tests


## Wakes up or goes to sleep with Play-As (Game.play_as / stop_playing).
func sync() -> void:
	var on: bool = game != null and game.playing_uid >= 0
	visible = on
	if not on:
		last_arc = {}
		marks.clear()
	set_process(on)
	queue_redraw()


func _ready() -> void:
	z_index = 5
	sync()


## Your hit landed (a "hitmark" event: PlayAim.hit_mark). Only yours count.
func hit(a: Dictionary) -> void:
	if game == null or int(a.get("pid", -99)) != game.my_pid() or game.playing_uid < 0:
		return
	marks.append([a.get("p", Vector2.ZERO), Time.get_ticks_msec(), bool(a.get("ko", false))])
	if marks.size() > 12:
		marks.pop_front()
	set_process(true)


func _process(_dt: float) -> void:
	if game == null or (game.playing_uid < 0 and marks.is_empty()):
		set_process(false)
	queue_redraw()


func _draw() -> void:
	if game == null:
		return
	var inv := 1.0 / maxf(0.2, game.cam.zoom.x)
	_draw_marks(inv)
	var f = game.played_fighter()
	if not (f is Fighter) or not f.alive():
		last_arc = {}
		return       # (knocked out: the mouse works as usual, nothing to aim)
	var ap: Vector2 = game.aim_point()
	var wt: String = f._wtype()
	var up: bool = f.state == "stand" and not f.helpless() and f.frozen_t <= 0.0 and not f.shows("ice")
	var col := Color(1, 1, 1, 0.95) if up else Color(0.8, 0.8, 0.9, 0.45)
	if up and PlayAim.lobbed(wt):
		_draw_arc(f, ap, wt, inv)
	else:
		last_arc = {}
	if up and PlayAim.melee(wt):
		_draw_reach(f, inv)
	_draw_reticle(f, ap, col, inv)


## The reticle: a ring with four ticks, and round it how ready the weapon is.
func _draw_reticle(f: Fighter, p: Vector2, col: Color, inv: float) -> void:
	var r := 13.0 * inv
	var w := 2.5 * inv
	var dark := Color(0.08, 0.06, 0.18, 0.55 * col.a)
	draw_arc(p, r, 0.0, TAU, 32, dark, w + 2.5 * inv, true)
	draw_arc(p, r, 0.0, TAU, 32, col, w, true)
	for i in 4:
		var d := Vector2.from_angle(i * PI * 0.5)
		draw_line(p + d * r * 0.45, p + d * r * 1.45, dark, w + 2.0 * inv, true)
		draw_line(p + d * r * 0.45, p + d * r * 1.45, col, w, true)
	draw_circle(p, 1.8 * inv, col, true, -1.0, true)
	var rs := PlayAim.ready_state(f)
	var reloading := float(rs[1]) > 0.0
	var left := float(rs[1]) if reloading else float(rs[0])
	if left > 0.0:
		# fills up clockwise from the top as it gets ready (orange: reloading)
		var c2 := Color(1.0, 0.6, 0.2, 0.95) if reloading else Color(1.0, 0.85, 0.3, 0.9)
		var a0 := -PI * 0.5
		draw_arc(p, r + 6.0 * inv, a0, a0 + TAU * (1.0 - left), 32, c2, 3.0 * inv, true)


## The dotted path an arrow or grenade will take, and a ring where it lands.
func _draw_arc(f: Fighter, ap: Vector2, wt: String, inv: float) -> void:
	var a := PlayAim.arc(f, ap, wt)
	last_arc = a
	var pts: PackedVector2Array = a.pts
	if pts.size() < 2:
		return
	var gap := DOT_GAP * inv
	var total := 0.0
	for i in range(1, pts.size()):
		total += pts[i - 1].distance_to(pts[i])
	var next := gap * 0.5
	var run := 0.0
	var tc: Color = f.team_color().lerp(Color.WHITE, 0.55)
	for i in range(1, pts.size()):
		var s := pts[i - 1].distance_to(pts[i])
		while next <= run + s and s > 0.0:
			var at := pts[i - 1].lerp(pts[i], (next - run) / s)
			var k := next / maxf(1.0, total)
			var c := Color(tc.r, tc.g, tc.b, lerpf(0.95, 0.4, k))
			draw_circle(at, 3.4 * inv, Color(0.08, 0.06, 0.18, c.a * 0.5), true, -1.0, true)
			draw_circle(at, 2.4 * inv, c, true, -1.0, true)
			next += gap
		run += s
	var end: Vector2 = a.hit if (a.hit as Vector2).is_finite() else pts[pts.size() - 1]
	if (a.hit as Vector2).is_finite() or a.boom:
		# where it lands: a ring (a grenade's is the grenade itself, touching down)
		var rc := Color(1.0, 0.55, 0.3, 0.9) if wt == "throw" else Color(1, 1, 1, 0.85)
		var rr := maxf(PlayAim.GRENADE_R, 6.0 * inv) if wt == "throw" else 9.0 * inv
		draw_arc(end, rr, 0.0, TAU, 24, Color(0.08, 0.06, 0.18, 0.5), 4.5 * inv, true)
		draw_arc(end, rr, 0.0, TAU, 24, rc, 2.5 * inv, true)
		if wt == "throw":
			draw_arc(end, rr + 8.0 * inv, 0.0, TAU, 24, Color(rc.r, rc.g, rc.b, 0.35), 2.0 * inv, true)


## How far a sword, hammer or bite reaches: a faint arc in front (brighter
## while swinging).
func _draw_reach(f: Fighter, inv: float) -> void:
	var c: Vector2 = f.center() + Vector2(0, -10.0 * f.size)
	var r := PlayAim.reach(f) + 14.0 * f.size
	var mid := 0.0 if f.facing > 0.0 else PI
	var swinging: bool = f.swing > 0.0
	var col := Color(1, 1, 1, 0.5 if swinging else 0.2)
	draw_arc(c, r, mid - 1.0, mid + 1.0, 28, col, (4.0 if swinging else 2.5) * inv, true)
	for s in [-1.0, 1.0]:
		var d := Vector2.from_angle(mid + s * 1.0)
		draw_line(c + d * r * 0.82, c + d * r, col, 2.0 * inv, true)


## Hit ticks: four little slashes round where it landed (gold for a knock-out).
func _draw_marks(inv: float) -> void:
	var now := Time.get_ticks_msec()
	var i := 0
	while i < marks.size():
		var age := (now - int(marks[i][1])) / (TICK_SECS * 1000.0)
		if age >= 1.0:
			marks.remove_at(i)
			continue
		var p: Vector2 = marks[i][0]
		var ko: bool = marks[i][2]
		var col := Color(1.0, 0.85, 0.3) if ko else Color.WHITE
		col.a = 1.0 - age * age
		var big := 1.5 if ko else 1.0
		var a := (6.0 + 6.0 * age) * big * inv
		var b := a + 8.0 * big * inv
		for k in 4:
			var d := Vector2.from_angle(PI * 0.25 + k * PI * 0.5)
			draw_line(p + d * a, p + d * b, Color(0.08, 0.06, 0.18, col.a * 0.6), 4.5 * inv, true)
			draw_line(p + d * a, p + d * b, col, 2.5 * inv, true)
		i += 1
