class_name ToolKit
extends RefCounted
## The 2D tools' feel, for Game: the soft rim on whatever is under the mouse
## (red with the Eraser; with the Wire tool power sources glow gold and
## things that take power green), "🤝 Equip" on whoever would take the weapon
## you're dragging, the stretchy tether from what you drag to the mouse, the
## ↻ turn and ⤡ size handles on the selected toy, the 🪄 Magic Wand, and
## ✂️ snipping a rope, spring or wire by swiping the Eraser across it.
## Everything it does to the world goes out through Game.send, like a click.
## (Highlight draws the pictures.)

const HOVER_MS := 50            # look for what's under the mouse at most this often...
const WAND_SEND_MS := 30        # the wand's place goes to the world this often while it moves...
const WAND_SEND_MS_FRIEND := 60 # ...(a friend's: to the host, a bit less often)...
const WAND_HOLD_MS := 100       # ...and this often while it's held still (so the host knows it's still on)
const HANDLE_MS_FRIEND := 45    # a friend turning or sizing a toy sends at most this often
const SIZE_STEP := 0.03         # the ⤡ handle sends a new size when it's changed this much

var game: Game
var hover = null                # the toy, Wiggly or fighter under the mouse
var hover_group := 0            # ...or with the Eraser, the platform there
var _hover_ms := -100000
var _hover_at := Vector2.INF
var _wand_ms := 0
var _handle_ms := -100000


func _inv() -> float:
	return 1.0 / maxf(0.2, game.cam.zoom.x)


func _now() -> int:
	return Time.get_ticks_msec()


# ----------------------------------------------------------- hover rims
## Works out what's under the mouse (at most every HOVER_MS, or when it moves).
func update_hover(mp: Vector2) -> void:
	var busy := game.placing != "" or String(game.drag.get("mode", "")) in ["grab", "handle", "pan", "wand", "platform", "attack"]
	if busy or game.tool in ["platform", "wand"] or game._popup_open():
		hover = null
		hover_group = 0
		return
	if _now() - _hover_ms < HOVER_MS and mp.distance_to(_hover_at) < 3.0 * _inv():
		return
	_hover_ms = _now()
	_hover_at = mp
	hover = game.world.thing_at(mp)
	hover_group = 0
	if hover == null and game.tool == "erase":
		hover_group = WorldTerrain.platform_at(game.world, mp)


## The colour of the hover rim with the tool in hand.
func hover_color(t) -> Color:
	match game.tool:
		"erase":
			return Highlight.ERASE
		"paint":
			return game.paint_color.lightened(0.2)
		"wire":
			match ToyLogic.power_role(t):
				"source":
					return Highlight.SOURCE
				"use":
					return Highlight.TAKES
		"nail":
			if not (t is Toy or t is Fighter):
				return Color(1, 1, 1, 0.3)   # (only toys and fighters' limbs get nailed)
	return Highlight.HOVER


# ------------------------------------------------------------- drawing
## Everything ToolKit shows on the playground (from Game._draw).
func draw(ci: CanvasItem, mp: Vector2) -> void:
	update_hover(mp)
	var inv := _inv()
	var tm := Time.get_ticks_msec() / 1000.0
	var w := game.world
	if game.tool == "wire" and game.placing == "":
		_wire_glows(ci, inv, tm)
	if hover and is_instance_valid(hover) and w.things.get(hover.uid) == hover:
		Highlight.rim_thing(ci, hover, hover_color(hover), inv, 0.75 + 0.25 * sin(tm * 5.0))
	elif hover_group != 0:
		for pl in w.platforms:
			if int(pl.group) == hover_group:
				Highlight.rim_poly(ci, pl.poly, Highlight.ERASE, inv, 0.75 + 0.25 * sin(tm * 5.0))
	if String(game.drag.get("mode", "")) == "grab":
		_draw_grab(ci, mp, inv, tm)
	var hg := handle_geo()
	if not hg.is_empty():
		var hot := String(game.drag.get("h", "")) if String(game.drag.get("mode", "")) == "handle" else handle_at(mp)
		Highlight.handles(ci, hg.c, hg.r, hg.rot, hg.size, hot, inv)
	if game.tool == "wand" and game.placing == "":
		var push := bool(game.drag.get("push", false)) if String(game.drag.get("mode", "")) == "wand" else Input.is_key_pressed(KEY_SHIFT)
		var held := String(game.drag.get("mode", "")) == "wand"
		Highlight.wand_swirl(ci, mp, WorldTools.WAND_R if held else 60.0 * inv, push, inv, tm)


## With the Wire tool: every battery, switch, button and timer on screen
## glows gold, and everything a wire can switch on glows green.
func _wire_glows(ci: CanvasItem, inv: float, tm: float) -> void:
	var view := game.cam.view_rect().grow(80.0)
	var glow := 0.55 + 0.45 * sin(tm * 3.0)
	for t: Toy in game.world.toys():
		if t == hover or not view.has_point(t.global_position):
			continue
		match ToyLogic.power_role(t):
			"source":
				Highlight.rim_thing(ci, t, Color(Highlight.SOURCE, 0.75), inv, glow)
			"use":
				Highlight.rim_thing(ci, t, Color(Highlight.TAKES, 0.6), inv, glow)


## While dragging: the stretchy tether to the mouse, and "🤝 Equip" on whoever
## would take the weapon or armor you're holding if you let go now.
func _draw_grab(ci: CanvasItem, mp: Vector2, inv: float, tm: float) -> void:
	var t = game.world.things.get(int(game.drag.get("uid", -1)))
	var te := tether_ends(mp)
	if not te.is_empty():
		Highlight.tether(ci, te.a, te.b, te.pull, te.pop, inv, tm)
	var f := WorldTools.equip_target(game.world, t)
	if f:
		Highlight.rim_thing(ci, f, Highlight.EQUIP, inv, 0.7 + 0.3 * sin(tm * 8.0))
		Highlight.tag(ci, f.center() + Vector2(0.0, -f.half_size().y - 30.0 * inv), "🤝 Equip", Highlight.EQUIP, inv)


# ------------------------------------------------------------ the tether
## Remembers where on `th` you grabbed it, for the tether (Game._left_down).
func grab_anchor(th, wp: Vector2) -> void:
	if th is Wiggly and th.pts.size() == Wiggly.N:
		var i: int = th.nearest_point(wp)
		game.drag.idx = i
		game.drag.off = th.pts[i] - wp
	elif th is Toy:
		game.drag.local = th.to_local(wp)


## The tether's two ends while dragging: {a: the spot you grabbed (where it is
## now), b: the mouse, pull: how hard (0-1), pop: how close a Wiggly is to
## popping in two (0-1)}. Empty if there's nothing to show.
func tether_ends(mp: Vector2) -> Dictionary:
	var t = game.world.things.get(int(game.drag.get("uid", -1)))
	if t is Wiggly and game.drag.has("idx") and t.pts.size() == Wiggly.N:
		var a: Vector2 = t.pts[int(game.drag.idx)] - Vector2(game.drag.off)
		var st := wiggly_stretch(t)
		var split := World.SPLIT_STRETCH
		var pop := 0.0
		if t.size >= 0.62:   # (smaller ones don't pop: WorldPowers.split_wiggly)
			pop = clampf((st - split * 0.8) / (split * 0.2), 0.0, 1.0)
		var pull := maxf(clampf(a.distance_to(mp) / 220.0, 0.0, 1.0), clampf((st - 1.0) / (split - 1.0), 0.0, 1.0))
		return {"a": a, "b": mp, "pull": pull, "pop": pop}
	if t is Toy and game.drag.has("local"):
		var a: Vector2 = t.to_global(Vector2(game.drag.local))
		return {"a": a, "b": mp, "pull": clampf(a.distance_to(mp) / 260.0, 0.0, 1.0), "pop": 0.0}
	return {}


## How stretched a Wiggly is (1 = its usual round self; at World.SPLIT_STRETCH
## pulled for a moment, it pops in two), worked out from its outline, so a
## friend's copy knows too.
static func wiggly_stretch(w: Wiggly) -> float:
	if w.pts.size() < 3:
		return 1.0
	var c := Vector2.ZERO
	for p in w.pts:
		c += p
	c /= w.pts.size()
	var far := 0.0
	for p in w.pts:
		far = maxf(far, p.distance_to(c))
	return far / maxf(1.0, Wiggly.BASE_R * w.size * w.puff)


# ------------------------------------------------------------ handles
## The ↻ and ⤡ handles round the selected toy, when they're shown (with the
## Grab tool, not playing as anyone): {c, r, rot, size}, or {}.
func handle_geo() -> Dictionary:
	if game.tool != "grab" or game.placing != "" or game.playing_uid >= 0:
		return {}
	var t = game.selected()
	if not is_instance_valid(t) or not (t is Toy) or t.extra.has("held_by"):
		return {}
	var inv := _inv()
	var c: Vector2 = t.global_position
	var r: float = t.bound_radius() + 24.0 * inv
	return {"c": c, "r": r, "rot": c + Vector2.from_angle(t.rotation - PI * 0.5) * r, "size": c + Vector2.from_angle(PI * 0.25) * r}


## "rot" or "size" if `wp` is on one of the handles' knobs, else "".
func handle_at(wp: Vector2) -> String:
	var hg := handle_geo()
	if hg.is_empty():
		return ""
	var reach := Highlight.knob_r(_inv()) + 5.0 * _inv()
	if wp.distance_to(hg.rot) <= reach:
		return "rot"
	if wp.distance_to(hg.size) <= reach:
		return "size"
	return ""


## A click on a handle's knob starts turning or sizing the toy (true), instead
## of grabbing it.
func press_handle(wp: Vector2) -> bool:
	var which := handle_at(wp)
	if which == "":
		return false
	var t: Toy = game.selected()
	var c := t.global_position
	if which == "rot":
		game.drag = {"mode": "handle", "h": "rot", "uid": t.uid, "off": t.rotation - (wp - c).angle()}
	else:
		game.drag = {"mode": "handle", "h": "size", "uid": t.uid, "d0": maxf(8.0, wp.distance_to(c)), "s0": t.size_scale, "sent": t.size_scale}
	_handle_ms = -100000
	return true


## The mouse moved with a handle held: turn the toy to follow it (Shift snaps
## to 15°), or size it by how far from its middle the mouse is.
func move_handle(wp: Vector2, snap: bool, last := false) -> void:
	var t = game.world.things.get(int(game.drag.get("uid", -1)))
	if not (t is Toy):
		return
	var c: Vector2 = t.global_position
	var now := _now()
	var quick := last or game.mode != "client" or now - _handle_ms >= HANDLE_MS_FRIEND
	if game.drag.h == "rot":
		var a := (wp - c).angle() + float(game.drag.off)
		if snap:
			a = snappedf(a, PI / 12.0)
		if quick and (last or not game.drag.has("sent") or absf(angle_difference(a, float(game.drag.sent))) > 0.004):
			_handle_ms = now
			game.drag.sent = a
			game.send({"cmd": "rotate", "uid": t.uid, "to": a})
	else:
		var s := clampf(float(game.drag.s0) * wp.distance_to(c) / float(game.drag.d0), 0.4, 3.0)
		if quick and absf(s - float(game.drag.sent)) >= (0.001 if last else SIZE_STEP):
			_handle_ms = now
			game.drag.sent = s
			game.send({"cmd": "resize", "uid": t.uid, "s": s})


# ------------------------------------------------------------ the wand
func wand_down(wp: Vector2, push: bool) -> void:
	game.drag = {"mode": "wand", "push": push}
	_wand_send(wp)


func wand_move(wp: Vector2) -> void:
	if _now() - _wand_ms >= (WAND_SEND_MS_FRIEND if game.mode == "client" else WAND_SEND_MS):
		_wand_send(wp)


## Held still: tell the world it's still there now and then (Game._process).
func wand_hold(wp: Vector2) -> void:
	if _now() - _wand_ms >= WAND_HOLD_MS:
		_wand_send(wp)


func wand_up() -> void:
	game.send({"cmd": "wand", "mode": "off"})


func _wand_send(wp: Vector2) -> void:
	_wand_ms = _now()
	game.send({"cmd": "wand", "mode": "push" if game.drag.get("push", false) else "pull", "x": wp.x, "y": wp.y})


# ------------------------------------------------------------ ✂️ snip
## The Eraser moved while held down: if it swiped across a rope, spring or
## wire, that link is snipped (just that one). A friend's swipe goes to the
## host a little longer at each end, in case the link has moved a hair there.
func erase_swipe(wp: Vector2) -> void:
	var last: Vector2 = game.drag.get("last", wp)
	game.drag.last = wp
	if last.distance_to(wp) < 0.5 or WorldTools.swiped(game.world, last, wp).is_empty():
		return
	var d := (wp - last).normalized() * (8.0 if game.mode == "client" else 0.0)
	game.send({"cmd": "snip", "x0": last.x - d.x, "y0": last.y - d.y, "x1": wp.x + d.x, "y1": wp.y + d.y})
