class_name BuildCard
extends Card
## 🛠️ A Toy Box card for one of My Builds: its picture and name, ✏️ to give
## it a new name and 🗑 to throw it away (BuildsUI asks "sure?" first).
## Click it, then click the world, or drag it straight in, like any card.

var bid := ""              # its file (Blueprints)
var build_name := ""
var bp := {}


func _ready() -> void:
	super._ready()
	var area := Rect2(Vector2(6, 30), custom_minimum_size - Vector2(12, 30 + 26))     # (under ✏️ and 🗑, over its name)
	var tex := Blueprints.thumb(bid)
	if tex:
		var tr := TextureRect.new()
		tr.name = "Picture"
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.position = area.position
		tr.size = area.size
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tr)
	else:
		# (no picture: headless, or it couldn't take one) drawn from the build itself
		var g := BuildGhost.new()
		g.name = "Picture"
		g.modulate = Color.WHITE
		g.show_bp(bp)
		g.fit_in(area)
		add_child(g)
	var ren := _small("✏️", "Give it a new name", Vector2(2, 2))
	ren.name = "Rename"
	ren.pressed.connect(func(): hud.builds_ui.ask_rename(bid))
	var del := _small("🗑", "Throw it away", Vector2(custom_minimum_size.x - 30, 2))
	del.name = "Delete"
	del.pressed.connect(func(): hud.builds_ui.ask_delete(bid))


func _small(txt: String, tip: String, at: Vector2) -> Button:
	var b := UI.button(txt, UI.PANEL2.darkened(0.2), 12, 28)
	b.custom_minimum_size = Vector2(28, 26)
	b.tooltip_text = tip
	b.position = at
	add_child(b)
	return b


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var on := placing()
	var bg := UI.PANEL2.lightened(0.12) if _hover else UI.PANEL2
	if on:
		bg = Color("5a4a1a")
	draw_style_box(UI.box(bg, 14, 4 if on else 2, UI.ACCENT if _hover or on else Color("5ad6a0"), 0), r)
	var fs := 13
	var w := Art.font.get_string_size(build_name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if w > size.x - 8:
		fs = 11
		w = minf(size.x - 8, Art.font.get_string_size(build_name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	draw_string(Art.font, Vector2(maxf(4.0, (size.x - w) * 0.5), size.y - 10), build_name, HORIZONTAL_ALIGNMENT_LEFT, size.x - 8, fs, UI.ACCENT if on else UI.TEXT)
