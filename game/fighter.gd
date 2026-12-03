class_name Fighter
extends Node2D
## A person, animal or dinosaur that fights. Standing (tier 0): one upright
## physics body with drawn, animated limbs (robust walking and AI). Grabbed,
## nailed, tied up or getting up (tier 1): a ragdoll of real jointed parts
## with muscles (FighterRig). Knocked over or KO'd (tier 2): the same ragdoll,
## floppy, that flies and tumbles. Gets back up if it's only knocked down.
## All the state lives here. Some of the work is in helpers next door that
## take the fighter: FighterRagdoll (building the ragdoll, and lying still once
## knocked out), FighterRig (its muscles), FighterStatus (what toys and powers
## do to us) and FighterAI (thinking and fighting). What runs for every
## fighter every physics step stays here (_step, _act, _effects_step,
## _solve_limits, _rest_check, and wind, magnets, beams and fire), as
## GDScript reads an object's own variables much faster than another's.

const LAYER := 16
const MAX_BEND_SPEED := 14.0  # rad/s: the fastest a ragdoll joint is pushed back inside its limits
# px: a ragdoll joint pulled further apart than this gets put back together.
# Squeezed in a heap (or jammed into the ground) a joint can be dragged apart,
# and a pin joint pulls back harder the further apart it is: a few hundred
# pixels apart, the pull flung the limb, the limb flung its neighbours, and a
# whole heap went flying out of the world in one step.
const TEAR := 24.0
const RAG_PARTS := ["head", "torso", "uarm_b", "larm_b", "thigh_b", "shin_b", "thigh_f", "shin_f", "uarm_f", "larm_f"]
const METAL_HELMETS := ["army", "knight", "viking"]
const TUMBLE_WIND := 430.0    # px/s: wind this strong blows a standing fighter off its feet
const MAX_FREEZE := 4.0       # fighters only stay frozen this long (then the ice pops)
# A knocked-out ragdoll that has come to a stop lies still: its bodies are
# frozen in place, so a heap of them costs nothing until something moves them
# (see _rest_check and wake). Left alone they never quite stopped: their
# joints, the ground and their neighbours kept nudging each other, and every
# bump made a puff of dust. (Their speed jumps about too much to go by, so it
# goes by how far they get.)
const REST_BODY := 15.0       # px: the torso stays this close to where it was...
const REST_LIMB := 30.0       # ...and every other part this close...
const REST_AFTER := 1.0       # ...for this long, and it lies still.
const REST_ROAM := 80.0       # Or the torso stays this close (a limb that won't stop
const REST_STUBBORN := 3.0    # twitching, or a heap that keeps jostling) for this long.
const REST_GRAVITY := 100.0   # no lying still in (nearly) zero-G: it would hang in mid-air
const REST_CHECK := 0.5       # s: how often one lying still checks it's still lying on something
const SNATCH_MAX := 3.6        # a pterodactyl snatches up people and small animals this light (weight())
const DEFLECT := 0.6           # how often a laser sword bats a bullet away (see deflects)
const RETALIATE := ["brachio"]  # gentle giants (peaceful) that stomp back when hurt on purpose...
const ANGRY_FOR := 7.0          # ...for this long
const GETUP_AFTER := 1.5        # s: knocked over, it starts getting up after this (and once it has slowed down)

var uid := 0
var world: Node = null
var type := "stick"
var def := {}
var beast := false
var team := "red"
var pers := "attack"
var size := 1.0
var hp := 100.0
var max_hp := 100.0
var armor := 0.0
var helmet := ""
var body_armor := false
var shield := false
var weapon_id := ""
var weapon_toy: Toy = null
var state := "stand"            # stand | ragdoll | dead
var body: FighterPart = null
var parts := {}                 # ragdoll parts by name
var pins: Array = []
var limits: Array = []          # [part_a, part_b, min, max]
var facing := 1.0
var aim := 0.0                  # world angle the fighter aims at
var walk := 0.0
var move := 0.0
var swing := 0.0                # melee swing time left
var swing_hit := false
var cool := 0.0
var ammo := 0
var reload_t := 0.0
var target = null
var home := Vector2.ZERO
var down_t := 0.0
var think_t := 0.0
var stuck_t := 0.0
var stuck_x := 0.0             # where we were when the stuck timer started
var wander_t := 0.0
var wander_dir := 0.0
var flash := 0.0
var burning := 0.0
var acid := 0.0
var mood := "calm"              # calm angry scared hurt ko
var t := 0.0
var player_id := -1
var move_input := 0.0
var fly_input := 0.0            # played flyers: up (1) or down (-1), from W/S
var want_jump := false
var want_attack := false
var aim_point := Vector2.ZERO
var kos := 0
var puppet := false
var net := {}                   # puppet pose from the host
var grounded := false
var paint := Color(0, 0, 0, 0)
var charge_t := 0.0
var held_by := {}               # player id -> true while grabbed
var dead_t := 0.0
var hair := Color("3b2a1a")
var _voice_t := 0.0
var hit_t := 0.0               # melee: time until the swing lands
var _hit_wd := {}              # melee: the weapon that swing is with
# What toys and Wiggly powers are doing to us. A friend's screen only gets
# `mood`, so these ride along in it too ("angry+ice+wet", see _show_status).
var frozen_t := 0.0            # stuck in an ice block (Frosty, Freeze Bomb)
var bubble_t := 0.0            # floating up in a bubble (Bubble Maker, Bubble Bomb)
var stun_t := 0.0              # zapped: twitching, can't do anything (Zappy)
var goo_t := 0.0               # gummed up and slow (Gummy, Glue Bomb)
var lift_t := 0.0              # carried off by a tractor beam
var wet := 0.0                 # water and rain: puts fire out, zaps hurt more
var wind := Vector2.ZERO       # how fast fans, Big Wind and magnets push us this step (px/s)
var _wind_next := Vector2.ZERO
var yank_t := 0.0              # a magnet tugging at our metal weapon (1 = it flies off)
var _thud_t := -1.0            # when a soft bump last hurt our ragdoll
var _soft := false             # knocked over by a toy or power: bumps hurt less until we're up
var _launch_t := -1.0          # when a driving car last flipped us
var _jelly_t := -1.0           # when a Wiggly last bumped into us
var _blind_t := 0.0            # how long a wall has blocked our shot
var _resting := false          # knocked out and lying still: our bodies are frozen
var jolted := false            # a piece of our ragdoll was thrown impossibly far and put back (see _solve_limits)
var _rest_t := 0.0             # how long every part has stayed put
var _still_t := 0.0            # how long the torso has stayed put
var _rest_at := {}             # where each part was when it started staying put
var _roam_at := Vector2.INF    # where the torso was when it started staying put
var _support_t := 0.0          # lying still: time until we check we're still lying on something
var _steam_t := -1.0           # when we last made a puff of steam (see _steam)
var angry_t := 0.0             # a gentle giant that was hurt: stomping mad for a while (see RETALIATE)
var carrying: Fighter = null   # a pterodactyl flying off with someone (see FighterAI.snatch)
var _bounce_t := -1.0          # when a Bloop last bounced us (see bounce)
var carry_t := 0.0
var snatch_cd := 0.0
var _pic_key: Array = []       # what we looked like when last drawn, lying still or frozen (see _same_picture)
# An awake ragdoll (tier 1: see FighterRig)
var rig := false               # our ragdoll has muscles
var muscle := 0.0              # how strong they are right now (0..1)
var rig_mode := ""             # getup | dangle | brace | tied | hold | stumble (FighterRig)
var rig_t := 0.0               # how long we've been doing that
var flopped := false           # 🤸 Flop: lying floppy until 🧍 Stand
var nails: Array = []          # 📌 limbs nailed to the world or a toy: {part, pin, post, on, at} (FighterRig.toggle_nail)
var held_part := ""            # the limb someone's holding us by
var _tgt := PackedFloat32Array()   # each joint's target bend (FighterRig.targets: the muscles in _solve_limits)
var _tgt_at := -100            # physics frame they were worked out
var _hold := PackedFloat32Array()  # a pose struck while paused (FighterRig.pose_drag)
var _lean := 0.0               # bracing: how far we lean back
var _pull := Vector2.ZERO      # bracing: where we're pulled, from the shoulder
var _brace_t := 0.0            # bracing: how long we've held on
var _feet_hit := 0             # feet on the ground this step (FighterRig._support)
var _ground_v := Vector2.ZERO  # how fast what we stand on moves
var _tug := 0.0                # how hard what's tied to us pulled us up last step (Link, FighterRig.lifted)
var _lifted_t := 0.0           # pulled up off our feet just now
var _tied := false             # tied to ourselves (FighterRig.tied)...
var _tied_at := -10.0          # ...as of then
var _limbs := {}               # where each part is drawn standing, this step (see limb_xform)
var _limbs_at := -1
# A beast's jaws, trunk and tail (BeastAI), and riding in one's saddle
var beast_job := {}            # what it's busy with: fetching, chomping, a trunk throw, spraying, a tail whip
var beast_t := 0.0             # time until it looks round for something to do
var seat := 0                  # the beast whose saddle we're sitting in (BeastAI.ride)
var ride_seat := 0             # 🪑 the Ride Seat (or kart, boat...) we're buckled into (Seats)
# Cartoon limb tricks (FighterTricks): all of it off (`tricks` false) for
# nearly everyone, nearly always, so it costs one check a step.
var tricks := false            # anything below going on
var popped := {}               # 🧩 limbs popped off: "arm_f"/"leg_b"... -> the Toy it is now
var stretch := {}              # part -> px it's stretched like rubber by a pull
var _pull_t := 0.0             # how long a limb's been pulled hard enough to pop
var _pull_frame := -10         # physics frame a grab last pulled a limb
var _creak_t := -10.0          # when a stretched limb last creaked
var plasters := {}             # part -> 1 band-aid, 2 a Medic's heart plaster
var heart_t := 0.0             # the heart plasters glow this long
var _plaster_t := 0.0          # the band-aids stay on this long
var dizzy_t := 0.0             # bonked on the head: seeing stars
var limp_t := 0.0              # hit on a leg: hopping on one foot...
var _limp_side := "f"          # ...holding up this one
var sore_t := 0.0              # hit on the weapon arm: shaking the sore hand
var _hop_t := 0.0
var helmet_v := 0.0            # the armor our helmet gives (it comes off with it)
var shield_v := 0.0            # and our shield
var shield_paint := Color(0, 0, 0, 0)
var gear := {}                 # 🎒 what we wear: "back" -> jetpack | parachute, "feet" -> bouncy_boots
var jet_t := 0.0               # 🚀 thrusting this much longer
var jetting := false
var _puff_t := -10.0
var chute := false             # 🪂 open
var _chute_t := 0.0
var _catch := {}               # 🤲 hanging on a rope or a ledge (FighterTricks.maybe_catch)
var _catch_at := -10.0         # when we last let go
var _grip: PinJoint2D = null   # an awake ragdoll's weapon, jointed to its hand (FighterRig.grip)
var _grip_t := 0.0
var _trick_key := 0            # bumped when how it looks changes (see _same_picture)
# 😊 Cartoon charm (FighterCharm, drawn by CharmArt): only drawn, worked out
# once a drawn frame (never in a physics step), nothing a fight depends on.
var style_hat := ""            # 🎩 top | crown | cap | bow | party: just a look (saved, and a friend sees it)
var style_wrap := ""           # 🧣 scarf | 🦸 cape: flows behind (_rope)
var _cheer := false            # 🎉 our team just won: arms up waving, hopping (drawn so: FighterArt)
var _hop := 0.0                # px: cheering, hopped up this high
var _sq := 0.0                 # squashed (+) or stretched (-) right now...
var _sq_v := 0.0               # ...and how fast it's springing back
var _fall := 0.0               # px/s: falling this fast (how hard we'll land)
var _air := false              # off the ground last frame
var _shake := 0.0              # px: 🥶 shivering this far to the side
var _charm_on := false         # squashed, hopping or shivering: drawn so (FighterCharm.body_xf)
var _look := Vector2.ZERO      # 👀 where our eyes look
var _was_c := Vector2.INF      # where we were last frame...
var _vel := Vector2.ZERO       # ...and how fast we're going
var _ghosts := PackedVector2Array()   # 💨 the speed trail: a few copies of us, two ends a part...
var _ghost_w := PackedFloat32Array()  # ...and how thick each part is
var _ghost_n := 0
var _ghost_i := 0
var _ghost_t := 0.0
var _rope := PackedVector2Array()     # 🧣 the scarf's or cape's points...
var _rope_was := PackedVector2Array() # ...and where they were last frame


func setup(w: Node, fighter_type: String, pos: Vector2, team_id := "", personality := "", s := 1.0) -> void:
	world = w
	type = fighter_type
	def = Catalog.fighter(type)
	beast = String(def.get("kind", "person")) == "beast"
	team = team_id if team_id != "" else String(def.get("team", "red"))
	pers = personality if personality != "" else String(def.get("pers", "attack"))
	size = s * float(def.get("scale", 1.0))
	max_hp = float(def.get("hp", 100.0)) * size * size
	hp = max_hp
	armor = float(def.get("armor", 0.0))
	helmet = String(def.get("helmet", ""))
	shield = bool(def.get("shield", false))
	helmet_v = float(FighterTricks.HATS.get(helmet, 0.0))
	shield_v = 0.1 if shield else 0.0
	home = pos
	position = Vector2.ZERO
	facing = 1.0 if randf() < 0.5 else -1.0
	hair = [Color("3b2a1a"), Color("e1b12c"), Color("8c3b1e"), Color("1e1e1e"), Color("7f8c8d")][randi() % 5]
	t = randf() * 10.0
	z_index = 3
	set_meta("spawn_pos", pos)


func alive() -> bool:
	return state != "dead"


func display_name() -> String:
	return String(def.get("name", type))


func team_color() -> Color:
	return paint if paint.a > 0.0 else Catalog.team_color(team)


func center() -> Vector2:
	if puppet:
		return net.get("c", global_position)
	if state == "stand" and is_instance_valid(body):
		return body.global_position
	var tp = parts.get("torso")
	if tp and is_instance_valid(tp):
		return tp.global_position
	return global_position


func radius() -> float:
	if beast:
		var b: Vector2 = def.body
		return maxf(b.x, b.y + float(def.legs)) * 0.5 * size
	return 46.0 * size


func half_size() -> Vector2:
	if beast:
		var b: Vector2 = def.body
		return Vector2(b.x * 0.5, (b.y + float(def.legs)) * 0.5) * size
	return Vector2(13.0, 46.0) * size


func hit_test(p: Vector2, pad := 0.0) -> bool:
	if puppet or state == "stand":
		if beast:
			return BeastParts.hit_test(self, p, pad)   # (its head, neck, tail and legs too)
		var l := p - center()
		var hs := half_size()
		return absf(l.x) <= hs.x + pad + 4.0 and absf(l.y) <= hs.y + pad
	for part in parts.values():
		if is_instance_valid(part):
			var l: Vector2 = part.to_local(p)
			if part.round_part:
				if l.length() <= part.half.x + pad + 4.0:
					return true
			elif absf(l.x) <= part.half.x + pad + 4.0 and absf(l.y) <= part.half.y + pad + 4.0:
				return true
	return false


## The physics body nearest to `p` (for grabbing and tying ropes).
func body_near(p: Vector2) -> PhysicsBody2D:
	if state == "stand":
		return body
	var best: PhysicsBody2D = null
	var bd := INF
	for part in parts.values():
		if is_instance_valid(part):
			var d: float = part.global_position.distance_squared_to(p)
			if d < bd:
				bd = d
				best = part
	return best


func all_bodies() -> Array:
	if state == "stand":
		return [body] if is_instance_valid(body) else []
	return parts.values().filter(func(b): return is_instance_valid(b))


## Which part of us (head, torso, uarm_f, larm_f, thigh_b, shin_f...) is at
## or nearest `p`, standing or not (see FighterArt.hit_limb).
func limb_at(p: Vector2) -> String:
	return FighterArt.hit_limb(self, p)


## Where part `name` is: a ragdoll's part itself, or standing, where that
## part is drawn (the same space either way: see FighterRagdoll.person_segs).
## (A limb-specific hit, a helmet popping off the head... can go by this too.)
func limb_xform(name: String) -> Transform2D:
	var standing := String(net.get("st", "stand")) == "stand" if puppet else state == "stand"
	if not standing:
		if puppet:
			var e: Array = net.get("parts", {}).get(name, net.get("parts", {}).get("torso", [center(), 0.0, 0.0]))
			return Transform2D(float(e[1]), e[0])
		var p = parts.get(name, parts.get("torso"))
		return p.global_transform if p != null and is_instance_valid(p) else Transform2D(0.0, center())
	var at := Engine.get_physics_frames() * 1000003 + Engine.get_process_frames()
	if at != _limbs_at:
		_limbs_at = at
		_limbs = FighterRagdoll.beast_segs(self, center()) if beast else FighterRagdoll.person_segs(self, center(), pose())
	var e: Array = _limbs.get(name, _limbs.get("torso", [center(), 0.0, 0.0]))
	return Transform2D(float(e[1]), e[0])


## Spot `local` of part `name` (in that part's own space), in the world.
func limb_point(name: String, local: Vector2) -> Vector2:
	return limb_xform(name) * local


## Turns into an awake ragdoll (tier 1: see FighterRig), doing `mode`. False
## if it can't (not standing, or too many already).
func activate(mode: String) -> bool:
	return FighterRig.activate(self, mode)


# ------------------------------------------------------------ bodies
func _mat(fric: float, bounce: float) -> PhysicsMaterial:
	var pm := PhysicsMaterial.new()
	pm.friction = fric
	pm.bounce = bounce
	return pm


func make_standing(at: Vector2, vel := Vector2.ZERO) -> void:
	body = FighterPart.new()
	body.fighter = self
	body.part = "body"
	var hs := half_size()
	body.half = hs
	if beast:
		var rect := RectangleShape2D.new()
		rect.size = hs * 2.0
		var cs := CollisionShape2D.new()
		cs.shape = rect
		body.add_child(cs)
		var b: Vector2 = def.body
		body.mass = maxf(1.0, b.x * b.y / 900.0) * size * size
		BeastParts.standing_shapes(self, body)   # (a Brachiosaurus's neck, to slide down)
	else:
		var cap := CapsuleShape2D.new()
		cap.radius = 12.0 * size
		cap.height = 92.0 * size
		var cs := CollisionShape2D.new()
		cs.shape = cap
		body.add_child(cs)
		body.mass = 3.0 * size * size
	body.lock_rotation = true
	body.physics_material_override = _mat(0.3, 0.0)
	body.collision_layer = LAYER
	body.collision_mask = Toy.LAYER_GROUND | Toy.LAYER_TOYS   # (Wigglies: see WorldPowers.wigglies_vs_fighters)
	# FighterPart._integrate_forces reads the contacts straight from the physics
	# state, which only needs max_contacts_reported. (contact_monitor would also
	# keep a list of touching bodies and hook up to each one's signals as it
	# comes and goes: nothing here uses it, and with piles of ragdolls it's slow.)
	body.max_contacts_reported = 4
	body.can_sleep = false
	if puppet:
		body.global_position = at
	else:
		# Lift the feet out of the ground too, not just the middle. Getting up
		# from lying flat put the feet 50 px deep, and on a seam between two
		# pieces of the ground the body got pushed sideways (into the next
		# piece) instead of up, sank right through and fell out of the world.
		# (against gravity: under Upside Down gravity, down the screen, away
		# from the ceiling, and it's the head end that's clear of it)
		var r := minf(hs.x, hs.y) * 0.9
		var feet := Vector2(0.0, hs.y - minf(hs.x, hs.y))
		if world.gravity_dir().y < -0.5:
			feet = -feet
		body.global_position = FighterRagdoll.clear_spot(self, FighterRagdoll.clear_spot(self, at, r) + feet, r) - feet
	body.linear_velocity = vel
	if def.get("flies", false):
		body.gravity_scale = 0.0
		body.linear_damp = 1.5
	world.bodies.add_child(body)
	state = "stand" if hp > 0.0 else "dead"


## Squeezed deep into the ground: back out on top, standing still (see World._cleanup).
func unbury() -> void:
	FighterRagdoll.unbury(self)


func free_bodies() -> void:
	_resting = false
	FighterRig.unnail(self)
	if tricks:
		FighterTricks.let_go(self, false)
		FighterTricks.drop_limbs(self)
	if _grip:
		FighterRig.ungrip(self, false)
	rig = false
	muscle = 0.0
	if is_instance_valid(body):
		body.queue_free()
	body = null
	for j in pins:
		if is_instance_valid(j):
			j.queue_free()
	pins.clear()
	limits.clear()
	for p in parts.values():
		if is_instance_valid(p):
			p.queue_free()
	parts.clear()


## Joint positions of the standing pose (local, facing right; flip x for facing left).
func pose() -> Dictionary:
	var o := pose_from(walk, clampf(absf(move), 0.0, 1.0) if grounded else 0.6, grounded, aim, swing)
	if tricks and not beast:
		FighterTricks.adjust_pose(self, o)   # (hopping on one leg, shaking a sore hand)
	if ride_seat != 0:
		Seats.sit_pose(self, o)   # 🪑 sitting, hands on the wheel
	return o


## The standing pose with its legs `wk` round their swing (`moving` 0..1: how
## far they swing), on the `ground` or not, aiming at `aim_a`, `swing_t` into
## a blow (an awake ragdoll's muscles reach for poses made this way too).
func pose_from(wk: float, moving: float, ground: bool, aim_a: float, swing_t: float) -> Dictionary:
	var s := size
	var o := {}
	if beast:
		return o
	var hip := Vector2(0, 6) * s
	var sh := Vector2(0, -22) * s
	var legs := {}
	for side in ["f", "b"]:
		var ph := wk + (0.0 if side == "f" else PI)
		var a := sin(ph) * 0.6 * moving + (0.08 if side == "f" else -0.08)
		var k := maxf(0.0, -cos(ph)) * 0.9 * moving + (0.0 if ground else 0.5)
		var knee := hip + Vector2(sin(a), cos(a)) * 19.0 * s
		var foot := knee + Vector2(sin(a - k), cos(a - k)) * 19.0 * s
		legs[side] = [knee, foot]
	o.hip = hip
	o.shoulder = sh
	o.neck = Vector2(0, -26) * s
	o.head = Vector2(0, -36 + sin(wk * 2.0) * 0.8 * moving) * s
	o.knee_f = legs.f[0]
	o.foot_f = legs.f[1]
	o.knee_b = legs.b[0]
	o.foot_b = legs.b[1]
	# arms
	var wt := _wtype()
	var la := aim_a
	if facing < 0.0:
		la = PI - aim_a   # aim in the unflipped frame
	la = wrapf(la, -PI, PI)
	var fdir := Vector2.from_angle(la)
	if wt in ["gun", "launcher", "bow", "flame"]:
		var hand := sh + fdir * 26.0 * s
		o.elbow_f = sh + fdir * 14.0 * s + Vector2(0, 3) * s
		o.hand_f = hand
		o.elbow_b = sh + fdir * 10.0 * s + Vector2(-2, 6) * s
		o.hand_b = sh + fdir * 18.0 * s + Vector2(0, 2) * s
	else:
		var arm_a := 0.55   # resting: down-forward
		if swing_t > 0.0:
			var k2 := 1.0 - swing_t / _swing_time()
			arm_a = lerpf(-2.4, 1.0, ease(k2, 0.4))
		elif wt == "throw" and cool > _rate() - 0.3:
			arm_a = -2.2
		var d := Vector2(cos(arm_a), sin(arm_a))
		o.elbow_f = sh + d * 15.0 * s
		o.hand_f = o.elbow_f + Vector2(cos(arm_a + 0.25), sin(arm_a + 0.25)) * 14.0 * s
		var swing_b := sin(wk) * 0.5 * moving
		var db := Vector2(sin(swing_b) * 0.6 + 0.15, cos(swing_b))
		o.elbow_b = sh + db.normalized() * 15.0 * s
		o.hand_b = o.elbow_b + Vector2(sin(swing_b - 0.3), cos(swing_b - 0.3)) * 14.0 * s
	return o


func flipped(v: Vector2) -> Vector2:
	return Vector2(v.x * facing, v.y)


## Turns the fighter into a floppy ragdoll (knocked over, grabbed, or KO).
## `soft`: knocked over by a toy or a Wiggly power (not a blast or a blow), so
## landing and tumbling only hurt a little until we're back up. (The parts
## and joints are made by FighterRagdoll.)
func ragdoll(impulse := Vector2.ZERO, soft := false) -> void:
	if state != "stand" or puppet:
		return
	if ride_seat != 0 and Seats.belted(self):
		return   # 🪑 buckled into a seat: a cartoon seat belt holds us in
	_soft = soft
	# knocked over: the ice cracks and the bubble pops
	if frozen_t > 0.0:
		thaw(true)
	if bubble_t > 0.0:
		pop_bubble(false)
	var c := body.global_position if is_instance_valid(body) else center()
	var v := body.linear_velocity if is_instance_valid(body) else Vector2.ZERO
	var held := weapon_toy
	# only tripped (a toy, a Wiggly, a kick at the legs): a person hangs on to
	# its weapon a moment, gripped for real (FighterRig.grip), as it goes over
	var keep: bool = soft and hp > 0.0 and not beast and held != null and is_instance_valid(held) \
		and world.fighters().size() <= FighterRig.SCRAMBLE_MAX and FighterRig.room(world)
	if not keep:
		_drop_weapon(v + impulse * 0.6)
	var old: Array = []
	if is_instance_valid(body):
		old.append(body)
		body.queue_free()
	body = null
	if beast:
		FighterRagdoll.make_beast(self, c, v, impulse)
	else:
		FighterRagdoll.make_person(self, c, v, impulse)
	# The weapon we just let go of starts out in our hand, right inside our
	# arm: it mustn't push against our own limbs. (It used to get wedged among
	# them, and a knocked-out fighter's arms and legs never stopped twitching.)
	if held and is_instance_valid(held):
		for p in parts.values():
			held.add_collision_exception_with(p)
	state = "ragdoll" if hp > 0.0 else "dead"
	if keep and not FighterRig.grip(self):
		_drop_weapon(v + impulse * 0.6)
	FighterRagdoll.carry_links(self, old)   # (balloons, ropes and glue stay on)
	down_t = 0.0
	swing = 0.0
	hit_t = 0.0


## Keeps ragdoll joints inside their limits (Godot's own 2D joint limits are
## too soft), and an awake ragdoll's muscles (tier 1: see FighterRig): each
## joint springs toward its target bend (_tgt), critically damped and only
## so strong. (Worked out "stably": from where the spring will have got to
## by the end of the step, not where it is, so a stiff one never overshoots
## and blows up. As a change of speed, not a push, so it's the same for big
## and small, light and heavy.)
func _solve_limits(dt: float) -> void:
	if jolted:
		# One of our pieces was thrown impossibly far and put back (see
		# Toy.stop_wild_jump), but in that same step its joints already
		# yanked the rest of us after it: stop them too, or off they fly.
		jolted = false
		for p in parts.values():
			if is_instance_valid(p):
				p.linear_velocity = Vector2.ZERO
				p.angular_velocity = 0.0
	var tear := TEAR * maxf(1.0, size)
	var mus := muscle if rig and _tgt.size() == limits.size() else 0.0
	var kp := 0.0
	var kv := 0.0
	var den := 1.0
	var most := 0.0
	if mus > 0.0:
		var w := FighterRig.FIRM
		kp = w * w * dt
		kv = 2.0 * FighterRig.DAMP * w * dt + w * w * dt * dt
		den = 1.0 + kv
		most = FighterRig.STRONG * dt
	for i in limits.size():
		var l: Array = limits[i]
		var a: FighterPart = l[0]
		var b: FighterPart = l[1]
		if not is_instance_valid(a) or not is_instance_valid(b):
			continue
		# Pulled apart at the joint (crushed in a heap, or jammed in the
		# ground): put the limb back on before the joint's pull flings it.
		var gap: Vector2 = a.to_global(l[4]) - b.to_global(l[5])
		if gap.length_squared() > tear * tear:
			_joint_torn(l, gap)
		# Measure the bend from the middle of the allowed range. Measured from
		# zero, an angle that wraps past ±PI looked like a huge error and the
		# fix-up spun the limb round and round like a helicopter.
		var lo: float = l[2]
		var hi: float = l[3]
		var half := (hi - lo) * 0.5
		var bend := wrapf(b.rotation - a.rotation, -PI, PI)
		var rel := wrapf(bend - (lo + hi) * 0.5, -PI, PI)
		var err := 0.0
		if rel < -half:
			err = rel + half
		elif rel > half:
			err = rel - half
		var tg := _tgt[i] if mus > 0.0 else FighterRig.NO_MUSCLE
		if err == 0.0 and tg == FighterRig.NO_MUSCLE:
			continue
		var sa := PhysicsServer2D.body_get_direct_state(a.get_rid())
		var sb := PhysicsServer2D.body_get_direct_state(b.get_rid())
		if sa == null or sb == null:
			continue
		var ia := sa.inverse_inertia
		var ib := sb.inverse_inertia
		if ia + ib <= 0.0:
			continue
		var wrel := sb.angular_velocity - sa.angular_velocity
		if tg != FighterRig.NO_MUSCLE:
			# the muscle: w' = (w - dt·W²·e) / (1 + 2ζW·dt + W²·dt²)
			var e := wrapf(bend - tg, -PI, PI)
			var dw := clampf(-(kp * e + wrel * kv) / den * mus, -most, most)
			var mi := dw / (ia + ib)
			sa.angular_velocity -= mi * ia
			sb.angular_velocity += mi * ib
			wrel += dw
			if err == 0.0:
				continue
		# Bend back towards the limit, but not too hard: a limb far past its
		# limit used to be flung back at 100+ rad/s, overshoot, and whirl
		# round like a helicopter.
		var desired := clampf(-err * 0.3 / dt, -MAX_BEND_SPEED, MAX_BEND_SPEED)
		if (err > 0.0 and wrel > desired) or (err < 0.0 and wrel < desired):
			var imp := (desired - wrel) / (ia + ib)
			sa.angular_velocity -= imp * ia
			sb.angular_velocity += imp * ib


## A joint pulled apart by `gap` (more than TEAR): the limb goes back on,
## moving as the part it hangs from does. (Stretchy limbs that pop off and
## spring back would start here.)
func _joint_torn(l: Array, gap: Vector2) -> void:
	var a: FighterPart = l[0]
	var b: FighterPart = l[1]
	b.global_position += gap
	b.linear_velocity = a.linear_velocity
	b.angular_velocity = a.angular_velocity


## Back on our feet as one standing body (tier 0). Not while nailed or tied
## to ourselves (we stay a ragdoll).
func stand_up() -> void:
	if state != "ragdoll" or hp <= 0.0 or FighterRig.held_down(self):
		return
	_resting = false
	var g: Vector2 = world.gravity_dir()
	var up := -g if g != Vector2.ZERO else Vector2.UP
	var c := center() + up * 10.0
	var tor = parts.get("torso")
	if rig and tor and is_instance_valid(tor) and absf(wrapf(tor.rotation - (up.angle() + PI * 0.5), -PI, PI)) < 0.5:
		# up on our feet already (an awake ragdoll's scramble): right where we stand
		var segs := FighterRagdoll.beast_segs(self, Vector2.ZERO) if beast else FighterRagdoll.person_segs(self, Vector2.ZERO, pose_from(0.0, 0.0, true, aim, 0.0))
		c = tor.global_position - (segs.torso[0] as Vector2).rotated(up.angle() + PI * 0.5)
	var v: Vector2 = parts.torso.linear_velocity if parts.has("torso") and is_instance_valid(parts.torso) else Vector2.ZERO
	var vg := _ground_v if rig else Vector2.ZERO   # (what an awake one stood on: a moving car...)
	_ground_v = Vector2.ZERO
	if rig:
		v = (v - vg) * 0.6 + vg
	if _grip:
		FighterRig.ungrip(self, true)   # (still holding it: tier 0 puts it in the hand)
	if not _catch.is_empty():
		FighterTricks.let_go(self, false)
	rig = false
	muscle = 0.0
	rig_mode = ""
	if mood == "scared" and alive():
		mood = "calm"
	for j in pins:
		if is_instance_valid(j):
			j.queue_free()
	pins.clear()
	limits.clear()
	var old: Array = parts.values()
	for p in old:
		if is_instance_valid(p):
			p.queue_free()
	parts.clear()
	make_standing(c, v * 0.3 if vg == Vector2.ZERO else v)
	FighterRagdoll.carry_links(self, old)   # (balloons, ropes and glue stay on)
	_soft = false
	_pickup_near(160.0)
	world.fx_event("getup", {"p": c})


## Only knocked over (or 🧍 Stand): getting up. With room for another awake
## ragdoll, a scramble back up with muscles (FighterRig); without, straight
## up as before. Nailed or tied: it can only struggle where it is.
func get_up() -> void:
	if state != "ragdoll" or hp <= 0.0 or puppet:
		return
	if FighterRig.scramble_ok(self) and FighterRig.start(self, "getup"):
		return
	if FighterRig.held_down(self):
		down_t = GETUP_AFTER * 0.5   # (try again in a bit)
		return
	stand_up()


## 🤸 Flop (`on`): floppy until 🧍 Stand (it lies there even unhurt). Off:
## gets back up.
func flop(on: bool) -> void:
	if puppet or not alive():
		return
	flopped = on
	if on:
		if state == "stand":
			ragdoll(Vector2.ZERO, true)
		else:
			FighterRig.go_limp(self)
		mood = "calm"
	elif state == "ragdoll":
		wake()
		down_t = GETUP_AFTER
		get_up()


# ---------------------------------------------------------------- weapons
func _wdef() -> Dictionary:
	if beast:
		return {"type": "beast", "dmg": def.get("dmg", 10.0), "reach": def.get("reach", 30.0), "rate": def.get("rate", 1.0), "knock": def.get("knock", 400.0)}
	if weapon_id == "":
		return {"type": "melee", "dmg": 9.0 * size, "reach": 34.0 * size, "rate": 0.45, "knock": 220.0 * size, "sound": "punch", "fists": true}
	return Catalog.toy(weapon_id).get("weapon", {})


func _wtype() -> String:
	return String(_wdef().get("type", "melee"))


func _rate() -> float:
	return float(_wdef().get("rate", 0.6))


func _swing_time() -> float:
	return clampf(_rate() * 0.6, 0.18, 0.5)


func _reach() -> float:
	var wd := _wdef()
	match String(wd.get("type", "melee")):
		"gun", "launcher", "bow", "throw", "flame":
			return float(wd.get("range", 600.0))
	return float(wd.get("reach", 40.0)) * (size if not beast else 1.0)


func equip(toy: Toy) -> bool:
	if toy == null or not alive():
		return false
	if beast and not (toy.def.has("armor") and String(toy.def.armor.slot) == "helmet"):
		return false   # (a beast can wear a helmet, though: a T-Rex in a Knight's helmet)
	if toy.def.has("armor"):
		var a: Dictionary = toy.def.armor
		# one of each: a second helmet, vest or shield doesn't add more armor
		match String(a.slot):
			"back", "feet":
				return FighterTricks.wear(self, toy, String(a.slot))   # 🎒 a jetpack, a parachute, bouncy boots
			"helmet":
				if helmet != "":
					return false
				FighterTricks.put_on_helmet(self, toy, float(a.value))
				world.remove(toy.uid, false)
				world.fx_event("equip", {"p": center()})
				_trick_key += 1
				return true
			"body":
				if body_armor:
					return false
				body_armor = true
			"shield":
				if shield or popped.has("arm_f"):
					return false
				shield = true
				shield_v = float(a.value)
				shield_paint = toy.paint
		armor = minf(0.7, armor + float(a.value))
		world.remove(toy.uid, false)
		world.fx_event("equip", {"p": center()})
		return true
	if not toy.def.has("weapon") or not FighterTricks.can_hold(self, toy):
		return false   # (an arm popped off: not the weapon hand's, or two-handed)
	_drop_weapon(Vector2(0, -120))
	weapon_id = toy.id
	weapon_toy = toy
	toy.extra.held_by = uid
	toy.collision_layer = 0
	toy.collision_mask = 0
	toy.freeze_mode = RigidBody2D.FREEZE_MODE_KINEMATIC
	toy.freeze = true
	toy.z_index = 6
	ammo = int(toy.def.weapon.get("burst", 0))
	world.fx_event("equip", {"p": center()})
	return true


func _drop_weapon(vel: Vector2) -> void:
	if _grip:
		FighterRig.ungrip(self, false)
	if weapon_toy and is_instance_valid(weapon_toy):
		var t2 := weapon_toy
		t2.extra.erase("held_by")
		t2.collision_layer = Toy.LAYER_TOYS
		t2.collision_mask = Toy.LAYER_GROUND | Toy.LAYER_TOYS | Toy.LAYER_WIGGLIES | LAYER
		t2.z_index = 1
		t2.freeze = false
		t2.update_freeze()
		t2.linear_velocity = vel + Vector2(randf_range(-80, 80), -60)
		t2.angular_velocity = randf_range(-10, 10)
		t2.set_meta("dropped_by", uid)
	weapon_toy = null


func _pickup_near(r: float) -> void:
	if beast or weapon_toy != null:
		return
	var best: Toy = null
	var bd := r
	for t2 in world.toys():
		if t2.def.has("weapon") and not t2.extra.has("held_by") and FighterTricks.can_hold(self, t2):
			var d: float = t2.global_position.distance_to(center())
			if d < bd and (weapon_id == "" or t2.id == weapon_id or int(t2.get_meta("dropped_by", -1)) == uid) and _loose(t2):
				bd = d
				best = t2
	if best:
		equip(best)
	elif weapon_id != "" and weapon_toy == null:
		weapon_id = ""   # lost it


## A weapon lying about that's free to pick up: not nailed down, frozen in
## ice or floating off in a bubble, not glued, roped or wired to anything,
## and nobody's dragging it about.
func _loose(t2: Toy) -> bool:
	if t2.freeze or t2.nailed or t2.frozen_t > 0.0 or t2.bubble_t > 0.0 or not world.links_of(t2.uid).is_empty():
		return false
	for g in world.grabs.values():
		if int(g.uid) == t2.uid:
			return false
	return true


func _hand_world() -> Vector2:
	if state != "stand" and not puppet:
		var la = parts.get("larm_f")
		return la.to_global(Vector2(0.0, la.half.y)) if la and is_instance_valid(la) else center()
	var o := pose()
	if o.is_empty():
		return center()
	return center() + flipped(o.hand_f)


# --------------------------------------------------------------- damage
func hurt(amount: float, knock := Vector2.ZERO, from = null) -> void:
	if puppet or amount <= 0.0 and knock == Vector2.ZERO:
		return
	if state == "dead":
		wake()
		for p in all_bodies():
			p.apply_central_impulse(knock * p.mass * 0.6)
		return
	var dmg := amount * (1.0 - armor)
	if frozen_t > 0.0:
		# the ice block soaks up half of it, and a big hit smashes it
		dmg *= 0.5
		if amount >= 40.0 or knock.length() > 450.0:
			thaw(true)
	if shield and from != null and is_instance_valid(from) and signf(from.center().x - center().x) == facing:
		dmg *= 0.5
		world.fx_event("clang", {"p": center() + Vector2(facing * 16.0 * size, -10)})
	hp -= dmg
	PlayAim.hit_mark(world, self, from, dmg)   # (🎮 someone playing whoever hit us: a tick on their screen)
	if dmg > 0.5:
		world.quiet_t = 0.0      # the battle's still going (see World.brave)
	flash = 1.0
	if dmg > 4.0 and t - _voice_t > 0.35 and not beast:
		_voice_t = t
		world.fx_event("oof", {"p": center()})
	if from != null and is_instance_valid(from) and from is Fighter and from != self and target == null and pers != "peaceful":
		target = from
	if pers == "peaceful" and type in RETALIATE and from != null and is_instance_valid(from) and from is Fighter and from != self and dmg > 0.5 and hp > 0.0:
		# a gentle giant, hurt on purpose, loses its temper and stomps back
		if angry_t <= 0.0:
			world.fx_event("angry", {"p": center() + Vector2(0, -half_size().y), "v": String(def.get("voice", "trumpet"))})
		angry_t = ANGRY_FOR
		target = from
		mood = "angry"
		_show_status()
	elif pers == "peaceful" and angry_t <= 0.0:
		mood = "scared"
		_show_status()   # keep the ice, bubble… flags for a friend's screen
	var heavy := 260.0 * (maxf(1.0, def.body.x * def.body.y / 1500.0) if beast else size * size)
	if hp <= 0.0:
		hp = 0.0
		_ko(knock, from)
	elif knock.length() > 380.0 + heavy:
		if state == "stand":
			ragdoll(knock / sqrt(maxf(1.0, _mass_k())))
		else:
			FighterRig.go_limp(self)   # (awake: a big hit still knocks us floppy)
			for p in all_bodies():
				p.apply_central_impulse(knock * p.mass * 0.5)
	elif state == "stand" and is_instance_valid(body):
		body.linear_velocity += knock * 0.35 / _mass_k()
	elif state == "ragdoll":
		for p in all_bodies():
			p.apply_central_impulse(knock * p.mass * 0.4)


## A hit landing at `p` (a blow, a bullet): on the head, the weapon arm or a
## leg it does a bit more (FighterTricks.hurt_part: a BONK! and dizzy stars,
## a sore hand, a limp...). `part`: which part it hit, if that's known.
func hurt_at(p: Vector2, amount: float, knock := Vector2.ZERO, from = null, part := "") -> void:
	if puppet or state == "dead":
		hurt(amount, knock, from)
		return
	FighterTricks.hurt_part(self, part if part != "" else FighterTricks.quick_part(self, p), amount, knock, from)


func _mass_k() -> float:
	return maxf(1.0, def.body.x * def.body.y / 1500.0) if beast else size * size


func _ko(knock: Vector2, from) -> void:
	if frozen_t > 0.0:
		thaw(true)
	if state == "stand":
		ragdoll(knock / sqrt(_mass_k()))
	FighterRig.go_limp(self)
	stun_t = 0.0
	lift_t = 0.0
	goo_t = 0.0
	state = "dead"
	mood = "ko"
	dead_t = 0.0
	world.fx_event("ko", {"p": center(), "beast": beast})
	if from != null and is_instance_valid(from) and from is Fighter:
		from.kos += 1
		if from.player_id >= 0 and from.kos >= 5:
			Settings.award("hero")
	world.on_fighter_ko(self, from)   # (who did it: the KO feed, see WorldBattle)


func revive() -> void:
	hp = max_hp
	burning = 0.0
	acid = 0.0
	if frozen_t > 0.0:
		thaw()
	if bubble_t > 0.0:
		pop_bubble(false)
	stun_t = 0.0
	goo_t = 0.0
	if tricks:
		FighterTricks.cure(self)   # (limbs back on, band-aids off)
	if state == "dead":
		state = "ragdoll"
	mood = "calm"
	flopped = false
	down_t = GETUP_AFTER
	if FighterRig.held_down(self):
		get_up()     # (nailed or tied: awake where it is)
	else:
		stand_up()   # 💖 straight back on its feet (no scrambling up)


## `hit`: how fast the other thing was coming at us, pointing at us (its own
## speed, so walking into a resting bowling ball doesn't knock us over).
func on_part_impact(_p: FighterPart, other, closing: float, at: Vector2, hit := Vector2.ZERO) -> void:
	if puppet or _resting:
		return   # (lying still: a bump from just before we froze)
	if bubble_t > 0.0 and closing > 200.0:
		pop_bubble()   # bumped into something: pop!
	if (tricks or other is Toy) and FighterTricks.impact(self, other, closing, at, hit):
		return   # (🟢 bouncy boots: no bumps landing, BOING)
	if state == "stand":
		# a really fast smack hurts whatever it is (landing from high up, a cannon
		# ball, a body thrown by a blast), but not the flailing arms of someone a
		# toy or a Wiggly just knocked over
		var fast := minf((closing - 1050.0) * 0.06, 30.0) if closing > 1050.0 else 0.0
		if other is FighterPart and other.fighter and other.fighter._soft:
			fast = 0.0
		var m := _hitter_mass(other)
		if m > 0.0:
			_bump(other, m, hit, fast)
		elif fast > 0.0:
			hurt(fast, Vector2(0, -closing * 0.3))
		return
	if other is Toy and hit.length() > 30.0 and world.vision_time - _launch_t > 0.6 and other.driving():
		# a driving go-kart or monster truck flips us up and over, BONK!
		_launch_t = world.vision_time
		var ride: Toy = world.things.get(other.parent_uid) if other.parent_uid != 0 and world.things.get(other.parent_uid) is Toy else other
		_soft = true
		for b in all_bodies():
			b.linear_velocity = Vector2(ride.linear_velocity.x * 0.4, -620.0)
	if other is Toy and hit.length() > 150.0 and world.vision_time - _thud_t > 0.5 and not other.driving():
		# something heavy flying into us while we're down (a bowling ball, a
		# cannon ball): it hurts as it would standing up (see _bump), and the
		# landing after it is a soft one
		var m := _hitter_mass(other)
		var dv := hit.length() * m / (m + weight())
		var dmg := clampf((dv - 100.0) * 0.08, 0.0, 35.0)
		if dmg > 0.5:
			_thud_t = world.vision_time
			_soft = true
			hurt(dmg)
	if closing > 520.0:
		if _soft or other is Toy:
			# knocked over by a toy or a Wiggly power (not a blast or a blow), or
			# squashed under a monster truck's wheel: only a little at a time,
			# not a bit for every arm and leg on every bump
			if closing > 600.0 and world.vision_time - _thud_t > 0.5:
				_thud_t = world.vision_time
				hurt(minf((closing - 520.0) * 0.035, 4.0))
		else:
			hurt((closing - 520.0) * 0.035)
		if closing > 700.0:
			world.fx_event("thud", {"p": at, "v": closing, "m": 2.0})
	if other is JellyPoint and other.wiggly and other.wiggly.kind == "bloop" and closing > 220.0 and other.wiggly.com.y > at.y:
		# tumbling down onto a Bloop: BOING (a living trampoline)
		var up: Vector2 = -world.gravity_dir() if world.gravity_dir() != Vector2.ZERO else Vector2.UP
		if bounce(up * clampf(closing * 0.9 + 300.0, 550.0, 1100.0)):
			world.fx_event("boing", {"p": at, "big": true})
	if other is Toy and other.id == "landmine":
		ToyLogic.trigger(world, other)


## How heavy the thing that hit us is (0 = the ground, a platform or anything
## nailed down). A ride counts with its wheels, a flying ragdoll with its whole body.
func _hitter_mass(other) -> float:
	if other is Toy:
		if other.freeze or other.extra.has("proj") or other.def.has("weapon") or other.def.has("armor"):
			return 0.0   # nailed or frozen; bullets and blades have their own rules
		var m: float = other.mass
		if other.parent_uid != 0:
			var ride = world.things.get(other.parent_uid)
			if ride is Toy:
				m += ride.mass + other.mass   # a wheel brings the whole car with it
		elif String(other.def.get("build", "")) == "car":
			m *= 1.4
		return m
	if other is FighterPart and other.fighter and is_instance_valid(other.fighter) and other.fighter != self:
		return other.fighter.weight()
	return 0.0


## Something heavy and fast ran into us while we were standing: the heavier and
## faster it is (and the lighter we are), the harder the shove. Big enough and
## we go flying; it only hurts a bit.
func _bump(other, m: float, hit: Vector2, fast: float) -> void:
	var spd := hit.length()
	var need := knock_speed()
	var car: bool = other is Toy and spd > 0.0 and other.driving()
	if car:
		spd = maxf(spd, 320.0)   # a go-kart or monster truck that's driving bowls people over
	if other is FighterPart and spd > 0.0:
		# a flailing arm isn't a flying body: go by how fast its middle is coming
		var tor = other.fighter.parts.get("torso", other)
		spd = maxf(0.0, (tor.linear_velocity as Vector2).dot(hit / spd)) if is_instance_valid(tor) else 0.0
		need *= 1.6   # only a body really flying (from a blast) knocks others down, not one just falling over
	var dv := spd * m / (m + weight())
	var dmg := maxf(fast, clampf((dv - 100.0) * 0.08, 0.0, 35.0))
	if dv < need:
		if dmg > 0.0:
			hurt(dmg)
		return
	var dir := hit.normalized() if hit != Vector2.ZERO else Vector2(-facing, 0)
	if car:
		# up and over the bonnet, and the car drives on underneath
		_launch_t = world.vision_time
		var ride: Toy = world.things.get(other.parent_uid) if other.parent_uid != 0 and world.things.get(other.parent_uid) is Toy else other
		shove(Vector2(ride.linear_velocity.x * 0.4, -620.0), dmg)
	else:
		shove((dir + Vector2(0, -0.5)).normalized() * dv * 1.1, dmg)
	world.fx_event("bowled", {"p": center(), "v": dv})


## A Wiggly rolling or flying into us while we stand (WorldPowers.wigglies_vs_fighters):
## `rel` is how fast it's coming at us along `dir`. Big and fast bowls us over,
## anything else is a soft bump that bounces it off. It hardly hurts: jelly is soft.
func jelly_bump(w: Wiggly, rel: float, dir: Vector2) -> void:
	if puppet or state != "stand" or not is_instance_valid(body) or world.vision_time - _jelly_t < 0.4:
		return
	_jelly_t = world.vision_time
	var m := float(w.def.mass) * Wiggly.N * w.size * w.size
	var dv := rel * m / (m + weight())
	if dv >= knock_speed() * 1.4:
		shove((dir + Vector2(0, -0.5)).normalized() * dv * 1.1, clampf((dv - 100.0) * 0.025, 0.0, 10.0))
		world.fx_event("bowled", {"p": center(), "v": dv})
	elif frozen_t <= 0.0:
		body.linear_velocity += Vector2(dir.x, minf(dir.y, 0.0)) * dv * 0.6
	# the Wiggly loses some of its speed to us and bounces off a little
	w.add_velocity(-dir * rel * minf(1.0, weight() / (m + weight()) * 1.6))


# ------------------------------------------------------- toys and powers
## Body weight (the same as the standing body's mass).
func weight() -> float:
	if beast:
		var b: Vector2 = def.body
		return maxf(1.0, b.x * b.y / 900.0) * size * size
	return 3.0 * size * size


## How fast a shove has to be to knock us off our feet (beasts stand firmer).
func knock_speed() -> float:
	return 200.0 if beast else 150.0


## How much metal we wear: magnets pull it and zaps love it.
func metal() -> float:
	var m := 0.0
	if helmet in METAL_HELMETS:
		m += 1.0
	if body_armor:
		m += 1.0
	if shield:
		m += 1.0
	return m


## Frozen, floating, zapped or carried off: no walking or fighting just now.
func helpless() -> bool:
	return frozen_t > 0.0 or bubble_t > 0.0 or stun_t > 0.0 or lift_t > 0.0


# (in fighter_status.gd: FighterStatus)
## Thrown by a toy, a Wiggly or a ground pound: `dv` is how fast it throws us.
func shove(dv: Vector2, dmg := 0.0, from = null) -> void:
	FighterStatus.shove(self, dv, dmg, from)


## Frosty or a Freeze Bomb: an ice block, right where we are.
func set_frozen(sec: float) -> void:
	FighterStatus.set_frozen(self, sec)


## The ice melts (or gets smashed).
func thaw(smash := false) -> void:
	FighterStatus.thaw(self, smash)


## Caught in a bubble: floats up, helpless, until it pops.
func set_bubble(sec: float) -> void:
	FighterStatus.set_bubble(self, sec)


func pop_bubble(fall := true) -> void:
	FighterStatus.pop_bubble(self, fall)


## Zappy: a shock that stuns us for a moment.
func zap(power := 1.0) -> void:
	FighterStatus.zap(self, power)


## Gummy or a Glue Bomb: sticky and slow for a while.
func stick(sec: float) -> void:
	FighterStatus.stick(self, sec)


# (what goes on every physics step while it lasts stays here, where it runs
# quicker: wind, magnets, beams, fire and steam, and counting it all down)
## Fans, Big Wind and magnets: `push` is how fast the air (or the pull) would
## carry a person. Lighter fighters go faster, a T-Rex hardly moves.
func blow(push: Vector2, dt: float) -> void:
	if puppet or frozen_t > 0.0:
		return
	var k := clampf(3.0 / weight(), 0.15, 2.5)
	if state == "stand":
		_wind_next += push * k
	else:
		_soft = true
		wake()
		for p in all_bodies():
			p.linear_velocity += push * k * dt * 3.0


## Hover Saucer's tractor beam: drifts us toward `want` (heavy dinos rise slower).
func beam(want: Vector2, dt: float) -> void:
	if puppet or frozen_t > 0.0:
		return
	if alive():
		lift_t = 0.15
		if state == "stand":
			swing = 0.0
			hit_t = 0.0
			charge_t = 0.0
	if state != "stand":
		_soft = true   # (dropped from up there: a soft landing)
		wake()
	var lift := clampf(sqrt(6.0 / weight()), 0.35, 1.0)
	var to := Vector2(want.x, want.y * lift)
	var g: Vector2 = world.gravity_vec() * dt
	for b in all_bodies():
		b.linear_velocity = b.linear_velocity.lerp(to, minf(1.0, dt * 4.0)) - g


## Blaze and fire: catch fire, unless we're wet (then it just steams, and
## dries off by `dry`). A fire on the ground calls this every step with a
## little `dry` each time, so a soaked soldier steams for a second or so
## before it catches.
func ignite(sec: float, dry := 0.5) -> void:
	if puppet or not alive():
		return
	if frozen_t > 0.0:
		thaw()
		return
	if wet > 0.2:
		wet = maxf(0.0, wet - dry)
		_steam()
		return
	burning = maxf(burning, sec)
	if bubble_t > 0.0:
		pop_bubble()


## A magnet `k` (0..1) close by: metal armor gets pulled toward it, and a
## metal weapon gets tugged until it flies out of our hands.
func magnetize(at: Vector2, k: float, dt: float) -> void:
	if puppet or frozen_t > 0.0:
		return
	var to := at - center()
	var m := metal()
	if m > 0.0 and to.length() > 50.0:
		# dragged over to it (and held there), but not pulled off our feet
		blow(to.normalized() * minf(300.0 * k * minf(m, 2.5), TUMBLE_WIND - 50.0), dt)
	if weapon_toy and is_instance_valid(weapon_toy) and weapon_toy.def.get("metal", false):
		yank_t += dt * (0.6 + k * 2.4)
		if yank_t >= 1.0:
			yank_t = 0.0
			var w := weapon_toy
			_drop_weapon((at - w.global_position).normalized() * 520.0)
			weapon_id = ""
			world.fx_event("yoink", {"p": w.global_position})


## A puff of steam (fire meeting water), at most a few a second.
func _steam() -> void:
	if world.vision_time - _steam_t > 0.3:
		_steam_t = world.vision_time
		world.fx_event("steam", {"p": center()})


## Counts down what toys and powers did to us (every physics step: the rest
## of what they do is in FighterStatus).
func _effects_step(dt: float) -> void:
	if wet > 0.0:
		wet = maxf(0.0, wet - dt * 0.07)
		if burning > 0.0 and wet > 0.15:
			burning = 0.0
			wet -= 0.25   # putting the fire out dries us off a bit
			_steam()
	if frozen_t > 0.0:
		frozen_t -= dt
		if frozen_t <= 0.0:
			frozen_t = 0.01
			thaw()
	if stun_t > 0.0:
		stun_t -= dt
		if stun_t <= 0.0 and alive():
			mood = "calm"
	if bubble_t > 0.0:
		bubble_t -= dt
		if bubble_t <= 0.0:
			bubble_t = 0.01
			pop_bubble()
	goo_t = maxf(0.0, goo_t - dt)
	if lift_t > 0.0:
		lift_t -= dt
		if lift_t <= 0.0 and alive():
			mood = "calm"
	yank_t = maxf(0.0, yank_t - dt * 0.4)
	snatch_cd = maxf(0.0, snatch_cd - dt)
	if carrying != null and (state != "stand" or not alive()):
		FighterAI.drop_carried(self)   # knocked out of the sky: they fall too
	if angry_t > 0.0:
		angry_t -= dt
		if angry_t <= 0.0 and alive():
			target = null   # calmed down: gentle again
			mood = "calm"


## A friend's screen only gets `mood`: add on what's happening to us
## ("angry+ice+wet") so their copy shows the ice, bubble, sparks and goo too.
func _show_status() -> void:
	var s := mood.get_slice("+", 0)
	if frozen_t > 0.0:
		s += "+ice"
	if bubble_t > 0.0:
		s += "+bubble"
	if stun_t > 0.0:
		s += "+zap"
	if goo_t > 0.0:
		s += "+goo"
	if wet > 0.3:
		s += "+wet"
	if not beast_job.is_empty():
		s += BeastAI.flags(self)   # (what's in its jaws or trunk)
	mood = s


## True if `flag` (ice, bubble, zap, goo, wet) is showing, here or on a friend's screen.
func shows(flag: String) -> bool:
	var m: String = String(net.get("mood", mood)) if puppet else mood
	return m.contains("+" + flag)


## The face part of the mood (angry, scared, frozen, zapped…).
func face() -> String:
	var m: String = String(net.get("mood", mood)) if puppet else mood
	return m.get_slice("+", 0)


# ------------------------------------------------------------------- AI
# (who to go after, aiming and attacking are in fighter_ai.gd: FighterAI)
func enemy_of(o) -> bool:
	if o == self or not (o is Fighter) or not o.alive():
		return false
	if team == "wild" and o.team == "wild":
		return o.type != type and not (o.pers == "peaceful" and pers == "peaceful")
	return o.team != team


# ------------------------------------------------------------- each step
func physics_step(dt: float) -> void:
	if mood.contains("+"):
		mood = mood.get_slice("+", 0)
	wind = _wind_next
	_wind_next = Vector2.ZERO
	if _tug > 0.0:
		# something tied to us pulled us up last step (a balloon bunch, a crane)
		var tug := _tug
		_tug = 0.0
		if (state == "stand" or rig) and alive() and frozen_t <= 0.0:
			FighterRig.lifted(self, tug, dt)
	_step(dt)
	if frozen_t > 0.0 or bubble_t > 0.0 or stun_t > 0.0 or goo_t > 0.0 or wet > 0.3 or not beast_job.is_empty():
		_show_status()


func _step(dt: float) -> void:
	if frozen_t <= 0.0:
		t += dt   # (frozen: the tail and wings stop wagging too)
	flash = maxf(0.0, flash - dt * 4.0)
	cool = maxf(0.0, cool - dt)
	swing = maxf(0.0, swing - dt)
	reload_t = maxf(0.0, reload_t - dt)   # reloading goes on between fights too
	_effects_step(dt)
	if tricks:
		FighterTricks.step(self, dt)   # (a limb popped off, dizzy, a jetpack...)
	if burning > 0.0:
		burning -= dt
		hurt(12.0 * dt)
		if randf() < 0.3:
			world.fx_event("burn", {"p": center() + Vector2(randf_range(-8, 8), randf_range(-30, 10)) * size})
	if acid > 0.0:
		acid -= dt
		hurt(18.0 * dt)
	match state:
		"dead":
			dead_t += dt
			if dead_t > 90.0 and world.auto_clean:
				world.remove(uid, false)
				return
			if _resting:
				# lying still: nothing to do until something moves us (wake), but now and
				# then check that whatever we lie on is still there
				_support_t -= dt
				if _support_t <= 0.0:
					_support_t = REST_CHECK
					if not FighterRagdoll.supported(self):
						wake()
				return
			_solve_limits(dt)
			_rest_check(dt)
			return
		"ragdoll":
			if frozen_t > 0.0:
				return   # an ice block: nothing moves
			if rig:
				FighterRig.step(self, dt)   # (awake: muscles, feet, its weapon; it may stand up)
				if state != "ragdoll":
					return
			_solve_limits(dt)
			down_t += dt
			if not rig:
				if _grip:
					FighterRig.grip_floppy(self, dt)   # (tripped: hanging on to the weapon a moment)
				if hp > 0.0 and not flopped:
					FighterTricks.maybe_catch(self)   # (falling past a rope or a ledge: grab it)
				var tor = parts.get("torso")
				var slow: bool = tor != null and is_instance_valid(tor) and tor.linear_velocity.length() < 70.0
				# (scrambling up takes a moment: it starts that much sooner)
				var wait := GETUP_AFTER - FighterRig.RAMP if down_t > GETUP_AFTER - FighterRig.RAMP and FighterRig.scramble_ok(self) else GETUP_AFTER
				if held_by.is_empty() and not flopped and down_t > wait and slow and lift_t <= 0.0:
					get_up()
			return
	if not is_instance_valid(body) or frozen_t > 0.0:
		return
	if wind.length() > TUMBLE_WIND:
		ragdoll(wind * 0.5, true)   # blown clean off our feet
		return
	if hit_t > 0.0:
		hit_t -= dt
		if hit_t <= 0.0:
			FighterAI.melee_hit(self, _hit_wd)
			# the blow can knock ourselves over (a barrel right next to us)
			if state != "stand" or not is_instance_valid(body):
				return
	_ground_check()
	if not grounded:
		FighterTricks.maybe_catch(self)   # (falling past a rope or a ledge: grab it)
		if state != "stand":
			return
	if carrying != null:
		FighterAI.carry(self, dt)
	if weapon_toy and is_instance_valid(weapon_toy):
		var hand := _hand_world()
		var rot := aim
		var flip := 1.0 if cos(aim) >= 0.0 else -1.0
		if swing > 0.0 and _wtype() == "melee":
			# a blade swings round with the arm, over the top from behind to the
			# front (see pose), pointing on along the forearm, and keeps the
			# same side up all the way round
			var a := _swing_angle() + 0.25
			rot = a if facing > 0.0 else PI - a
			flip = facing
		if weapon_toy.facing != flip:
			weapon_toy.set_facing(flip)   # (it redraws: only when it turns round)
		var xf := Transform2D(rot if flip > 0.0 else rot + PI, hand)
		weapon_toy.global_transform = xf
		PhysicsServer2D.body_set_state(weapon_toy.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, xf)
	elif weapon_id != "":
		weapon_id = ""
	if bubble_t > 0.0:
		# floating off in a bubble, paddling helplessly
		var rise := -85.0 * clampf(sqrt(4.0 / weight()), 0.5, 1.0)
		var drift := Vector2(sin(world.vision_time * 1.7 + uid) * 40.0, rise) + wind * 0.5
		body.linear_velocity = body.linear_velocity.lerp(drift, minf(1.0, dt * 2.5))
		walk += dt * 9.0
		move = 0.0
		return
	if lift_t > 0.0:
		walk += dt * 12.0   # legs kicking in the tractor beam
		move = 0.0
		mood = "scared"
		return
	if stun_t > 0.0:
		move = 0.0
		if randf() < dt * 8.0:
			flash = 0.8
		_locomote(dt)
		return
	if beast and BeastAI.busy(self, dt):
		_locomote(dt)   # (fetching, chomping, a trunk throw...: BeastAI walks it)
		return
	if player_id >= 0:
		FighterAI.player(self, dt)
	elif world.battle_on:
		think_t -= dt
		if think_t <= 0.0:
			think_t = randf_range(0.12, 0.22)
			FighterAI.think(self)
		_act(dt)
	else:
		move = move_toward(move, 0.0, dt * 4.0)
	_locomote(dt)


## Knocked out: once we've come to a stop (and nothing's holding, burning,
## beaming or tying us, and we aren't lying on something that moves), our
## bodies freeze where they are until wake().
func _rest_check(dt: float) -> void:
	if puppet or not held_by.is_empty() or burning > 0.0 or acid > 0.0 or lift_t > 0.0 or frozen_t > 0.0 or not nails.is_empty() \
			or parts.is_empty() or not parts.has("torso") or world.gravity_vec().length() < REST_GRAVITY:
		_rest_t = 0.0
		_still_t = 0.0
		_rest_at.clear()
		_roam_at = Vector2.INF
		return
	var calm := _rest_at.size() == parts.size()
	var on_moving := false
	for k in parts:
		var p = parts[k]
		if not is_instance_valid(p):
			continue
		if p.on_moving:
			on_moving = true
		if calm and p.global_position.distance_to(_rest_at[k]) > (REST_BODY if k == "torso" else REST_LIMB):
			calm = false
	if on_moving:
		# lying on (or against) a Wiggly: it could hop out from under us
		_rest_t = 0.0
		_still_t = 0.0
		_rest_at.clear()
		_roam_at = Vector2.INF
		return
	if calm:
		_rest_t += dt
	else:
		_rest_t = 0.0
		_rest_at.clear()
		for k in parts:
			if is_instance_valid(parts[k]):
				_rest_at[k] = parts[k].global_position
	var tor := center()
	if _roam_at == Vector2.INF or tor.distance_to(_roam_at) > REST_ROAM:
		_roam_at = tor
		_still_t = 0.0
	else:
		_still_t += dt
	if (_rest_t >= REST_AFTER or _still_t >= REST_STUBBORN) and world.links_of(uid).is_empty():
		_resting = true
		for k in parts:
			if is_instance_valid(parts[k]):
				_rest_at[k] = parts[k].global_position
		_support_t = REST_CHECK * (0.5 + float(uid % 7) / 7.0)   # (spread out over the steps)
		for p in parts.values():
			if is_instance_valid(p):
				p.linear_velocity = Vector2.ZERO
				p.angular_velocity = 0.0
				p.freeze_mode = RigidBody2D.FREEZE_MODE_STATIC
				p.freeze = true


# (in fighter_ragdoll.gd: FighterRagdoll)
## Lying still: is any of our parts still touching something?
func _supported() -> bool:
	return FighterRagdoll.supported(self)


## Something hit us while we lay still (World._handle_impacts).
func knocked_while_resting(from: Vector2, closing: float, m: float) -> void:
	FighterRagdoll.knocked_while_resting(self, from, closing, m)


## A knocked-out ragdoll lying still moves again (see FighterRagdoll.wake).
## (Mostly we aren't lying still: that's checked here, quickly.)
func wake(and_neighbours := true) -> void:
	if _resting:
		FighterRagdoll.wake(self, and_neighbours)


func is_resting() -> bool:
	return _resting


func _swing_angle() -> float:
	var k := 1.0 - swing / _swing_time()
	return lerpf(-2.4, 1.0, ease(k, 0.4))


func _ground_check() -> void:
	grounded = false
	var hs := half_size()
	var from := body.global_position + Vector2(0, hs.y - 6.0)
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 16.0 * maxf(1.0, size)), Toy.LAYER_GROUND | Toy.LAYER_TOYS)
	q.exclude = [body.get_rid()]
	if weapon_toy and is_instance_valid(weapon_toy):
		q.exclude = [body.get_rid(), weapon_toy.get_rid()]
	var hit: Dictionary = world.get_world_2d().direct_space_state.intersect_ray(q)
	grounded = not hit.is_empty()


func _locomote(dt: float) -> void:
	# attacking can knock ourselves over (a barrel right next to us), so check again
	if state != "stand" or not is_instance_valid(body):
		return
	if seat != 0 and BeastAI.ride(self, dt):
		return   # riding in a saddle
	if ride_seat != 0 and Seats.ride(self, dt):
		return   # 🪑 buckled into a seat: steering instead of walking
	var speed := float(def.get("speed", 150.0)) * (1.3 if pers == "berserk" else 1.0) * (1.7 if charge_t > 0.0 else 1.0)
	speed *= minf(1.0, sqrt(size))
	if tricks:
		speed *= FighterTricks.walk_k(self)   # (hopping on one leg, staggering about dizzy)
	if world.in_liquid(center()) != "":
		speed *= 0.5
	if goo_t > 0.0:
		speed *= 0.4   # gummed up
		charge_t = 0.0
	charge_t = maxf(0.0, charge_t - dt)
	var v := body.linear_velocity
	if def.get("flies", false):
		var want := Vector2(move * speed, 0) + wind
		if carrying != null:
			want = Vector2(facing * speed * 0.5, -260.0) + wind   # off up into the sky with them
		elif player_id >= 0:
			want.y = -fly_input * speed * 0.8 + wind.y   # W/S fly up and down (and it hovers in between)
		elif target and is_instance_valid(target):
			var dy: float = target.center().y - 60.0 - body.global_position.y
			if absf(target.center().x - body.global_position.x) < 120.0:
				dy = target.center().y - body.global_position.y   # swoop
			want.y = clampf(dy * 2.0, -200.0, 260.0)
		else:
			want.y = clampf((home.y - 220.0 - body.global_position.y) * 1.5, -150.0, 150.0)
		body.linear_velocity = v.lerp(want, minf(1.0, dt * (6.0 if player_id >= 0 else 3.0)))   # (played: snappier)
		walk += dt * 12.0
		return
	var accel := (1400.0 if grounded else 450.0) * dt
	# fans and wind carry us along (walking into the wind gets us nowhere)
	v.x = move_toward(v.x, move * speed + wind.x, accel + absf(wind.x) * dt * 2.0)
	v.y += wind.y * dt * 3.0
	body.linear_velocity = v
	if absf(move) > 0.05:
		# (played by someone: we face the mouse, even walking backwards: see FighterAI.player)
		if player_id < 0 and (target == null or pers == "coward" and mood == "scared"):
			facing = signf(move)
		walk += dt * speed / (22.0 * size) * signf(move) * facing   # (backing away, the legs step backwards)
	else:
		walk = lerpf(walk, roundf(walk / PI) * PI, dt * 6.0)
	# Stuck? Judge by how far we actually got, not by speed: pushing a barrel or
	# jostling in a crowd at a wall gives little bumps of speed but no progress.
	if absf(move) > 0.3 and grounded and player_id < 0:
		stuck_t += dt
		if stuck_t >= 0.45:
			if absf(body.global_position.x - stuck_x) < 12.0 * size:
				want_jump = true
			stuck_t = 0.0
			stuck_x = body.global_position.x
	else:
		stuck_t = 0.0
		stuck_x = body.global_position.x
	if tricks:
		FighterTricks.before_jump(self)   # (🚀 a jetpack hop instead)
	if want_jump and grounded:
		want_jump = false
		stuck_t = 0.0
		var jv := 560.0 * (1.15 if def.get("jumpy", false) else 1.0) * (0.8 if beast else 1.0) * (0.6 if goo_t > 0.0 else 1.0)
		if tricks and String(gear.get("feet", "")) == "bouncy_boots":
			jv *= FighterTricks.BOOTS_JUMP   # 🟢 boing!
		body.linear_velocity.y = -jv * sqrt(maxf(0.6, size))
		world.fx_event("jump", {"p": body.global_position + Vector2(0, half_size().y)})
	if tricks:
		FighterTricks.after_walk(self, dt)   # (hopping along on one foot)


## Where to stand, which way to face and aim, and attacking when in range
## (every physics step; who to go after is FighterAI.think).
func _act(dt: float) -> void:
	var c := center()
	if has_meta("heal_target"):
		var ally = get_meta("heal_target")
		if is_instance_valid(ally) and ally.alive():
			var d: Vector2 = ally.center() - c
			move = clampf(d.x / 60.0, -1.0, 1.0) if absf(d.x) > 50.0 else 0.0
			if d.length() < 90.0:
				ally.hp = minf(ally.max_hp, ally.hp + 25.0 * dt)
				if ally.tricks:
					FighterTricks.medic(ally)   # (limbs back on, heart plasters, no more dizzy)
				if ally.state == "ragdoll":
					ally.down_t = 99.0
				if randf() < dt * 3.0:
					world.fx_event("heal", {"p": ally.center()})
			return
	if target == null or not is_instance_valid(target):
		FighterAI.wander(self, dt)
		mood = "calm"
		return
	var tc: Vector2 = target.center()
	var d := tc - c
	var dist := d.length()
	var wt := _wtype()
	var reach := _reach()
	var ranged := wt in ["gun", "launcher", "bow", "throw", "flame"]
	mood = "angry"
	facing = signf(d.x) if absf(d.x) > 4.0 else facing
	aim = FighterAI.aim_at(self, tc, wt)
	# where do we want to stand?
	var want := 0.0
	# 📣 CHARGE! even cowards find their courage (they used to run into the
	# enemy with the charge, too scared to swing)
	var scared: bool = pers == "coward" and hp < max_hp * 0.5 and not world.brave
	if scared:
		mood = "scared"
		want = -signf(d.x)
	elif pers == "defend" and home.distance_to(tc) > 420.0:
		# guard the spot: go home, keep watch
		want = clampf((home.x - c.x) / 80.0, -1.0, 1.0) if absf(home.x - c.x) > 40.0 else 0.0
	elif ranged:
		var near := reach * (0.35 if wt == "flame" else 0.45)
		var far := reach * (0.75 if pers != "ranged" else 0.65)
		if dist > far or _blind_t > 2.0:
			# too far, or a wall's been in the way for a while: go round (or hop over)
			want = signf(d.x)
		elif dist < near and pers == "ranged":
			want = -signf(d.x)
	else:
		if absf(d.x) > reach * 0.7:
			want = signf(d.x)
	if world.brave:
		# 📣 a stand-off: charge right up to them (off towers, over walls)
		want = signf(d.x) if absf(d.x) > minf(reach * 0.5, 60.0) else 0.0
	# spread out a little from teammates so armies don't stack into one blob
	var push := 0.0
	var fl: Array = world.fighters()
	for i in world.teammates_near(team, c.x - 26.0 * size, c.x + 26.0 * size):   # (just the ones close by: see there)
		var o: Fighter = fl[i]
		if o != self and o.team == team and o.state == "stand":
			var dx: float = c.x - o.center().x
			if absf(dx) < 26.0 * size and absf(c.y - o.center().y) < 60.0:
				push += (1.0 if dx >= 0.0 else -1.0) * (1.0 - absf(dx) / (26.0 * size))
	# the spreading nudge never cancels walking toward the enemy
	var nudge := clampf(push * 0.6, -0.5, 0.5)
	if want != 0.0 and signf(nudge) != signf(want):
		nudge *= 0.25
	move = clampf(want + nudge, -1.0, 1.0)
	if wt == "beast" and String(def.get("attack", "")) == "charge" and dist < 420.0 and dist > reach and cool <= 0.0:
		charge_t = 0.8
	if scared:
		return
	# a pterodactyl swooping on someone small enough snatches them up
	if def.get("flies", false) and carrying == null and snatch_cd <= 0.0 and dist <= reach + radius() * 0.6 + target.radius() * 0.5 \
			and target.state == "stand" and not target.helpless() and target.weight() <= SNATCH_MAX and not target.puppet:
		FighterAI.snatch(self, target)
		return
	# attack when in range
	if dist <= reach + radius() * 0.6 + target.radius() * 0.5 and cool <= 0.0:
		if ranged and not FighterAI.clear_shot(self, tc):
			_blind_t += dt
			if randf() < 0.1:
				want_jump = true
			return
		_blind_t = 0.0
		FighterAI.attack(self, tc, wt)


## Bounced up off a Bloop: `v` is how fast. False if we've only just bounced (FighterStatus).
func bounce(v: Vector2) -> bool:
	return FighterStatus.bounce(self, v)


## Twinkle's warp: pops out at `to` (FighterStatus).
func warp_to(to: Vector2) -> void:
	FighterStatus.warp_to(self, to)


## A laser sword held up facing the shot bats a bullet away (most of the time).
func deflects(from: Vector2) -> bool:
	return weapon_id == "laser_sword" and state == "stand" and alive() and not helpless() and not puppet \
		and signf(from.x - center().x) == facing and randf() < DEFLECT


# --------------------------------------------------------------- drawing
func _process(_d: float) -> void:
	if puppet and not shows("ice"):
		t += _d
	if world != null:
		FighterCharm.frame(self, _d)   # 😊 eyes, squash and stretch, cheering, a scarf... (not lying still)
	if _same_picture():
		return
	queue_redraw()


## Knocked out and lying still, or frozen in an ice block, we look just the same
## as last frame unless something about us changed (our KO stars spin on their
## own layer: FighterArt.KoStars), so there's no need to draw us all over again.
## A big heap of knocked-out fighters used to be redrawn every frame.
func _same_picture() -> bool:
	if puppet or not (_resting or frozen_t > 0.0) or flash > 0.0 or burning > 0.0:
		_pic_key.clear()
		return false
	var key := [state, mood, team, hp, paint, helmet, body_armor, shield, facing, player_id, size, weapon_id, center(), _trick_key,
		style_hat, style_wrap]
	if key == _pic_key:
		return true
	_pic_key = key
	return false


func _draw() -> void:
	FighterArt.draw(self)
