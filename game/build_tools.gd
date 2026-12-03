class_name BuildTools
extends RefCounted
## 📦 For Game: Shift-drag a box round things to pick them all (then drag one
## of them to move the lot, or 📋 copy, 📦 save or 🗑 delete them together),
## 📋 Ctrl+C / Ctrl+V, and putting down whole builds (🛠️ your saved ones, a
## paste, the ready-made Builds and rides) with a true-size see-through ghost
## of the whole thing standing on the ground under the mouse (BuildGhost).
## While none of that is going on, nothing here does any work.

const PASTE := "paste"            # Game.placing while a 📋 paste follows the mouse
const BOX_FILL := Color(1.0, 0.85, 0.3, 0.12)     # (the same box as 3D Battle's 🔍 Select)
const BOX_EDGE := Color(1.0, 0.85, 0.3, 0.9)

var game: Game
var group: Array = []             # what a Shift-drag box picked (2 or more things), by number
var clipboard := {}               # 📋 the last copy (a build: Blueprints)
var ghost: BuildGhost = null
var _ghost_key := ""
var _links_n := -1


func _init(g: Game) -> void:
	game = g


func has_group() -> bool:
	return group.size() > 1


func _toast(txt: String, secs := 2.6) -> void:
	if game.hud:
		game.hud.toast(txt, secs)


## Placing `id` puts down a whole build: one of 🛠️ My Builds ("bp:" and its
## id), a 📋 paste, a ready-made Build or a ride.
static func is_build_id(id: String) -> bool:
	return id.begins_with("bp:") or id == PASTE or id.begins_with("build:") or Catalog.toy(id).has("build")


## What to call `id` ("Click anywhere to drop: ...").
static func name_of(id: String) -> String:
	if id == PASTE:
		return "📋 your copy"
	if id.begins_with("bp:"):
		return "🛠️ " + String(Blueprints.load_build(id.substr(3)).get("name", "My Build"))
	return Catalog.spawn_name(id)


# ------------------------------------------------------------------ mouse
## The left button went down on `th` (or nothing) with the ✋ Grab tool.
## True if it's ours: Shift on empty space starts a box; pressing on one of
## a box-picked group starts moving the whole group.
func press(th, wp: Vector2, e: InputEventMouseButton) -> bool:
	if th == null and e.shift_pressed:
		game.drag = {"mode": "box", "from": wp}
		return true
	if th != null and not e.shift_pressed and has_group() and group.has(th.uid):
		game.drag = {"mode": "group", "from": wp}
		return true
	return false


## The left button came up. True if it ended one of ours (a box, a group move).
func release(wp: Vector2) -> bool:
	match String(game.drag.get("mode", "")):
		"box":
			_end_box(game.drag.from, wp)
			return true
		"group":
			var d: Vector2 = wp - (game.drag.from as Vector2)
			if d.length() * game.cam.zoom.x > 6.0:
				game.send({"cmd": "move", "uids": group.duplicate(), "dx": d.x, "dy": d.y})
				Sfx.play("click", null, 0.5, 0.9)
			return true
	return false


## Let go of the box: everything in it (and joined to it) is picked. A
## Shift-click on nothing lets go of what was picked, like a click.
func _end_box(a: Vector2, b: Vector2) -> void:
	var r := Rect2(a, Vector2.ZERO).expand(b)
	if r.size.length() * game.cam.zoom.x < 8.0:
		game.select(-1)
		return
	var got := Blueprints.things_in(game.world, r)
	if got.is_empty():
		game.select(-1)
		return
	var all := Blueprints.gather(game.world, got)
	if all.size() == 1:
		game.select(int(all[0]))
		return
	select_group(all)
	Sfx.play("click", null, 0.5, 1.2)
	_toast("📦 %d things picked! Drag one to move them all, or 📋 Copy, 📦 Save or 🗑 Delete them." % all.size(), 3.2)


func select_group(uids: Array) -> void:
	game.select(-1)
	group = uids.duplicate()
	if game.hud:
		game.hud.refresh_selection()


## What 📋 Copy and 📦 Save take: the box-picked group, or the selected
## thing and everything joined to it.
func picked() -> Array:
	if has_group():
		return group.duplicate()
	if game.selected_uid >= 0 and game.world.things.has(game.selected_uid):
		return Blueprints.gather(game.world, [game.selected_uid])
	return []


# ------------------------------------------------------------------- keys
## Ctrl+C, Ctrl+V, and Delete with a group picked. True if it used the key.
func key(e: InputEventKey) -> bool:
	var cmd := e.ctrl_pressed or e.meta_pressed
	if cmd and e.keycode == KEY_C:
		copy()
		return true
	if cmd and e.keycode == KEY_V:
		paste()
		return true
	if not cmd and e.keycode in [KEY_DELETE, KEY_BACKSPACE] and has_group() and game.selected_uid < 0:
		erase_group()
		return true
	return false


## 📋 Copies what's picked (it's put down with Ctrl+V).
func copy() -> bool:
	var uids := picked()
	if uids.is_empty():
		_toast("📋 Pick something first: click it, or Shift-drag a box round things.")
		return false
	var bp := Blueprints.capture(game.world, uids)
	if bp.is_empty() or Blueprints.validate(bp) != "":
		_toast("😕 That's too big to copy. Try fewer things!")
		return false
	clipboard = bp
	Sfx.play("click", null, 0.5, 1.4)
	var n := uids.size()
	_toast("📋 Copied %s! Press Ctrl+V to put down a copy." % ("it" if n == 1 else "%d things" % n))
	return true


## 📋 A copy of what was copied follows the mouse: click to put it down.
func paste() -> void:
	if clipboard.is_empty():
		_toast("📋 Nothing copied yet. Pick something and press Ctrl+C!")
		return
	game.start_placing(PASTE)


## 🗑 Takes the box-picked group away (one ↶ Undo brings it all back).
func erase_group() -> void:
	if group.is_empty():
		return
	game.send({"cmd": "erase_many", "uids": group.duplicate()})
	game.select(-1)


# ---------------------------------------------------------------- placing
## A click in the world while placing a whole build: puts it down where its
## ghost is. False if `id` isn't one (the usual spawn does it).
func place_click(wp: Vector2, e: InputEventMouseButton) -> bool:
	if not is_build_id(game.placing):
		return false
	if not place(game.placing, wp):
		return false
	if not (game.keep_placing or e.shift_pressed):
		game.placing = ""
	if game.hud:
		game.hud.refresh_tools()
		game.hud.refresh_toybox_recent()
	return true


## Puts down build `id` standing under `wp`, as its ghost shows it. Your own
## builds and pastes go as one "blueprint" command (over Wi-Fi too); a
## ready-made one is made by Builders, as ever, from the spot that makes it
## land just where its ghost was. False if it isn't a whole build.
func place(id: String, wp: Vector2) -> bool:
	if not is_build_id(id):
		return false
	var foot := Blueprints.foot_at(game.world, wp)
	if id == PASTE or id.begins_with("bp:"):
		var bp: Dictionary = clipboard if id == PASTE else Blueprints.load_build(id.substr(3))
		if bp.is_empty():
			_toast("😕 That build is gone.")
			game.placing = ""
			return true
		var c := {"cmd": "blueprint", "bp": wire(bp), "x": foot.x, "y": foot.y}
		if id != PASTE:
			c.team = game.spawn_team      # (🛠️ My Builds: its fighters join the team you picked, like one from the Toy Box)
			c.pers = game.spawn_pers
		game.send(c)
		return true
	var t := Blueprints.template(id)
	if t.is_empty() or not t.has("click"):
		return false
	game.send({"cmd": "spawn", "id": id, "x": foot.x + float(t.click[0]), "y": foot.y + float(t.click[1]), "team": game.spawn_team, "pers": game.spawn_pers})
	Settings.add_recent(id)
	return true


## Just what a build needs to be made (not its name, nor where it was).
static func wire(bp: Dictionary) -> Dictionary:
	var out := {}
	for k in ["v", "toys", "wigglies", "fighters", "links", "box"]:
		if bp.has(k):
			out[k] = bp[k]
	return out


# ------------------------------------------------------------- each frame
## The ghost of a build being put down, or of a group being dragged; a group
## whose things have gone. Nothing at all while none of that is going on.
func process() -> void:
	if not group.is_empty():
		_prune()
	var key := ""
	if String(game.drag.get("mode", "")) == "group":
		key = "move"
	elif game.placing != "" and is_build_id(game.placing):
		key = "%s|%s" % [game.placing, game.spawn_team]
	if key == "":
		if ghost:
			ghost.queue_free()
			ghost = null
			_ghost_key = ""
		_watch_links()
		return
	if key != _ghost_key:
		_ghost_key = key
		_make_ghost(key)
	if ghost == null:
		return
	var mp := game.local_pos()
	if key == "move":
		var at: Array = ghost.bp.get("at", [0.0, 0.0])
		ghost.position = Vector2(float(at[0]), float(at[1])) + mp - (game.drag.from as Vector2)
	else:
		ghost.position = Blueprints.foot_at(game.world, mp)


func _make_ghost(key: String) -> void:
	var bp := {}
	var team := ""
	if key == "move":
		bp = Blueprints.capture(game.world, group)
	elif game.placing == PASTE:
		bp = clipboard
	elif game.placing.begins_with("bp:"):
		bp = Blueprints.load_build(game.placing.substr(3))
		team = Blueprints.team_for(bp, game.spawn_team)
	else:
		bp = Blueprints.template(game.placing)
		if bp.is_empty() and not Blueprints.template_ready():
			_ghost_key = ""       # (its little world is getting going: again next frame)
	if bp.is_empty():
		if ghost:
			ghost.queue_free()
			ghost = null
		return
	if ghost == null:
		ghost = BuildGhost.new()
		ghost.name = "BuildGhost"
		game.add_child(ghost)
	ghost.show_bp(bp, team)


## True while a whole build's ghost is following the mouse (Game skips the
## little one then).
func has_ghost() -> bool:
	return ghost != null and is_instance_valid(ghost)


## Things of the group that have gone (erased, popped, undone) leave it.
func _prune() -> void:
	var w := game.world
	var keep := group.filter(func(u): return w.things.has(int(u)))
	if keep.size() == group.size():
		return
	group = keep
	if group.size() == 1:
		game.select(int(group[0]))
	elif group.is_empty() and game.hud:
		game.hud.refresh_selection()


## A toy joined to something (or let go) since its bar was made: the bar is
## made again (📦 Save shows on a contraption).
func _watch_links() -> void:
	if game.selected_uid < 0:
		return
	var n: int = game.world.link_view.remote_links.size() if game.world.puppet else game.world.links.size()
	if n != _links_n:
		_links_n = n
		if game.hud:
			game.hud._sel_sig = ""


# ------------------------------------------------------------------- draw
## The box being dragged, and rings round each thing of a picked group.
func draw(ci: Node2D) -> void:
	var z := maxf(0.4, game.cam.zoom.x)
	if String(game.drag.get("mode", "")) == "box":
		var r := Rect2(game.drag.from as Vector2, Vector2.ZERO).expand(game.local_pos())
		ci.draw_rect(r, BOX_FILL)
		ci.draw_rect(r, BOX_EDGE, false, 2.0 / z)
	if group.is_empty():
		return
	var tm := Time.get_ticks_msec() / 1000.0
	for u in group:
		var s = game.world.things.get(int(u))
		if s == null:
			continue
		var c: Vector2 = game.world._pos_of(s)
		var r: float = (s.radius() * 1.35) if s is Wiggly else ((s.radius() + 12.0) if s is Fighter else (s.bound_radius() + 10.0))
		for i in 8:
			var a := tm * 1.2 + TAU * i / 8.0
			ci.draw_arc(c, r, a, a + 0.4, 6, BOX_EDGE, 3.0 / z, true)
