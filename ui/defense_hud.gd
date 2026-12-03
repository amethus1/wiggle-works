class_name DefenseHud
extends Control
## 🌊 Trap Defense on the screen (see Defense): the wave, the 🪙 coins and the
## 🏰 flag's health top left, the 🛒 Shop under them, and the cards: "🏳️ Flag
## down!" with 🔄 Try again, and "🏰 10 waves held!". Also the title screen's
## pick-a-world pop-up (picker).
##
## It's there in every 2D game, and wakes up when the world has a Defense
## run in it (yours, or the host's on a friend's screen). While it's awake
## the playground buttons that don't belong in a run are hidden.

const HIDE_TOP := ["toybox", "worlds", "magic", "fight", "rematch", "detonate", "undo", "clear", "saves"]
const HIDE_TOOLS := ["platform", "wand", "resize"]

var hud: HUD = null
var game: Game = null
var panel: PanelContainer
var shop: PanelContainer
var card: PanelContainer
var _card_box: VBoxContainer
var _wave_l: Label
var _coins_l: Label
var _flag_bar: ProgressBar
var _flag_l: Label
var _status_l: Label
var _shop_btn: Button
var _go_btn: Button
var _items := {}               # shop id -> Button
var _on := false
var _sig := ""
var _coins_shown := -1


func _ready() -> void:
	name = "Defense"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_panel()
	_build_shop()
	_build_card()
	visible = false


func defense() -> Defense:
	return Defense.of(game.world) if game and game.world else null


## Is a run on (here, or the host's)?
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
	panel.custom_minimum_size = Vector2(300, 0)
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	panel.add_child(v)
	_wave_l = UI.title("🌊 Get ready!", 22)
	v.add_child(_wave_l)
	_coins_l = UI.label("🪙 0", 22, UI.ACCENT)
	_coins_l.name = "Coins"
	v.add_child(_coins_l)
	var fr := HBoxContainer.new()
	fr.add_theme_constant_override("separation", 6)
	fr.add_child(UI.label("🏰", 20))
	_flag_bar = ProgressBar.new()
	_flag_bar.custom_minimum_size = Vector2(150, 16)
	_flag_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_flag_bar.show_percentage = false
	_flag_bar.add_theme_stylebox_override("background", UI.box(UI.LINE, 7, 0, UI.LINE, 0))
	_flag_bar.add_theme_stylebox_override("fill", UI.box(UI.GOOD, 7, 0, UI.LINE, 0))
	fr.add_child(_flag_bar)
	_flag_l = UI.label("", 15, UI.MUTED)
	fr.add_child(_flag_l)
	v.add_child(fr)
	_status_l = UI.label("", 16)
	_status_l.autowrap_mode = TextServer.AUTOWRAP_WORD
	_status_l.custom_minimum_size.x = 280
	v.add_child(_status_l)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_shop_btn = UI.button("🛒 Shop", UI.ACCENT.darkened(0.45), 18)
	_shop_btn.tooltip_text = "Buy walls, traps, defenders and Wiggly helpers [Tab]"
	_shop_btn.pressed.connect(func(): toggle_shop())
	row.add_child(_shop_btn)
	_go_btn = UI.button("▶ Go!", UI.GOOD.darkened(0.2), 18)
	_go_btn.tooltip_text = "Start the next wave now"
	_go_btn.pressed.connect(func(): game.send({"cmd": "defense", "k": "go"}))
	row.add_child(_go_btn)
	v.add_child(row)


func _build_shop() -> void:
	shop = PanelContainer.new()
	shop.name = "Shop"
	shop.add_theme_stylebox_override("panel", UI.box(UI.PANEL, 14, 2, UI.ACCENT.darkened(0.3), 10))
	shop.set_anchors_preset(Control.PRESET_RIGHT_WIDE)    # (the castle and your side are on the left)
	shop.offset_left = -310
	shop.offset_right = -10
	shop.offset_top = 66
	shop.offset_bottom = -104
	shop.visible = false
	add_child(shop)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	shop.add_child(sc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	var hint := UI.label("Pick one, then click on your side to put it down.", 13, UI.MUTED)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD
	hint.custom_minimum_size.x = 270
	v.add_child(hint)
	for sec: Array in Defense.SECTIONS:
		v.add_child(UI.label(String(sec[1]), 16, UI.ACCENT))
		var g := GridContainer.new()
		g.columns = 2
		g.add_theme_constant_override("h_separation", 4)
		g.add_theme_constant_override("v_separation", 4)
		v.add_child(g)
		for it: Dictionary in Defense.SHOP:
			if it.sec != sec[0]:
				continue
			var b := UI.button("%s %s\n%d🪙" % [it.emoji, it.name, int(it.cost)], UI.PANEL2, 13, 132)
			b.name = "Buy_" + String(it.id)
			b.tooltip_text = String(it.tip)
			var id := String(it.id)
			b.pressed.connect(func(): pick(id))
			g.add_child(b)
			_items[id] = b


func _build_card() -> void:
	card = PanelContainer.new()
	card.name = "DefenseCard"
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


# ------------------------------------------------------------ the shop
func toggle_shop(force: Variant = null) -> void:
	var show: bool = (not shop.visible) if force == null else bool(force)
	shop.visible = show and _on
	UI.set_on(_shop_btn, shop.visible)
	if shop.visible:
		_refresh_shop()


func close_shop() -> bool:
	if game and game.placing.begins_with("dfs:"):
		game.placing = ""
		hud.refresh_tools()
		_refresh_shop()
		return true
	if shop.visible:
		toggle_shop(false)
		return true
	return false


## Picked `id` in the shop: its ghost follows the mouse until you click.
func pick(id: String) -> void:
	if game.placing == "dfs:" + id:
		game.placing = ""
	else:
		game.placing = "dfs:" + id
		game.tool = "grab"
		var it := Defense.item(id)
		hud.toast("%s %s: click on your side to put it down (Shift: more than one)." % [it.emoji, it.name] if id != "upgrade"
			else "⬆️ Click a wall or ledge you bought to make it stronger.")
	hud.refresh_tools()
	_refresh_shop()


func _refresh_shop() -> void:
	var d := defense()
	if d == null:
		return
	for id: String in _items:
		var b: Button = _items[id]
		var cost := d.price(id)
		b.disabled = cost < 0 or d.coins < cost or d.phase == "lost"
		UI.set_on(b, game.placing == "dfs:" + id)


# ------------------------------------------------------------ each frame
func _process(_dt: float) -> void:
	if game == null or hud == null:
		return
	var d := defense()
	var want := d != null and d.on
	if want != _on:
		_switch(want)
	if not _on:
		return
	_update(d)


## A run started (or ended): the playground buttons that don't belong go.
func _switch(on: bool) -> void:
	_on = on
	visible = on
	for id: String in HIDE_TOP:
		var b: Button = hud.top_buttons.get(id)
		if b:
			b.visible = not on if id != "rematch" else false
	for id: String in HIDE_TOOLS:
		var b: Button = hud.tool_buttons.get(id)
		if b:
			b.visible = not on
	if on:
		for k in ["toybox", "worlds", "magic"]:
			if hud.drawers.has(k) and hud.drawers[k].visible:
				hud.toggle_drawer(k, false)
		if game.tool in HIDE_TOOLS:
			game.set_tool("grab")
		toggle_shop(true)
	else:
		shop.visible = false
		card.visible = false
	_tidy_pills()
	hud._fit_top()


## A top-bar group whose buttons are all hidden (🧸 🌍 ✨) goes too.
func _tidy_pills() -> void:
	for id: String in HIDE_TOP:
		var b: Button = hud.top_buttons.get(id)
		if b == null or not (b.get_parent() is HBoxContainer) or not (b.get_parent().get_parent() is PanelContainer):
			continue
		var box := b.get_parent() as HBoxContainer
		var any := false
		for c in box.get_children():
			any = any or (c as Control).visible
		(box.get_parent() as PanelContainer).visible = any


func _update(d: Defense) -> void:
	var host := game.mode != "client"
	var cap := Defense.wave_size(d.wave, d.diff) if d.wave > 0 else 0
	var sig := "%s|%d|%d|%d|%d|%d|%d|%d|%s|%s" % [d.phase, d.wave, d.coins, int(d.flag_hp), int(d.flag_max), int(ceilf(d.t_left)), d.left, d.best, d.boss, game.placing]
	if sig == _sig:
		return
	_sig = sig
	match d.phase:
		"build":
			_wave_l.text = "🌊 Get ready!"
			_status_l.text = "🏗️ Build your defense! Wave 1 in %ds" % int(ceilf(d.t_left))
		"break":
			_wave_l.text = "🌊 Wave %d held! 🎉" % d.wave
			_status_l.text = "☕ Break: wave %d in %ds" % [d.wave + 1, int(ceilf(d.t_left))]
		"wave":
			_wave_l.text = ("👑 Wave %d" if d.boss != "" else "🌊 Wave %d") % d.wave
			_status_l.text = "⚔️ %d enem%s left%s" % [d.left, "y" if d.left == 1 else "ies", "  (of %d)" % cap if cap > 0 else ""]
		"lost":
			_wave_l.text = "🏳️ Flag down!"
			_status_l.text = "You held %d wave%s." % [d.held, "" if d.held == 1 else "s"]
	if d.best > 0 and d.phase != "lost":
		_status_l.text += "\n🏅 Best here: %d" % d.best
	_coins_l.text = "🪙 %d coin%s" % [d.coins, "" if d.coins == 1 else "s"]
	if _coins_shown >= 0 and d.coins > _coins_shown:
		_pop(_coins_l)
	_coins_shown = d.coins
	_flag_bar.max_value = maxf(1.0, d.flag_max)
	_flag_bar.value = clampf(d.flag_hp, 0.0, d.flag_max)
	var share := d.flag_hp / maxf(1.0, d.flag_max)
	var col := UI.GOOD if share > 0.5 else (UI.ACCENT if share > 0.25 else UI.BAD)
	_flag_bar.add_theme_stylebox_override("fill", UI.box(col, 7, 0, UI.LINE, 0))
	_flag_l.text = "%d" % int(ceilf(maxf(0.0, d.flag_hp)))
	_go_btn.visible = host and (d.phase == "build" or d.phase == "break")
	_go_btn.text = "▶ Go!" if d.phase == "break" else "▶ Start!"
	if shop.visible:
		_refresh_shop()


func _pop(c: Control) -> void:
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2(1.2, 1.2)
	var tw := c.create_tween()
	tw.tween_property(c, "scale", Vector2.ONE, 0.2)


# ------------------------------------------------------------ events
## The run's effect events ("dfs": Defense), here and on a friend's screen.
func fx(name: String, args: Dictionary) -> void:
	if name != "dfs" or game == null:
		return
	var p: Vector2 = args.get("p", Vector2.ZERO)
	var top := game.effects.view_rect.get_center() + Vector2(0, -game.effects.view_rect.size.y * 0.25)
	match String(args.get("k", "")):
		"wave":
			card.visible = false
			if not game.placing.begins_with("dfs:"):
				toggle_shop(false)      # (out of the way of who's coming: 🛒 brings it back)
			var n := int(args.get("n", 1))
			var b := String(args.get("boss", ""))
			game.effects.pop(top, "🌊 Wave %d!" % n, Color("74b9ff"), 60)
			if b != "":
				game.effects.pop(top + Vector2(0, 90), String(args.get("name", "")), Color("ff6b6b"), 44)
				Sfx.play("alarm", null, 0.6)
			elif hud:
				hud.toast(String(args.get("name", "")), 3.0)
			Sfx.play("battle_start", null, 0.8)
		"won":
			var n := int(args.get("n", 1))
			toggle_shop(true)
			if game.mode == "client" and n >= 10:
				Settings.award(Defense.STICKER)
			game.effects.pop(top, "🎉 Wave %d held! +%d🪙" % [n, int(args.get("bonus", 0))], Color("ffd43b"), 52)
			Sfx.play("victory", null, 0.7)
			if game.mode == "client":
				var d := defense()
				if d:
					Defense.save_best(d.world_id, d.diff, n)
			if n == 10:
				_show_ten()
			elif bool(args.get("new", false)) and n > 1 and hud:
				hud.toast("🏅 New best for this world: %d waves!" % n, 3.0)
		"lost":
			toggle_shop(false)
			Sfx.play("defeat", null, 0.9)
			game.effects.pop(top, "🏳️ FLAG DOWN!", Color("ff6b6b"), 60)
			_show_lost(args)
		"reset":
			card.visible = false
			toggle_shop(true)
			_sig = ""
			_coins_shown = -1
		"coin":
			game.effects.pop(p, "+%d🪙" % int(args.get("n", 1)), Color("ffd43b"), 26)
			Sfx.play("ding", p, 0.35, 1.3)
		"buy":
			game.effects.pop(p, "-%d🪙" % int(args.get("cost", 0)), Color("ffcf4a"), 22)
			Sfx.play("click", p, 0.5)
		"refund":
			if int(args.get("pid", -1)) == game.my_pid() and hud:
				hud.toast("🪙 %d coins back!" % int(args.get("n", 0)), 2.0)
			Sfx.play("ding", null, 0.4, 0.9)
		"hit":
			Sfx.play("crumble", p, 0.5, 1.3)
			game.effects.burst(p, 6, Vector2(40, 140), Vector2(0.3, 0.6), Vector2(4, 8), Color(0.75, 0.75, 0.8), "soft", 0.4)
		"boss":
			Sfx.play("roar", p, 0.8, 0.8)
		"say":
			var who := int(args.get("pid", -1))
			if (who == -1 or who == game.my_pid()) and hud:
				hud.toast(String(args.get("txt", "")), 2.6)


func _clear_card() -> void:
	for c in _card_box.get_children():
		_card_box.remove_child(c)
		c.queue_free()


func _card_line(txt: String, size := 18, col := UI.TEXT) -> void:
	var l := UI.label(txt, size, col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_box.add_child(l)


func _show_card(dy := 0.0) -> void:
	card.visible = true
	card.reset_size()
	card.position = (size - card.size) * 0.5 + Vector2(0, dy)
	card.pivot_offset = card.get_combined_minimum_size() * 0.5
	card.scale = Vector2(0.4, 0.4)
	var tw := card.create_tween()
	tw.tween_property(card, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## 🏳️ The flag fell: how far you got, and a friendly try again.
func _show_lost(a: Dictionary) -> void:
	_clear_card()
	var h := int(a.get("held", 0))
	var head := UI.title("🏳️ Flag down!", 30)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_box.add_child(head)
	_card_line("You held %d wave%s. %s" % [h, "" if h == 1 else "s", "Great fighting!" if h >= 3 else "Nice try!"], 20)
	var ko := int(a.get("kos", 0))
	var got := int(a.get("earned", 0))
	_card_line("💥 %d enem%s knocked out    🪙 %d coin%s earned" % [ko, "y" if ko == 1 else "ies", got, "" if got == 1 else "s"], 16, UI.MUTED)
	_card_line("🏅 Best here: %d wave%s" % [int(a.get("best", 0)), "" if int(a.get("best", 0)) == 1 else "s"], 17, UI.ACCENT)
	_card_line("Tip: walls slow them down, traps knock them out!", 14, UI.MUTED)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	if game.mode != "client":
		var again := UI.button("🔄 Try again", UI.GOOD.darkened(0.15), 22)
		again.name = "Again"
		again.pressed.connect(func(): game.send({"cmd": "defense", "k": "again"}))
		row.add_child(again)
	else:
		row.add_child(UI.label("Waiting for the host to try again...", 15, UI.MUTED))
	var menu := UI.button("🏠 Menu", UI.PANEL2, 20)
	menu.pressed.connect(func(): game.leave())
	row.add_child(menu)
	_card_box.add_child(row)
	_show_card()


## 🏰 Ten waves held: a winner's card (and the sticker), then keep going.
func _show_ten() -> void:
	_clear_card()
	var head := UI.title("🏰 10 waves held!", 30)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_box.add_child(head)
	_card_line("Your fort is a real fortress. You're a Fort Hero!", 18)
	_card_line("How far can you go?", 16, UI.MUTED)
	var go := UI.button("▶ Keep going", UI.GOOD.darkened(0.15), 22)
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.pressed.connect(func(): card.visible = false)
	_card_box.add_child(go)
	_show_card(150.0)     # (under the 📒 New sticker! pop-up)
	Sfx.play("cheer", null, 0.8)


# ------------------------------------------------------------ the title screen
## The "🌊 Trap Defense" pop-up's insides: pick a world (with your best wave
## there) and Easy or Normal, then ▶ Start. `start` gets {world, defense}.
static func picker(v: VBoxContainer, start: Callable) -> void:
	var sub := UI.label("Protect your 🏰 castle flag from waves of enemies! Earn 🪙 coins and buy walls, traps and defenders.", 16, UI.MUTED)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD
	sub.custom_minimum_size.x = 560
	v.add_child(sub)
	var pick := {"world": Defense.WORLDS[0], "diff": "normal"}
	var worlds := HBoxContainer.new()
	worlds.name = "DefenseWorlds"
	worlds.alignment = BoxContainer.ALIGNMENT_CENTER
	worlds.add_theme_constant_override("separation", 8)
	v.add_child(worlds)
	var diffs := HBoxContainer.new()
	diffs.alignment = BoxContainer.ALIGNMENT_CENTER
	diffs.add_theme_constant_override("separation", 8)
	var refresh := func() -> void:
		for b: Button in worlds.get_children():
			var wid := String(b.get_meta("w"))
			var wd: Dictionary = Catalog.world_def(wid)
			var bw := Defense.best_for(wid, String(pick.diff))
			b.text = "%s\n%s\n%s" % [wd.emoji, wd.name, ("🏅 %d" % bw) if bw > 0 else "—"]
			UI.set_on(b, wid == pick.world)
		for b: Button in diffs.get_children():
			UI.set_on(b, String(b.get_meta("d")) == pick.diff)
	for wid: String in Defense.WORLDS:
		var wd: Dictionary = Catalog.world_def(wid)
		var b := UI.button(String(wd.emoji), UI.PANEL2, 15, 104)
		b.name = "W_" + wid
		b.set_meta("w", wid)
		b.tooltip_text = String(wd.name)
		b.pressed.connect(func():
			pick.world = wid
			refresh.call())
		worlds.add_child(b)
	for dk: String in ["easy", "normal"]:
		var b := UI.button(String(Defense.DIFF[dk].name), UI.PANEL2, 18, 150)
		b.name = "D_" + dk
		b.set_meta("d", dk)
		b.pressed.connect(func():
			pick.diff = dk
			refresh.call())
		diffs.add_child(b)
	v.add_child(diffs)
	var go := UI.button("▶  Start!", UI.GOOD.darkened(0.15), 26, 240)
	go.name = "StartDefense"
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.pressed.connect(func(): start.call({"world": String(pick.world), "defense": String(pick.diff)}))
	v.add_child(go)
	var st := Settings.stickers.has(Defense.STICKER)
	v.add_child(UI.label("🏰 Hold 10 waves for the Fort Hero sticker!" if not st else "🏰 You're a Fort Hero!", 14, UI.ACCENT))
	refresh.call()
