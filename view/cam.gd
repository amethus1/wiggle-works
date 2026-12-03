class_name Cam
extends Camera2D
## The game camera: zoom around the cursor, smooth panning, follows the
## Wiggly you're playing as, and shakes when big things happen. Playing a
## fighter, it looks a little ahead toward where you aim (look_ahead): gently,
## in real time (smooth in 🐢 slow motion too), and it stays put once the
## mouse (or the right stick) does.

## How quickly the look-ahead catches up (per real second): slow and gentle.
const LOOK_RATE := 2.6

var effects: Effects = null
var target_zoom := 1.0
var follow: Node = null   # a Wiggly or Fighter to follow
## 🎮 How far ahead of the one you follow to look, in world px (Game sets it
## every frame while you play a fighter; Vector2.ZERO otherwise).
var look_ahead := Vector2.ZERO
var _base := Vector2.ZERO
var _look := Vector2.ZERO     # the look-ahead right now (on top of _base)
var _real_us := 0             # when the last frame was drawn (real time, not slowed down)


func _ready() -> void:
	position_smoothing_enabled = false
	_base = position


func fit(r: Rect2, vp: Vector2) -> void:
	_base = r.get_center()
	_look = Vector2.ZERO
	var z := minf(vp.x / r.size.x, vp.y / r.size.y)
	target_zoom = clampf(z, 0.3, 2.0)
	zoom = Vector2(target_zoom, target_zoom)
	position = _base


func pan(by_screen: Vector2) -> void:
	_base -= by_screen / zoom.x
	follow = null


func move_world(by_world: Vector2) -> void:
	_base += by_world
	follow = null


func zoom_at(screen_p: Vector2, factor: float) -> void:
	var before := screen_to_world(screen_p)
	target_zoom = clampf(target_zoom * factor, 0.22, 3.0)
	zoom = Vector2(target_zoom, target_zoom)
	var after := screen_to_world(screen_p)
	_base += before - after


func screen_to_world(p: Vector2) -> Vector2:
	var vp := get_viewport_rect().size
	return _base + _look + (p - vp * 0.5) / zoom.x


func view_rect() -> Rect2:
	var vp := get_viewport_rect().size / zoom.x
	return Rect2(_base + _look - vp * 0.5, vp)


func center() -> Vector2:
	return _base + _look


## The look-ahead right now (world px from the one followed).
func look() -> Vector2:
	return _look


func _process(dt: float) -> void:
	var now := Time.get_ticks_usec()
	var real_dt := clampf((now - _real_us) / 1000000.0, 0.0, 0.1) if _real_us > 0 else 0.0
	_real_us = now
	if follow != null and is_instance_valid(follow):
		var fp: Vector2 = follow.center() if follow is Fighter else follow.com
		_base = _base.lerp(fp + Vector2(0, -60), minf(1.0, dt * 5.0))
		var want := look_ahead
		if _look != want:
			_look = _look.lerp(want, 1.0 - exp(-real_dt * LOOK_RATE))
			if _look.distance_to(want) < 0.05:
				_look = want      # (settled: not creeping on by a fraction of a pixel forever)
	elif _look != Vector2.ZERO:
		# not following any more (⏹ Stop, or you dragged the view): keep the view
		# exactly where it is, with the look-ahead part of it from now on
		_base += _look
		_look = Vector2.ZERO
	var off := Vector2.ZERO
	if effects and effects.shake > 0.05:
		var t := Time.get_ticks_msec() / 1000.0
		off = Vector2(sin(t * 53.0), cos(t * 72.6)) * effects.shake * Settings.shake_2d      # (📳 ⚙️ Settings)
	if effects:
		off += effects.kick * Settings.shake_2d   # a jolt toward a blast or along a big blow
	position = _base + _look + off
	Sfx.listener_pos = _base + _look
	Sfx.listener_zoom = zoom.x
