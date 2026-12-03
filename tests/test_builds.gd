extends TestBase
## 📦 Builds in the 2D playground: Shift-drag box picking, moving and deleting
## a picked group (one ↶ Undo), 📋 copy and paste (links and all), 🛠️ My
## Builds (save and load a linked car and a trap, names, ✏️ rename, 🗑 with a
## "sure?", 🔍 finding one), the true-size ghosts (your builds and the
## ready-made ones), and putting a build down from a friend's screen over
## Wi-Fi (bad ones turned away, ↶ Undo).
## godot --headless --path . -- --test=builds

var g: Game
var w: World


## (frames() waits physics steps here: the playground's clock)
func _init() -> void:
	frames_are_steps = true


func _ready() -> void:
	await get_tree().process_frame
	Blueprints.delete_all_test_builds()
	g = Game.new()
	add_child(g)
	g.begin({"world": "canvas", "mode": "solo"})
	w = g.world
	await frames(5)
	await _box_select()
	await _group_move_and_delete()
	await _copy_paste()
	await _save_and_load()
	await _my_builds_ui()
	await _ghosts()
	await _quiet_when_unused()
	g.queue_free()
	await frames(3)
	await _wifi()
	Blueprints.delete_all_test_builds()
	finish()


# ------------------------------------------------------------------ helpers
func _click(at: Vector2, down: bool, shift := false) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.shift_pressed = shift
	return e


## A Shift-drag box from `a` to `b`, the way the mouse does it.
func _box(a: Vector2, b: Vector2) -> void:
	g._left_down(a, _click(a, true, true))
	g._left_up(b, _click(b, false, true))


func _key_ev(k: Key, ctrl := false) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = true
	e.ctrl_pressed = ctrl
	return e


func _fresh() -> void:
	g.select(-1)
	g.placing = ""
	w._clear_all()
	w._undo.clear()
	await frames(3)


func _kinds(links: Array) -> Array:
	var out: Array = []
	for l in links:
		out.append(String(l.kind) if l is Link else String(l.k))
	out.sort()
	return out


func _links_between(uids: Array) -> Array:
	return w.links.filter(func(l): return not l.broken and uids.has(l.uid_a) and uids.has(l.uid_b))


## Toys of id `id` made since `before` (a list of uids that were already there).
func _new_toys(before: Array, id := "") -> Array:
	return w.toys().filter(func(t): return not before.has(t.uid) and (id == "" or t.id == id))


# ------------------------------------------------------------------ box select
func _box_select() -> void:
	print("📦 box picking")
	await _fresh()
	var a := w.spawn_toy("wood_block", Vector2(-260, 260))
	var b := w.spawn_toy("brick", Vector2(-170, 260))
	var c := w.spawn_toy("beach_ball", Vector2(260, 250))
	var kart := Builders.ride(w, "go_kart", Vector2(40, 240))
	var sol := w.spawn_fighter("soldier", Vector2(-600, 200), "blue", "peaceful")
	await frames(60)
	_box(Vector2(-320, 150), Vector2(-120, 300))
	check(g.builds.group.size() == 2 and g.builds.group.has(a.uid) and g.builds.group.has(b.uid) and g.selected_uid == -1,
		"📦 a Shift-drag box picks just the things inside it (%d picked)" % g.builds.group.size())
	check(g.hud.selbar.visible and texts(g.hud.sel_box).contains("2 things") and texts(g.hud.sel_box).contains("Save Build")
		and texts(g.hud.sel_box).contains("Copy"), "and the bar says how many, with 📋 Copy, 📦 Save Build and 🗑 Delete")
	# one wheel of the kart in the box brings the whole kart
	var parts: Array = w.ride_parts(kart.uid)
	var wheel: Toy = parts[0]
	var wp := wheel.global_position
	_box(wp - Vector2(30, 30), wp + Vector2(30, 30))
	check(g.builds.group.size() == 3 and g.builds.group.has(kart.uid) and not g.builds.group.has(c.uid),
		"a box round one wheel picks the whole go-kart (%d things)" % g.builds.group.size())
	# a fighter comes with the weapon in their hands
	var held: Toy = sol.weapon_toy
	_box(sol.center() - Vector2(80, 80), sol.center() + Vector2(80, 80))
	check(held != null and g.builds.group.size() == 2 and g.builds.group.has(held.uid) and g.builds.group.has(sol.uid),
		"a box round a fighter picks them and the weapon in their hands (%d things)" % g.builds.group.size())
	# Shift on a fighter isn't a box (that drags the whole fighter)
	g.select(-1)
	g._left_down(sol.center(), _click(sol.center(), true, true))
	check(String(g.drag.get("mode", "")) != "box", "Shift-pressing on a fighter doesn't start a box (%s)" % g.drag.get("mode", ""))
	g._left_up(sol.center(), _click(sol.center(), false, true))
	# a Shift-click on nothing lets go
	_box(Vector2(-260, 150), Vector2(-60, 300))
	_box(Vector2(600, -300), Vector2(601, -301))
	check(not g.builds.has_group() and not g.hud.selbar.visible, "a Shift-click on empty space lets go of the picked group")
	# an empty box picks nothing
	_box(Vector2(600, -400), Vector2(800, -300))
	check(not g.builds.has_group() and g.selected_uid == -1, "a box round nothing picks nothing")


# --------------------------------------------------------- move and delete
func _group_move_and_delete() -> void:
	print("📦 moving and deleting a group")
	await _fresh()
	var a := w.spawn_toy("wood_block", Vector2(-260, 255))
	var b := w.spawn_toy("wood_block", Vector2(-200, 255))
	var c := w.spawn_toy("beach_ball", Vector2(-120, 250))
	await frames(60)
	w.add_link("glue", a, b, a.global_position + Vector2(30, 0), a.global_position + Vector2(30, 0))
	w.add_link("rope", b, c, b.global_position, c.global_position)
	await frames(10)
	_box(Vector2(-320, 150), Vector2(-80, 300))
	check(g.builds.group.size() == 3, "three joined things picked")
	var pa := a.global_position
	var pc := c.global_position
	var undo0 := w._undo.size()
	# drag one of them: the whole group moves, all at once
	g._left_down(pa, _click(pa, true))
	check(String(g.drag.get("mode", "")) == "group", "pressing on one of a picked group starts moving the group")
	g.builds.process()
	check(g.builds.ghost != null and g.builds.ghost.get_child_count() >= 3, "a see-through ghost of the group follows the mouse")
	g._left_up(pa + Vector2(300, -200), _click(pa, false))
	await frames(1)
	check(a.global_position.distance_to(pa + Vector2(300, -200)) < 3.0 and c.global_position.distance_to(pc + Vector2(300, -200)) < 3.0,
		"letting go moves them all by the same amount (%.0f, %.0f px off)" % [a.global_position.distance_to(pa + Vector2(300, -200)), c.global_position.distance_to(pc + Vector2(300, -200))])
	check(_links_between([a.uid, b.uid, c.uid]).size() == 2, "and their glue and rope still hold")
	check(w._undo.size() == undo0 + 1, "moving the group is one step to undo")
	g.builds.process()
	check(g.builds.ghost == null, "the ghost goes when you let go")
	# 🗑 Delete takes them all; one ↶ Undo brings them all back
	var abc := [a.uid, b.uid, c.uid]
	g.builds.select_group(abc)
	var n0 := w.things.size()
	g._key(_key_ev(KEY_DELETE))
	await frames(2)
	check(w.things.size() == n0 - 3 and not g.builds.has_group(), "🗑 Delete takes the whole picked group away")
	w.apply_command(0, {"cmd": "undo"})
	await frames(3)
	check(w.things.size() == n0 and abc.all(func(u): return w.things.has(u)) and w.links.size() == 2,
		"and one ↶ Undo brings them all back, glue and rope too (%d things, %d links)" % [w.things.size(), w.links.size()])


# ------------------------------------------------------------- copy, paste
func _copy_paste() -> void:
	print("📋 copy and paste")
	await _fresh()
	var plank := w.spawn_toy("plank", Vector2(-200, 200))
	var w1 := w.spawn_toy("wheel", Vector2(-240, 222), 0.0, 1.0, Builders.part_def("wheel"))
	var w2 := w.spawn_toy("wheel", Vector2(-160, 222), 0.0, 1.0, Builders.part_def("wheel"))
	var bat := w.spawn_toy("battery", Vector2(-200, 170))
	var lamp := w.spawn_toy("lamp", Vector2(-150, 160))
	plank.paint = Color("ff6b6b")
	w.add_link("hinge", plank, w1, w1.global_position, w1.global_position)
	w.add_link("hinge", plank, w2, w2.global_position, w2.global_position)
	w.add_link("glue", plank, bat, bat.global_position + Vector2(0, 10), bat.global_position + Vector2(0, 10))
	w.add_link("wire", bat, lamp, bat.global_position, lamp.global_position)
	w.add_link("rope", lamp, plank, lamp.global_position, plank.global_position)
	await frames(90)      # (it settles on the ground)
	var src := [plank.uid, w1.uid, w2.uid, bat.uid, lamp.uid]
	var kinds0 := _kinds(_links_between(src))
	g.select(plank.uid)
	g._key(_key_ev(KEY_C, true))
	check(g.builds.clipboard.get("toys", []).size() == 5 and g.builds.clipboard.get("links", []).size() == 5,
		"📋 Ctrl+C on one toy copies everything joined to it (%d toys, %d links)" % [g.builds.clipboard.get("toys", []).size(), g.builds.clipboard.get("links", []).size()])
	g._key(_key_ev(KEY_V, true))
	check(g.placing == BuildTools.PASTE, "Ctrl+V: the copy follows the mouse")
	g.builds.process()
	check(g.builds.has_ghost() and g.builds.ghost.get_child_count() >= 5, "as a see-through ghost of the whole thing")
	var before: Array = w.things.keys()
	var at := Vector2(400, 100)
	g._left_down(at, _click(at, true))
	await frames(1)
	var made := w.things.keys().filter(func(u): return not before.has(u))
	check(made.size() == 5 and g.placing == "", "a click puts the copy down (%d new things)" % made.size())
	check(_kinds(_links_between(made)) == kinds0, "📋 the copy keeps its links: hinges, glue, wire and rope (%s)" % ", ".join(_kinds(_links_between(made))))
	var np: Array = made.filter(func(u): return w.things[u] is Toy and w.things[u].id == "plank")
	var new_plank: Toy = w.things[np[0]] if not np.is_empty() else null
	var nl: Array = made.filter(func(u): return w.things[u] is Toy and w.things[u].id == "lamp")
	var ok_shape := new_plank != null and not nl.is_empty() \
		and ((w.things[nl[0]] as Toy).global_position - new_plank.global_position).distance_to(lamp.global_position - plank.global_position) < 3.0
	check(ok_shape and new_plank.paint == plank.paint, "and its shape and paint")
	# (the canvas is flat: the ground is at 300 under both)
	check(absf(Blueprints.foot_at(w, at).y - 300.0) < 2.0 and new_plank != null and absf(new_plank.global_position.y - plank.global_position.y) < 3.0,
		"and it stands on the ground under the mouse, like the first one (plank at y %.0f / %.0f)" % [new_plank.global_position.y if new_plank else 0.0, plank.global_position.y])
	# nothing copied yet: a friendly word, not a crash
	g.builds.clipboard = {}
	g.builds.paste()
	check(g.placing == "", "Ctrl+V with nothing copied just says so")


# ------------------------------------------------------------ save and load
func _save_and_load() -> void:
	print("🛠️ saving and loading builds")
	await _fresh()
	Blueprints.delete_all_test_builds()
	var kart := Builders.ride(w, "go_kart", Vector2(-300, 240))
	await frames(90)
	var cap := Blueprints.capture(w, Blueprints.gather(w, [kart.uid]))
	check(Blueprints.validate(cap) == "", "a captured go-kart is a good build (%s)" % Blueprints.validate(cap))
	var id1 := Blueprints.save_build(cap)
	check(id1 != "" and FileAccess.file_exists(Blueprints.dir() + "/" + id1 + ".json"), "📦 it's saved in a file of its own")
	var bp := Blueprints.load_build(id1)
	check(String(bp.get("name", "")) == "My Build 1" and int(bp.get("v", 0)) == Blueprints.VERSION, "it gets a name of its own: My Build 1 (and a version)")
	var before: Array = w.things.keys()
	w.apply_command(0, {"cmd": "blueprint", "bp": BuildTools.wire(bp), "x": 300.0, "y": 300.0})
	await frames(2)
	var bodies := _new_toys(before, "go_kart")
	var wheels := _new_toys(before, "wheel")
	var nb: Toy = bodies[0] if bodies.size() == 1 else null
	check(nb != null and wheels.size() == 2 and wheels.all(func(t): return t.parent_uid == nb.uid) and w.ride_parts(nb.uid).size() == 2,
		"loaded back: a go-kart with its own two wheels")
	check(nb != null and _kinds(w.links_of(nb.uid)) == ["hinge", "hinge"], "hinged on")
	if nb:
		var x0 := nb.global_position.x
		w.apply_command(0, {"cmd": "use", "uid": nb.uid})
		var drove := await wait_steps_for(func(): return absf(nb.global_position.x - x0) > 40.0, 4.0)
		check(drove, "and it drives (%.0f px)" % absf(nb.global_position.x - x0))
	# 🔌 a trap: plate and mines wired up and set into the ground just as deep
	await _fresh()
	var plate := Builders.build(w, "trap_minefield", Vector2(-300, 300))
	await frames(5)
	var mines0: Array = w.toys().filter(func(t): return t.id == "landmine")
	var depth0: float = plate.global_position.y - 300.0
	var tcap := Blueprints.capture(w, Blueprints.gather(w, [plate.uid]))
	check(tcap.get("toys", []).size() == 4 and tcap.get("links", []).size() == 3, "a box... no, one click on the trap's plate takes the whole minefield (%d toys)" % tcap.get("toys", []).size())
	var id2 := Blueprints.save_build(tcap)
	check(String(Blueprints.load_build(id2).get("name", "")) == "My Build 2", "the next one is My Build 2")
	before = w.things.keys()
	w.apply_command(0, {"cmd": "blueprint", "bp": BuildTools.wire(Blueprints.load_build(id2)), "x": 350.0, "y": 300.0})
	await frames(3)
	var plates := _new_toys(before, "button")
	var mines := _new_toys(before, "landmine")
	var np: Toy = plates[0] if plates.size() == 1 else null
	check(np != null and mines.size() == 3 and mines0.size() == 3 and np.nailed and mines.all(func(m): return m.nailed),
		"🔌 loaded back: the plate and three mines, all nailed down")
	check(np != null and w.links_of(np.uid).filter(func(l): return l.kind == "wire").size() == 3, "wired up")
	check(np != null and absf((np.global_position.y - 300.0) - depth0) < 1.5, "and set into the ground just as deep (%.1f / %.1f px)" % [(np.global_position.y - 300.0) if np else 0.0, depth0])
	# ↶ Undo takes a build back off
	w.apply_command(0, {"cmd": "undo"})
	await frames(3)
	check(_new_toys(before).is_empty(), "↶ Undo takes a build you put down away again")
	# 🌀 a pair of portals copied: the copies are a pair of their own
	await _fresh()
	var pa := w.spawn_toy("portal", Vector2(-300, 250))
	var pb := w.spawn_toy("portal", Vector2(-100, 250))
	ToyKit.pair(pa, pb)
	await frames(5)
	var pcap := Blueprints.capture(w, [pa.uid, pb.uid])
	before = w.things.keys()
	w.apply_command(0, {"cmd": "blueprint", "bp": BuildTools.wire(pcap), "x": 300.0, "y": 300.0})
	var ports := _new_toys(before, "portal")
	check(ports.size() == 2 and int(ports[0].extra.get("pair", 0)) == ports[1].uid and int(ports[1].extra.get("pair", 0)) == ports[0].uid
		and int(pa.extra.get("pair", 0)) == pb.uid, "🌀 two copied portals are a pair of their own (the first two still are too)")
	# 😵 someone knocked out lying down: put down there, lying down
	await _fresh()
	var ko := w.spawn_fighter("soldier", Vector2(-300, 200), "blue", "peaceful")
	await frames(30)
	ko.ragdoll(Vector2.ZERO, true)
	await frames(60)
	var kcap := Blueprints.capture(w, Blueprints.gather(w, [ko.uid]))
	check(Blueprints.validate(kcap) == "" and (kcap.fighters[0].get("rag", []) as Array).size() > 3, "😵 someone lying down can be kept (%s)" % Blueprints.validate(kcap))
	before = w.things.keys()
	w.apply_command(0, {"cmd": "blueprint", "bp": BuildTools.wire(kcap), "x": 400.0, "y": 300.0})
	await frames(2)
	var nf: Array = w.fighters().filter(func(f): return not before.has(f.uid))
	var near := nf.size() == 1 and (nf[0] as Fighter).parts.values().all(func(b): return not is_instance_valid(b) or (b as Node2D).global_position.distance_to(Vector2(400, 260)) < 160.0)
	check(near and (nf[0] as Fighter).state != "stand", "and put down there, still lying down (not back where they were)")
	# bad builds are turned away
	var bad := BuildTools.wire(Blueprints.load_build(id2))
	bad = bad.duplicate(true)
	bad.toys[0].id = "death_star"
	before = w.things.keys()
	w.apply_command(0, {"cmd": "blueprint", "bp": bad, "x": 0.0, "y": 300.0})
	check(w.things.size() == before.size(), "a build with a toy nobody's heard of isn't made")


# ---------------------------------------------------------------- My Builds
func _my_builds_ui() -> void:
	print("🛠️ My Builds in the Toy Box")
	var hud: HUD = g.hud
	hud.toggle_drawer("toybox", true)
	hud.cat = "Builds"
	if hud.search.text != "":
		hud.search.text = ""
	hud._fill_grid()
	await get_tree().process_frame
	var cards: Array = hud.builds_ui.grid.get_children().filter(func(c): return c is BuildCard and not c.is_queued_for_deletion())
	check(hud.builds_ui.head.visible and cards.size() == 2 and texts(hud.builds_ui.head).contains("My Builds"),
		"🛠️ the Builds tab has My Builds with a card for each (%d)" % cards.size())
	check(cards.size() == 2 and (cards[0] as BuildCard).find_child("Picture", false, false) != null, "each with a picture of it")
	# ✏️ rename
	var bid: String = (cards[0] as BuildCard).bid
	hud.builds_ui.ask_rename(bid)
	await get_tree().process_frame
	var ed: LineEdit = hud.modal.find_child("BuildName", true, false)
	check(ed != null, "✏️ asks for a new name")
	if ed:
		ed.text = "Zoom Zoom"
		(hud.modal.find_child("Ok", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	check(String(Blueprints.load_build(bid).get("name", "")) == "Zoom Zoom" and not hud.has_modal(), "and keeps it")
	# 🔍 finds it
	hud.search.text = "zoom"
	hud.search.text_changed.emit("zoom")
	await get_tree().process_frame
	var found: Array = hud.builds_ui.grid.get_children().filter(func(c): return c is BuildCard and not c.is_queued_for_deletion())
	check(found.size() == 1 and (found[0] as BuildCard).bid == bid and hud.builds_ui.head.visible and hud.cat_label.text.contains("found"),
		"🔍 the search finds a saved build by its name (%s)" % hud.cat_label.text)
	hud.search.text = "my build"
	hud.search.text_changed.emit("my build")
	await get_tree().process_frame
	found = hud.builds_ui.grid.get_children().filter(func(c): return c is BuildCard and not c.is_queued_for_deletion())
	check(found.size() == 1, "(and the other one by its)")
	hud.search.text = ""
	hud._fill_grid()
	# clicking a card puts it down like any card
	g.start_placing("bp:" + bid)
	g.builds.process()
	check(g.builds.has_ghost(), "clicking a card shows its ghost under the mouse")
	var before: Array = w.things.keys()
	g._left_down(Vector2(-500, 100), _click(Vector2(-500, 100), true))
	await frames(2)
	check(w.things.size() > before.size() and g.placing == "", "and a click puts it down")
	# 🗑 asks first
	hud.builds_ui.ask_delete(bid)
	await get_tree().process_frame
	check(hud.has_modal() and texts(hud.modal).contains("Zoom Zoom"), "🗑 asks \"throw it away?\" first")
	(hud.modal.find_child("Keep", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	check(not Blueprints.load_build(bid).is_empty(), "↩ No keeps it")
	hud.builds_ui.ask_delete(bid)
	await get_tree().process_frame
	(hud.modal.find_child("Yes", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	check(Blueprints.load_build(bid).is_empty() and not FileAccess.file_exists(Blueprints.dir() + "/" + bid + ".json"), "🗑 Yes throws it away")
	# 📦 Save Build on a contraption's bar (a box-picked group's too)
	await _fresh()
	var kart := Builders.ride(w, "go_kart", Vector2(0, 240))
	await frames(30)
	g.select(kart.uid)
	hud.refresh_selection()
	await get_tree().process_frame
	check(texts(hud.sel_box).contains("Save Build"), "a contraption's bar has 📦 Save Build")
	var n0 := Blueprints.list().size()
	await hud.builds_ui.save_picked()
	check(Blueprints.list().size() == n0 + 1 and (Blueprints.list()[0].bp.toys as Array).size() == 3, "and it saves the whole kart")
	var lone := w.spawn_toy("beach_ball", Vector2(300, 200))
	g.select(lone.uid)
	hud.refresh_selection()
	await get_tree().process_frame
	check(not texts(hud.sel_box).contains("Save Build"), "(a toy on its own doesn't)")
	var all_txt := (texts(hud.root) + texts(hud.sel_box)).to_lower()
	check(not all_txt.contains("blueprint") and not all_txt.contains("uid"), "the words are for kids (no 'blueprint')")
	g.select(-1)
	hud.toggle_drawer("toybox", false)


# ------------------------------------------------------------------- ghosts
## A toy in `bp` (from its foot) that matches toy `t` standing at `foot`.
func _matches(bp: Dictionary, t: Toy, foot: Vector2, tol: float) -> bool:
	for e in bp.get("toys", []):
		if String(e.id) == t.id and absf(float(e.get("s", 1.0)) - t.size_scale) < 0.01 \
				and (Vector2(float(e.x), float(e.y)) + foot).distance_to(t.global_position) < tol:
			return true
	return false


func _ghosts() -> void:
	print("👻 true-size ghosts")
	await _fresh()
	# (the little world they're made in gets going: a frame or two)
	check(Blueprints.template("go_kart").is_empty() or Blueprints.template_ready(), "(ghosts of ready-made builds: their little world)")
	await frames(3)
	# every ready-made build and ride can show one
	var ids: Array = Catalog.ids_in("Builds") + Catalog.ids_in("Rides").filter(func(i): return Catalog.toy(String(i)).has("build"))
	var bad: Array = []
	var n := 0
	for id in ids:
		var t := Blueprints.template(String(id))
		if t.is_empty() or not t.has("click") or (t.get("toys", []) as Array).is_empty():
			# (one the playground can't make yet has none either)
			if w.spawn(String(id), Vector2(0, 200)) != null:
				bad.append(id)
			w._clear_all()
		else:
			n += 1
	check(bad.is_empty() and n >= 10, "every ready-made build and ride has a true-size ghost (%d; not: %s)" % [n, ", ".join(bad)])
	# the catapult's ghost shows it just where (and as big as) a click makes it
	for id in ["build:catapult", "build:ferris", "build:trap_minefield", "go_kart"]:
		await _fresh()
		g.start_placing(id)
		g.builds.process()
		var gh: BuildGhost = g.builds.ghost
		var tpl := Blueprints.template(id)
		var ok_ghost := gh != null and gh.scale == Vector2.ONE and gh.get_child_count() >= (tpl.toys as Array).size()
		var spot := Vector2(-100, 120)
		var foot := Blueprints.foot_at(w, spot)
		var before: Array = w.things.keys()
		g._left_down(spot, _click(spot, true))
		await frames(1)
		var made := _new_toys(before)
		var hits := made.filter(func(t): return _matches(tpl, t, foot, 4.0))
		check(ok_ghost and made.size() == (tpl.toys as Array).size() and hits.size() == made.size(),
			"👻 %s: the ghost is true size, and it's made right where its ghost was (%d of %d in place)" % [id, hits.size(), made.size()])
	# a saved build's ghost: true size, standing where it'll go
	await _fresh()
	var kart := Builders.ride(w, "monster_truck", Vector2(0, 220))
	kart.set_size(1.4)
	await frames(60)
	var bp := Blueprints.capture(w, Blueprints.gather(w, [kart.uid]))
	var bid := Blueprints.save_build(bp)
	await _fresh()
	g.spawn_team = "red"
	g.start_placing("bp:" + bid)
	g.builds.process()
	var gh: BuildGhost = g.builds.ghost
	var pieces: Array = gh.get_children().filter(func(c): return c is BuildGhost.Piece) if gh else []
	check(pieces.size() == 3 and pieces.any(func(p): return absf((p as BuildGhost.Piece).toy.size_scale - 1.4) < 0.01),
		"👻 a saved build's ghost has every part, just as big (the truck 1.4 times)")
	var spot := Vector2(200, 50)
	var foot := Blueprints.foot_at(w, spot)
	var before: Array = w.things.keys()
	g._left_down(spot, _click(spot, true))
	await frames(1)
	var made := _new_toys(before)
	var hits := made.filter(func(t): return _matches(bp, t, foot, 2.0))
	check(made.size() == 3 and hits.size() == 3, "and it's put down right where its ghost stood (%d of %d)" % [hits.size(), made.size()])
	# 🎨 its fighters join the team picked (one with two teams keeps them)
	await _fresh()
	var s1 := w.spawn_fighter("soldier", Vector2(-100, 200), "blue", "peaceful")
	var s2 := w.spawn_fighter("knight", Vector2(-20, 200), "blue", "peaceful")
	await frames(30)
	var squad := Blueprints.capture(w, [s1.uid, s2.uid])
	check(Blueprints.team_for(squad, "green") == "green", "🎨 a one-team squad joins the team you pick")
	s2.team = "red"
	var mixed := Blueprints.capture(w, [s1.uid, s2.uid])
	check(Blueprints.team_for(mixed, "green") == "", "a red-and-blue one keeps its teams")
	var sb := Blueprints.save_build(squad)
	g.spawn_team = "yellow"
	g.start_placing("bp:" + sb)
	g.builds.process()
	var fp: Array = g.builds.ghost.get_children().filter(func(c): return c is BuildGhost.FighterPiece) if g.builds.ghost else []
	check(fp.size() == 2 and fp.all(func(p): return (p as BuildGhost.FighterPiece).team == "yellow"), "and its ghost shows them in that team's colours")
	before = w.things.keys()
	g._left_down(Vector2(300, 100), _click(Vector2(300, 100), true))
	await frames(2)
	var nf: Array = w.fighters().filter(func(f): return not before.has(f.uid))
	check(nf.size() == 2 and nf.all(func(f): return f.team == "yellow") and nf.all(func(f): return f.weapon_toy != null),
		"put down, they're on that team (with their weapons)")
	g.spawn_team = "red"
	Blueprints.delete(bid)
	Blueprints.delete(sb)


# ---------------------------------------------------- nothing when not in use
func _quiet_when_unused() -> void:
	print("🐢 no slowdown")
	await _fresh()
	g.placing = ""
	g.builds.process()
	var t0 := Time.get_ticks_usec()
	for i in 2000:
		g.builds.process()
	var us := Time.get_ticks_usec() - t0
	check(g.builds.ghost == null and g.get_node_or_null("BuildGhost") == null and us < 4000,
		"with nothing being put down or picked, builds do no work (2000 frames: %d µs, no ghost)" % us)


# -------------------------------------------------------------------- Wi-Fi
func _wifi() -> void:
	print("👥 builds over Wi-Fi")
	var host := Game.new()
	add_child(host)
	host.begin({"world": "canvas", "mode": "host"})
	var hw := host.world
	var kart_uid := Builders.ride(hw, "go_kart", Vector2(-300, 240)).uid
	var bat := hw.spawn_toy("battery", Vector2(-500, 260))
	var lamp := hw.spawn_toy("lamp", Vector2(-440, 260))
	hw.add_link("wire", bat, lamp, bat.global_position, lamp.global_position)
	var friend := Game.new()
	add_child(friend)
	friend.begin({"world": "meadow", "mode": "client", "ip": "127.0.0.1"})
	var joined := await wait_real_for(func(): return friend.net.connected and friend.net.my_id > 0 and friend.world.world_id == "canvas", 6.0)
	check(joined, "a friend joins")
	if not joined:
		host.queue_free()
		friend.queue_free()
		return
	check(await wait_real_for(func(): return friend.world.link_view.remote_links.size() == hw.links.size() and friend.world.things.size() == hw.things.size(), 4.0),
		"and sees the go-kart and the lamp's wire")
	# the friend copies the host's go-kart (from what their screen shows) and pastes it
	friend.select(kart_uid)
	check(friend.builds.copy(), "📋 the friend copies the go-kart")
	var cb: Dictionary = friend.builds.clipboard
	check(cb.get("toys", []).size() == 3 and cb.get("links", []).size() == 2 and cb.toys.filter(func(e): return int(e.get("parent", 0)) != 0).size() == 2,
		"with its wheels and hinges (and which ride the wheels are part of)")
	var n0 := hw.things.size()
	var u0: int = hw._undo.size()
	var before: Array = hw.things.keys()
	friend.start_placing(BuildTools.PASTE)
	friend._left_down(Vector2(200, 100), _click(Vector2(200, 100), true))
	check(await wait_real_for(func(): return hw.things.size() == n0 + 3, 3.0), "👥 the friend's paste is made on the host")
	check(hw._undo.size() == u0 + 1, "as one command (one step to undo)")
	var nk: Array = hw.toys().filter(func(t): return not before.has(t.uid) and t.id == "go_kart")
	check(nk.size() == 1 and hw.ride_parts((nk[0] as Toy).uid).size() == 2 and hw.links_of((nk[0] as Toy).uid).size() == 2,
		"a whole go-kart, wheels hinged on")
	check(await wait_real_for(func(): return friend.world.things.size() == hw.things.size(), 3.0), "and the friend sees it")
	# a saved build from the friend's My Builds
	var sid := Blueprints.save_build(Blueprints.capture(hw, Blueprints.gather(hw, [bat.uid])))
	n0 = hw.things.size()
	var l0 := hw.links.size()
	friend.builds.place("bp:" + sid, Vector2(500, 100))
	check(await wait_real_for(func(): return hw.things.size() == n0 + 2, 3.0), "🛠️ a friend's saved build is made on the host")
	check(await wait_real_for(func(): return hw.links.size() == l0 + 1, 1.0), "wire and all")
	# bad ones are turned away, and can't hurt the host
	var good := BuildTools.wire(Blueprints.load_build(sid))
	var bads: Array = []
	var b1 := good.duplicate(true)
	b1.toys[0].id = "mystery_box"
	bads.append(["a toy nobody's heard of", b1])
	var b2 := good.duplicate(true)
	b2.toys[0].s = 50.0
	bads.append(["a giant toy", b2])
	var b3 := good.duplicate(true)
	b3.toys[0].x = 1.0e7
	bads.append(["a toy miles away", b3])
	var b4 := good.duplicate(true)
	var lots: Array = []
	for i in Blueprints.MAX_TOYS + 1:
		var e: Dictionary = (good.toys[0] as Dictionary).duplicate()
		e.uid = i + 1
		lots.append(e)
	b4.toys = lots
	b4.links = []
	bads.append(["too many toys", b4])
	var b5 := good.duplicate(true)
	b5.toys[0].y = NAN
	bads.append(["not a number", b5])
	var b6 := good.duplicate(true)
	b6.links[0].b = 999
	bads.append(["a link to nothing", b6])
	var b7 := good.duplicate(true)
	b7.toys[0].paint = "<script>"
	bads.append(["a made-up colour", b7])
	var b9 := good.duplicate(true)
	b9.toys[0].kit = {"dl": {"x": [1, 2]}}
	bads.append(["a gadget setting that isn't one", b9])
	var b10 := good.duplicate(true)
	b10.toys[0].junk = [[[[[[[[1]]]]]]]]
	bads.append(["lists in lists in lists", b10])
	var b8 := good.duplicate(true)
	b8.junk = "x".repeat(Blueprints.MAX_BYTES + 10)
	bads.append(["too big to send", b8])
	bads.append(["not a build at all", "hello"])
	var refused := true
	for pair: Array in bads:
		var c := {"cmd": "blueprint", "bp": pair[1], "x": 0.0, "y": 100.0}
		if NetHost.cmd_ok(c):
			refused = false
			print("    (let through: %s)" % pair[0])
	check(refused, "🚫 the host turns away bad builds: %d kinds (unknown toys, giant, far away, too many, NaN, broken links, made-up colours, odd gadgets, too big)" % bads.size())
	check(NetHost.cmd_ok({"cmd": "blueprint", "bp": good, "x": 0.0, "y": 100.0}) and not NetHost.cmd_ok({"cmd": "blueprint", "bp": good}),
		"(a good one gets through; one with nowhere to go doesn't)")
	check(not NetHost.cmd_ok({"cmd": "move", "uids": "all", "dx": 1.0, "dy": 0.0}) and not NetHost.cmd_ok({"cmd": "erase_many", "uids": range(5000)})
		and NetHost.cmd_ok({"cmd": "move", "uids": [1, 2], "dx": 5.0, "dy": 0.0}), "and odd moves and deletes")
	n0 = hw.things.size()
	for pair: Array in bads:
		friend.send({"cmd": "blueprint", "bp": pair[1], "x": 0.0, "y": 100.0})
	await wait_real_for(func(): return false, 0.6)
	check(hw.things.size() == n0, "sent anyway, nothing is made")
	# ↶ Undo on the host takes the friend's build away
	host.send({"cmd": "undo"})
	check(await wait_real_for(func(): return hw.things.size() == n0 - 2, 2.0), "↶ Undo takes a stamped build away again")
	# a friend moves and deletes a box-picked group (↶ Undo made everything afresh: by number)
	var picked := Blueprints.gather(hw, [kart_uid])
	var p0: Vector2 = hw.things[kart_uid].global_position
	friend.send({"cmd": "move", "uids": picked, "dx": 0.0, "dy": -150.0})
	check(await wait_real_for(func(): return hw.things.has(kart_uid) and hw.things[kart_uid].global_position.y < p0.y - 100.0, 2.0),
		"👥 a friend can move a picked group")
	n0 = hw.things.size()
	friend.send({"cmd": "erase_many", "uids": picked})
	check(await wait_real_for(func(): return hw.things.size() == n0 - 3, 2.0), "and delete it")
	Blueprints.delete(sid)
	friend.queue_free()
	host.queue_free()
	await wait_real_for(func(): return false, 0.3)
