class_name BuildsUI
extends RefCounted
## 📦 The HUD's part for builds: 🛠️ My Builds at the top of the Toy Box's
## Builds tab (and in 🔍 searches), each a card with its picture, ✏️ to
## rename it and 🗑 to throw it away (after a "sure?"); the bar for a
## box-picked group (📋 Copy, 📦 Save Build, 🗑 Delete); and 📋 / 📦 on the
## bar of a toy that's part of a contraption. (The picking, copying and
## putting down is BuildTools; the builds themselves are Blueprints.)

var hud: HUD
var head: PanelContainer
var hint: Label
var grid: GridContainer
var _group_sig := ""


func _init(h: HUD) -> void:
	hud = h


func _game() -> Game:
	return hud.game


## The 🛠️ My Builds heading and cards, at the top of the Toy Box's cards.
func make(parent: VBoxContainer) -> void:
	head = PanelContainer.new()
	head.name = "MyBuildsHead"
	head.add_theme_stylebox_override("panel", UI.box(Color("123a30"), 12, 2, Color("5ad6a0"), 8))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	head.add_child(v)
	v.add_child(UI.title("🛠️ My Builds", 18))
	hint = UI.label("", 13, UI.TEXT)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD
	hint.custom_minimum_size.x = 320
	v.add_child(hint)
	grid = GridContainer.new()
	grid.name = "MyBuilds"
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	parent.add_child(head)
	parent.add_child(grid)
	parent.move_child(head, 0)
	parent.move_child(grid, 1)
	head.visible = false
	grid.visible = false


## The saved builds the Toy Box shows now: all of them in the Builds tab, the
## ones whose name has `q` in it while searching.
func shown(q: String, cat: String) -> Array:
	if q == "" and cat != "Builds":
		return []
	var out: Array = []
	for e in Blueprints.list():
		if q == "" or String(e.name).to_lower().contains(q):
			out.append(e)
	return out


## Fills 🛠️ My Builds for tab `cat` or search `q` (lower case). Gives back how
## many cards it shows.
func fill(q: String, cat: String) -> int:
	for c in grid.get_children():
		grid.remove_child(c)
		c.queue_free()
	var list := shown(q, cat)
	for e in list:
		grid.add_child(_card(e))
	var on := (q == "" and cat == "Builds") or not list.is_empty()
	head.visible = on
	grid.visible = on and not list.is_empty()
	if list.is_empty():
		hint.text = "Save your own! Shift-drag a box round things (or click a contraption), then press 📦 Save Build."
	else:
		hint.text = "Click one, then click the world. ✏️ renames it."
	return list.size()


## The 🎨 team (and mood) pickers show for builds with fighters in them.
func wants_team(q: String, cat: String) -> bool:
	for e in shown(q, cat):
		if not (e.bp.get("fighters", []) as Array).is_empty():
			return true
	return false


func _card(e: Dictionary) -> Control:
	var card := BuildCard.new()
	card.id = "bp:" + String(e.id)
	card.bid = String(e.id)
	card.build_name = String(e.name)
	card.bp = e.bp
	card.hud = hud
	card.name = "Build_" + String(e.id)
	card.custom_minimum_size = Vector2(110, 118)
	card.tooltip_text = "🛠️ %s\nYour own build. Click it, then click the world. Or drag it in!" % e.name
	return card


## The cards light up while they're being put down.
func redraw() -> void:
	if grid:
		for c in grid.get_children():
			(c as CanvasItem).queue_redraw()


# -------------------------------------------------------------- the bars
## The bar while a box-picked group is picked: how many, 📋 Copy, 📦 Save
## Build, 🗑 Delete. True if it's showing (then the usual bar isn't).
func group_bar() -> bool:
	var g := _game()
	if g == null or g.builds == null or not g.builds.has_group():
		_group_sig = ""
		return false
	var sig := "group|%d|%d" % [g.builds.group.size(), hash(g.builds.group)]
	if sig == _group_sig and hud.selbar.visible and hud._sel_sig == sig:
		return true
	_group_sig = sig
	hud._sel_sig = sig        # (so a single thing picked next gets its own bar)
	hud.selbar.visible = true
	for c in hud.sel_box.get_children():
		c.queue_free()
	var t := UI.title("📦 %d things" % g.builds.group.size(), 20)
	t.custom_minimum_size.x = 120
	hud.sel_box.add_child(t)
	_button(hud.sel_box, "📋 Copy", "Copy them all [Ctrl+C], then Ctrl+V to put a copy down", func(): g.builds.copy())
	_button(hud.sel_box, "📦 Save Build", "Keep them as a build in 🧸 Toy Box → 🛠️ Builds", save_picked, UI.GOOD.darkened(0.25))
	_button(hud.sel_box, "🗑 Delete", "Delete them all [Del] (↶ Undo brings them back)", func(): g.builds.erase_group(), UI.BAD.darkened(0.35))
	return true


func _button(box: HBoxContainer, txt: String, tip: String, fn: Callable, col := UI.PANEL2) -> Button:
	var b := UI.button(txt, col, 16)
	b.tooltip_text = tip
	b.pressed.connect(fn)
	box.add_child(b)
	return b


## 📋 and 📦 on the bar of a toy that's part of a contraption (`add`: the bar's own button maker).
func toy_buttons(t, add: Callable) -> void:
	var g := _game()
	if g == null or g.builds == null or not Blueprints.joined(g.world, t):
		return
	add.call("📋", "Copy it and everything joined to it [Ctrl+C]", func(): g.builds.copy())
	add.call("📦 Save Build", "Keep this contraption in 🧸 Toy Box → 🛠️ Builds", save_picked, UI.GOOD.darkened(0.25))


# ------------------------------------------------------------ saving one
## 📦 Saves what's picked (with everything joined to it) in My Builds, with a
## picture, under the next "My Build N" (✏️ on its card renames it).
func save_picked() -> void:
	var g := _game()
	var uids: Array = g.builds.picked()
	if uids.is_empty():
		hud.toast("📦 Pick something first: click it, or Shift-drag a box round things.")
		return
	var bp := Blueprints.capture(g.world, uids)
	if bp.is_empty() or Blueprints.validate(bp) != "":
		hud.toast("😕 That's too big to save. Try fewer things!")
		return
	var img: Image = await picture(bp)
	var id := Blueprints.save_build(bp, "", img)
	if id == "":
		hud.toast("😕 Couldn't save it.")
		return
	Sfx.play("sticker", null, 0.5, 1.3)
	hud.toast("📦 Saved as \"%s\"! Find it in 🧸 Toy Box → 🛠️ Builds." % Blueprints.load_build(id).get("name", ""), 3.5)
	if hud.drawers.toybox.visible:
		hud._fill_grid()


## A picture of build `bp` for its card (null without a screen: then the
## card draws it itself).
func picture(bp: Dictionary) -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	var vp := SubViewport.new()
	vp.size = Blueprints.THUMB
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var gh := BuildGhost.new()
	gh.modulate = Color.WHITE
	gh.show_bp(bp)
	gh.fit_in(Rect2(Vector2(6, 6), Vector2(Blueprints.THUMB) - Vector2(12, 12)))
	vp.add_child(gh)
	hud.add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image() if is_instance_valid(vp) else null
	if is_instance_valid(vp):
		vp.queue_free()
	return img


# ---------------------------------------------------------- rename, delete
## ✏️ A little pop-up to give saved build `bid` a new name.
func ask_rename(bid: String) -> void:
	var bp := Blueprints.load_build(bid)
	if bp.is_empty():
		return
	var v := hud._open_modal("✏️ Name your build", 460)
	hud.modal.set_meta("rename_build", bid)
	var ed := LineEdit.new()
	ed.name = "BuildName"
	ed.text = String(bp.get("name", ""))
	ed.max_length = Blueprints.NAME_MAX
	ed.select_all_on_focus = true
	ed.add_theme_font_size_override("font_size", 20)
	v.add_child(ed)
	var ok := UI.button("✅ That's its name!", UI.GOOD.darkened(0.2), 18)
	ok.name = "Ok"
	v.add_child(ok)
	var done := func() -> void:
		if ed.text.strip_edges() != "":
			Blueprints.rename(bid, ed.text)
		hud.close_top()
		hud._fill_grid()
	ok.pressed.connect(done)
	ed.text_submitted.connect(func(_t: String): done.call())
	ed.grab_focus.call_deferred()


## 🗑 "Throw it away?" for saved build `bid`: only 🗑 Yes does.
func ask_delete(bid: String) -> void:
	var bp := Blueprints.load_build(bid)
	if bp.is_empty():
		return
	var v := hud._open_modal("🗑 Throw it away?", 460)
	hud.modal.set_meta("delete_build", bid)
	var l := UI.label("\"%s\" will be gone for good." % bp.get("name", ""), 18)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	v.add_child(l)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	var keep := UI.button("↩ No, keep it", UI.PANEL2, 18)
	keep.name = "Keep"
	keep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	keep.pressed.connect(hud.close_top)
	row.add_child(keep)
	var yes := UI.button("🗑 Yes, throw it away", UI.BAD.darkened(0.3), 18)
	yes.name = "Yes"
	yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	yes.pressed.connect(func():
		Blueprints.delete(bid)
		var g := _game()
		if g and g.placing == "bp:" + bid:
			g.placing = ""
		hud.close_top()
		hud.toast("🗑 Gone!")
		hud._fill_grid())
	row.add_child(yes)
