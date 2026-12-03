class_name BuildGhost
extends Node2D
## 📦 A whole build (Blueprints), see-through and true to size: the ghost that
## follows the mouse while you put a build down (or drag a box-picked group),
## and the picture on a 🛠️ My Builds card. Its position is the build's foot.
## Each toy is drawn by a little node of its own (so it can be turned), from a
## toy made just for drawing, never put in the playground.

const LINK_COLORS := {"glue": Color("fdcb6e"), "hinge": Color("dfe6e9"), "rope": Color("c8914f"), "spring": Color("74b9ff"), "wire": Color("5ad66a")}

var bp := {}
var _toys: Array = []          # the drawing-only toys (freed with the ghost)


## A toy (or part) of the build, turned the way it is.
class Piece extends Node2D:
	var toy: Toy = null

	func _draw() -> void:
		Art.draw_toy(self, toy)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A fighter of the build (in its team's colours).
class FighterPiece extends Node2D:
	var type := ""
	var team := ""
	var paint := Color(0, 0, 0, 0)
	var k := 1.0
	var facing := 1.0

	func _draw() -> void:
		Preview._draw_fighter(self, type, Vector2.ZERO, k, 1.0, team, paint, facing)


## A Wiggly of the build.
class WigglyPiece extends Node2D:
	var kind := ""
	var r := Wiggly.BASE_R

	func _draw() -> void:
		Art.draw_wiggly_icon(self, kind, Vector2.ZERO, r)


## The glue, hinges, ropes, springs and wires between them.
class Lines extends Node2D:
	var lines: Array = []      # [kind, from, to]

	func _draw() -> void:
		for l: Array in lines:
			var col: Color = BuildGhost.LINK_COLORS.get(String(l[0]), Color.WHITE)
			var a: Vector2 = l[1]
			var b: Vector2 = l[2]
			if a.distance_to(b) < 4.0:
				draw_circle(a, 5.0, col, true, -1.0, true)
			else:
				draw_line(a, b, col, 3.0, true)
				draw_circle(a, 3.5, col, true, -1.0, true)
				draw_circle(b, 3.5, col, true, -1.0, true)


func _init() -> void:
	modulate = Color(1, 1, 1, 0.55)
	z_index = 2


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_free_toys()


func _free_toys() -> void:
	for t in _toys:
		if is_instance_valid(t):
			(t as Node).free()
	_toys.clear()


## Shows build `b`. `team`: what its fighters' team will be ("" keeps theirs: see Blueprints.team_for).
func show_bp(b: Dictionary, team := "") -> void:
	bp = b
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_free_toys()
	var at := {}          # the build's own numbers -> [where, turned, toy or null]
	var points := {}      # a Wiggly's outline (for links on it)
	var held := {}        # (a weapon in a fighter's hands is drawn with them)
	for e in b.get("fighters", []):
		held[int(e.get("weapon", 0))] = true
	for e in b.get("toys", []):
		if held.has(int(e.uid)):
			at[int(e.uid)] = [Vector2(float(e.x), float(e.y)), float(e.get("a", 0.0))]
			continue
		var t := Toy.new()
		t.setup(String(e.id), Builders.part_def(String(e.id), float(e.get("pr", 0.0))), Vector2.ZERO, 0.0, float(e.get("s", 1.0)))
		if String(e.get("paint", "")) != "":
			t.paint = Color(String(e.paint))
		t.letter = String(e.get("letter", t.letter))
		t.on = bool(e.get("on", false))
		t.nailed = bool(e.get("nail", false))
		if float(e.get("f", 1.0)) < 0.0:
			t.set_facing(-1.0)
		_toys.append(t)
		var p := Piece.new()
		p.toy = t
		p.position = Vector2(float(e.x), float(e.y))
		p.rotation = float(e.get("a", 0.0))
		add_child(p)
		at[int(e.uid)] = [p.position, p.rotation]
	for e in b.get("wigglies", []):
		var w := WigglyPiece.new()
		w.kind = String(e.kind)
		w.r = Wiggly.BASE_R * float(e.get("s", 1.0))
		w.position = Vector2(float(e.x), float(e.y))
		add_child(w)
		at[int(e.uid)] = [w.position, 0.0]
		var pp: Array = []
		for q in e.get("pts", []):
			pp.append(Vector2(float(q[0]), float(q[1])))
		points[int(e.uid)] = pp
	for e in b.get("fighters", []):
		var f := FighterPiece.new()
		f.type = String(e.type)
		f.team = team if team != "" else String(e.get("team", ""))
		if String(e.get("paint", "")) != "":
			f.paint = Color(String(e.paint))
		f.k = float(e.get("s", 1.0))
		f.facing = 1.0 if float(e.get("f", 1.0)) >= 0.0 else -1.0
		f.position = Vector2(float(e.x), float(e.y))
		add_child(f)
		at[int(e.uid)] = [f.position, 0.0]
	var ln := Lines.new()
	for e in b.get("links", []):
		var ends: Array = []
		for side in [["a", "ai", "la"], ["b", "bi", "lb"]]:
			var u := int(e.get(side[0], 0))
			var i := int(e.get(side[1], -1))
			var spot: Array = e.get(side[2], [0, 0])
			if not at.has(u):
				break
			var pp: Array = points.get(u, [])
			if i >= 0 and i < pp.size():
				ends.append(pp[i])
			else:
				ends.append((at[u][0] as Vector2) + Vector2(float(spot[0]), float(spot[1])).rotated(float(at[u][1])))
		if ends.size() == 2:
			ln.lines.append([String(e.k), ends[0], ends[1]])
	add_child(ln)


## The room it takes, from its foot (its "box", or worked out from where things are).
func box() -> Rect2:
	var b: Array = bp.get("box", [])
	if b.size() == 4:
		return Rect2(Vector2(float(b[0]), float(b[1])), Vector2(float(b[2]) - float(b[0]), float(b[3]) - float(b[1])))
	var r := Rect2()
	for c in get_children():
		r = r.expand((c as Node2D).position) if r.has_area() else Rect2((c as Node2D).position, Vector2.ONE)
	return r.grow(30.0)


## Scales and places it so the whole build fits in `area` (a card's picture).
func fit_in(area: Rect2) -> void:
	var r := box()
	var k := minf(area.size.x / maxf(1.0, r.size.x), area.size.y / maxf(1.0, r.size.y))
	k = minf(k, 1.2)
	scale = Vector2(k, k)
	position = area.get_center() - r.get_center() * k
