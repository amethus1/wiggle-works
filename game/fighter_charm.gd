class_name FighterCharm
## 😊 Cartoon charm for fighters, all of it only drawn (nothing a fight
## depends on, no physics): 👀 eyes that blink and look at things (whoever
## they're fighting, the mouse when you play one, a boom or a toy flying
## past), feelings (🎉 cheering hops and waves when their team wins, 🥶
## shivering in an ice block or a snowy night, 💦 panic sweat, a determined
## squint), squash and stretch jumping and landing, 💨 a speed trail behind a
## ragdoll flying fast, and 🎩 Style: a hat and a 🧣 scarf or 🦸 cape that
## flows behind (saved, sent to friends, kept by builds).
##
## It's worked out once a drawn frame (Fighter._process → frame), never in a
## physics step, and not at all off screen or for one lying still. Big fights
## (more than BIG fighters) leave out squash and stretch, the speed trails and
## the twinkle in the eyes, and each fighter's eyes look round every 4th frame.
## The state lives in Fighter (style_hat, style_wrap, _look, _sq...); CharmArt
## draws it; World.charm (a Spotter) keeps what the whole world shares.

const HATS := ["top", "crown", "cap", "bow", "party"]
const WRAPS := ["scarf", "cape"]
const HAT_PILLS := {"top": "🎩 Top Hat", "crown": "👑 Crown", "cap": "🧢 Cap", "bow": "🎀 Bow", "party": "🥳 Party Hat"}
const WRAP_PILLS := {"scarf": "🧣 Scarf", "cape": "🦸 Cape"}
const BIG := 60               # a fight with more fighters than this skips the extras
const CHEER_FOR := 5.0        # s: the winning team cheers this long
const FAST := 950.0           # px/s: a ragdoll flying faster than this leaves a speed trail...
const GHOSTS := 4             # ...of this many fading copies...
const GHOST_EVERY := 0.03     # ...this far apart (s)...
const MAX_TRAILS := 6         # ...behind at most this many at once
const MAX_SEGS := 14          # a copy has at most this many parts
const LOOK_R := 650.0         # px: a boom or a toy flying past this close catches the eye
const SPRING := 26.0          # rad/s: squash and stretch spring back this quickly...
const DAMP := 0.35            # ...wobbling once


# ------------------------------------------------------------- 🎩 style
## Is `id` something to wear in slot `k` (hat, wrap; "" takes it off)?
static func dress_ok(k: String, id: String) -> bool:
	if k == "hat":
		return id == "" or HATS.has(id)
	if k == "wrap":
		return id == "" or WRAPS.has(id)
	return false


## The 🎩 Style pills: puts on hat or wrap `id` ("" takes it off). A hat
## goes on instead of a real helmet: the helmet pops off (DING!, it lies
## there to put back on, over the hat). Just a look: no armor.
static func dress(f: Fighter, k: String, id: String) -> void:
	if f.puppet or not dress_ok(k, id):
		return
	if k == "hat":
		if id != "" and FighterTricks.HATS.has(f.helmet):
			FighterTricks.pop_helmet(f, Vector2(-f.facing * 120.0, -60.0))
		f.style_hat = id
	else:
		f.style_wrap = id
		f._rope.clear()
	f.world.fx_event("equip", {"p": f.center()})


## The style as one word for a friend's screen ("crown/cape"; "" for none).
static func net_style(f: Fighter) -> String:
	if f.style_hat == "" and f.style_wrap == "":
		return ""
	return f.style_hat + "/" + f.style_wrap


## A friend's copy: the style from net_style's word.
static func net_apply(f: Fighter, s: String) -> void:
	var hat := s.get_slice("/", 0) if s != "" else ""
	var wrap := s.get_slice("/", 1) if s.contains("/") else ""
	f.style_hat = hat if HATS.has(hat) else ""
	if wrap != f.style_wrap:
		f._rope.clear()
	f.style_wrap = wrap if WRAPS.has(wrap) else ""


## What to save of it (WorldSave; builds keep it too: Blueprints).
static func save(f: Fighter, e: Dictionary) -> void:
	if f.style_hat != "":
		e.hat = f.style_hat
	if f.style_wrap != "":
		e.wrap = f.style_wrap


static func load_from(f: Fighter, e: Dictionary) -> void:
	var hat := String(e.get("hat", "")) if e.get("hat") is String else ""
	var wrap := String(e.get("wrap", "")) if e.get("wrap") is String else ""
	f.style_hat = hat if HATS.has(hat) else ""
	f.style_wrap = wrap if WRAPS.has(wrap) else ""


## Copies `from`'s style onto `to` (a copy, or the same one resized).
static func copy(from: Fighter, to: Fighter) -> void:
	to.style_hat = from.style_hat
	to.style_wrap = from.style_wrap


## Does the hat show? Not under a real helmet (it's still on underneath).
static func hat_shows(f) -> bool:
	return f.style_hat != "" and not FighterTricks.HATS.has(String(f.helmet))


# ------------------------------------------------------------- each frame
## Once a drawn frame, for fighter `f` (Fighter._process): where its eyes
## look, its squash and stretch, cheering and shivering, its speed trail and
## its scarf or cape. Nothing at all for one lying still (its picture stays:
## Fighter._same_picture), or off screen.
static func frame(f: Fighter, dt: float) -> void:
	var sp: Spotter = f.world.charm
	if sp == null or f._resting:
		return
	dt = clampf(dt, 0.0, 0.05)
	# 🥶 in an ice block: the whole block shivers now and then (moving the
	# picture doesn't draw it all again: see Fighter._same_picture)
	var iced: bool = f.shows("ice") if f.puppet else f.frozen_t > 0.0
	if iced:
		var k := fposmod(sp.now * 0.8 + float(f.uid) * 0.37, 1.0)
		f.position = Vector2(sin(sp.now * 75.0) * 1.6, 0.0) if k < 0.45 else Vector2.ZERO
		_still(f)
		return
	if f.position != Vector2.ZERO:
		f.position = Vector2.ZERO
	if sp.big and not sp.feel and (sp.tick + f.uid) & 3 != 0 and f.style_wrap == "":
		return   # (a big fight, nothing to cheer or shiver about: each fighter's looked at every 4th frame)
	var c := f.center()
	if not sp.view.has_point(c):
		_still(f)
		f._was_c = Vector2.INF
		f._ghost_n = 0
		return
	if sp.big:
		_big(f, sp, c, dt)
		return
	# how fast we're going (a friend's copy: from how far it went)
	if f.puppet:
		if f._was_c != Vector2.INF and dt > 0.0:
			f._vel = f._vel.lerp((c - f._was_c) / dt, 0.5)
	elif f.state == "stand":
		f._vel = f.body.linear_velocity if is_instance_valid(f.body) else Vector2.ZERO
	else:
		var tor = f.parts.get("torso")
		f._vel = tor.linear_velocity if tor != null and is_instance_valid(tor) else Vector2.ZERO
	f._was_c = c
	var standing: bool = String(f.net.get("st", "stand")) == "stand" if f.puppet else f.state == "stand"
	if standing:
		_feel(f, sp)
		_bounce(f, sp, dt)
	else:
		_still(f)
	f._charm_on = f._hop > 0.05 or f._sq != 0.0 or f._shake != 0.0
	if f.alive():
		_gaze(f, sp, c, dt)
	_trail(f, sp, standing, dt)
	if f.style_wrap != "":
		_rope_step(f, sp, dt)


## In a big fight (more than BIG fighters) there's no time for extras: no
## squash and stretch, no speed trail, and the eyes look round less often
## (each fighter every 4th frame). Cheering after a win and shivering in the
## cold still happen.
static func _big(f: Fighter, sp: Spotter, c: Vector2, dt: float) -> void:
	var standing: bool = String(f.net.get("st", "stand")) == "stand" if f.puppet else f.state == "stand"
	if standing and (sp.cold or sp.cheer_team != ""):
		_feel(f, sp)
		f._sq = 0.0
		f._charm_on = f._hop > 0.05 or f._shake != 0.0
	elif f._charm_on or f._cheer:
		_still(f)
	f._was_c = Vector2.INF
	f._ghost_n = 0
	if (sp.tick + f.uid) & 3 == 0 and f.alive():
		_gaze(f, sp, c, dt * 4.0)
	if f.style_wrap != "":
		_rope_step(f, sp, dt)


## Not squashed, hopping, shaking or cheering.
static func _still(f: Fighter) -> void:
	f._cheer = false
	f._hop = 0.0
	f._sq = 0.0
	f._sq_v = 0.0
	f._shake = 0.0
	f._air = false
	f._fall = 0.0
	f._charm_on = false


## 🎉 Cheering when our team has just won (arms up waving: Fighter.pose,
## hopping: _hop), and 🥶 shivering on a snowy night.
static func _feel(f: Fighter, sp: Spotter) -> void:
	var won := sp.cheer_team != "" and f.team == sp.cheer_team and sp.now - sp.cheer_at < CHEER_FOR
	var busy := false
	if won:
		if f.puppet:
			busy = String(f.net.get("mood", "")).begins_with("angry")
		else:
			busy = f.target != null and is_instance_valid(f.target) and f.target is Fighter and f.target.alive()
	f._cheer = won and not busy and f.alive() and f.player_id < 0 and f.ride_seat == 0 and f.seat == 0
	if f._cheer:
		var ph := (sp.now - sp.cheer_at) * 6.5 + float(f.uid % 7) * 0.9
		f._hop = absf(sin(ph)) * hop_top(f)
	else:
		f._hop = 0.0
	f._shake = 0.0
	if sp.cold and f.alive() and not f._cheer:
		var k := fposmod(f.t * 0.45 + float(f.uid) * 0.61, 1.0)
		if k < 0.3:
			f._shake = sin(f.t * 70.0) * 1.3 * f.size   # brrr (in bursts)


## How high a cheering fighter hops (px). One holding a weapon only bobs:
## the weapon stays where it really is in its hand (the picture hops, the
## weapon doesn't).
static func hop_top(f) -> float:
	return (4.0 if f.weapon_id != "" else 16.0) * float(f.size) * (0.5 if f.beast else 1.0)


## Squash landing and stretch taking off (a spring: it wobbles back).
static func _bounce(f: Fighter, sp: Spotter, dt: float) -> void:
	if f.def.get("flies", false):
		f._sq = 0.0
		f._sq_v = 0.0
		return
	var down := -f._vel.dot(sp.up)       # px/s falling (- going up)
	var want := 0.0
	if not f.grounded:
		f._fall = maxf(f._fall, down)
		if not f._air and down < -200.0:
			f._sq_v -= 3.5                 # off we go: stretched up
		want = -clampf(absf(down) / 4500.0, 0.0, 0.1)
	elif f._air:
		if f._fall > 240.0:
			f._sq_v += clampf(f._fall / 80.0, 3.0, 9.0)   # landed: squashed, as hard as we came down
		f._fall = 0.0
	f._air = not f.grounded
	f._sq_v += (-SPRING * SPRING * (f._sq - want) - 2.0 * DAMP * SPRING * f._sq_v) * dt
	f._sq = clampf(f._sq + f._sq_v * dt, -0.28, 0.32)
	if absf(f._sq) < 0.002 and absf(f._sq_v) < 0.05 and want == 0.0:
		f._sq = 0.0
		f._sq_v = 0.0


## 👀 Where the eyes look: the mouse when someone plays us; a boom or a toy
## flying past; whoever we're fighting; otherwise ahead, with a look round
## now and then.
static func _gaze(f: Fighter, sp: Spotter, c: Vector2, dt: float) -> void:
	var eye := c + Vector2(0.0, -36.0 * f.size)
	if f.beast:
		var hs := f.half_size()
		eye = c + Vector2(hs.x * 0.7 * f.facing, -hs.y * 0.6)
	var at := Vector2.INF
	if f.player_id >= 0:
		at = f.aim_point if not f.puppet else eye + Vector2.from_angle(f.aim) * 200.0
	else:
		if not sp.big:
			at = sp.spot_near(eye, LOOK_R)
		if at == Vector2.INF:
			if f.puppet:
				if String(f.net.get("mood", "")).begins_with("angry"):
					at = eye + Vector2.from_angle(f.aim) * 200.0
			elif f.target != null and is_instance_valid(f.target) and f.target is Fighter:
				at = f.target.center()
	var want := Vector2(f.facing, 0.08)
	if at != Vector2.INF and at.distance_squared_to(eye) > 4.0:
		want = (at - eye).normalized()
	else:
		var k := fposmod(f.t * 0.23 + float(f.uid) * 0.29, 1.0)
		if k < 0.12:
			want = Vector2(-f.facing * 0.6, -0.55)   # a look back
		elif k < 0.2:
			want = Vector2(f.facing * 0.3, -0.9)     # up at the sky
	f._look = f._look.lerp(want, 1.0 - exp(-dt * 14.0))


## 💨 The speed trail: a ragdoll flying fast leaves fading copies of itself
## behind (a few, every GHOST_EVERY), which fade away once it slows down.
static func _trail(f: Fighter, sp: Spotter, standing: bool, dt: float) -> void:
	var fast := not standing and not sp.big and f._vel.length_squared() > FAST * FAST and not (f.puppet and f.beast) \
		and (f._ghost_n > 0 or sp.trails < MAX_TRAILS)
	if not fast and f._ghost_n == 0:
		return
	if fast:
		sp.trails += 1
	f._ghost_t -= dt
	if f._ghost_t > 0.0:
		return
	f._ghost_t = GHOST_EVERY
	if fast:
		_record(f)
	else:
		f._ghost_n -= 1


## One copy for the trail: each part as a fat line (two ends and how thick),
## or a ball (its middle, and minus its radius).
static func _record(f: Fighter) -> void:
	if f._ghosts.size() != GHOSTS * MAX_SEGS * 2:
		f._ghosts.resize(GHOSTS * MAX_SEGS * 2)
		f._ghost_w.resize(GHOSTS * MAX_SEGS)
	var at := f._ghost_i * MAX_SEGS
	var n := 0
	var s := f.size
	if f.puppet:
		var ps: Dictionary = f.net.get("parts", {})
		for k in ps:
			if n >= MAX_SEGS:
				break
			var e: Array = ps[k]
			var p: Vector2 = e[0]
			var i := at + n
			if k == "head":
				f._ghosts[i * 2] = p
				f._ghosts[i * 2 + 1] = p
				f._ghost_w[i] = -11.0 * s
			else:
				var up := Vector2(0, float(e[2]) * 0.85).rotated(float(e[1]))
				f._ghosts[i * 2] = p - up
				f._ghosts[i * 2 + 1] = p + up
				f._ghost_w[i] = (13.0 if k == "torso" else 8.0) * s
			n += 1
	else:
		for k in f.parts:
			if n >= MAX_SEGS:
				break
			var p = f.parts[k]
			if not is_instance_valid(p):
				continue
			var xf: Transform2D = p.global_transform
			var h: Vector2 = p.half
			var i := at + n
			if p.round_part:
				f._ghosts[i * 2] = xf.origin
				f._ghosts[i * 2 + 1] = xf.origin
				f._ghost_w[i] = -h.x
			elif h.x > h.y:
				var ax := xf.x.normalized() * (h.x - h.y * 0.5)
				f._ghosts[i * 2] = xf.origin - ax
				f._ghosts[i * 2 + 1] = xf.origin + ax
				f._ghost_w[i] = h.y * 2.0
			else:
				var ax := xf.y.normalized() * (h.y - h.x * 0.5)
				f._ghosts[i * 2] = xf.origin - ax
				f._ghosts[i * 2 + 1] = xf.origin + ax
				f._ghost_w[i] = h.x * 2.0
			n += 1
	for i in range(at + n, at + MAX_SEGS):
		f._ghost_w[i] = 0.0
	f._ghost_i = (f._ghost_i + 1) % GHOSTS
	f._ghost_n = mini(f._ghost_n + 1, GHOSTS)


## 🧣 The scarf or cape: a few points, each hanging from the one before,
## swinging along behind (Verlet), with gravity, a little breeze and a flutter.
static func _rope_step(f: Fighter, sp: Spotter, dt: float) -> void:
	var cape := f.style_wrap == "cape"
	var n := 5 if cape else (4 if f.beast else 6)
	var seg := (10.0 if cape else 8.0) * f.size
	if f.beast:
		seg *= 1.5 if cape else 0.8   # (a beast's scarf: a short end over its shoulder)
	var at := anchor(f)
	if f._rope.size() != n or f._rope[0].distance_squared_to(at) > 250.0 * 250.0:
		f._rope.resize(n)
		f._rope_was.resize(n)
		var hang := Vector2(-f.facing * 0.5, 1.0).normalized() * seg
		for i in n:
			f._rope[i] = at + hang * float(i)
			f._rope_was[i] = f._rope[i]
	var pull := -sp.up * 900.0 + Vector2(-f.facing * (260.0 if cape else 520.0), 0.0)   # (and a breeze from in front)
	var dt2 := dt * dt
	f._rope[0] = at
	f._rope_was[0] = at
	for i in range(1, n):
		var p := f._rope[i]
		var v := (p - f._rope_was[i]) * 0.93
		f._rope_was[i] = p
		var flutter := Vector2(0.0, sin(sp.now * 8.0 + float(i) * 1.3 + float(f.uid)) * 160.0)
		f._rope[i] = p + v + (pull + flutter) * dt2
	for i in range(1, n):
		var d := f._rope[i] - f._rope[i - 1]
		var l := d.length()
		if l > seg:
			f._rope[i] = f._rope[i - 1] + d * (seg / l)


## Where the scarf or cape hangs from: the back of the neck (a cape: the
## shoulders), standing or a ragdoll, a person or a beast.
static func anchor(f: Fighter) -> Vector2:
	var s := f.size
	var cape := f.style_wrap == "cape"
	var standing: bool = String(f.net.get("st", "stand")) == "stand" if f.puppet else f.state == "stand"
	if standing:
		if f.beast:
			var d: Dictionary = f.def
			var b: Vector2 = d.body * s
			var bc := f.center() + Vector2(0.0, -float(d.legs) * s * 0.5)
			var sh := Vector2(b.x * 0.4, -b.y * 0.2)
			var p := Vector2(b.x * 0.25, -b.y * 0.42) if cape else sh.lerp(BeastParts.head_spot(f), 0.4)
			return warp(f, bc + f.flipped(p))
		return warp(f, f.center() + f.flipped(Vector2(-2.0, -22.0) if cape else Vector2(-1.0, -24.0)))
	var tor := torso(f)
	if tor.is_empty():
		return f.center()
	var rot := float(tor[1])
	if f.beast:
		var b: Vector2 = f.def.body * s
		return (tor[0] as Vector2) + Vector2(b.x * (0.25 if cape else 0.35) * f.facing, -b.y * 0.4).rotated(rot)
	return (tor[0] as Vector2) - Vector2(0.0, float(tor[2]) * 0.9).rotated(rot)


## Where a beast's head is (its scarf goes round the neck below it).
static func beast_head(f: Fighter) -> Vector2:
	var standing: bool = String(f.net.get("st", "stand")) == "stand" if f.puppet else f.state == "stand"
	if standing:
		return warp(f, BeastParts.body_mid(f, f.center()) + f.flipped(BeastParts.head_spot(f)))
	return f.limb_xform("head").origin


## A ragdoll's torso: [middle, angle, half length] ([] if there's none).
static func torso(f: Fighter) -> Array:
	if f.puppet:
		var ps: Dictionary = f.net.get("parts", {})
		return ps.get("torso", [])
	var p = f.parts.get("torso")
	if p == null or not is_instance_valid(p):
		return []
	return [p.global_position, p.rotation, p.half.y]


# ----------------------------------------------------------- the picture
## The squash, stretch, hop and shiver of a standing fighter's picture, about
## its feet (IDENTITY nearly always).
static func body_xf(f) -> Transform2D:
	if not f._charm_on:
		return Transform2D.IDENTITY
	var feet: Vector2 = f.center() + Vector2(0.0, f.half_size().y)
	var sq: float = f._sq
	if f._cheer:
		var top := hop_top(f)
		sq += (0.15 if top > 8.0 * f.size else 0.04) * clampf(1.0 - f._hop / (0.25 * top), 0.0, 1.0)   # squashed at the bottom of each hop
	return Transform2D(0.0, Vector2(1.0 + sq * 0.55, 1.0 - sq), 0.0, feet + Vector2(f._shake, -f._hop)) * Transform2D(0.0, -feet)


## Point `p` of the standing picture where it's drawn (squashed, hopping...):
## where a scarf or cape hangs from, the team dot.
static func warp(f, p: Vector2) -> Vector2:
	return body_xf(f) * p if f._charm_on else p


## 🎉 Cheering: both arms up, waving; holding a weapon, the free arm (a
## pose from Fighter.pose, unflipped: facing right; drawn so, FighterArt).
static func cheer_pose(f, o: Dictionary) -> void:
	var s: float = f.size
	var sh: Vector2 = o.shoulder
	var wave := sin(float(f.t) * 9.0 + float(f.uid))
	if f.weapon_id == "":
		o.elbow_f = sh + Vector2(8.0, -11.0) * s
		o.hand_f = sh + Vector2(13.0 + wave * 4.0, -24.0) * s
	o.elbow_b = sh + Vector2(-6.0, -12.0) * s
	o.hand_b = sh + Vector2(-10.0 - wave * 4.0, -24.0) * s


## Blinking right now? Every few seconds (each fighter its own beat), now
## and then twice quickly.
static func blinking(f) -> bool:
	var per := 2.6 + fposmod(float(f.uid) * 0.618, 1.0) * 2.8
	var x: float = f.t + fposmod(float(f.uid) * 0.377, 1.0) * per
	var ph := fposmod(x, per)
	if ph < 0.12:
		return true
	return ph > 0.24 and ph < 0.34 and int(x / per) % 3 == 0


# ------------------------------------------------------------- the world's
## What every fighter's charm shares, worked out once a frame (World.charm):
## what the camera shows, whether it's a big fight or a cold night, the
## booms and toys flying past worth a look, and who's cheering.
class Spotter extends Node:
	var world: Node = null
	var now := 0.0                 # s: real time going by (here and on a friend's screen)
	var view := Rect2(-1.0e9, -1.0e9, 2.0e9, 2.0e9)   # what the camera shows (and a bit round it)
	var big := false               # more than BIG fighters: no trails, no looking round
	var cold := false              # a snowy night: brrr
	var up := Vector2.UP           # away from the ground
	var cheer_team := ""           # 🎉 who just won...
	var cheer_at := -100.0         # ...and when
	var trails := 0                # fighters leaving a speed trail this frame
	var tick := 0                  # frames gone by
	var feel := false              # cheering or shivering going on
	var _spots := PackedVector2Array()     # 💥 booms and toys flying past worth a look...
	var _until := PackedFloat32Array()     # ...until then
	var _toy_t := 0.0

	func _init() -> void:
		process_priority = -10     # (before the fighters, each frame)

	func _process(dt: float) -> void:
		now += dt
		tick += 1
		trails = 0
		if world == null:
			return
		var n: int = world.fighters().size()
		big = n > BIG
		var vp := get_viewport()
		if vp != null:
			var cam := vp.get_camera_2d()
			if cam is Cam:
				# (where the camera looks, not shaken about: the same every time,
				# so what's on screen can't play out differently: see bench2d)
				var size: Vector2 = vp.get_visible_rect().size / maxf(0.01, cam.zoom.x)
				view = Rect2((cam as Cam).center() - size * 0.5, size).grow(160.0)
			else:
				var xf := vp.get_canvas_transform().affine_inverse()
				view = Rect2(xf * Vector2.ZERO, Vector2.ZERO).expand(xf * vp.get_visible_rect().size).grow(160.0)
		cold = world.night and (world.world_id == "frosty" or float(world.magic.get("snow", 0.0)) > 0.0)
		if cheer_team != "" and now - cheer_at > CHEER_FOR + 1.0:
			cheer_team = ""   # (all done cheering)
		feel = cold or cheer_team != ""
		var g: Vector2 = world.gravity_dir()
		up = -g if g != Vector2.ZERO else Vector2.UP
		var i := 0
		while i < _spots.size():
			if _until[i] < now:
				_spots.remove_at(i)
				_until.remove_at(i)
			else:
				i += 1
		if n > 0 and not big and not world.puppet:
			_toy_t -= dt
			if _toy_t <= 0.0:
				_toy_t = 0.15
				_fast_toys()

	## The world's effects (and a friend's, from the host: Game._on_fx).
	func on_fx(name: String, a: Dictionary) -> void:
		match name:
			"victory":
				cheer_team = String(a.get("team", ""))
				cheer_at = now
			"fight_start", "fight_reset", "rematch":
				cheer_team = ""   # (a new fight: no more cheering)
			"boom", "mega_boom":
				if a.get("p") is Vector2:
					_spot(a.p, 1.2)

	## A spot worth a look for `sec` seconds (the oldest goes if there are too many).
	func _spot(p: Vector2, sec: float) -> void:
		if _spots.size() >= 8:
			_spots.remove_at(0)
			_until.remove_at(0)
		_spots.append(p)
		_until.append(now + sec)

	## A few toys flying fast across the screen (not bullets or weapons in hand).
	func _fast_toys() -> void:
		var best := 0
		for t in world.toys():
			if best >= 3:
				break
			if t.freeze or t.extra.has("held_by") or t.extra.has("proj") or not view.has_point(t.global_position):
				continue
			if (t.linear_velocity as Vector2).length_squared() > 700.0 * 700.0:
				_spot(t.global_position + (t.linear_velocity as Vector2) * 0.1, 0.2)
				best += 1

	## The nearest spot worth a look within `r` of `p` (INF if none).
	func spot_near(p: Vector2, r: float) -> Vector2:
		var best := Vector2.INF
		var bd := r * r
		for q in _spots:
			var d := q.distance_squared_to(p)
			if d < bd:
				bd = d
				best = q
		return best
