class_name SetpieceArt
extends RefCounted
## What the 🎪 World toys (SetpieceKinds) look and sound like when they do
## something (their "sp" effects), and the two toys they make: the meadow's
## apples and Frosty Peaks' snowballs.

const TOY_IDS := ["apple", "snowball"]


## A toy of TOY_IDS (Art.draw_toy: already scaled to the toy's size).
static func draw_toy(ci: CanvasItem, t, col: Color, r: float) -> void:
	match String(t.id):
		"apple":
			ci.draw_circle(Vector2(-r * 0.28, 0), r * 0.82, col, true, -1.0, true)
			ci.draw_circle(Vector2(r * 0.28, 0), r * 0.82, col, true, -1.0, true)
			ci.draw_circle(Vector2(0, r * 0.15), r * 0.8, col.darkened(0.08), true, -1.0, true)
			ci.draw_line(Vector2(0, -r * 0.7), Vector2(r * 0.15, -r * 1.2), Color("6d4526"), maxf(1.5, r * 0.16), true)
			ci.draw_colored_polygon(Art.ellipse(Vector2(r * 0.5, -r * 1.05), r * 0.38, r * 0.17, 12, -0.5), Color("4cb848"))
			Art.shine(ci, Vector2(-r * 0.2, 0), r * 0.8, 0.6)
		"snowball":
			ci.draw_circle(Vector2.ZERO, r, Color("f5faff"), true, -1.0, true)
			ci.draw_arc(Vector2.ZERO, r * 0.8, 0.3, 2.4, 12, Color("c7d6ea"), maxf(1.0, r * 0.18), true)
			ci.draw_circle(Vector2(r * 0.3, -r * 0.35), r * 0.16, Color("dfe9f7"))
			ci.draw_circle(Vector2(-r * 0.4, r * 0.2), r * 0.12, Color("dfe9f7"))
			Art.outline_circle(ci, Vector2.ZERO, r, Color("c7d6ea"))


## A world toy's "sp" event on screen: the sound and the sparkles (Effects.handle).
static func effect(fx, p: Vector2, a: Dictionary) -> void:
	match String(a.get("k", "")):
		"note":
			var n := clampi(int(a.get("n", 0)), 0, 7)
			var semis: int = [0, 2, 4, 5, 7, 9, 11, 12][n]
			var col: Color = [Color("ff5a5a"), Color("ff9f43"), Color("ffd43b"), Color("5cc94a"), Color("4aa8ff"), Color("5b6cff"), Color("b06cff"), Color("ff6bd6")][n]
			Sfx.play("piano", p, 0.8, pow(2.0, semis / 12.0))
			fx.cone(p, Vector2.UP, 0.5, 2, Vector2(60, 120), Vector2(0.6, 0.9), Vector2(7, 9), col, "note", -0.1)
		"crank":
			Sfx.play("crank", p, 0.8)
		"pop":
			Sfx.play("jack_pop", p)
			fx.burst(p + Vector2(0, -60), 18, Vector2(120, 320), Vector2(0.5, 1.0), Vector2(3, 6), Color.WHITE, "confetti", 0.6, false, 1.0)
			fx.pop(p + Vector2(0, -150), "POP!", Color("ffd43b"))
		"scoop":
			Sfx.play("land_puff", p, 0.6)
			fx.burst(p, 8, Vector2(30, 120), Vector2(0.3, 0.6), Vector2(4, 8), Color(1, 1, 1, 0.8), "soft", 0.2)
		"splat":
			var s := clampf(float(a.get("s", 1.0)), 0.5, 2.5)
			Sfx.play("splat", p, clampf(s * 0.5, 0.3, 1.0), 1.3 / s)
			fx.burst(p, int(10 * s), Vector2(80, 320), Vector2(0.3, 0.7), Vector2(3, 7), Color(0.97, 0.99, 1.0), "dot", 0.8)
			fx.ring(p, 30.0 * s, Color(1, 1, 1, 0.7), 0.3, 3.0)
		"shake":
			Sfx.play("whoosh", p, 0.35, 1.6)
			fx.burst(p, 6, Vector2(40, 140), Vector2(0.6, 1.2), Vector2(3, 5), Color("5cc94a"), "confetti", 0.25)
		"grow", "egg", "mend":
			if a.has("p"):
				fx.burst(p, 6, Vector2(20, 80), Vector2(0.4, 0.8), Vector2(2, 4), Color(1.6, 1.5, 0.9), "star", -0.05, true)
			if String(a.get("k", "")) == "mend":
				Sfx.play("magic", p, 0.5, 1.3)
		"gumball":
			Sfx.play("gumball", p)
		"full":
			Sfx.play("nope", p, 0.5)
		"boing":
			Sfx.play("boing_big", p, clampf(float(a.get("s", 1.0)), 0.4, 1.0))
			fx.burst(p, 6, Vector2(40, 140), Vector2(0.2, 0.4), Vector2(4, 8), Color(0.85, 0.95, 1.0, 0.8), "dot", 0.6)
		"spout":
			Sfx.play("geyser", p)
			fx.cone(p, Vector2.UP, 0.25, 26, Vector2(500, 1100), Vector2(0.6, 1.2), Vector2(3, 7), Color(0.75, 0.9, 1.0, 0.9), "dot", 0.9)
			fx.ring(p, 60.0, Color(0.85, 0.97, 1.0, 0.8), 0.5, 4.0)
		"lever":
			Sfx.play("click", p, 0.8)
			Sfx.play("drawbridge", p)
		"crumble":
			Sfx.play("crumble", p, 0.7)
			fx.burst(p, 10, Vector2(60, 240), Vector2(0.4, 0.9), Vector2(3, 7), Color("95a5a6"), "chunk", 1.0)
		"fling":
			Sfx.play("catapult", p)
			fx.burst(p, 8, Vector2(40, 160), Vector2(0.3, 0.6), Vector2(6, 12), Color(0.85, 0.8, 0.7, 0.6), "soft", -0.1)
		"drop":
			Sfx.play("clunk", p, 0.7)
		"whirr":
			Sfx.play("crane", p, 0.6)
		"clang":
			Sfx.play("clang", p, 0.5, 1.2)
			fx.burst(p, 5, Vector2(60, 200), Vector2(0.15, 0.3), Vector2(1.5, 3), Color(1.8, 1.8, 2.4), "spark", 0.4, true)
		"slam":
			Sfx.play("press", p)
			fx.burst(p + Vector2(-60, -6), 8, Vector2(60, 220), Vector2(0.3, 0.6), Vector2(6, 12), Color(0.8, 0.8, 0.85, 0.6), "soft", 0.0)
			fx.burst(p + Vector2(60, -6), 8, Vector2(60, 220), Vector2(0.3, 0.6), Vector2(6, 12), Color(0.8, 0.8, 0.85, 0.6), "soft", 0.0)
			fx.add_shake(4.0)
		"crate":
			Sfx.play("chute_open", p, 0.6)
		"tap":
			Sfx.play("tink", p, 0.8, 1.3)
		"hatch":
			Sfx.play("egg_crack", p)
			Sfx.play("cheep", p, 0.8)
			fx.burst(p, 10, Vector2(60, 200), Vector2(0.4, 0.8), Vector2(3, 6), Color("fff4d6"), "shard", 0.9)
			fx.burst(p, 8, Vector2(30, 120), Vector2(0.5, 1.0), Vector2(5, 8), Color(1.0, 0.6, 0.8), "heart", -0.1)
		"gloop":
			Sfx.play("gloop", p, 0.7)
			fx.burst(p, 5, Vector2(30, 120), Vector2(0.3, 0.6), Vector2(3, 6), Color("2b2433"), "dot", 0.8)
		"poof":
			Sfx.play("puff", p, 0.8, 1.2)
			fx.burst(p, 10, Vector2(40, 160), Vector2(0.4, 0.8), Vector2(10, 18), Color(1, 1, 1, 0.75), "soft", -0.05)
		"crack":
			Sfx.play("glass", p, 0.7, 0.6)
			fx.burst(p, 12, Vector2(80, 300), Vector2(0.4, 0.9), Vector2(3, 7), Color("2b1d3a"), "shard", 1.0)
			fx.burst(p, 6, Vector2(40, 160), Vector2(0.3, 0.6), Vector2(2, 4), Color(2.2, 0.9, 0.3), "spark", 0.3, true)
		"radar":
			Sfx.play("radar", p, 0.7)
			var v := int(a.get("v", 0))
			fx.pop(p + Vector2(0, -90), "%d km/h%s" % [v, " 🚀" if v >= 100 else ""], Color("ffd43b") if v < 100 else Color("ff6bd6"), 30)
