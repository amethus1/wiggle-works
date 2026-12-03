class_name RideArt
## The 🪑 Ride Seat's picture (for Art.draw_toy), and the seats' effects (fx:
## the "ride" effects, for Effects): buckling in, hopping off, being thrown
## out, a hop, and every ride's own HONK!
##
## Drawn like every toy: in its own space (w × h around 0, 0), mirrored when
## it faces left, its front on the right (+x). Only the cushion bumps into
## things; the back rest and the little steering wheel are just drawn on.

const IDS := {"seat": true}
const DARK := Color("2d3436")
## What each ride says when it honks, and how high.
const HONKS := {"seat": ["BEEP BEEP!", 1.3], "go_kart": ["BEEP BEEP!", 1.25], "monster_truck": ["HOOONK!", 0.7],
	"hot_air": ["TOOT TOOT!", 1.0], "saucer": ["BLEEP BLOOP!", 1.7], "boat": ["TOOOOT!", 0.6], "balloon": ["SQUEAK!", 1.9]}


static func draw(ci: CanvasItem, t, col: Color, _s: float, _f: float, _tm: float) -> void:
	var w: float = t.w
	var h: float = t.h
	var top := -h * 0.5
	# the steering column and the little wheel, out in front
	var wheel := Vector2(0.62 * w, -1.9 * h)
	ci.draw_line(Vector2(0.3 * w, top), wheel, DARK, 3.0, true)
	ci.draw_arc(wheel, 7.0, 0.0, TAU, 20, DARK, 3.0, true)
	ci.draw_line(wheel + Vector2(-6.0, 0.0), wheel + Vector2(6.0, 0.0), DARK, 2.0, true)
	ci.draw_line(wheel, wheel + Vector2(0.0, 6.0), DARK, 2.0, true)
	# the back rest
	var back := Rect2(-w * 0.5, top - h * 1.7, w * 0.26, h * 1.7 + 3.0)
	ci.draw_colored_polygon(Art.rr(back, 4.0), col.darkened(0.18))
	ci.draw_polyline(Art.closed(Art.rr(back, 4.0)), col.darkened(0.45), 2.0, true)
	# the cushion, with its seat belt buckle
	Art.panel(ci, Rect2(-w * 0.5, -h * 0.5, w, h), h * 0.4, col)
	ci.draw_rect(Rect2(w * 0.12, -h * 0.22, 8.0, 5.0), Color("dfe6e9"))
	ci.draw_rect(Rect2(w * 0.12, -h * 0.22, 8.0, 5.0), DARK, false, 1.0)


static func fx(e: Effects, k: String, p: Vector2, a: Dictionary) -> void:
	match k:
		"buckle":
			e.pop(p + Vector2(0, -60), "Click! 🪑", Color("ffd43b"), 26)
			e.ring(p, 30.0, Color(1.6, 1.5, 0.9), 0.3, 3.0)
			Sfx.play("click", p, 0.8, 1.3)
		"off":
			e.pop(p + Vector2(0, -60), "Hop! ⏏️", Color("74d7ff"), 26)
			e.burst(p, 8, Vector2(40, 140), Vector2(0.2, 0.4), Vector2(3, 6), Color(1, 1, 1, 0.7), "soft", -0.1)
			Sfx.play("eject", p, 0.7)
		"crash":
			e.pop(p + Vector2(0, -70), "Whoa!", Color("ff9f43"), 32)
			e.burst(p, 12, Vector2(80, 260), Vector2(0.3, 0.6), Vector2(3, 6), Color(1.6, 1.5, 0.9), "star", 0.0, true)
			Sfx.play("boing", p, 0.9, 0.8)
		"honk":
			var hk: Array = HONKS.get(String(a.get("id", "seat")), HONKS.seat)
			e.pop(p + Vector2(0, -80), String(hk[0]), Color("ffd43b"), 30)
			e.ring(p, 46.0, Color(2.0, 1.8, 0.6), 0.35, 4.0)
			Sfx.play("honk", p, 0.9, float(hk[1]))
		"hop":
			e.burst(p, 10, Vector2(60, 180), Vector2(0.25, 0.5), Vector2(4, 8), Color(0.85, 0.8, 0.7, 0.7), "soft", 0.2)
			Sfx.play("boing", p, 0.6, 1.2)
		"fire":
			e.ring(p, 24.0, Color(2.0, 1.4, 0.5), 0.25, 3.0)
