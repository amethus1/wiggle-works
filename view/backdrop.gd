class_name Backdrop
extends CanvasLayer
## The painted sky behind each world: gradient, sun or moon and stars,
## drifting clouds, and far-away scenery that moves slower than the camera.

var world: Node = null
var cam_pos := Vector2.ZERO
var cam_zoom := 1.0
# Four layers, back to front: the sky (and sun), the stars and moon, the far
# scenery, and the drifting clouds. The sky and most scenery only change when
# the camera moves (or the size, world or time of day does), so they're painted
# again only then; stars, clouds, waves and smoke move every frame.
var _sky: Control
var _stars: Control
var _far: Control
var _clouds: Control
var _painter: Control          # whichever layer is being painted (the helpers below draw on it)
var _static_key := []
const LIVE_SCENERY := ["sea", "factory", "volcano", "clouds"]   # scenery with moving parts
const CLOUDY := ["meadow", "candy", "frosty", "lagoon", "clouds"]
const NIGHT_FADE := 0.6        # seconds day and night take to fade into each other
var night_k := 0.0             # 0 day .. 1 night (a new world starts at its own, straight away)
var _night_world := ""


func _ready() -> void:
	layer = -10
	_sky = _layer(_paint_sky)
	_stars = _layer(_paint_stars)
	_far = _layer(_paint_far)
	_clouds = _layer(_paint_clouds)


func _layer(paint: Callable) -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(paint)
	add_child(c)
	return c


func _process(d: float) -> void:
	var id: String = world.world_id if world else "meadow"
	var night: bool = world.night if world else false
	# 🌙 day and night fade into each other (the world's tint too: World.set_night)
	var want := 1.0 if night else 0.0
	if id != _night_world:
		_night_world = id
		night_k = want
	elif night_k != want:
		night_k = move_toward(night_k, want, d / maxf(0.1, Engine.time_scale) / NIGHT_FADE)
	if world is World:
		(world as World).night_tint.color = Color.WHITE.lerp(World.NIGHT_TINT, smoothstep(0.0, 1.0, night_k))
	var key := [_sky.size, cam_pos, cam_zoom, id, snappedf(night_k, 0.04)]
	if key != _static_key:
		_static_key = key
		_sky.queue_redraw()
		_far.queue_redraw()
	elif String(Worlds.sky(id).layer) in LIVE_SCENERY:
		_far.queue_redraw()
	if night_k > 0.0 or id == "moon" or _stars.get_meta("drawn", false):
		_stars.queue_redraw()
	if id in CLOUDY or _clouds.get_meta("drawn", false):
		_clouds.queue_redraw()


func _paint_sky() -> void:
	_painter = _sky
	var sz := _painter.size
	var id: String = world.world_id if world else "meadow"
	var sky: Dictionary = Worlds.sky(id)
	var k := smoothstep(0.0, 1.0, night_k)
	var top: Color = sky.top
	var bottom: Color = sky.bottom
	if id == "toyroom":
		top = top.lerp(top.darkened(0.6), k)
		bottom = bottom.lerp(bottom.darkened(0.55), k)
	else:
		top = top.lerp(Worlds.NIGHT_SKY.top, k)
		bottom = bottom.lerp(Worlds.NIGHT_SKY.bottom, k)
	_painter.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(sz.x, 0), sz, Vector2(0, sz.y)]),
		PackedColorArray([top, top, bottom, bottom]))
	if k < 1.0 and id != "moon" and sky.get("sun", false):
		var sun := Vector2(sz.x * 0.82, sz.y * (0.16 + 0.1 * k))
		var a := 1.0 - k
		_painter.draw_circle(sun, 90.0, Color(1, 0.95, 0.6, 0.15 * a))
		_painter.draw_circle(sun, 64.0, Color(1, 0.95, 0.6, 0.25 * a))
		_painter.draw_circle(sun, 44.0, Color(1.4, 1.25, 0.7, a))


func _paint_stars() -> void:
	_painter = _stars
	var sz := _painter.size
	var id: String = world.world_id if world else "meadow"
	var k := 1.0 if id == "moon" else smoothstep(0.0, 1.0, night_k)
	_stars.set_meta("drawn", k > 0.0)
	if k <= 0.0:
		return
	var tm := Time.get_ticks_msec() / 1000.0
	var px := -cam_pos.x * 0.08
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 140:
		var p := Vector2(fposmod(rng.randf() * sz.x * 1.5 + px * 0.5, sz.x), rng.randf() * sz.y * 0.75)
		var tw := 0.5 + 0.5 * sin(tm * rng.randf_range(1.0, 3.0) + i)
		_painter.draw_circle(p, rng.randf_range(0.8, 2.2), Color(1.3, 1.3, 1.5, (0.4 + 0.6 * tw) * k))
	var moon := Vector2(sz.x * 0.78, sz.y * (0.28 - 0.1 * k))
	_painter.draw_circle(moon, 70.0, Color(1, 1, 0.9, 0.08 * k))
	_painter.draw_circle(moon, 42.0, Color(1.25, 1.22, 1.1, k))
	_painter.draw_circle(moon + Vector2(-12, -8), 8.0, Color(0.85, 0.85, 0.8, k))
	_painter.draw_circle(moon + Vector2(14, 12), 6.0, Color(0.85, 0.85, 0.8, k))


func _paint_clouds() -> void:
	_painter = _clouds
	var sz := _painter.size
	var id: String = world.world_id if world else "meadow"
	_clouds.set_meta("drawn", false)
	if not (id in CLOUDY):
		return
	_clouds.set_meta("drawn", true)
	# 🌙 moonlit at night: blue-grey, see-through, silver along the top
	var k := smoothstep(0.0, 1.0, night_k)
	var col := Color(1, 1, 1, 0.9).lerp(Color(0.5, 0.56, 0.82, 0.55), k)
	var tm := Time.get_ticks_msec() / 1000.0
	var px := -cam_pos.x * 0.08
	for i in 4:
		var cx := fposmod(i * 420.0 + tm * (12.0 + i * 3.0) + px * 0.3, sz.x + 400.0) - 200.0
		var c := Vector2(cx, sz.y * (0.12 + 0.07 * i))
		_cloud(c, 1.0 - i * 0.12, col)
		if k > 0.0:
			_painter.draw_arc(c + Vector2(0, 6), 46.0 * (1.0 - i * 0.12), PI * 1.15, PI * 1.85, 12, Color(0.9, 0.92, 1.0, 0.35 * k), 3.0, true)


func _paint_far() -> void:
	_painter = _far
	var sz := _painter.size
	var id: String = world.world_id if world else "meadow"
	var sky: Dictionary = Worlds.sky(id)
	var night := night_k > 0.5
	var tm := Time.get_ticks_msec() / 1000.0
	var px := -cam_pos.x * 0.08
	var py := -cam_pos.y * 0.05
	# far scenery
	var far: Color = sky.far
	var far2: Color = sky.far2
	if night_k > 0.0:
		far = far.darkened(0.55 * smoothstep(0.0, 1.0, night_k))
		far2 = far2.darkened(0.55 * smoothstep(0.0, 1.0, night_k))
	var horizon := sz.y * 0.62 + py * 3.0
	match String(sky.layer):
		"hills":
			_wave(sz, horizon - 40.0, 90.0, 0.004, px * 0.6, far.lightened(0.15))
			_wave(sz, horizon + 30.0, 70.0, 0.006, px, far2)
		"mountains":
			_peaks(sz, horizon - 30.0, 260.0, px * 0.5, far, true)
			_peaks(sz, horizon + 60.0, 170.0, px, far2, true)
		"candy":
			_wave(sz, horizon - 30.0, 80.0, 0.008, px * 0.6, far)
			_wave(sz, horizon + 40.0, 60.0, 0.012, px, far2)
		"sea":
			_painter.draw_rect(Rect2(0, horizon + 20.0, sz.x, sz.y), far2.lightened(0.1))
			_wave(sz, horizon + 10.0, 10.0, 0.03, px + tm * 30.0, far)
			_wave(sz, horizon - 60.0, 60.0, 0.005, px * 0.4, Color("7fd38b").darkened(0.1 if not night else 0.6))
		"craters":
			_wave(sz, horizon - 10.0, 50.0, 0.007, px * 0.6, far)
			_painter.draw_circle(Vector2(sz.x * 0.2 + px * 0.2, sz.y * 0.25), 60.0, Color(0.6, 0.45, 0.9, 0.5))
			_painter.draw_arc(Vector2(sz.x * 0.2 + px * 0.2, sz.y * 0.25), 86.0, -0.4, 0.9, 24, Color(0.8, 0.7, 1.0, 0.6), 4.0, true)
		"room":
			# a big window and wallpaper stripes
			var x := fposmod(px * 2.0, 90.0) - 90.0
			while x < sz.x:
				_painter.draw_rect(Rect2(x, 0, 30, sz.y), Color(1, 1, 1, 0.12))
				x += 90.0
			var win := Rect2(sz.x * 0.55 + px * 2.0, sz.y * 0.12, 300, 220)
			_painter.draw_rect(win.grow(14), Color("ffffff"))
			_painter.draw_rect(win, Color("8fd3ff") if not night else Color("1b2350"))
			_painter.draw_rect(Rect2(win.position.x + win.size.x * 0.5 - 6, win.position.y, 12, win.size.y), Color.WHITE)
			_painter.draw_rect(Rect2(win.position.x, win.position.y + win.size.y * 0.5 - 6, win.size.x, 12), Color.WHITE)
		"factory":
			for b: Vector2 in factory_row(px * 0.6, sz.x):
				var x := b.x
				var hgt := b.y
				_painter.draw_rect(Rect2(x, horizon - hgt, 150, hgt + sz.y), far)
				_painter.draw_rect(Rect2(x + 100, horizon - hgt - 120, 26, 120), far2)
				for k in 3:
					var sy := horizon - hgt - 140 - k * 40 - fmod(tm * 20.0, 40.0)
					_painter.draw_circle(Vector2(x + 113, sy), 16 + k * 6, Color(0.8, 0.8, 0.8, 0.25 - k * 0.07))
				for wy in 3:
					_painter.draw_rect(Rect2(x + 20, horizon - hgt + 30 + wy * 45, 30, 20), Color(1.0, 0.85, 0.4, 0.5))
		"volcano":
			_peaks(sz, horizon + 20.0, 300.0, px * 0.5, far, false)
			var glow := Vector2(sz.x * 0.7 + px * 0.5, horizon - 280.0)
			_painter.draw_circle(glow, 60.0, Color(1.0, 0.45, 0.1, 0.35))
			for k in 4:
				var sy := glow.y - 40 - k * 50 - fmod(tm * 25.0, 50.0)
				_painter.draw_circle(Vector2(glow.x + sin(tm + k) * 10.0, sy), 30 + k * 10, Color(0.25, 0.2, 0.2, 0.35 - k * 0.07))
		"grid":
			var step := 64.0 * cam_zoom
			var gx := fposmod(-cam_pos.x * cam_zoom, step)
			while gx < sz.x:
				_painter.draw_line(Vector2(gx, 0), Vector2(gx, sz.y), Color(1, 1, 1, 0.22), 1.0)
				gx += step
			var gy := fposmod(-cam_pos.y * cam_zoom, step)
			while gy < sz.y:
				_painter.draw_line(Vector2(0, gy), Vector2(sz.x, gy), Color(1, 1, 1, 0.22), 1.0)
				gy += step
		"clouds":
			for i in 6:
				var cx := fposmod(i * 330.0 + px * (0.5 + i * 0.1) + tm * 6.0, sz.x + 400.0) - 200.0
				var cy := sz.y * (0.55 + 0.08 * (i % 3))
				_cloud(Vector2(cx, cy), 1.6 - (i % 3) * 0.3, Color(1, 1, 1, 0.85))


func _wave(sz: Vector2, y: float, amp: float, freq: float, ox: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var x := 0.0
	while x <= sz.x + 20.0:
		pts.append(Vector2(x, y - amp * (0.5 + 0.5 * sin((x - ox) * freq)) - amp * 0.3 * sin((x - ox) * freq * 2.7)))
		x += 16.0
	pts.append(Vector2(sz.x, sz.y))
	pts.append(Vector2(0, sz.y))
	_painter.draw_colored_polygon(pts, col)


const FACTORY_GAP := 260.0      # px from one far factory to the next


## The far factories across a screen `width` wide, scrolled `ox` px: each one's
## left edge and height, as Vector2(x, height). Every factory keeps its own
## height as the camera pans (it's worked out from which factory it is, not
## from where on the screen it happens to be).
static func factory_row(ox: float, width: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var x := fposmod(ox, FACTORY_GAP) - FACTORY_GAP
	while x < width + FACTORY_GAP:
		var i := roundi((x - ox) / FACTORY_GAP)
		out.append(Vector2(x, 180.0 + 90.0 * absf(sin(i * 1.3))))
		x += FACTORY_GAP
	return out


func _peaks(sz: Vector2, y: float, hgt: float, ox: float, col: Color, snow: bool) -> void:
	var w := 320.0
	var x := fposmod(ox, w) - w
	while x < sz.x + w:
		var i := roundi((x - ox) / w)   # (which peak: rounded, as x - ox is a whole number of peaks give or take a hair)
		var h2 := hgt * (0.7 + 0.3 * absf(sin(i * 1.7)))
		var tri := PackedVector2Array([Vector2(x - w * 0.6, y), Vector2(x, y - h2), Vector2(x + w * 0.6, y)])
		_painter.draw_colored_polygon(tri, col)
		if snow:
			_painter.draw_colored_polygon(PackedVector2Array([Vector2(x - w * 0.16, y - h2 * 0.72), Vector2(x, y - h2), Vector2(x + w * 0.16, y - h2 * 0.72)]), Color(1, 1, 1, 0.9))
		x += w
	_painter.draw_rect(Rect2(0, y, sz.x, sz.y - y), col)


func _cloud(c: Vector2, s: float, col: Color) -> void:
	for b in [[Vector2(-40, 6), 28.0], [Vector2(0, -6), 38.0], [Vector2(42, 6), 26.0], [Vector2(10, 12), 30.0]]:
		_painter.draw_circle(c + b[0] * s, b[1] * s, col, true, -1.0, true)
