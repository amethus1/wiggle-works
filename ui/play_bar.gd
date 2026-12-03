class_name PlayBar
extends PanelContainer
## 🎮 The bar just above the tool dock while you play a fighter: who you are,
## a live ❤️ health bar, the armor you wear (⛑️ 🦺 🛡️), how ready your weapon
## is (a meter that fills up again, 🔄 reloading, shots left), ⏹ Stop [Esc]
## and, knocked out with nobody left to jump to, 💖 Revive [R]. A friend
## playing one gets the same bar on their screen (their copy of the fighter,
## and the weapon's readiness from the snapshot: PlayAim.ready_state).
## When the screen is tight (🔍 a Big or Huge size, a narrow window) the name
## and the key hints go, like the top bar's words.
## 🪑 In a seat (a Wiggly too), it shows the ride and its keys, and ⏏️ Hop off.

var hud = null                 # HUD
var name_l: Label
var hp: Meter
var gear: Label
var weapon_l: Label
var ready_m: Meter
var stop_b: Button
var revive_b: Button
var ride_l: Label              # 🪑 the ride you're driving and its keys (Seats.hint)
var hop_b: Button              # ⏏️ Hop off
var _short := false
var _sig := ""

## A weapon's picture (by toy id), and for beasts and bare hands.
const ICONS := {"sword": "🗡️", "katana": "🗡️", "axe": "🪓", "spear": "🔱", "hammer": "🔨", "club": "🏏",
	"laser_sword": "⚔️", "pistol": "🔫", "rifle": "🔫", "shotgun": "🔫", "mg": "🔫", "sniper": "🎯",
	"laser_gun": "🔫", "bazooka": "🚀", "bow": "🏹", "flamethrower": "🔥", "grenades": "💣"}


## A rounded bar that fills up (`frac`) in `col`, with `text` on it.
class Meter extends Control:
	var frac := 1.0
	var col := Color.WHITE
	var text := ""

	func set_to(f: float, c: Color, t: String) -> void:
		if is_equal_approx(f, frac) and c == col and t == text:
			return
		frac = f
		col = c
		text = t
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_style_box(UI.box(Color(0.06, 0.05, 0.14, 0.9), int(size.y * 0.5), 2, Color(1, 1, 1, 0.18), 0), r)
		var w := (size.x - 4.0) * clampf(frac, 0.0, 1.0)
		if w > 1.0:
			draw_style_box(UI.box(col, int((size.y - 4.0) * 0.5), 0, col, 0), Rect2(Vector2(2, 2), Vector2(maxf(w, size.y - 4.0), size.y - 4.0)))
		if text != "":
			var fnt := get_theme_default_font()
			var fs := int(size.y * 0.62)
			var ts := fnt.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
			var at := Vector2((size.x - ts.x) * 0.5, (size.y + fnt.get_ascent(fs) - fnt.get_descent(fs)) * 0.5)
			draw_string_outline(fnt, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0.05, 0.04, 0.12, 0.9))
			draw_string(fnt, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)


func _init() -> void:
	name = "PlayBar"
	add_theme_stylebox_override("panel", UI.box(UI.PANEL, 16, 2, UI.LINE, 10))
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	visible = false
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	name_l = UI.label("", 16, UI.ACCENT)
	name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(name_l)
	hp = Meter.new()
	hp.name = "HP"
	hp.custom_minimum_size = Vector2(150, 26)
	hp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hp.tooltip_text = "Health"
	row.add_child(hp)
	gear = UI.label("", 18)
	gear.name = "Gear"
	gear.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	gear.tooltip_text = "Armor: ⛑️ helmet, 🦺 vest, 🛡️ shield"
	gear.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(gear)
	weapon_l = UI.label("", 18)
	weapon_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(weapon_l)
	ready_m = Meter.new()
	ready_m.name = "Ready"
	ready_m.custom_minimum_size = Vector2(84, 20)
	ready_m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ready_m.tooltip_text = "Your weapon: full means ready to go again"
	row.add_child(ready_m)
	stop_b = UI.button("⏹ Stop  Esc", UI.BAD.darkened(0.2), 15)
	stop_b.name = "Stop"
	stop_b.tooltip_text = "Stop playing [Esc]"
	stop_b.pressed.connect(func(): if hud and hud.game: hud.game.stop_playing())
	row.add_child(stop_b)
	revive_b = UI.button("💖 Revive  R", UI.GOOD.darkened(0.25), 15)
	revive_b.name = "Revive"
	revive_b.tooltip_text = "Get back up [R]"
	revive_b.visible = false
	revive_b.pressed.connect(func(): if hud and hud.game: hud.game.revive_played())
	row.add_child(revive_b)
	ride_l = UI.label("", 15, UI.ACCENT)
	ride_l.name = "Ride"
	ride_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ride_l.visible = false
	row.add_child(ride_l)
	hop_b = UI.button("⏏️ Hop off", UI.PANEL2, 15)
	hop_b.name = "HopOff"
	hop_b.tooltip_text = "Get out of the seat"
	hop_b.visible = false
	hop_b.pressed.connect(func(): if hud and hud.game and hud.game.playing_uid >= 0: hud.game.send({"cmd": "seat", "k": "off", "uid": hud.game.playing_uid}))
	row.add_child(hop_b)


## Every frame (HUD._process): shown and up to date while you play a
## fighter, hidden (and nothing else to do) otherwise.
func refresh() -> void:
	var g = hud.game if hud else null
	var f = g.played_fighter() if g else null
	# 🪑 the ride you're driving (a Wiggly in a seat gets the bar too)
	var ride: String = Seats.hint(g.world, g.playing_uid) if g and g.playing_uid >= 0 else ""
	if not (f is Fighter):
		var wg = g.world.things.get(g.playing_uid) if ride != "" else null
		if wg is Wiggly:
			_wiggly(wg, ride)
			return
		if visible:
			visible = false
			_sig = ""
		return
	if not visible:
		visible = true
		fit.call_deferred()
	var up: bool = f.alive()
	# who, and their armor (only changes now and then)
	var sig := "%s|%s|%s|%s|%s|%s|%s" % [f.display_name(), f.helmet, f.body_armor, f.shield, f.weapon_id, up, ride]
	if sig != _sig:
		_sig = sig
		hp.visible = true
		ready_m.visible = true
		weapon_l.visible = true
		ride_l.text = ride
		ride_l.visible = ride != ""
		hop_b.visible = ride != ""
		name_l.text = "🎮 " + f.display_name()
		var gl := ""
		if f.helmet in Fighter.METAL_HELMETS:
			gl += "⛑️"
		if f.body_armor:
			gl += "🦺"
		if f.shield:
			gl += "🛡️"
		gear.text = gl
		gear.visible = gl != ""
		weapon_l.text = _icon(f)
		revive_b.visible = not up
		fit.call_deferred()
	# ❤️ health
	var k := clampf(f.hp / maxf(1.0, f.max_hp), 0.0, 1.0)
	if up:
		var hc := Color("ff6b6b").lerp(Color("ffcf4a"), clampf(k * 2.0, 0.0, 1.0)) if k < 0.5 else Color("ffcf4a").lerp(Color("5ad66a"), (k - 0.5) * 2.0)
		hp.set_to(k, hc, "❤️ %d" % ceili(f.hp))
	else:
		hp.set_to(0.0, Color.GRAY, "💫 Knocked out")
	# how ready the weapon is
	var rs := PlayAim.ready_state(f)
	var ammo := int(rs[2])
	if not up:
		ready_m.set_to(0.0, Color.GRAY, "")
	elif float(rs[1]) > 0.0:
		ready_m.set_to(1.0 - float(rs[1]), Color(1.0, 0.6, 0.2), "🔄")
	else:
		var left := float(rs[0])
		ready_m.set_to(1.0 - left, Color("ffcf4a") if left > 0.0 else Color("5ad66a"), str(ammo) if ammo >= 0 else ("" if left > 0.0 else "Ready!"))


## 🪑 A Wiggly you play, in a seat: its name, the ride and ⏏️ Hop off.
func _wiggly(wg: Wiggly, ride: String) -> void:
	if not visible:
		visible = true
		fit.call_deferred()
	var sig := "w|%s|%s" % [wg.display_name(), ride]
	if sig == _sig:
		return
	_sig = sig
	name_l.text = "🎮 " + wg.display_name()
	hp.visible = false
	gear.visible = false
	weapon_l.visible = false
	ready_m.visible = false
	revive_b.visible = false
	ride_l.text = ride
	ride_l.visible = true
	hop_b.visible = true
	fit.call_deferred()


func _icon(f: Fighter) -> String:
	if f.beast:
		return {"stomp": "🦶", "tail": "🦖", "charge": "💨"}.get(String(f.def.get("attack", "bite")), "🦷")
	if f.weapon_id == "":
		return "👊"
	return String(ICONS.get(f.weapon_id, "⚔️"))


## Drops the name and the key hints when the bar wouldn't fit on the screen.
func fit() -> void:
	if not is_inside_tree() or hud == null or hud.root == null:
		return
	var room: float = hud.root.size.x - 24.0
	for short in [false, true]:
		_short = short
		name_l.visible = not short
		stop_b.text = "⏹ Stop" if short else "⏹ Stop  Esc"
		ride_l.text = ride_l.text.get_slice("  ", 0) if short else Seats.hint(hud.game.world, hud.game.playing_uid) if hud.game else ride_l.text
		revive_b.text = "💖 Revive" if short else "💖 Revive  R"
		hp.custom_minimum_size.x = 120.0 if short else 150.0
		if get_combined_minimum_size().x <= room:
			return
