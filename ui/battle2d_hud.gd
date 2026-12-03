class_name Battle2DHud
extends Control
## ⚔️ The 2D playground's fight widgets, over the HUD: the slim team
## tug-of-war bar under the top bar, the KO feed down the right ("🔌 Minefield
## ×3!"), the 🏆 winner card, the 📋 Play Checklist card on the left and the
## ⚡ Play Ideas pop-up. Friends over Wi-Fi see the same: the bar is worked out
## from their copy of the fighters, and the feed and card come from the host's
## effect events ("ko_feed", "fight_over"...: Game._on_fx → fx()).
##
## Nothing here runs every physics step: the bar looks at the fighters four
## times a second, and the rest only moves when something happens.

const TUG_EVERY := 0.25         # s between looks at who's standing
const TUG_W := 380.0
const FEED_MAX := 4             # lines in the KO feed at once
const FEED_LIFE := 3.2          # s a line stays (then it fades out)
const FEED_MERGE := 2.5         # s: the same thing again this soon is "×2!" on the same line
const CARD_DELAY := 1.1         # s after the fight ends (the big "TEAM WINS" first)

var hud: HUD = null
var game: Game = null
var tug: PanelContainer
var _tug_row: HBoxContainer
var _tug_parts := {}            # team -> [ColorRect, Label]
var _share := {}                # team -> its share of the strength (what the bar slides to)
var feed: VBoxContainer
var _lines: Array = []          # {key, n, txt, p (PanelContainer), l (Label), age}
var card: PanelContainer
var _card_box: VBoxContainer
var _card_info := {}
var _card_wait := -1.0
var chk: PanelContainer
var _chk_head: Button
var _chk_body: VBoxContainer
var _chk_sig := ""
var _t := 0.0


func _ready() -> void:
	name = "Battle2D"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)   # (the whole screen: it's in the tree already)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_tug()
	_build_feed()
	_build_card()
	_build_checklist()
	if game and game.checklist:
		game.checklist.changed.connect(refresh_checklist)
		game.checklist.ticked.connect(func(txt: String):
			if hud:
				hud.toast("✅ " + txt, 3.0)
			Sfx.play("ding", null, 0.8, 1.2))


# ------------------------------------------------------------ tug-of-war bar
func _build_tug() -> void:
	tug = PanelContainer.new()
	tug.name = "Tug"
	tug.add_theme_stylebox_override("panel", UI.box(UI.PANEL, 12, 2, UI.LINE, 4))
	tug.set_anchors_preset(Control.PRESET_CENTER_TOP)
	tug.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tug.offset_left = -TUG_W * 0.5
	tug.offset_right = TUG_W * 0.5
	tug.offset_top = 80
	tug.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tug.tooltip_text = "Each team's strength"
	tug.visible = false
	add_child(tug)
	_tug_row = HBoxContainer.new()
	_tug_row.add_theme_constant_override("separation", 2)
	_tug_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tug.add_child(_tug_row)


## Who's standing and how strong each side is (alive fighters' health).
## Plain numbers, so a friend's copy works it out the same way.
static func strength(w: World) -> Dictionary:
	var out := {}
	for f in w.fighters():
		if f.alive():
			var e: Array = out.get(f.team, [0, 0.0])
			e[0] = int(e[0]) + 1
			e[1] = float(e[1]) + maxf(f.hp, 1.0)
			out[f.team] = e
	return out


func _update_tug() -> void:
	var w := game.world
	var st := strength(w)
	var counts := {}
	for k in st:
		counts[k] = int(st[k][0])
	var show := w.battle_on and WorldBattle.fightable(counts)
	tug.visible = show
	if not show:
		_share.clear()
		return
	var total := 0.0
	for k in st:
		total += float(st[k][1])
	for tid: String in Catalog.TEAM_ORDER:
		var on := st.has(tid)
		if on and not _tug_parts.has(tid):
			var seg := ColorRect.new()
			seg.color = Catalog.team_color(tid)
			seg.custom_minimum_size = Vector2(4, 22)
			seg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			seg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var l := UI.label("", 14, Color.WHITE)
			l.add_theme_constant_override("outline_size", 5)
			l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.5))
			l.set_anchors_preset(Control.PRESET_FULL_RECT)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.clip_text = true
			seg.add_child(l)
			_tug_row.add_child(seg)
			_tug_parts[tid] = [seg, l]
			seg.size_flags_stretch_ratio = 0.01
		if _tug_parts.has(tid):
			var seg: ColorRect = _tug_parts[tid][0]
			var l: Label = _tug_parts[tid][1]
			seg.visible = on
			if on:
				_share[tid] = float(st[tid][1]) / maxf(total, 1.0)
				l.text = ("🐾%d" if tid == "wild" else "%d") % int(st[tid][0])
			else:
				_share.erase(tid)
	_order_tug()


## Keeps the bar's colours in team order (red, blue, green, yellow, wild).
func _order_tug() -> void:
	var i := 0
	for tid: String in Catalog.TEAM_ORDER:
		if _tug_parts.has(tid):
			_tug_row.move_child(_tug_parts[tid][0], i)
			i += 1


## (Every frame while it shows: slides each colour toward its share.)
func _slide_tug(dt: float) -> void:
	var k := clampf(dt * 6.0, 0.0, 1.0)
	for tid in _share:
		var seg: ColorRect = _tug_parts[tid][0]
		seg.size_flags_stretch_ratio = lerpf(seg.size_flags_stretch_ratio, maxf(float(_share[tid]), 0.01), k)


# ------------------------------------------------------------------ KO feed
func _build_feed() -> void:
	feed = VBoxContainer.new()
	feed.name = "Feed"
	feed.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	feed.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	feed.offset_left = -330
	feed.offset_right = -10
	feed.offset_top = 80
	feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	feed.add_theme_constant_override("separation", 4)
	add_child(feed)


## A knock-out for the feed: the same thing again soon after is "×2!", "×3!"
## on the same line.
func add_ko(key: String, txt: String, trap: bool) -> void:
	if not _lines.is_empty():
		var last: Dictionary = _lines.back()
		if last.key == key and float(last.age) < FEED_MERGE:
			last.n = int(last.n) + 1
			last.age = 0.0
			(last.l as Label).text = "%s ×%d!" % [txt, int(last.n)]
			(last.p as Control).modulate.a = 1.0
			_pop(last.p)
			return
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(UI.PANEL, 12, 2, UI.ACCENT if trap else UI.LINE, 8))
	p.size_flags_horizontal = Control.SIZE_SHRINK_END
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UI.label("%s KO!" % txt, 17, UI.ACCENT if trap else UI.TEXT)
	p.add_child(l)
	feed.add_child(p)
	_lines.append({"key": key, "n": 1, "txt": txt, "p": p, "l": l, "age": 0.0})
	while _lines.size() > FEED_MAX:
		var old: Dictionary = _lines.pop_front()
		(old.p as Node).queue_free()
	_pop(p)


func _pop(p: Control) -> void:
	p.pivot_offset = p.get_combined_minimum_size() * Vector2(1.0, 0.5)
	p.scale = Vector2(1.15, 1.15)
	var tw := p.create_tween()
	tw.tween_property(p, "scale", Vector2.ONE, 0.18)


func clear_feed() -> void:
	for e in _lines:
		(e.p as Node).queue_free()
	_lines.clear()


func _age_feed(dt: float) -> void:
	var i := 0
	while i < _lines.size():
		var e: Dictionary = _lines[i]
		e.age = float(e.age) + dt
		var left := FEED_LIFE + 0.5 - float(e.age)
		if left <= 0.0:
			(e.p as Node).queue_free()
			_lines.remove_at(i)
			continue
		(e.p as Control).modulate.a = clampf(left / 0.5, 0.0, 1.0)
		i += 1


# -------------------------------------------------------------- 🏆 the card
func _build_card() -> void:
	card = PanelContainer.new()
	card.name = "WinCard"
	card.add_theme_stylebox_override("panel", UI.box(UI.PANEL, 20, 3, UI.ACCENT, 16))
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	card.custom_minimum_size = Vector2(440, 0)
	card.visible = false
	add_child(card)
	_card_box = VBoxContainer.new()
	_card_box.add_theme_constant_override("separation", 8)
	card.add_child(_card_box)


static func time_text(secs: int) -> String:
	if secs < 60:
		return "%d second%s" % [secs, "" if secs == 1 else "s"]
	return "%d:%02d" % [secs / 60, secs % 60]


static func kos_text(n: int) -> String:
	return "%d knock-out%s" % [n, "" if n == 1 else "s"]


## Who won, as the card's big line.
static func win_text(win: String) -> String:
	if win == "":
		return "🤝 Nobody's left standing!"
	if win == "wild":
		return "🐾 The wild ones win!"
	return "🏆 %s Team wins!" % String(Catalog.TEAMS.get(win, {"name": win}).name)


## Fills in and shows the 🏆 card (`info`: WorldBattle.score).
func show_card(info: Dictionary) -> void:
	_card_info = info
	for c in _card_box.get_children():
		_card_box.remove_child(c)
		c.queue_free()
	var win := String(info.get("win", ""))
	var head := UI.title(win_text(win), 28)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if win != "" and win != "wild":
		head.add_theme_color_override("font_color", Catalog.team_color(win).lightened(0.35))
	_card_box.add_child(head)
	var mvp: Dictionary = info.get("mvp", {})
	if not mvp.is_empty():
		var ml := UI.label("⭐ MVP: %s, %s" % [WorldBattle.who_text(String(mvp.type), String(mvp.team)), kos_text(int(mvp.kos))], 18, UI.ACCENT)
		ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_card_box.add_child(ml)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 24)
	g.add_theme_constant_override("v_separation", 4)
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_card_box.add_child(g)
	for s in [["💫 Knock-outs", str(int(info.get("kos", 0)))], ["🔌 Trap KOs", str(int(info.get("trap", 0)))],
			["💥 Booms", str(int(info.get("booms", 0)))], ["⏱️ Time", time_text(int(info.get("secs", 0)))]]:
		g.add_child(UI.label(String(s[0]), 17, UI.MUTED))
		g.add_child(UI.label(String(s[1]), 17))
	var tg := GridContainer.new()
	tg.columns = 3
	tg.add_theme_constant_override("h_separation", 14)
	tg.add_theme_constant_override("v_separation", 6)
	tg.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_card_box.add_child(tg)
	for te: Dictionary in info.get("teams", []):
		var tid := String(te.team)
		var col := Catalog.team_color(tid)
		var won := win == tid
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", UI.box(col.darkened(0.15), 12, 3 if won else 2, Color.WHITE if won else col.lightened(0.3), 8))
		var nl := UI.label("%s%s%s" % ["🐾 " if tid == "wild" else "", String(Catalog.TEAMS.get(tid, {"name": tid}).name), "  🏆" if won else ""], 17, Color.WHITE)
		nl.add_theme_constant_override("outline_size", 5)
		nl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.4))
		nl.custom_minimum_size.x = 96
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pc.add_child(nl)
		tg.add_child(pc)
		var brought := int(te.brought)
		var left := int(te.left)
		var ll := UI.label("🧍 %d of %d left" % [left, brought] if brought >= left and brought > 0 else "🧍 %d left" % left, 17)
		ll.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tg.add_child(ll)
		var kl := UI.label("💥 " + kos_text(int(te.kos)), 17)
		kl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tg.add_child(kl)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	_card_box.add_child(row)
	if bool(info.get("rm", false)) and _may_change():
		var rb := UI.button("⏮ Rematch", Color("2f8f4e"), 22, 170)
		rb.name = "Rematch"
		rb.tooltip_text = "Put everything back the way it was when the fight started"
		rb.pressed.connect(func():
			hide_card()
			game.send({"cmd": "rematch"}))
		row.add_child(rb)
	var kb := UI.button("▶ Keep Playing", UI.PANEL2, 22, 170)
	kb.name = "Keep"
	kb.pressed.connect(hide_card)
	row.add_child(kb)
	card.visible = true
	card.reset_size()
	card.pivot_offset = card.get_combined_minimum_size() * 0.5
	card.scale = Vector2(0.6, 0.6)
	var tw := card.create_tween()
	tw.tween_property(card, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func hide_card() -> void:
	card.visible = false
	_card_wait = -1.0


## Can we change the playground? (A friend only if the host lets friends.)
func _may_change() -> bool:
	return game.mode != "client" or game.world.allow_world_actions


# ------------------------------------------------------ 📋 the Play Checklist
func _build_checklist() -> void:
	chk = PanelContainer.new()
	chk.name = "Checklist"
	chk.add_theme_stylebox_override("panel", UI.box(UI.PANEL, 14, 2, UI.LINE, 10))
	chk.set_anchors_preset(Control.PRESET_TOP_LEFT)
	chk.offset_left = 10
	chk.offset_top = 80
	chk.custom_minimum_size = Vector2(340, 0)
	chk.visible = false
	add_child(chk)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	chk.add_child(v)
	_chk_head = Button.new()
	_chk_head.flat = true
	_chk_head.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_chk_head.add_theme_font_size_override("font_size", 17)
	_chk_head.add_theme_color_override("font_color", UI.ACCENT)
	_chk_head.add_theme_color_override("font_hover_color", UI.ACCENT.lightened(0.3))
	_chk_head.tooltip_text = "Things to try in this world (click to fold it up)"
	_chk_head.pressed.connect(func():
		Checklist.set_folded(not Checklist.folded())
		refresh_checklist())
	v.add_child(_chk_head)
	_chk_body = VBoxContainer.new()
	_chk_body.add_theme_constant_override("separation", 2)
	v.add_child(_chk_body)


func refresh_checklist() -> void:
	_chk_sig = ""
	_layout_checklist()


func _layout_checklist() -> void:
	var w := game.world
	var on: bool = game.checklist != null and Checklist.LIST.has(w.world_id) and not hud.drawers.toybox.visible
	chk.visible = on
	if not on:
		return
	var its := Checklist.items(w.world_id)
	var n := Checklist.done_count(w.world_id)
	var shut := Checklist.folded()
	var sig := "%s:%d:%s" % [w.world_id, n, shut]
	for it in its:
		sig += "1" if it.done else "0"
	if sig == _chk_sig:
		return
	_chk_sig = sig
	var wname := w.world_id
	for d in Catalog.WORLDS:
		if d.id == w.world_id:
			wname = String(d.name)
	_chk_head.text = "📋 %s  %d/3  %s" % [wname, n, "▸" if shut else "▾"]
	for c in _chk_body.get_children():
		_chk_body.remove_child(c)
		c.queue_free()
	_chk_body.visible = not shut
	if shut:
		chk.reset_size()
		return
	for it in its:
		var l := UI.label(("✅ " if it.done else "⬜ ") + String(it.txt), 15, UI.GOOD if it.done else UI.TEXT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.custom_minimum_size.x = 318
		_chk_body.add_child(l)
	if n >= 3:
		var star := String(Checklist.STAR.get(w.world_id, "Star"))
		_chk_body.add_child(UI.label("🌟 All done! You got the %s." % star, 15, UI.ACCENT))
	chk.reset_size()


# ------------------------------------------------------------ ⚡ Play Ideas
## The ⚡ Play Ideas pop-up: ready-made scenes to load into this world.
func show_ideas() -> void:
	var v := hud._open_modal("⚡ Play Ideas", 760)
	hud.modal.set_meta("ideas", true)
	var locked := not _may_change()
	var sub := UI.label("🔒 Ask the host to let friends change things." if locked
		else "Pick one and it's set up right here. (↶ Undo brings your playground back.)", 15, UI.MUTED)
	v.add_child(sub)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size.y = clampf(get_viewport_rect().size.y - 260.0, 240.0, 600.0)
	v.add_child(sc)
	var g := GridContainer.new()
	g.name = "Ideas"
	g.columns = 2
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	sc.add_child(g)
	for d: Dictionary in Scenarios.IDEAS:
		var room := Scenarios.fits(game.world.world_id, String(d.id))
		var b := UI.button("", UI.PANEL2, 18)
		b.name = "Idea_" + String(d.id)
		b.custom_minimum_size = Vector2(350, 86)
		b.tooltip_text = String(d.desc)
		b.disabled = locked or not room
		var bv := VBoxContainer.new()
		bv.set_anchors_preset(Control.PRESET_FULL_RECT)
		bv.offset_left = 12
		bv.offset_right = -10
		bv.offset_top = 8
		bv.offset_bottom = -6
		bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bv.add_theme_constant_override("separation", 2)
		var nl := UI.label("%s %s%s" % [String(d.emoji), String(d.name), "  ⚔️" if d.get("fight", false) else ""], 19)
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bv.add_child(nl)
		var dl := UI.label(String(d.desc) if room else "🔍 Needs more room: try it in a bigger world!", 14, UI.MUTED)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD
		dl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bv.add_child(dl)
		b.add_child(bv)
		var id := String(d.id)
		b.pressed.connect(func(): pick_idea(id))
		g.add_child(b)


## Loads Play Idea `id` (through the game, so a friend's goes to the host).
func pick_idea(id: String) -> void:
	var d := Scenarios.idea_def(id)
	if d.is_empty() or not _may_change() or not Scenarios.fits(game.world.world_id, id):
		return
	hud.close_top()
	game.send({"cmd": "idea", "id": id})
	game.cam.fit(Scenarios.idea_view(game.world, id), game.get_viewport_rect().size)
	var tip := "Press ⚔️ when you're ready to fight!" if d.get("fight", false) else "Have fun!"
	hud.toast("%s %s! %s" % [String(d.emoji), String(d.name), tip], 3.5)


# ------------------------------------------------------------------- events
## The world's effect events (the host's, on a friend's copy).
func fx(name: String, args: Dictionary) -> void:
	match name:
		"fight_start":
			hide_card()
		"ko_feed":
			add_ko(String(args.get("key", "")), String(args.get("txt", "")), bool(args.get("trap", false)))
		"fight_over":
			_card_info = args
			_card_wait = CARD_DELAY
		"fight_reset":
			hide_card()
			clear_feed()
		"rematch":
			hide_card()
			clear_feed()
			if hud:
				hud.toast("⏮ Rematch! Everything's back. Press ⚔️ to fight again!", 3.5)
			Sfx.play("undo", null, 0.7, 0.8)


# --------------------------------------------------------------- each frame
func _process(dt: float) -> void:
	if game == null or hud == null:
		return
	_t += dt
	if _t >= TUG_EVERY:
		_t = 0.0
		_update_tug()
		_update_rematch_button()
		_layout_checklist()
	if tug.visible:
		_slide_tug(dt)
	if not _lines.is_empty():
		_age_feed(dt)
	if _card_wait > 0.0:
		_card_wait -= dt
		if _card_wait <= 0.0:
			_card_wait = -1.0
			show_card(_card_info)
	_layout(dt)


## Keeps out of the way of the drawers and the toasts.
func _layout(_dt: float) -> void:
	var right_open := false
	for id in hud.drawers:
		if id != "toybox" and (hud.drawers[id] as Control).visible:
			right_open = true
	var fr := -10.0 - (370.0 if right_open else 0.0)
	if feed.offset_right != fr:
		feed.offset_right = fr
		feed.offset_left = fr - 320.0
	var ty := 112.0 if tug.visible else 76.0
	if hud.toasts and hud.toasts.position.y != ty:
		hud.toasts.position.y = ty
	var c_on: bool = game.checklist != null and Checklist.LIST.has(game.world.world_id) and not hud.drawers.toybox.visible
	if chk.visible != c_on:
		_layout_checklist()


## The top bar's ⏮ Rematch: there while there's a fight to go back to.
func _update_rematch_button() -> void:
	var b: Button = hud.top_buttons.get("rematch")
	if b == null:
		return
	var want := WorldBattle.can_rematch(game.world) and _may_change()
	if b.visible != want:
		b.visible = want
		hud._fit_top()
