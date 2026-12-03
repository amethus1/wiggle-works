class_name Setpieces
extends Node2D
## 🎪 World toys: the things built into each world that move and do things
## (SetPiece, the kinds are in SetpieceKinds): the Toy Room's floor piano,
## Frosty Peaks' ski lift, the Lagoon's whale geyser, Battle Valley's
## drawbridge...
##
## They're part of the world, not things in it: made when the world loads
## (Worlds.build), never erased or 🧹 cleared, and new again when the world
## is picked again. 🎪 World toys can be switched off for a plain world
## (World.world_toys: Settings.world_toys for your own game, the host's for a
## friend's copy).
##
## Saves and undo keep whether they're on, the clock and each one's state
## (a drawbridge that's up, eggs that hatched...). A save from before they
## existed loads with them as they are.
##
## Friends: moving parts follow the world toys' clock, which a friend's copy
## runs on its own (the host only sends it once a second, to keep in step),
## plus a few small numbers that hardly ever change (snapshot()); the rest is
## the host's "sp" effects, which reach friends like any other effect.
##
## Speed: only the world's own pieces exist, each one sleeps (or looks around
## a few times a second at most) while nobody is near it, and Battle Valley's
## only move when someone clicks them, so big battles don't pay for them.

var world: World = null
var clock := 0.0                 # seconds they've been running (paused and slow motion count as the game does)
var pieces: Array = []           # SetPiece


## The world toys of the world just built, if they're switched on (Worlds.build).
static func make(world: World) -> void:
	if not world.world_toys:
		return
	var sp := Setpieces.new()
	sp.world = world
	sp.name = "WorldToys"
	world.terrain.add_child(sp)
	world.setpieces = sp
	SetpieceKinds.add_all(sp, world.world_id)


## Takes them away (🎪 switched off), putting back what they replaced.
static func remove(world: World) -> void:
	var sp := world.setpieces
	world.setpieces = null
	if sp == null or not is_instance_valid(sp):
		return
	for p: SetPiece in sp.pieces:
		p.teardown()
	sp.queue_free()


func add(p: SetPiece, k: String) -> void:
	p.world = world
	p.sp = self
	p.key = k
	p.name = k
	p.puppet = world.puppet
	add_child(p)
	pieces.append(p)
	p.build()


func piece(k: String) -> SetPiece:
	for p: SetPiece in pieces:
		if p.key == k:
			return p
	return null


## The host, every physics step (Worlds.tick).
func step(dt: float) -> void:
	clock += dt
	for p: SetPiece in pieces:
		p.step(dt)


func _process(d: float) -> void:
	if world == null:
		return
	if world.puppet and not world.paused:
		clock += d        # (a friend's copy keeps time itself: see apply_snapshot)
	for p: SetPiece in pieces:
		p.animate(d)


# ------------------------------------------------------------- players
## Someone clicked at `p` (the "sp" command): the first world toy there does its thing.
static func click(world: World, p: Vector2) -> bool:
	if world.setpieces == null or not p.is_finite():
		return false
	for pc: SetPiece in world.setpieces.pieces:
		if pc.clickable(p) and pc.click(p):
			return true
	return false


static func clickable(world: World, p: Vector2) -> bool:
	if world.setpieces == null:
		return false
	for pc: SetPiece in world.setpieces.pieces:
		if pc.clickable(p):
			return true
	return false


## A boom at `p` (World.damage_platforms): battlements and bridges crack, trees shake.
static func blast(world: World, p: Vector2, r: float, dmg: float) -> void:
	if world.setpieces == null or world.puppet:
		return
	for pc: SetPiece in world.setpieces.pieces:
		pc.blast(p, r, dmg)


## A world toy's event ("sp" fx) on a friend's screen: the host's piece did
## it already (SetPiece.fx), so only a friend's copy is told here (Effects).
static func relay(world: World, a: Dictionary) -> void:
	if world == null or not world.puppet or world.setpieces == null:
		return
	var sp := world.setpieces
	# (the event says when it happened by the host's clock: keep in step with it)
	var c: Variant = a.get("c")
	if (c is float or c is int) and absf(float(c) - sp.clock) > 0.1 and absf(float(c) - sp.clock) < 5.0:
		sp.clock = float(c)
	var pc := sp.piece(String(a.get("key", "")))
	if pc:
		pc.on_fx(String(a.get("k", "")), a)


# ---------------------------------------------------------------- saves
## For saves and undo (WorldSave.serialize): on or off, the clock, and each one's state.
static func save_of(world: World) -> Dictionary:
	var d := {"on": world.world_toys}
	var sp := world.setpieces
	if sp:
		d.clock = snappedf(sp.clock, 0.01)
		var ps := {}
		for p: SetPiece in sp.pieces:
			var s: Variant = p.save()
			if s != null:
				ps[p.key] = s
		d.p = ps
	return d


## Loads save_of()'s data (WorldSave.restore, after the platforms). `d` from
## an older save (no world toys yet) is null: they stay as they are.
static func load_into(world: World, d: Variant) -> void:
	var on := world.world_toys
	if d is Dictionary and (d as Dictionary).has("on"):
		on = bool(d.on)
	Worlds.set_world_toys(world, on)
	var sp := world.setpieces
	if sp == null:
		return
	if d is Dictionary:
		var c: Variant = (d as Dictionary).get("clock")
		if (c is float or c is int) and is_finite(float(c)) and float(c) >= 0.0 and float(c) < 1.0e7:
			sp.clock = float(c)
		var ps: Variant = (d as Dictionary).get("p")
		if ps is Dictionary:
			for p: SetPiece in sp.pieces:
				if (ps as Dictionary).has(p.key):
					p.load_state(ps[p.key])
	for p: SetPiece in sp.pieces:
		p.restored()


# ------------------------------------------------------------------ Wi-Fi
## For snapshots: [on, the clock (whole seconds), each piece's number]. It
## only changes once a second (and when something happens), so it costs
## friends next to nothing.
static func snapshot(world: World) -> Array:
	var sp := world.setpieces
	if sp == null:
		return [0]
	var out: Array = [1, int(sp.clock)]
	for p: SetPiece in sp.pieces:
		out.append(p.net())
	return out


## A friend's copy follows the host's snapshot() (NetCommon.apply_snapshot).
static func apply_snapshot(world: World, a: Variant) -> void:
	if not (a is Array) or (a as Array).is_empty():
		return
	var arr := a as Array
	var on := int(arr[0]) == 1 if (arr[0] is int or arr[0] is float) else true
	if on != world.world_toys or (on and world.setpieces == null):
		Worlds.set_world_toys(world, on)
	var sp := world.setpieces
	if sp == null or arr.size() < 2:
		return
	var host_t := float(arr[1]) if (arr[1] is int or arr[1] is float) else sp.clock
	# the host's whole seconds: right now it's somewhere in the second after
	if sp.clock < host_t - 0.25 or sp.clock > host_t + 1.75:
		sp.clock = host_t + 0.5
	for i in sp.pieces.size():
		if i + 2 < arr.size() and arr[i + 2] is int:
			(sp.pieces[i] as SetPiece).apply_net(int(arr[i + 2]))
