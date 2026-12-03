class_name ChallengesUI
extends Control
## 🧩 Contraption Challenges on the screen (see Challenges): the panel top
## left (which challenge, its goal, your tray of parts with how many are
## left, ▶ Go / ⏮ Try again / 🔄 Start over), the cards ("🎉 You did it!"
## with its stars, "🤔 Not quite!"), and the pick-a-challenge grid (picker:
## on the title screen and in the game).
##
## It's there in every 2D game, and wakes up when the world has a challenge
## on (yours, or the host's on a friend's screen). While it's awake the
## playground buttons that don't belong in a puzzle are hidden.

const HIDE_TOP := ["toybox", "worlds", "magic", "pause", "slow", "night", "fight", "rematch", "detonate", "undo", "clear", "saves"]
const HIDE_TOOLS := ["platform", "wand", "resize"]

var hud: HUD = null
var game: Game = null
var panel: PanelContainer
var card: PanelContainer
var _card_box: VBoxContainer
var _title_l: Label
var _best_l: Label
var _goal_l: Label
var _status_l: Label
var _stars_l: Label
var _tip_l: Label
var _tray: GridContainer
var _go_btn: Button
var _again_btn: Button
var _over_btn: Button
var _pick_btn: Button
var _items := {}               # tray id -> Button
var _on := false
var _sig := ""
var _card_for := ""            # the phase the card on screen is for
var _shown := ""               # the challenge the panel is showing
var _hidden_tools: Array = []
var _hidden_pills: Array = []   # top bar groups with all their buttons hidden


func _ready() -> void:
	name = "Challenges"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_panel()
	_build_card()
	visible = false


func chal() -> Challenges:
	return Challenges.of(game.world) if game and game.world else null


## Is a challenge on (here, or the host's)?
func active() -> bool:
	return _on


# ------------------------------------------------------------ the panel
func _build_panel() -> void:
	panel = PanelContainer.new()
	panel.name = "Panel"
	panel.add_theme_stylebox_override("panel", UI.box(UI.PANEL, 14, 2, UI.LINE, 10))
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.offset_left = 10
	panel.offset_top = 76
	panel.custom_minimum_size = Vector2(320, 0)
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	_title_l = UI.title("🧩", 21)
	v.add_child(_title_l)
	_best_l = UI.label("", 15, UI.ACCENT)
	v.add_child(_best_l)
	_goal_l = UI.label("", 17)
	_goal_l.name = "Goal"
	_goal_l.autowrap_mode = TextServer.AUTOWRAP_WORD
	_goal_l.custom_minimum_size.x = 300
	v.add_child(_goal_l)
	_status_l = UI.label("", 16, UI.GOOD)
	_status_l.name = "Status"
	_status_l.autowrap_mode = TextServer.AUTOWRAP_WORD
	_status_l.custom_minimum_size.x = 300
	v.add_child(_status_l)
	v.add_child(UI.label("🧰 Your parts:", 15, UI.MUTED))
	_tray = GridContainer.new()
	_tray.name = "Tray"
	_tray.columns = 2
	_tray.add_theme_constant_override("h_separation", 4)
	_tray.add_theme_constant_override("v_separation", 4)
	v.add_child(_tray)
	_stars_l = UI.label("", 13, UI.MUTED)
	_stars_l.autowrap_mode = TextServer.AUTOWRAP_WORD
	_stars_l.custom_minimum_size.x = 300
	v.add_child(_stars_l)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_go_btn = UI.button("▶ Go!", UI.GOOD.darkened(0.2), 20, 96)
	_go_btn.name = "Go"
	_go_btn.tooltip_text = "Start it and watch what happens [Space]"
	_go_btn.pressed.connect(func(): game.send({"cmd": "chal", "k": "go"}))
	row.add_child(_go_btn)
	_again_btn = UI.button("⏮ Try again", UI.PANEL2, 16)
	_again_btn.name = "Again"
	_again_btn.tooltip_text = "Back to just before ▶ Go: your parts stay where you put them"
	_again_btn.pressed.connect(func(): game.send({"cmd": "chal", "k": "again"}))
	row.add_child(_again_btn)
	_over_btn = UI.button("🔄", UI.PANEL2, 16, 44)
	_over_btn.name = "Over"
	_over_btn.tooltip_text = "Start over: take all your parts away"
	_over_btn.pressed.connect(func(): game.send({"cmd": "chal", "k": "over"}))
	row.add_child(_over_btn)
	v.add_child(row)
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 6)
	var hint := UI.button("💡 Hint", UI.PANEL2, 14)
	hint.name = "Hint"
	hint.pressed.connect(func(): _tip_l.visible = not _tip_l.visible)
	row2.add_child(hint)
	_pick_btn = UI.button("🧩 All challenges", UI.PANEL2, 14)
	_pick_btn.name = "Pick"
	_pick_btn.pressed.connect(show_picker)
	row2.add_child(_pick_btn)
	v.add_child(row2)
	_tip_l = UI.label("", 14, UI.ACCENT)
	_tip_l.autowrap_mode = TextServer.AUTOWRAP_WORD
	_tip_l.custom_minimum_size.x = 300
	_tip_l.visible = false
	v.add_child(_tip_l)


func _build_card() -> void:
	card = PanelContainer.new()
	card.name = "ChallengeCard"
	card.add_theme_stylebox_override("panel", UI.box(UI.PANEL, 20, 3, UI.ACCENT, 16))
	card.set_anchors_preset(Control.PRESET_CENTER_TOP)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.offset_top = 90
	card.custom_minimum_size = Vector2(420, 0)
	card.visible = false
	add_child(card)
	_card_box = VBoxContainer.new()
	_card_box.add_theme_constant_override("separation", 8)
	card.add_child(_card_box)


## The tray's buttons, for this challenge.
func _fill_tray(c: Challenges) -> void:
	for b in _tray.get_children():
		b.queue_free()
	_items.clear()
	for e: Array in c.tray():
		var tid := String(e[0])
		var b := UI.button(Challenges.part_name(tid), UI.PANEL2, 14, 150)
		b.name = "Part_" + tid
		b.tooltip_text = _part_tip(tid)
		b.pressed.connect(func(): pick(tid))
		_tray.add_child(b)
		_items[tid] = b


func _part_tip(tid: String) -> String:
	if tid in Challenges.LINKS:
		return "Drag from one thing to another"
	if tid == "nail":
		return "Click one of your parts to nail it in place"
	return "%s\nClick, then click in the world to put it down" % Catalog.spawn_desc(tid)


## A tray part was clicked: put one down (a link or 📌: that tool).
func pick(tid: String) -> void:
	var c := chal()
	if c == null:
		return
	if c.phase != "build":
		hud.toast("Press ⏮ Try again to change things.")
		return
	if tid in Challenges.LINKS or tid == "nail":
		game.set_tool(tid)
	elif int(c.left.get(tid, 0)) <= 0:
		hud.toast("No %s left! Erase one, or move it instead." % Challenges.part_name(tid))
		Sfx.play("nope")
	else:
		game.start_placing(tid)
	_sig = ""


# ------------------------------------------------------------ each frame
func _process(_dt: float) -> void:
	if game == null or hud == null:
		return
	var c := chal()
	var want := c != null and c.on
	if want != _on:
		_switch(want)
	if not _on:
		return
	hud.paused_label.visible = false     # (building: the world waits for ▶ Go)
	_update(c)


## A challenge started (or ended): the playground buttons that don't belong go.
func _switch(on: bool) -> void:
	_on = on
	visible = on
	for id: String in HIDE_TOP:
		var b: Button = hud.top_buttons.get(id)
		if b:
			b.visible = not on if id != "rematch" else false
	if on:
		for k in ["toybox", "worlds", "magic"]:
			if hud.drawers.has(k) and hud.drawers[k].visible:
				hud.toggle_drawer(k, false)
		for p: Node in hud.top.get_children():
			# (a top bar group with nothing left in it goes too)
			if p is PanelContainer and (p as Control).visible and p.get_child_count() > 0 \
					and p.get_child(0).get_children().all(func(b: Node) -> bool: return not (b as Control).visible):
				(p as Control).visible = false
				_hidden_pills.append(p)
	else:
		for p: Variant in _hidden_pills:
			if is_instance_valid(p):
				(p as Control).visible = true
		_hidden_pills.clear()
		card.visible = false
		for id: String in _hidden_tools:
			var b: Button = hud.tool_buttons.get(id)
			if b:
				b.visible = true
		_hidden_tools.clear()
	_sig = ""
	_shown = ""
	hud._fit_top()


## The tools: no platforms or wand, and only the link tools in the tray.
func _tools_for(c: Challenges) -> void:
	for id: String in _hidden_tools:
		var b: Button = hud.tool_buttons.get(id)
		if b:
			b.visible = true
	_hidden_tools.clear()
	var hide: Array = HIDE_TOOLS.duplicate()
	for k: String in Challenges.LINKS + ["nail"]:
		if c.tray_count(k) <= 0:
			hide.append(k)
	for id: String in hide:
		var b: Button = hud.tool_buttons.get(id)
		if b and b.visible:
			b.visible = false
			_hidden_tools.append(id)
	if game.tool in hide:
		game.set_tool("grab")


func _update(c: Challenges) -> void:
	var d := Challenges.def(c.id)
	var sig := "%s|%s|%s|%s|%s|%s|%s|%s|%d" % [c.id, c.phase, str(c.left), c.prog, snappedf(c.t_run, 0.1) if c.phase == "run" else 0.0, game.placing, game.tool, c.msg, c.stars_got]
	if sig == _sig:
		return
	var new_one := c.id != _shown
	_sig = sig
	if new_one:
		_shown = c.id
		_card_for = ""
		_fill_tray(c)
		_tools_for(c)
		_tip_l.text = "💡 " + String(d.get("tip", ""))
		_tip_l.visible = false
		var cam: Cam = game.cam
		if cam:
			cam.fit(game.world.view_rect, game.get_viewport_rect().size)
	var i := Challenges.index_of(c.id)
	_title_l.text = "🧩 %d. %s %s" % [i + 1, d.emoji, d.name]
	var b := Challenges.best(c.id)
	_best_l.text = "Best: %s" % Challenges.star_text(b) if b > 0 else "Not solved yet"
	_goal_l.text = String(d.goal)
	var st: Array = d.get("stars", [9, 9.0])
	_stars_l.text = _star_rules(d)
	var build := c.phase == "build"
	for tid: String in _items:
		var bt: Button = _items[tid]
		var n := int(c.left.get(tid, 0))
		bt.text = "%s  ×%d" % [Challenges.part_name(tid), n]
		bt.disabled = not build or (n <= 0 and not (tid in Challenges.LINKS or tid == "nail"))
		UI.set_on(bt, build and (game.placing == tid or ((tid in Challenges.LINKS or tid == "nail") and game.tool == tid)))
	_go_btn.disabled = not build
	_again_btn.disabled = c.phase == "build" or c.phase == "ready"
	_pick_btn.visible = game.mode != "client"
	match c.phase:
		"ready":
			_status_l.text = "Getting ready…"
		"build":
			_status_l.text = "Build with your parts, then press ▶ Go!"
		"run":
			_status_l.text = "⏱ %.1f s%s" % [c.t_run, _prog_text(c)]
		"won":
			_status_l.text = "🎉 Solved in %.1f s!" % c.t_run
		"fail":
			_status_l.text = "⏱ %.1f s%s" % [c.t_run, _prog_text(c)]
	_status_l.add_theme_color_override("font_color", UI.BAD if c.phase == "fail" else UI.GOOD)
	if c.phase != _card_for:
		_card_for = c.phase
		if c.phase == "won":
			_show_won(c)
		elif c.phase == "fail":
			_show_fail(c)
		else:
			card.visible = false


## "⭐⭐ use 2 parts or fewer · ⭐⭐⭐ and finish in 4 s"
static func _star_rules(d: Dictionary) -> String:
	var st: Array = d.get("stars", [9, 9.0])
	var n := int(st[0])
	var a := "⭐⭐ use %d part%s or fewer" % [n, "" if n == 1 else "s"]
	if d.has("fewest"):
		return a + " · ⭐⭐⭐ use %d or fewer" % int(d.fewest)
	return a + " · ⭐⭐⭐ and finish in %s s" % str(snappedf(float(st[1]), 0.1))


func _prog_text(c: Challenges) -> String:
	var wd: Dictionary = Challenges.def(c.id).get("win", {})
	var total := int(c.prog[1])
	if total <= 1 and String(wd.get("k", "")) != "safe":
		return ""
	var icon: String = {"ding": "🔔 rung", "zap": "⚡ zapped", "wet": "💦 splashed", "safe": "s safe", "count": "in the basket"}.get(String(wd.get("k", "")), "")
	if String(wd.get("k", "")) == "disarm":
		return "   🗡️ Sword gone!" if int(c.prog[0]) >= 1 else ""
	if String(wd.get("k", "")) == "safe":
		return "   🏠 %d / %d%s" % [int(c.prog[0]), total, icon]
	return "   %d / %d %s" % [int(c.prog[0]), total, icon]


# ------------------------------------------------------------ the cards
func _clear_card() -> void:
	for n in _card_box.get_children():
		n.queue_free()
	card.visible = true


func _line(txt: String, size := 18, col := UI.TEXT) -> Label:
	var l := UI.label(txt, size, col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size.x = 380
	_card_box.add_child(l)
	return l


func _show_won(c: Challenges) -> void:
	_clear_card()
	var d := Challenges.def(c.id)
	_line("🎉 You did it!", 30, UI.ACCENT)
	var stars := _line(Challenges.star_text(c.stars_got), 44)
	stars.name = "Stars"
	if c.stars_got > c.best_was and c.best_was > 0:
		_line("✨ New best!", 18, UI.GOOD)
	_line("🧰 %d part%s used   ⏱ %.1f s" % [c.used, "" if c.used == 1 else "s", c.t_run], 16, UI.MUTED)
	_line(_star_rules(d), 14, UI.MUTED)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	var nx := Challenges.next_id(c.id)
	if game.mode != "client":
		if nx != "" and Challenges.unlocked(nx):
			var nd := Challenges.def(nx)
			var nb := UI.button("▶ Next: %s %s" % [nd.emoji, nd.name], UI.GOOD.darkened(0.2), 17)
			nb.name = "Next"
			nb.pressed.connect(func(): game.send({"cmd": "chal", "k": "pick", "id": nx}))
			row.add_child(nb)
		elif nx == "" and Challenges.solved_count() >= Challenges.LIST.size():
			_line("🏆 You've solved every challenge!", 18, UI.ACCENT)
	if c.stars_got < 3:
		var ab := UI.button("⏮ Try for ⭐⭐⭐", UI.PANEL2, 16)
		ab.name = "MoreStars"
		ab.pressed.connect(func(): game.send({"cmd": "chal", "k": "again"}))
		row.add_child(ab)
	if game.mode != "client":
		var pb := UI.button("🧩 Pick", UI.PANEL2, 16)
		pb.pressed.connect(show_picker)
		row.add_child(pb)
	_card_box.add_child(row)


func _show_fail(c: Challenges) -> void:
	_clear_card()
	_line("🤔 Not quite!", 26, UI.ACCENT)
	_line(c.msg if c.msg != "" else "Change your contraption and try again.", 17)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	var ab := UI.button("⏮ Try again", UI.GOOD.darkened(0.2), 18)
	ab.name = "TryAgain"
	ab.pressed.connect(func(): game.send({"cmd": "chal", "k": "again"}))
	row.add_child(ab)
	var hb := UI.button("💡 Hint", UI.PANEL2, 16)
	hb.pressed.connect(func(): _tip_l.visible = true)
	row.add_child(hb)
	var xb := UI.button("✕", UI.PANEL2, 16, 44)
	xb.tooltip_text = "Keep watching"
	xb.pressed.connect(func(): card.visible = false)
	row.add_child(xb)
	_card_box.add_child(row)


## A "chal" fx: a word for you (say), or a win (the cheer).
func fx(a: Dictionary) -> void:
	match String(a.get("k", "")):
		"say":
			if int(a.get("pid", -1)) == game.my_pid() and hud:
				hud.toast(String(a.get("txt", "")))
		"won":
			Sfx.play("victory", null, 1.0)
			var cid := String(a.get("id", ""))
			var nx := Challenges.next_id(cid)
			if nx != "" and Challenges.unlocked(nx) and int(a.get("bw", 0)) == 0 and hud:
				var nd := Challenges.def(nx)
				hud.toast("🔓 New challenge: %s %s" % [nd.emoji, nd.name], 3.5)


# ------------------------------------------------------------ picking one
func show_picker() -> void:
	if game.mode == "client":
		hud.toast("The host picks the challenge.")
		return
	var v := hud._open_modal("🧩 Contraption Challenges", 680)
	picker(v, func(opts: Dictionary):
		hud.close_top()
		game.send({"cmd": "chal", "k": "pick", "id": String(opts.challenge)}))


## The "🧩 Challenges" pop-up's insides: every challenge, its stars (🔒 until
## it's open). `start` gets {challenge: id}.
static func picker(v: VBoxContainer, start: Callable) -> void:
	var sub := UI.label("Build a contraption with the parts you're given, press ▶ Go, and watch it work! Fewer parts and a quick finish earn more ⭐.", 16, UI.MUTED)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD
	sub.custom_minimum_size.x = 600
	v.add_child(sub)
	v.add_child(UI.label("⭐ %d / %d   ·   🧩 %d / %d solved" % [Challenges.star_total(), Challenges.LIST.size() * 3, Challenges.solved_count(), Challenges.LIST.size()], 17, UI.ACCENT))
	var g := GridContainer.new()
	g.name = "ChallengeGrid"
	g.columns = 4
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	v.add_child(g)
	for i in Challenges.LIST.size():
		var d: Dictionary = Challenges.LIST[i]
		var cid := String(d.id)
		var open := Challenges.unlocked(cid)
		var b := UI.button("", UI.PANEL2, 15, 150)
		b.name = "C_" + cid
		b.custom_minimum_size.y = 96
		if open:
			var bs := Challenges.best(cid)
			b.text = "%d. %s\n%s\n%s" % [i + 1, d.emoji, d.name, Challenges.star_text(bs) if bs > 0 else "new!"]
			b.tooltip_text = String(d.goal)
			UI.set_on(b, bs >= 3)
			b.pressed.connect(func(): start.call({"challenge": cid}))
		else:
			b.text = "%d. 🔒\n%s\n" % [i + 1, d.name]
			b.tooltip_text = "Solve another challenge to open this one"
			b.disabled = true
		g.add_child(b)
