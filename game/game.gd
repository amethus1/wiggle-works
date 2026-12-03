class_name Game
extends Node2D
## One play session: the world, effects, camera, HUD, network, and your
## mouse/keyboard turned into commands. Commands go to the world directly
## (solo or hosting) or to the host (when you joined someone).

const TOOLS := [
	{"id": "grab", "icon": "✋", "name": "Grab", "key": "1", "tip": "Drag and throw things. Double-click to use them."},
	{"id": "glue", "icon": "🧴", "name": "Glue", "key": "2", "tip": "Drag from one thing to another to stick them together."},
	{"id": "hinge", "icon": "📍", "name": "Hinge", "key": "3", "tip": "Drag between two things: they stay joined but can spin."},
	{"id": "rope", "icon": "🪢", "name": "Rope", "key": "4", "tip": "Drag between two things to tie a rope."},
	{"id": "spring", "icon": "🌀", "name": "Spring", "key": "5", "tip": "Drag between two things to add a bouncy spring."},
	{"id": "wire", "icon": "🔌", "name": "Wire", "key": "6", "tip": "Drag from a battery, switch, button or timer to a machine."},
	{"id": "paint", "icon": "🎨", "name": "Paint", "key": "7", "tip": "Click things to paint them."},
	{"id": "resize", "icon": "🔍", "name": "Resize", "key": "8", "tip": "Click to grow. Shift-click (or right-click) to shrink."},
	{"id": "nail", "icon": "📌", "name": "Nail", "key": "9", "tip": "Click a toy to nail it in place, or a fighter's hand or foot to nail it to what's behind (click again to unnail)."},
	{"id": "erase", "icon": "🧽", "name": "Eraser", "key": "0", "tip": "Click or drag over things (or platforms) to remove them."},
	{"id": "platform", "icon": "🏗️", "name": "Platform", "key": "P", "tip": "Drag to draw a platform. Pick wood, a ramp, bouncy candy, ice or a one-way ledge."},
	{"id": "wand", "icon": "🪄", "name": "Magic Wand", "key": "M", "tip": "Hold to swirl things in. Right-click (or Shift) to blast them away!"},
]
const LINK_TOOLS := ["glue", "hinge", "rope", "spring", "wire"]

var main: Node = null
var world: World
var effects: Effects
var cam: Cam
var hud = null
var net = null
var mode := "solo"
var tool := "grab"
var placing := ""
var keep_placing := false
var selected_uid := -1
var paint_color: Color = Catalog.PAINT[0]
var spawn_team := "red"
var spawn_pers := ""          # "" = each fighter's usual personality
var platform_style := "wood"
var playing_uid := -1
var drag := {}
var _last_click := {"uid": -1, "t": 0}
var _move_sent := 0.0
var _input_t := 0.0
var _grab_t := 0.0
var _rotate_t := 0.0
var _follow_id := 0      # the instance the camera follows while playing as someone (see _process)
var _down_uid := -1      # the fighter you play, knocked out with nobody to jump to (see _fighter_down)
var _env: WorldEnvironment
var kit := ToolKit.new()   # hover rims, the drag tether, handles, the 🪄 wand and ✂️ snipping
var builds: BuildTools = null   # 📦 Shift-drag box picking, 📋 copy and paste, putting down whole builds
var checklist: Checklist = null  # 📋 each world's Play Checklist (not on a friend's copy of the world)
var aim: AimOverlay = null       # 🎮 the reticle, throw arc, reach arc and hit ticks while you play a fighter
## 🎮 A gamepad (an Xbox-style one: see _pad_event): its sticks and triggers
## right now (JoyAxis -> value), the buttons held (by what they do), where
## the right stick aims from the fighter, and how hard the left stick (or
## the d-pad) says to fly up or down.
var _pad_axes := {}
var _pad_held := {}
var _pad_aim := Vector2(200, 0)
var _pad_aiming := false         # the right stick aims (not the mouse), until the mouse moves
var _pad_attack := false         # an attack button on the pad is held
var _pad_fly := 0.0
const PAD_DEAD := 0.22           # a stick this close to the middle is let go of (pads drift a little)
const PAD_AIM_NEAR := 120.0      # px from the fighter the right stick aims, pushed a little...
const PAD_AIM_FAR := 560.0       # ...and all the way (how far a 🏹 or 💣 lobs)
## 🎮 The camera's look-ahead while you play a fighter: this much of the
## mouse's way from the middle of the screen (past a still spot in the
## middle), at most this much of the screen.
const LOOK_K := 0.35
const LOOK_DEAD := 0.08
const LOOK_MOST := 0.18


func begin(opts: Dictionary) -> void:
	mode = String(opts.get("mode", "solo"))
	kit.game = self
	builds = BuildTools.new(self)
	_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.05
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	for i in 7:
		env.set_glow_level(i, i >= 1 and i <= 4)
	_env.environment = env
	add_child(_env)

	world = World.new()
	world.puppet = mode == "client"
	add_child(world)
	effects = Effects.new()
	effects.world = world
	effects.hitstop_ok = mode != "client"   # (a friend can't stop the host's game)
	add_child(effects)
	world.fx.connect(_on_fx)
	var dfs := String(opts.get("defense", ""))    # 🌊 Trap Defense: "easy" or "normal" (Defense)
	var chl := String(opts.get("challenge", ""))  # 🧩 a Contraption Challenge's id (Challenges)
	if mode != "client" and dfs == "" and chl == "":
		checklist = Checklist.new()
		checklist.game = self
		checklist.world = world
		add_child(checklist)
	cam = Cam.new()
	cam.effects = effects
	add_child(cam)
	cam.make_current()
	z_index = 50
	aim = AimOverlay.new()
	aim.game = self
	add_child(aim)

	hud = HUD.new()
	hud.game = self
	add_child(hud)
	Settings.sticker_earned.connect(func(id): if hud: hud.show_sticker(id))

	var wid := String(opts.get("world", Settings.last_world))
	if mode == "client":
		world.load_world(wid, false)
		net = NetClient.new()
		net.game = self
		add_child(net)
		net.connect_to(String(opts.get("ip", "")))
	else:
		if dfs != "":
			world.world_toys = false      # (no 🎪 World toys in a run)
			world.load_world(wid, false)
			Defense.begin(world, dfs)
		elif chl != "":
			world.world_toys = false      # (🧩 a challenge sets up its own world)
			Challenges.begin(world, chl)
		else:
			world.load_world(wid)
		if mode == "host":
			start_hosting()
	Settings.last_world = wid
	Settings.save()
	world.world_changed.connect(_on_world_changed)
	cam.fit(world.view_rect, get_viewport_rect().size)
	var sc := String(opts.get("scenario", ""))
	if sc != "":
		Scenarios.run(self, sc)
	if int(opts.get("load", 0)) > 0 and mode != "client" and Saves.load_slot(world, int(opts.load)):
		if hud:
			hud.toast("📂 Here's your playground!")
	if hud:
		hud.refresh()
		var open_what := String(opts.get("open", "")).split(":")
		if open_what.size() > 1:
			hud.cat = open_what[1]
		match open_what[0]:
			"toybox", "worlds", "magic":
				hud.toggle_drawer(open_what[0])
			"help":
				hud.toggle_help()
			"stickers":
				hud.show_stickers()
			"together":
				hud.show_together()
			"settings":
				hud.show_settings()
			"saves":
				hud.show_saves()


## The music for right now (Sfx.mood_now): the battle tune while a 2D fight is
## on (⚔️ on, two teams still standing, nobody's won yet), the calm sandbox
## tune the rest of the time.
func music_mood() -> String:
	if Defense.running(world):
		return Defense.mood(world)     # 🌊 the battle tune while a wave is on
	if world == null or not world.battle_on or world.last_winner != "":
		return "sandbox"
	# (a friend's copy doesn't run the battle itself: count the teams up from the fighters)
	var teams: int = Combat.teams_standing(world) if world.puppet else world.teams_up
	return "battle" if teams >= 2 else "sandbox"


func start_hosting() -> bool:
	if net != null:
		return true
	var h := NetHost.new()
	h.game = self
	add_child(h)
	if not h.open():
		h.queue_free()
		if hud:
			hud.toast("Couldn't start hosting. Is another game already hosting on this computer?")
		return false
	net = h
	mode = "host"
	if hud:
		hud.refresh()
	return true


func stop_hosting() -> void:
	if net and mode == "host":
		net.close()
		net.queue_free()
		net = null
		mode = "solo"
		world.allow_world_actions = true
		if hud:
			hud.refresh()


func leave() -> void:
	if net:
		net.close()
	world.set_paused(false)
	world.set_speed(1.0)
	Engine.time_scale = 1.0
	PhysicsServer2D.set_active(true)
	if main:
		main.show_menu()


# ---------------------------------------------------------------- commands
func send(c: Dictionary) -> void:
	if mode == "client":
		if net:
			net.send_cmd(c)
	else:
		world.apply_command(0, c)


func _on_fx(name: String, args: Dictionary) -> void:
	if name == "chal":
		# 🧩 a Contraption Challenge: how it's going, and words for whoever tried something (ChallengesUI)
		if mode == "client":
			Challenges.apply_net(self, args)     # (a friend's copy follows the host's)
		elif mode == "host" and net:
			net.queue_fx(name, args)
		if hud and hud.chal:
			hud.chal.fx(args)
		return
	if name == "hitmark":
		if aim:
			aim.hit(args)      # 🎮 your hit landed (a friend's go to their screen: NetHost.queue_fx)
		if mode == "host" and net:
			net.queue_fx(name, args)
		return
	if mode == "client" and world.charm:
		world.charm.on_fx(name, args)     # (😊 a win to cheer, a boom to look at: the host's come through world.fx)
	if name == "victory" and Defense.running(world):
		return    # (🌊 Trap Defense cheers each wave held itself: DefenseHud)
	effects.handle(name, args)
	if hud and hud.battle:
		hud.battle.fx(name, args)     # ⚔️ the fight's bar, KO feed and 🏆 card (a friend's too: NetClient)
	if hud and hud.defense:
		hud.defense.fx(name, args)    # 🌊 Trap Defense: waves, coins, the flag's cards
	if mode == "host" and net:
		net.queue_fx(name, args)


func _on_world_changed(rebuilt: bool) -> void:
	# only a new, undone or cleared playground wipes the effects (not ⚔️, pause or night)
	if rebuilt:
		effects.clear()
	if hud:
		hud.refresh()


func local_pos() -> Vector2:
	return cam.screen_to_world(get_viewport().get_mouse_position())


func selected():
	return world.things.get(selected_uid)


func select(uid: int) -> void:
	selected_uid = uid
	if builds:
		builds.group = []      # (one thing picked: not a 📦 box-picked group any more)
	if hud:
		hud.refresh_selection()


func set_tool(id: String) -> void:
	tool = id
	placing = ""
	if hud:
		hud.refresh_tools()
		for t in TOOLS:
			if t.id == id and id != "grab":
				hud.toast(t.tip)


func start_placing(id: String) -> void:
	placing = id
	tool = "grab"
	if hud:
		hud.refresh_tools()
		hud.toast("Click anywhere to drop: " + BuildTools.name_of(id))


## Plays as Wiggly or fighter `uid`. `msg` is said instead of the usual how-to.
func play_as(uid: int, msg := "") -> void:
	uid = Seats.play_target(world, uid)   # (🎮 a ride: whoever's in its seat)
	var t = world.things.get(uid)
	if not (t is Wiggly or t is Fighter):
		return
	playing_uid = uid
	_down_uid = -1
	send({"cmd": "play", "uid": uid})
	cam.follow = t
	_follow_id = t.get_instance_id()
	_pad_attack = false
	if aim:
		aim.sync()
	if hud:
		hud.refresh_selection()
		if msg != "":
			hud.toast(msg, 3.0)
		elif Seats.seated(world, uid):
			hud.toast("🪑 You're driving! A/D drive, W boost (S down), H honk, F fire. ⏏️ Hop off to get out. Esc to stop.", 4.0)
		elif t is Fighter and t.def.get("flies", false):
			hud.toast("You're playing as the %s! A/D and W/S to fly, aim with the mouse, click (or hold F) to attack. Esc to stop." % t.display_name(), 4.0)
		elif t is Fighter:
			hud.toast("You're playing as the %s! A/D to walk, W to jump, aim with the mouse, click (or hold F) to attack. Esc to stop." % t.display_name(), 4.0)
		else:
			hud.toast("You're playing as %s! A/D to roll, W to jump, F for %s. Esc to stop." % [t.display_name(), t.def.special])


func stop_playing() -> void:
	if playing_uid < 0:
		return
	send({"cmd": "input", "move": 0.0})
	send({"cmd": "play", "uid": -1})
	playing_uid = -1
	cam.follow = null
	cam.look_ahead = Vector2.ZERO
	_follow_id = 0
	_pad_attack = false
	_pad_aiming = false
	if aim:
		aim.sync()
	if hud:
		hud.refresh_selection()


## The fighter you're playing (up or knocked out), or null.
func played_fighter() -> Fighter:
	var f = world.things.get(playing_uid) if playing_uid >= 0 else null
	return f if f is Fighter else null


## The fighter you play is knocked out (with nobody left to jump to).
func _played_down() -> bool:
	var f := played_fighter()
	return f != null and not f.alive()


## 💖 Gets the fighter you play back up (the play bar's Revive, R, a gamepad's Y).
func revive_played() -> void:
	if _played_down():
		send({"cmd": "revive", "uid": playing_uid})


## Your player number in commands: the host's is 0, a friend's is what the
## host calls them (the hit ticks only show for yours: AimOverlay).
func my_pid() -> int:
	return int(net.my_id) if mode == "client" and net else 0


## 🎮 Where you're aiming, in the world: the mouse, or the right stick from
## the fighter you play.
func aim_point() -> Vector2:
	var f := played_fighter()
	if _pad_aiming and f:
		return PlayAim.eye(f) + _pad_aim
	return local_pos()


## Adds where you aim to an "input" command: the mouse's spot in the world,
## or the right stick's aim from the fighter (rx, ry: it stays aimed as the
## fighter moves, even over Wi-Fi: FighterAI.player).
func _aim_fields(c: Dictionary) -> Dictionary:
	if _pad_aiming:
		c.rx = snappedf(_pad_aim.x, 0.5)
		c.ry = snappedf(_pad_aim.y, 0.5)
	else:
		var mp := local_pos()
		c.ax = mp.x
		c.ay = mp.y
	return c


## 🎮 How far ahead of the fighter you play the camera looks: a little toward
## where you aim (the mouse's way from the middle of the screen, or the right
## stick), so you see more of what's in front. It doesn't move while the
## mouse is still (the mouse's place on the screen, not in the world, says
## how far), nor while the mouse is over the buttons.
func _look_ahead() -> Vector2:
	if not _playing_fighter():
		return Vector2.ZERO
	var vp := get_viewport_rect().size
	var z := maxf(0.2, cam.zoom.x)
	var most := minf(vp.x, vp.y) * LOOK_MOST / z
	if _pad_aiming:
		return (_pad_aim * 0.5).limit_length(most)
	if get_viewport().gui_get_hovered_control() != null:
		return cam.look_ahead
	var m := get_viewport().get_mouse_position() - vp * 0.5
	var l := m.length()
	var dead := minf(vp.x, vp.y) * LOOK_DEAD
	if l <= dead:
		return Vector2.ZERO
	return (m * ((l - dead) / l) * LOOK_K / z).limit_length(most)


# ------------------------------------------------------------------- input
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventJoypadMotion or e is InputEventJoypadButton:
		_pad_event(e)
		return
	if _popup_open():
		_popup_key(e)
		return
	if e is InputEventMouseButton:
		_mouse_button(e)
	elif e is InputEventMouseMotion:
		_mouse_motion(e)
	elif e is InputEventKey and e.pressed and not e.echo:
		_key(e)
	elif e is InputEventKey and not e.pressed:
		_key_up(e)
	elif e is InputEventMagnifyGesture:
		cam.zoom_at(e.position, e.factor)
	elif e is InputEventPanGesture:
		cam.pan(-e.delta * 12.0)


func _mouse_button(e: InputEventMouseButton) -> void:
	var wp := cam.screen_to_world(e.position)
	if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
		cam.zoom_at(e.position, 1.12)
		return
	if e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
		cam.zoom_at(e.position, 1.0 / 1.12)
		return
	if e.button_index == MOUSE_BUTTON_MIDDLE:
		_drop_drag()   # (in the middle of dragging something with the left button: let it go first)
		if e.pressed:
			drag = {"mode": "pan"}
		return
	if e.button_index == MOUSE_BUTTON_RIGHT:
		_drop_drag()
		if e.pressed:
			if tool == "wand" and placing == "" and not _playing_fighter():
				kit.wand_down(wp, true)   # 🪄 blast everything away
				return
			if placing != "":
				placing = ""
				if hud:
					hud.refresh_tools()
				return
			var th = world.thing_at(wp)
			if th and tool == "resize":
				_resize(th, false)
			elif th:
				select(th.uid)
			else:
				drag = {"mode": "pan"}
		return
	if e.button_index != MOUSE_BUTTON_LEFT:
		return
	if e.pressed:
		_left_down(wp, e)
	else:
		_left_up(wp, e)


## Playing a fighter that's up (the mouse aims and attacks, 0-9 don't pick
## tools). Knocked out, the mouse and keys work as usual again.
func _playing_fighter() -> bool:
	var f = world.things.get(playing_uid) if playing_uid >= 0 else null
	return f is Fighter and f.alive()


## The fighter you're playing got knocked out: like first person in 3D
## Battle, you jump into the nearest teammate who's still up and keep going.
## With nobody left on your team you stay with it (it might get 💖 Revived)
## and ⏹ Stop shows in its bar.
func _fighter_down(f: Fighter) -> void:
	if _down_uid == f.uid:
		return
	var next := _teammate_of(f)
	if next:
		var was_selected := selected_uid == f.uid
		play_as(next.uid, "💫 Knocked out! Now you're the %s. Keep going!" % next.display_name())
		if was_selected:
			select(next.uid)
		return
	_down_uid = f.uid
	_pad_attack = false
	send({"cmd": "input", "move": 0.0, "attack": false})
	drag = {}
	select(f.uid)
	if hud:
		hud.toast("💫 Knocked out! Nobody left on your team. 💖 Revive, or ⏹ Stop.", 3.5)


## The nearest teammate of `f` that's still up and nobody else is playing
## (wild animals only count their own kind). One that's only knocked down,
## and will get back up, if there's nobody standing close by.
func _teammate_of(f: Fighter) -> Fighter:
	var best: Fighter = null
	var bd := INF
	for o: Fighter in world.fighters():
		if o == f or not o.alive() or o.player_id >= 0 or o.team != f.team or (f.team == "wild" and o.type != f.type):
			continue
		var d := o.center().distance_to(f.center()) + (0.0 if o.state == "stand" else 500.0)
		if d < bd:
			bd = d
			best = o
	return best


## Up (1) or down (-1) while playing a flying fighter: W, ↑ or Space, and S or ↓.
func _fly_dir() -> float:
	if _keys_busy():
		return 0.0
	var v := 0.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_SPACE):
		v += 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		v -= 1.0
	return clampf(v + _pad_fly, -1.0, 1.0)


## Playing a pterodactyl (or anything else that flies)?
func _playing_flyer() -> bool:
	var f = world.things.get(playing_uid) if playing_uid >= 0 else null
	if f != null and Seats.seated(world, playing_uid):
		return true   # 🪑 in a seat: W/S held go up and down, or boost (Seats)
	return f is Fighter and (f.def.get("flies", false) or FighterTricks.wears(f, "jetpack"))   # (🚀 a jetpack: W/Space held thrusts)


# ----------------------------------------------------------------- gamepad
## 🎮 Playing with a gamepad (an Xbox-style one, as Godot maps it on Windows,
## Mac and Linux), twin-stick: the left stick (or the d-pad) walks, and flies a
## pterodactyl up and down; the right stick aims; RT, RB or X attack (a
## Wiggly's special move), Y too (and knocked out, Y gets you back up 💖);
## A, LB or LT jump. ☰ Start plays the one picked (or stops), ⧉ Back stops.
## Everything goes as the same "input" commands as the keys and mouse.
const PAD_BUTTONS := {JOY_BUTTON_A: "jump", JOY_BUTTON_LEFT_SHOULDER: "jump2", JOY_BUTTON_RIGHT_SHOULDER: "attack",
	JOY_BUTTON_X: "attack2", JOY_BUTTON_Y: "power", JOY_BUTTON_BACK: "stop", JOY_BUTTON_START: "play", JOY_BUTTON_B: "hop",
	JOY_BUTTON_DPAD_LEFT: "left", JOY_BUTTON_DPAD_RIGHT: "right", JOY_BUTTON_DPAD_UP: "up", JOY_BUTTON_DPAD_DOWN: "down"}


func _pad_event(e: InputEvent) -> void:
	var m := e as InputEventJoypadMotion
	if m:
		_pad_axes[m.axis] = m.axis_value
		if _keys_busy():
			return      # (a pop-up has the pad: it moves between its buttons)
		match m.axis:
			JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y:
				_pad_walk()
			JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y:
				_pad_look()
			JOY_AXIS_TRIGGER_LEFT:
				_pad_button("jump3", m.axis_value > 0.5)
			JOY_AXIS_TRIGGER_RIGHT:
				_pad_button("attack3", m.axis_value > 0.5)
		return
	var b := e as InputEventJoypadButton
	if b and PAD_BUTTONS.has(b.button_index):
		_pad_button(String(PAD_BUTTONS[b.button_index]), b.pressed)


## A stick near the middle counts as let go; past that, 0..1 again.
static func _dead(v: float) -> float:
	return 0.0 if absf(v) < PAD_DEAD else signf(v) * (absf(v) - PAD_DEAD) / (1.0 - PAD_DEAD)


func _pad_held_any(ids: Array) -> bool:
	for id in ids:
		if _pad_held.get(id, false):
			return true
	return false


## The left stick or the d-pad moved: walk (and fly up or down) that way.
func _pad_walk() -> void:
	var x := _dead(float(_pad_axes.get(JOY_AXIS_LEFT_X, 0.0)))
	x += (1.0 if _pad_held.get("right", false) else 0.0) - (1.0 if _pad_held.get("left", false) else 0.0)
	x = snappedf(clampf(x, -1.0, 1.0), 0.1)      # (a stick sends lots of tiny changes: only real ones go)
	var fly := -_dead(float(_pad_axes.get(JOY_AXIS_LEFT_Y, 0.0)))
	fly += (1.0 if _pad_held_any(["up", "jump", "jump2", "jump3"]) else 0.0) - (1.0 if _pad_held.get("down", false) else 0.0)
	fly = snappedf(clampf(fly, -1.0, 1.0), 0.1)
	var changed: bool = hud != null and x != hud.pad_move or fly != _pad_fly
	if hud:
		hud.pad_move = x
	_pad_fly = fly
	if changed and playing_uid >= 0:
		var c := {"cmd": "input", "move": _move_dir()}
		if _playing_flyer():
			c.fly = _fly_dir()
		send(c)


## The right stick moved: aim that way from the fighter (further, the harder
## it's pushed). Let go, it stays aimed where it was.
func _pad_look() -> void:
	var v := Vector2(float(_pad_axes.get(JOY_AXIS_RIGHT_X, 0.0)), float(_pad_axes.get(JOY_AXIS_RIGHT_Y, 0.0)))
	var m := v.length()
	if m < PAD_DEAD * 1.6:
		return
	var far := _pad_aim.length()
	if m > 0.5:
		far = lerpf(PAD_AIM_NEAR, PAD_AIM_FAR, clampf((m - 0.5) / 0.45, 0.0, 1.0))
	_pad_aim = v / m * far
	_pad_aiming = true


## One of the pad's buttons (or a trigger pulled past halfway) went down or up.
func _pad_button(id: String, down: bool) -> void:
	var was: bool = _pad_held.get(id, false)
	_pad_held[id] = down
	if was == down or _keys_busy():
		return
	match id:
		"left", "right", "down":
			_pad_walk()
		"up", "jump", "jump2", "jump3":
			_pad_walk()     # (a pterodactyl flies up while it's held)
			if down and playing_uid >= 0 and not _playing_flyer():
				send({"cmd": "input", "move": _move_dir(), "jump": true})
		"attack", "attack2", "attack3", "power":
			if down and id == "power" and _played_down():
				revive_played()
			elif down and Seats.seated(world, playing_uid) and (id in ["power", "attack2"] or not _playing_fighter()):
				# 🪑 in a seat: Y honks, X (a Wiggly: any of them) fires what's on the ride
				var c := _aim_fields({"cmd": "input", "move": _move_dir()}) if _playing_fighter() else {"cmd": "input", "move": _move_dir()}
				c["honk" if id == "power" else "fire"] = true
				send(c)
			elif _playing_fighter():
				var held := _pad_held_any(["attack", "attack2", "attack3", "power"])
				if held != _pad_attack:
					_pad_attack = held
					send(_aim_fields({"cmd": "input", "move": _move_dir(), "attack": held}))
			elif down and playing_uid >= 0 and not (played_fighter() is Fighter):
				send({"cmd": "input", "move": _move_dir(), "special": true})     # a Wiggly's special move
		"stop":
			if down and playing_uid >= 0:
				stop_playing()
		"hop":
			if down and playing_uid >= 0 and Seats.seated(world, playing_uid):
				send({"cmd": "seat", "k": "off", "uid": playing_uid})   # 🪑 B: ⏏️ Hop off
		"play":
			if not down:
				return
			if playing_uid >= 0:
				stop_playing()
			else:
				var s = selected()
				if s is Wiggly or (s is Fighter and s.alive()) or Seats.play_target(world, selected_uid) != selected_uid:
					play_as(selected_uid)


func _left_down(wp: Vector2, e: InputEventMouseButton) -> void:
	if _playing_fighter() and placing == "":
		_pad_aiming = false     # (the mouse aims again)
		send({"cmd": "input", "move": _move_dir(), "attack": true, "ax": wp.x, "ay": wp.y})
		drag = {"mode": "attack"}
		return
	if placing.begins_with("dfs:"):
		# 🌊 Trap Defense: something from the 🛒 Shop (paid for on the host)
		send({"cmd": "defense", "k": "buy", "id": placing.substr(4), "x": wp.x, "y": wp.y})
		if not e.shift_pressed:
			placing = ""
		if hud:
			hud.refresh_tools()
		return
	if placing != "":
		if builds.place_click(wp, e):
			return   # (a whole build: put down where its ghost is)
		send({"cmd": "spawn", "id": placing, "x": wp.x, "y": wp.y, "team": spawn_team, "pers": spawn_pers})
		Settings.add_recent(placing)
		if not (keep_placing or e.shift_pressed):
			placing = ""
		if hud:
			hud.refresh_tools()
			hud.refresh_toybox_recent()
		return
	var th = world.thing_at(wp)
	match tool:
		"grab":
			if kit.press_handle(wp):
				return   # (the ↻ / ⤡ handles round the selected toy)
			if builds.press(th, wp, e):
				return   # (📦 Shift-drag on empty space: a box; or dragging a box-picked group)
			if th == null:
				select(-1)
				if Setpieces.clickable(world, wp):
					send({"cmd": "sp", "x": wp.x, "y": wp.y})   # 🎪 a world toy: a piano key, a lever, the whale...
				drag = {"mode": "pan"}
				return
			select(th.uid)
			var now := Time.get_ticks_msec()
			if _last_click.uid == th.uid and now - int(_last_click.t) < 350:
				send({"cmd": "use", "uid": th.uid})
			_last_click = {"uid": th.uid, "t": now}
			if th is Fighter:
				# by the limb under the mouse (⇧ Shift: the whole fighter, still standing)
				send({"cmd": "grab", "uid": th.uid, "x": wp.x, "y": wp.y, "whole": e.shift_pressed, "part": FighterArt.hit_limb(th, wp)})
			else:
				send({"cmd": "grab", "uid": th.uid, "x": wp.x, "y": wp.y})
			drag = {"mode": "grab", "uid": th.uid}
			kit.grab_anchor(th, wp)
			Input.set_default_cursor_shape(Input.CURSOR_DRAG)
		"glue", "hinge", "rope", "spring", "wire":
			if th == null:
				drag = {"mode": "pan"}
				return
			var ai: int = th.nearest_point(wp) if th is Wiggly else -1
			drag = {"mode": "link", "a": th.uid, "ai": ai, "from": wp}
			if th is Fighter:
				drag.pa = FighterArt.hit_limb(th, wp)   # (a hand, a foot: that end goes on that limb)
		"paint":
			if th:
				send({"cmd": "paint", "uid": th.uid, "color": paint_color.to_html()})
			drag = {"mode": "paint"}
		"resize":
			if th:
				_resize(th, not e.shift_pressed)
		"nail":
			if th is Toy:
				send({"cmd": "nail", "uid": th.uid})
			elif th is Fighter:
				# 📌 the limb under the mouse, to whatever is behind it
				send({"cmd": "nail", "uid": th.uid, "x": wp.x, "y": wp.y, "part": FighterArt.hit_limb(th, wp)})
		"erase":
			if th:
				send({"cmd": "erase", "uid": th.uid})
				if th.uid == selected_uid:
					select(-1)
			else:
				send({"cmd": "unplatform", "x": wp.x, "y": wp.y})
			drag = {"mode": "erase", "done": {}, "last": wp}
		"platform":
			drag = {"mode": "platform", "from": wp}
		"wand":
			kit.wand_down(wp, e.shift_pressed)


func _left_up(wp: Vector2, _e: InputEventMouseButton) -> void:
	if builds.release(wp):
		drag = {}
		return   # (📦 a box let go of, or a group moved)
	match String(drag.get("mode", "")):
		"attack":
			send({"cmd": "input", "move": _move_dir(), "attack": false, "ax": wp.x, "ay": wp.y})
		"platform":
			var a: Vector2 = drag.from
			if a.distance_to(wp) > 8.0:
				send({"cmd": "platform", "x0": a.x, "y0": a.y, "x1": wp.x, "y1": wp.y, "style": platform_style})
		"grab":
			send({"cmd": "release"})
			Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		"handle":
			kit.move_handle(wp, Input.is_key_pressed(KEY_SHIFT), true)
		"wand":
			kit.wand_up()
		"link":
			var th = world.thing_at(wp)
			var pb := FighterArt.hit_limb(th, wp) if th is Fighter else ""
			# (one fighter's two limbs can be tied together too: wrist to wrist)
			var self_tie: bool = th is Fighter and th.uid == int(drag.a) and pb != String(drag.get("pa", "")) and pb != ""
			if th and (th.uid != int(drag.a) or self_tie):
				var bi: int = th.nearest_point(wp) if th is Wiggly else -1
				var from: Vector2 = drag.from
				var lc := {"cmd": "link", "kind": tool, "a": int(drag.a), "ai": int(drag.ai), "b": th.uid, "bi": bi,
					"ax": from.x, "ay": from.y, "bx": wp.x, "by": wp.y}
				if drag.has("pa"):
					lc.pa = drag.pa
				if pb != "":
					lc.pb = pb
				send(lc)
			elif hud:
				hud.toast("Let go on a different thing to connect them.")
	drag = {}


## Stops whatever the mouse was doing without finishing it (another button
## went down, or a pop-up opened): lets go of a held thing (on the host too,
## over Wi-Fi) and stops attacking. A platform or link half-drawn is dropped.
func _drop_drag() -> void:
	match String(drag.get("mode", "")):
		"grab":
			send({"cmd": "release"})
			Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		"attack":
			send({"cmd": "input", "move": _move_dir(), "attack": false})
		"wand":
			kit.wand_up()
	drag = {}


## A pop-up (❓ Help, ⚙️ Settings, 💾, 📒, 👥) is open: it has the keys and the
## mouse, and the playground waits behind it.
func _popup_open() -> bool:
	return hud != null and hud.has_modal()


## The keys while a pop-up is open: Esc (or H for ❓ Help) closes it; letting
## go of a walk key still stops whoever you play as. Nothing else reaches the
## world (Delete, Space, the number keys...).
func _popup_key(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null:
		return
	if not k.pressed:
		_key_up(k)
	elif not k.echo and (k.keycode == KEY_ESCAPE or (k.keycode in [KEY_H, KEY_SLASH] and hud.modal.has_meta("help"))):
		hud.close_top()


func _mouse_motion(e: InputEventMouseMotion) -> void:
	var wp := cam.screen_to_world(e.position)
	if _pad_aiming and e.relative.length() > 3.0:
		_pad_aiming = false     # 🎮 the mouse moved: it aims again (not the right stick)
	match String(drag.get("mode", "")):
		"pan":
			cam.pan(e.relative)
		"grab":
			_send_drag(wp, Input.is_key_pressed(KEY_SHIFT))
		"paint":
			var th = world.thing_at(wp)
			if th and th.get("paint") != paint_color:
				send({"cmd": "paint", "uid": th.uid, "color": paint_color.to_html()})
		"erase":
			kit.erase_swipe(wp)   # ✂️ swiped across a rope, spring or wire: snip it
			var th = world.thing_at(wp)
			if th and not drag.done.has(th.uid):
				drag.done[th.uid] = true
				send({"cmd": "erase", "uid": th.uid})
		"handle":
			kit.move_handle(wp, Input.is_key_pressed(KEY_SHIFT))
		"wand":
			kit.wand_move(wp)


func _send_drag(wp: Vector2, whole: bool) -> void:
	var now := Time.get_ticks_msec()
	if mode == "client" and now - _grab_t < 30:
		return
	_grab_t = now
	send({"cmd": "drag", "x": wp.x, "y": wp.y, "whole": whole})


func _resize(th, grow: bool) -> void:
	if th == null or not is_instance_valid(th):
		return   # (gone already: a button on the bar clicked as it went)
	var s: float = th.size if th is Wiggly or th is Fighter else th.size_scale
	s = s * (1.18 if grow else 1.0 / 1.18)
	send({"cmd": "resize", "uid": th.uid, "s": s})


func _key(e: InputEventKey) -> void:
	var k := e.keycode
	if (e.ctrl_pressed or e.meta_pressed) and k == KEY_Z:
		send({"cmd": "undo"})
		return
	if builds.key(e):
		return   # (📋 Ctrl+C / Ctrl+V, and Delete with a box-picked group)
	if playing_uid >= 0:
		match k:
			KEY_ESCAPE, KEY_C:
				stop_playing()
				return
			KEY_W, KEY_UP, KEY_SPACE:
				if _playing_flyer():
					send({"cmd": "input", "move": _move_dir(), "fly": _fly_dir()})
				else:
					send({"cmd": "input", "move": _move_dir(), "jump": true})
				return
			KEY_S, KEY_DOWN:
				if _playing_flyer():
					send({"cmd": "input", "move": _move_dir(), "fly": _fly_dir()})
					return
			KEY_R:
				if _played_down():
					revive_played()     # 💖 knocked out: back up again
					return
			KEY_F:
				if Seats.seated(world, playing_uid):
					# 🪑 in a seat: fires what's on the ride (nothing there: the usual)
					send(_aim_fields({"cmd": "input", "move": _move_dir(), "fire": true}) if _playing_fighter() else {"cmd": "input", "move": _move_dir(), "fire": true})
				elif _playing_fighter():
					send(_aim_fields({"cmd": "input", "move": _move_dir(), "attack": true}))
				else:
					send({"cmd": "input", "move": _move_dir(), "special": true})
				return
			KEY_H:
				if Seats.seated(world, playing_uid):
					send({"cmd": "input", "move": _move_dir(), "honk": true})   # 🪑 HONK!
					return
			KEY_A, KEY_D, KEY_LEFT, KEY_RIGHT:
				send({"cmd": "input", "move": _move_dir()})
				return
	match k:
		KEY_SPACE:
			send({"cmd": "pause", "on": not world.paused})
		KEY_TAB:
			if hud:
				hud.toggle_drawer("toybox")
		KEY_ESCAPE:
			if placing != "":
				placing = ""
				if hud:
					hud.refresh_tools()
			elif hud and hud.close_top():
				pass
			elif tool != "grab":
				set_tool("grab")
			else:
				select(-1)
		KEY_G:
			send({"cmd": "speed", "v": 1.0 if world.time_scale < 0.9 else 0.3})
		KEY_F:
			if selected_uid >= 0:
				send({"cmd": "use", "uid": selected_uid})
		KEY_C:
			var s = selected()
			if s is Wiggly or (s is Fighter and s.alive()) or Seats.play_target(world, selected_uid) != selected_uid:
				play_as(selected_uid)   # (🪑 a ride: whoever's in its seat)
		KEY_R:
			if selected_uid >= 0:
				send({"cmd": "flip", "uid": selected_uid})
		KEY_N:
			if selected() is Toy or (selected() is Fighter and not selected().nails.is_empty()):
				send({"cmd": "nail", "uid": selected_uid})   # (a fighter: its nails come out)
		KEY_P:
			set_tool("platform")
		KEY_M:
			set_tool("wand")
		KEY_DELETE, KEY_BACKSPACE:
			if selected_uid >= 0:
				send({"cmd": "erase", "uid": selected_uid})
				select(-1)
		KEY_EQUAL, KEY_KP_ADD:
			cam.zoom_at(get_viewport_rect().size * 0.5, 1.2)
		KEY_MINUS, KEY_KP_SUBTRACT:
			cam.zoom_at(get_viewport_rect().size * 0.5, 1.0 / 1.2)
		KEY_H, KEY_SLASH:
			if hud:
				hud.toggle_help()
		_:
			if k >= KEY_0 and k <= KEY_9 and not _playing_fighter():
				var idx := (int(k - KEY_0) + 9) % 10
				set_tool(TOOLS[idx].id)


func _key_up(e: InputEventKey) -> void:
	if playing_uid >= 0 and e.keycode in [KEY_A, KEY_D, KEY_LEFT, KEY_RIGHT]:
		send({"cmd": "input", "move": _move_dir()})
	if _playing_fighter() and e.keycode == KEY_F:
		send({"cmd": "input", "move": _move_dir(), "attack": false})
	if _playing_flyer() and e.keycode in [KEY_W, KEY_S, KEY_UP, KEY_DOWN, KEY_SPACE]:
		send({"cmd": "input", "move": _move_dir(), "fly": _fly_dir()})


func _move_dir() -> float:
	var m := 0.0
	if not _keys_busy():
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			m -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			m += 1.0
	if hud:
		m = clampf(m + hud.pad_move, -1.0, 1.0)
	return m


func _process(dt: float) -> void:
	effects.view_rect = cam.view_rect()
	world.view_rect = world.view_rect  # (the host keeps its own spawn area)
	if world.backdrop:
		world.backdrop.cam_pos = cam.center()
		world.backdrop.cam_zoom = cam.zoom.x
	if _popup_open() and not drag.is_empty():
		_drop_drag()   # (the button will be let go of over the pop-up, not here)
	# camera keys (not while playing as a Wiggly)
	if playing_uid < 0 and not _keys_busy():
		var v := Vector2.ZERO
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			v.x -= 1
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			v.x += 1
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			v.y -= 1
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			v.y += 1
		if v != Vector2.ZERO:
			cam.move_world(v * 620.0 * dt / maxf(0.3, cam.zoom.x) / maxf(0.1, Engine.time_scale))
	builds.process()   # (📦 the ghost of a whole build being put down: nothing to do otherwise)
	# keep a held grab alive and moving even when the mouse is still
	if drag.get("mode", "") == "grab":
		_grab_hold_t(dt)
	elif drag.get("mode", "") == "wand":
		kit.wand_hold(local_pos())   # (the 🪄 wand too)
	# rotate the selected toy with Q / E
	if selected_uid >= 0 and not _keys_busy() and playing_uid < 0:
		var d := (1.0 if Input.is_key_pressed(KEY_E) else 0.0) - (1.0 if Input.is_key_pressed(KEY_Q) else 0.0)
		_rotate_t -= dt
		if d != 0.0 and _rotate_t <= 0.0:
			_rotate_t = 0.05
			send({"cmd": "rotate", "uid": selected_uid, "d": d})
	# playing: keep sending the walk direction to the host
	if playing_uid >= 0:
		if not world.things.has(playing_uid):
			if not ToyKit.inside_cannon(world, playing_uid):
				stop_playing()   # (🎪 in a Circus Cannon you're still you: out you come again)
		elif _follow_id != 0 and not is_instance_id_valid(_follow_id):
			# resized: a new body took its place (and its number), follow that one
			var now_t = world.things.get(playing_uid)
			cam.follow = now_t
			_follow_id = now_t.get_instance_id()
		elif world.things.get(playing_uid) is Fighter and not world.things.get(playing_uid).alive():
			_fighter_down(world.things.get(playing_uid))
		elif _playing_fighter():
			_down_uid = -1   # (💖 Revived: yours again)
			# fighters aim at the mouse, so keep telling the host where it is
			_input_t -= dt
			if _input_t <= 0.0:
				_input_t = 0.06 if mode == "client" else 0.03
				var c := _aim_fields({"cmd": "input", "move": _move_dir()})
				if _playing_flyer():
					c.fly = _fly_dir()
				send(c)
		elif mode == "client":
			_input_t -= dt
			var m := _move_dir()
			if m != _move_sent or (_input_t <= 0.0 and m != 0.0):
				_input_t = 0.15
				_move_sent = m
				send({"cmd": "input", "move": m})
		elif hud and hud.pad_move != 0.0:
			send({"cmd": "input", "move": _move_dir()})
	if selected_uid >= 0 and not world.things.has(selected_uid):
		select(-1)
	cam.look_ahead = _look_ahead()   # (🎮 nothing to look ahead to unless you play a fighter)
	queue_redraw()


var _hold_t := 0.0
func _grab_hold_t(dt: float) -> void:
	_hold_t -= dt
	if _hold_t <= 0.0:
		_hold_t = 0.1
		_send_drag(local_pos(), Input.is_key_pressed(KEY_SHIFT))


func _typing() -> bool:
	var f := get_viewport().gui_get_focus_owner()
	return f is LineEdit or f is TextEdit


## Keys held down are for something else right now: typing, or a pop-up.
func _keys_busy() -> bool:
	return _typing() or _popup_open()


# ----------------------------------------------------------- tool overlay
func _draw() -> void:
	var mp := local_pos()
	if placing.begins_with("dfs:"):
		Defense.draw_ghost(self, world, placing.substr(4), mp)
	elif placing != "" and not builds.has_ghost():
		modulate = Color(1, 1, 1, 1)
		Preview.draw_ghost(self, placing, mp, spawn_team)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	builds.draw(self)   # (📦 the Shift-drag box, and rings round a box-picked group)
	if drag.get("mode", "") == "link":
		var from: Vector2 = drag.from
		var col: Color = {"glue": Color("fdcb6e"), "hinge": Color("dfe6e9"), "rope": Color("c8914f"), "spring": Color("74b9ff"), "wire": Color("5ad66a")}.get(tool, Color.WHITE)
		_dashed(from, mp, col)
		draw_circle(from, 6.0, col, true, -1.0, true)
	if tool == "erase":
		draw_arc(mp, 18.0 / cam.zoom.x, 0, TAU, 24, Color(1, 0.4, 0.4, 0.9), 2.0, true)
	elif tool == "paint":
		draw_circle(mp + Vector2(14, 14) / cam.zoom.x, 7.0 / cam.zoom.x, paint_color, true, -1.0, true)
	# selection ring
	if drag.get("mode", "") == "platform":
		# the shape it'll build: a box, a 🛝 ramp's slope, a ⬆️ one-way ledge
		var shape := WorldTerrain.brush_poly(drag.from, mp, platform_style)
		draw_colored_polygon(shape, Color(1.0, 0.85, 0.4, 0.35))
		draw_polyline(Art.closed(shape), Color(1.0, 0.85, 0.4, 0.95), 2.0 / maxf(0.4, cam.zoom.x), true)
	elif tool == "platform":
		draw_rect(Rect2(mp - Vector2(6, 6) / cam.zoom.x, Vector2(12, 12) / cam.zoom.x), Color(1.0, 0.85, 0.4, 0.9))
	var s = selected()
	if s:
		var c: Vector2 = s.com if s is Wiggly else (s.center() if s is Fighter else s.global_position)
		var r: float = (s.radius() * 1.35) if s is Wiggly else ((s.radius() + 12.0) if s is Fighter else (s.bound_radius() + 10.0))
		var tm := Time.get_ticks_msec() / 1000.0
		for i in 12:
			var a := tm * 1.2 + TAU * i / 12.0
			draw_arc(c, r, a, a + 0.3, 6, Color(1.0, 0.85, 0.3, 0.95), 3.0 / maxf(0.4, cam.zoom.x), true)
	# hover rims, the Wire tool's glows, 🤝 Equip, the drag tether, ↻ / ⤡ handles, the 🪄 swirl
	kit.draw(self, mp)
	_draw_limb_hover(mp)


	if net:
		_draw_friends()


## With a tool that takes hold of one limb (✋ 🧴 🔩 🪢 🌀 📌) over a fighter: that
## limb glows, with a dot on the joint it turns at.
func _draw_limb_hover(mp: Vector2) -> void:
	if placing != "" or not (tool in ["grab", "glue", "hinge", "rope", "spring", "nail"]):
		return
	var mode_now := String(drag.get("mode", ""))
	if not (mode_now in ["", "link"]):
		return
	var f = kit.hover if kit.hover != null and is_instance_valid(kit.hover) else null
	if not (f is Fighter) or world.things.get(f.uid) != f:
		return
	FighterArt.draw_hover(self, f, FighterArt.hit_limb(f, mp), cam.zoom.x)
	if mode_now == "link" and int(drag.a) == f.uid and drag.has("pa"):
		FighterArt.draw_hover(self, f, String(drag.pa), cam.zoom.x)


## Friends' cursors, names, emotes, and name tags over Wigglies they play as.
func _draw_friends() -> void:
	var list: Array = net.players_snapshot() if mode == "host" else net.players
	var me: int = 1 if mode == "host" else int(net.my_id)
	var inv := 1.0 / maxf(0.2, cam.zoom.x)
	for p in list:
		var pid := int(p.get("id", 0))
		var col: Color = p.get("col", Color.WHITE)
		var nm := String(p.get("name", "?"))
		var ctrl := int(p.get("ctrl", -1))
		if ctrl >= 0 and pid != me:
			var wg = world.things.get(ctrl)
			if wg is Wiggly:
				_tag(wg.com + Vector2(0, -wg.radius() - 34.0), nm, col, inv, true)
		var cur = p.get("cur")
		var emo := int(p.get("emo", -1))
		if pid == me:
			cur = local_pos()
		elif cur == null:
			continue
		var c: Vector2 = cur
		if pid != me:
			draw_set_transform(c, 0.0, Vector2(inv, inv))
			draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(0, 22), Vector2(6, 16), Vector2(15, 16)]), col)
			draw_polyline(PackedVector2Array([Vector2.ZERO, Vector2(0, 22), Vector2(6, 16), Vector2(15, 16), Vector2.ZERO]), Color(0, 0, 0, 0.7), 1.5, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			_tag(c + Vector2(14, 34) * inv, nm, col, inv, false)
		if emo >= 0 and emo < NetCommon.EMOJI.size():
			var age := float(p.get("age", 0.0))
			draw_set_transform(c + Vector2(10, -24 - age * 28.0) * inv, sin(age * 6.0) * 0.15, Vector2(inv, inv) * (1.0 + 0.3 * maxf(0.0, 0.3 - age) / 0.3))
			draw_string(Art.font, Vector2(-18, 12), NetCommon.EMOJI[emo], HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color(1, 1, 1, clampf((3.0 - age) / 0.6, 0.0, 1.0)))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _tag(at: Vector2, txt: String, col: Color, inv: float, centered: bool) -> void:
	var fs := 15
	var w := Art.font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 16.0
	draw_set_transform(at, 0.0, Vector2(inv, inv))
	var x := -w * 0.5 if centered else 0.0
	draw_colored_polygon(Art.rr(Rect2(x, -12, w, 24), 12.0), col)
	draw_string(Art.font, Vector2(x + 8, 6), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("1d1b3a"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _dashed(a: Vector2, b: Vector2, col: Color) -> void:
	var d := b - a
	var n := int(d.length() / 14.0)
	for i in n:
		if i % 2 == 0:
			draw_line(a + d * (float(i) / n), a + d * (float(i + 1) / n), col, 3.0 / maxf(0.4, cam.zoom.x), true)
