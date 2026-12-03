class_name WorldCommands
## What players do, for World: every command (a friend's clicks over Wi-Fi go
## through exactly the same code as yours), and grabbing and dragging things
## about. Everything here takes the world; all the state stays in World.


## Everything a player can do. pid 0 = the local/host player.
static func apply(world: World, pid: int, c: Dictionary) -> void:
	var t = world.things.get(int(c.get("uid", -1)))
	var at := Vector2(float(c.get("x", 0.0)), float(c.get("y", 0.0)))
	match String(c.get("cmd", "")):
		"spawn":
			WorldSave.push_undo(world)
			var made = world.spawn(String(c.id), at, String(c.get("team", "")), String(c.get("pers", "")))
			if made:
				world.fx_event("spawn", {"p": at})
				Seats.dropped(world, made)   # (🪑 put right by an empty seat: in they get)
				if made is Wiggly:
					Settings.award("hello")
					if world.count_wigglies() >= 12:
						Settings.award("family")
		"grab":
			if t:
				grab_start(world, pid, t, at, bool(c.get("whole", false)), String(c.get("part", "")))
		"drag":
			if world.grabs.has(pid):
				world.grabs[pid].target = at
				world.grabs[pid].whole = bool(c.get("whole", false))
				world.grabs[pid].seen = Time.get_ticks_msec()
		"release":
			grab_end(world, pid)
		"use":
			if t is Toy or t is Wiggly or t is Fighter:
				WorldSave.push_undo(world, "use %d" % t.uid)
			if t is Toy:
				ToyLogic.use(world, t)
			elif t is Wiggly:
				t.use_special()
			elif t is Fighter and t.state == "stand" and not t.helpless():
				var en = FighterAI.nearest(t, func(o): return t.enemy_of(o), 900.0)
				var aim_at: Vector2 = en.center() if en else t.center() + Vector2(t.facing * 200.0, -20)
				t.aim = FighterAI.aim_at(t, aim_at, t._wtype())
				FighterAI.attack(t, aim_at, t._wtype())
		"team":
			if t is Fighter:
				WorldSave.push_undo(world, "team %d" % t.uid)
				t.team = String(c.get("team", t.team))
				t.target = null
		"pers":
			if t is Fighter:
				WorldSave.push_undo(world, "pers %d" % t.uid)
				t.pers = String(c.get("pers", t.pers))
				t.home = t.center()
				t.target = null
		"give":
			if t is Toy and (t.def.has("weapon") or t.def.has("armor")):
				var best: Fighter = null
				var bd := 260.0
				for f in world.fighters():
					if f.state == "stand" and not f.beast and f.center().distance_to(t.global_position) < bd:
						bd = f.center().distance_to(t.global_position)
						best = f
				if best and best.equip(t):
					Settings.count("gifts", "armory", 5)
				else:
					world.fx_event("nope", {})
		"drop":
			if t is Fighter:
				t._drop_weapon(Vector2(t.facing * 150.0, -200))
				t.weapon_id = ""
		"dress":
			# 🎩 Style: a hat, a scarf or a cape, just for the look (FighterCharm)
			if t is Fighter and FighterCharm.dress_ok(String(c.get("k", "")), String(c.get("id", ""))):
				WorldSave.push_undo(world)   # (each one its own ↩️, trying hats on one after another too)
				FighterCharm.dress(t, String(c.k), String(c.get("id", "")))
		"flop":
			# 🤸 Flop: floppy (and stays down) / 🧍 Stand: back up
			if t is Fighter and t.alive():
				WorldSave.push_undo(world)
				t.flop(bool(c.get("on", true)))
				world.fx_event("click", {"p": t.center(), "on": not bool(c.get("on", true))})
		"revive":
			# just this one fighter (✨ Heal Everyone is the spell for everybody)
			if t is Fighter:
				t.revive()
				world.fx_event("heal", {"p": t.center()})
		"fight":
			world.battle_on = bool(c.get("on", true))
			for f in world.fighters():
				f.target = null
			world.fx_event("battle_start" if world.battle_on else "click", {})
			world.world_changed.emit(false)
		"platform":
			var a := Vector2(c.x0, c.y0)
			var b := Vector2(c.x1, c.y1)
			var style := String(c.get("style", "wood"))
			# (a box, or the 🛝 ramp's slope or the ⬆️ one-way ledge: see brush_poly)
			var poly := WorldTerrain.brush_poly(a, b, style)
			WorldSave.push_undo(world)
			WorldTerrain.add_platform(world, poly, style)
			world.fx_event("build", {"p": WorldTerrain._poly_center(poly)})
			Settings.count("platforms", "builder", 10)
		"unplatform":
			var g := WorldTerrain.platform_at(world, at)
			if g != 0:
				WorldSave.push_undo(world)
				WorldTerrain.remove_platform_group(world, g)
		"detonate":
			var c4s: Array = world.toys().filter(func(o): return o.id == "c4")
			if not c4s.is_empty():
				WorldSave.push_undo(world)
			for o in c4s:
				ToyLogic.trigger(world, o)
		"link":
			# (an end on a fighter goes on the part you started or let go on: a hand, a foot...)
			var ends := _link_parts(world, c)
			if ends.is_empty():
				world.fx_event("nope", {})
				return
			WorldSave.push_undo(world)
			var ta = world.things.get(int(c.get("a", -1)))
			if ta is Fighter and int(c.get("a", -1)) == int(c.get("b", -2)) and ta.state == "stand":
				# tying someone to themselves (wrists, ankles): they can't stand as one body now
				if not ta.activate("tied"):
					ta.ragdoll(Vector2.ZERO, true)
			var a := WorldLinks.resolve_body(world, int(c.get("a", -1)), int(c.get("ai", -1)), Vector2(c.ax, c.ay), ends[0])
			var b := WorldLinks.resolve_body(world, int(c.get("b", -1)), int(c.get("bi", -1)), Vector2(c.bx, c.by), ends[1])
			if a and b:
				var l := WorldLinks.add_link(world, String(c.kind), a, b, Vector2(c.ax, c.ay), Vector2(c.bx, c.by), ends[0], ends[1])
				if l:
					world.fx_event("link", {"p": Vector2(c.bx, c.by), "k": String(c.kind)})
					var src = world.things.get(l.uid_a)
					var dst = world.things.get(l.uid_b)
					if l.kind == "wire" and src is Toy and dst is Toy and (ToyLogic.is_source(src) or ToyLogic.is_source(dst)):
						Settings.award("inventor")
		"unlink":
			if t:
				WorldSave.push_undo(world)
				for l in WorldLinks.links_of(world, t.uid):
					l.destroy()
				if t is Fighter:
					FighterRig.unnail(t)   # (✂️ on a fighter: its nails come out too)
				world.links = world.links.filter(func(l): return not l.broken)
				world.fx_event("click", {"p": world._pos_of(t)})
		"paint":
			if t:
				WorldSave.push_undo(world, "paint %d" % t.uid)
				t.paint = Color(String(c.get("color", "ffffff")))
				if t is Fighter:
					t.queue_redraw()
				world.fx_event("paint", {"p": world._pos_of(t), "c": t.paint})
				Settings.count("paints", "painter", 10)
		"erase":
			if t:
				WorldSave.push_undo(world)
				world.remove(t.uid)
		"clone":
			if t:
				WorldSave.push_undo(world)
				clone(world, t)
		"resize":
			if t:
				WorldSave.push_undo(world, "resize %d" % t.uid)
			if t is Fighter:
				world.resize_fighter(t, float(c.get("s", 1.0)))
			elif t is Toy:
				t.set_size(float(c.get("s", 1.0)))
			elif t is Wiggly:
				var uid: int = t.uid
				var last := world.next_uid
				WorldPowers.resize_wiggly(world, t, float(c.get("s", 1.0)))
				# the new one takes the old one's number (like a fighter: see
				# World.resize_fighter), so it stays selected and played as
				var nw = world.things.get(world.next_uid) if world.next_uid > last else null
				if nw is Wiggly and nw.uid != uid and not world.things.has(uid):
					world.renumber(nw, uid)
		"flip":
			if t is Toy or t is Fighter:
				WorldSave.push_undo(world, "flip %d" % t.uid)
			if t is Toy:
				t.set_facing(-t.facing)
			elif t is Fighter:
				t.facing = -t.facing
		"nail":
			if t is Fighter and not t.puppet:
				# 📌 a fighter: the limb you click is nailed to what's behind it (again: out it comes)
				WorldSave.push_undo(world, "nail %d" % t.uid)
				var part := String(c.get("part", ""))
				if not fighter_part_ok(t, part):
					if not c.has("x"):
						# (no spot: the N key or a button) every nail comes out
						if not t.nails.is_empty():
							FighterRig.unnail(t)
							world.fx_event("nail", {"p": t.center(), "on": false})
						return
					part = t.limb_at(at)
				var on := FighterRig.toggle_nail(t, part)
				world.fx_event("nail", {"p": at, "on": on})
			elif t is Toy and not t.extra.has("held_by"):
				WorldSave.push_undo(world, "nail %d" % t.uid)
				t.nailed = not t.nailed
				t.update_freeze()
				world.fx_event("nail", {"p": t.global_position, "on": t.nailed})
		"rotate":
			if t is Toy:
				# (Q / E held down turns it a little at a time: all one step to undo)
				WorldSave.push_undo(world, "rotate %d" % t.uid)
				if c.has("to"):
					set_angle(t, float(c.to))   # the ↻ handle: turned to just this angle
				elif t.freeze or world.paused:
					t.rotation += float(c.get("d", 0.0)) * 0.12
				else:
					t.angular_velocity = float(c.get("d", 0.0)) * 5.0
		"setting":
			# a machine's setting pill: 💣 ammo, ⏱️ how fast, 🔥 how hard, ↔ reverse
			var k := String(c.get("k", ""))
			var val := String(c.get("val", ""))
			if t is Toy and ToyLogic.settings_of(t).has(k) and ToyLogic.setting(t, k) != val:
				WorldSave.push_undo(world, "setting %d" % t.uid)
				if ToyLogic.set_setting(t, k, val):
					world.fx_event("click", {"p": t.global_position, "on": true})
		"kit":
			# 🎛️ a gadget's pill: a sensor's team, a delay, a remote's color, grow or shrink (ToyKit)
			var kind := String(c.get("kind", ""))
			var val := String(c.get("id", ""))
			if t is Toy and (ToyKit.KIT.has(t.id) or MiniGames.IDS.has(t.id)) and ToyKit.option_ok(kind, val):   # (🏆 and a game's)
				WorldSave.push_undo(world, "kit %d" % t.uid)
				ToyKit.set_option(t, kind, val)
				world.fx_event("click", {"p": t.global_position, "on": true})
		"snip":
			WorldTools.snip(world, Vector2(c.x0, c.y0), Vector2(c.x1, c.y1))
		"wand":
			if String(c.get("mode", "off")) in ["pull", "push"]:
				WorldTools.wand_at(world, pid, at, String(c.mode))
			else:
				WorldTools.wand_off(world, pid)
		"play":
			for w in world.wigglies():
				if w.player_id == pid:
					w.player_id = -1
			for f in world.fighters():
				if f.player_id == pid:
					f.player_id = -1
					f.want_attack = false
					f.move_input = 0.0
					f.fly_input = 0.0
					f.remove_meta("aim_rel")
			if t is Toy:
				t = Seats.rider_of(world, Seats.seat_for_toy(world, t))   # (🎮 a ride: whoever's driving it)
			if t is Wiggly:
				t.player_id = pid
				t.idle_t = 0.0
			elif t is Fighter:
				t.player_id = pid
		"input":
			for w in world.wigglies():
				if w.player_id == pid:
					w.move_input = clampf(float(c.get("move", 0.0)), -1.0, 1.0)
					if bool(c.get("jump", false)):
						w.want_jump = true
					if bool(c.get("special", false)):
						w.use_special()
			for f in world.fighters():
				if f.player_id == pid:
					f.move_input = clampf(float(c.get("move", 0.0)), -1.0, 1.0)
					if bool(c.get("jump", false)):
						f.want_jump = true
					if c.has("attack"):
						f.want_attack = bool(c.attack)
					if c.has("ax"):
						f.aim_point = Vector2(c.ax, c.ay)
						f.remove_meta("aim_rel")
					if c.has("rx"):
						# 🎮 a gamepad's right stick: aiming from the fighter (FighterAI.player)
						f.set_meta("aim_rel", Vector2(float(c.rx), float(c.ry)).limit_length(3000.0))
					if c.has("fly"):
						f.fly_input = clampf(float(c.fly), -1.0, 1.0)   # (a played pterodactyl: W/S)
			Seats.input(world, pid, c)   # (🪑 in a seat: driving, F fires, H honks)
		"seat":
			Seats.command(world, pid, t, c)   # (🪑 ⏏️ Hop off)
		"magic":
			WorldSave.push_undo(world)
			WorldMagic.cast(world, String(c.get("id", "")))
		"gravity":
			world.set_gravity(String(c.get("id", "normal")))
			world.world_changed.emit(false)
		"night":
			world.set_night(bool(c.get("on", false)))
			world.world_changed.emit(false)
		"pause":
			world.set_paused(bool(c.get("on", false)))
			world.world_changed.emit(false)
		"speed":
			world.set_speed(float(c.get("v", 1.0)))
			world.world_changed.emit(false)
		"world":
			if world.allow_world_actions or pid == 0:
				world.load_world(String(c.get("id", "meadow")))
		"sp":
			# 🎪 clicking one of the world's own toys: a piano key, a lever, the gumball machine...
			if world.setpieces and Setpieces.clickable(world, at):
				WorldSave.push_undo(world, "sp")
				Setpieces.click(world, at)
		"world_toys":
			if world.allow_world_actions or pid == 0:
				var on := bool(c.get("on", true))
				if on != world.world_toys:
					WorldSave.push_undo(world)
					Worlds.set_world_toys(world, on)
					world.world_changed.emit(false)
		"clear":
			if world.allow_world_actions or pid == 0:
				world.clear_toys()
				world.world_changed.emit(true)
		"undo":
			if world.allow_world_actions or pid == 0:
				WorldSave.undo(world)
		"blueprint":
			# 📦 a whole build put down (🛠️ My Builds, or a 📋 paste): checked
			# first, as it can come from a friend's copy of the game
			var bp: Variant = c.get("bp")
			if Blueprints.validate(bp) != "" or not at.is_finite():
				world.fx_event("nope", {})
				return
			var team := String(c.get("team", ""))
			var pers := String(c.get("pers", ""))
			WorldSave.push_undo(world)
			Blueprints.stamp(world, bp, at, team if Catalog.TEAM_ORDER.has(team) else "", pers if Catalog.PERS.has(pers) else "")
			Settings.count("builds")
		"move":
			# 📦 a box-picked group dragged somewhere else, all at once
			var d := Vector2(float(c.get("dx", 0.0)), float(c.get("dy", 0.0)))
			if Blueprints.uids_ok(c.get("uids")) and d.is_finite() and d != Vector2.ZERO:
				WorldSave.push_undo(world)
				Blueprints.move_things(world, c.uids, d)
		"erase_many":
			# 🗑 a box-picked group deleted: one ↶ Undo brings it all back
			if Blueprints.uids_ok(c.get("uids")) and (c.uids as Array).any(func(u): return world.things.has(int(u))):
				WorldSave.push_undo(world)
				Blueprints.erase_things(world, c.uids)


static func clone(world: World, t) -> void:
	if t is Fighter:
		var f := world.spawn_fighter(t.type, t.center() + Vector2(t.radius() + 30.0, -10), t.team, t.pers, t.size / float(t.def.get("scale", 1.0)))
		if f:
			f.paint = t.paint
			FighterCharm.copy(t, f)   # (🎩 its hat, scarf or cape)
	elif t is Wiggly:
		var w := world.spawn_wiggly(t.kind, t.com + Vector2(t.radius() * 2.2, -20), t.size)
		if w:
			w.paint = t.paint
	elif t is Toy and t.parent_uid == 0:
		var made = world.spawn(t.id, t.global_position + Vector2(t.bound_radius() * 1.6 + 10, -20))
		if made is Toy:
			made.paint = t.paint
			made.set_size(t.size_scale)
			made.rotation = t.rotation
			ToyLogic.load_settings(made, ToyLogic.save_settings(t))   # (and its setting pills)
			ToyKit.copy_settings(t, made)   # (🎛️ and a gadget's)
	world.fx_event("spawn", {"p": world._pos_of(t)})


## Turns toy `t` to angle `a` (radians), stopping it spinning: the ↻ handle
## round the selected toy (Game's ToolKit). A frozen (nailed) one is moved in
## the physics too, as drive_grabs does.
static func set_angle(t: Toy, a: float) -> void:
	if not is_finite(a):
		return
	t.rotation = a
	t.angular_velocity = 0.0
	if t.freeze:
		PhysicsServer2D.body_set_state(t.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, t.global_transform)


## Is `part` one of fighter `f`'s limbs ("head", "torso", "uarm_f", "shin_b", a beast's "tail"...)?
static func fighter_part_ok(f: Fighter, part: String) -> bool:
	return part in (BeastParts.part_names(f) if f.beast else Fighter.RAG_PARTS)


## The limbs a link's two ends go on: ["", ""] for ends not on a fighter, the
## part ("larm_f": a hand...) for those that are. Empty if it can't be made:
## the same thing at both ends (only a fighter can be tied to itself, by two
## different limbs: wrist to wrist).
static func _link_parts(world: World, c: Dictionary) -> Array:
	var ua := int(c.get("a", -1))
	var ub := int(c.get("b", -2))
	var out: Array = []
	for e in [[ua, "pa", Vector2(c.ax, c.ay)], [ub, "pb", Vector2(c.bx, c.by)]]:
		var f = world.things.get(int(e[0]))
		var part := ""
		if f is Fighter:
			part = String(c.get(e[1], ""))
			if not fighter_part_ok(f, part):
				part = f.limb_at(e[2])
		out.append(part)
	if ua == ub and (not (world.things.get(ua) is Fighter) or out[0] == out[1] or out[0] == ""):
		return []
	return out


static func grab_start(world: World, pid: int, t, at: Vector2, whole := false, part_name := "") -> void:
	if t is Toy and t.extra.has("held_by"):
		# a weapon in someone's hands: they hang on to it (by the hand), tugging
		# back, until YOINK! it comes away (FighterTricks.pulled)
		var holder = world.things.get(int(t.extra.held_by))
		if world.paused or not (holder is Fighter) or holder.beast or not holder.alive() or holder.puppet:
			return
		grab_start(world, pid, holder, holder._hand_world(), false, "larm_f")
		if world.grabs.has(pid) and int(world.grabs[pid].uid) == holder.uid:
			world.grabs[pid].wpn = true
		return
	if t is Fighter or t is Wiggly:
		Seats.hop_off(world, t, "quiet")   # (🪑 picked up out of a seat)
	var g := {"uid": t.uid, "target": at, "whole": false, "seen": Time.get_ticks_msec(), "pull": 0.0}
	if t is Wiggly:
		g.idx = t.nearest_point(at)
		g.off = t.pts[g.idx] - at
		t.grabbed_by[pid] = true
		t.idle_t = 0.0
	elif t is Fighter:
		t.wake()
		if t.frozen_t > 0.0:
			t.thaw(true)   # grabbing an ice block cracks it open
		t.held_by[pid] = true
		if whole:
			# ⇧ Shift-drag: the whole fighter comes along (still on its feet, weapon and all)
			g.fwhole = true
			g.off = t.center() - at
		else:
			# by a limb: it dangles from it, kicking (an arm of someone standing:
			# they dig in and tug back first). ⏸ Paused: the limb is posed.
			if not fighter_part_ok(t, part_name):
				part_name = t.limb_at(at)
			var part: PhysicsBody2D = null
			if world.paused:
				if t.state == "stand" and not FighterRig.activate(t, "hold"):
					t.ragdoll(Vector2.ZERO, true)
				t.held_part = part_name if t.parts.has(part_name) else ""
				part = t.parts.get(part_name)
				if t.rig:
					FighterRig._after_pose(t)
			else:
				part = FighterRig.grabbed(t, part_name)
			if part == null:
				if t.state == "stand":
					t.ragdoll()
				part = t.body_near(at)
			g.part = part
			g.pname = part_name
			g.local = part.to_local(at) if part else Vector2.ZERO
	else:
		g.local = t.to_local(at)
	world.grabs[pid] = g
	world.fx_event("grab", {"p": at})


static func grab_end(world: World, pid: int) -> void:
	if not world.grabs.has(pid):
		return
	var g: Dictionary = world.grabs[pid]
	world.grabs.erase(pid)
	var t = world.things.get(g.uid)
	if t is Fighter:
		t.held_by.erase(pid)
		if t.held_by.is_empty():
			t.held_part = ""
		if not g.get("fwhole", false) and not t.rig:
			t.down_t = 0.6
		t.wake()   # (let go of an awake one: it lands and scrambles up, see FighterRig)
		BeastAI.dropped(world, t)   # (onto a Brachiosaurus's saddle: they ride)
		Seats.dropped(world, t)     # (🪑 by an empty seat: they buckle in)
	elif t is Toy and (t.def.has("weapon") or t.def.has("armor")):
		# drop a weapon or armor on a person to give it to them (the hover
		# shows "🤝 Equip" on whoever that is: WorldTools.equip_target)
		var f := WorldTools.equip_target(world, t)
		if f and f.equip(t):
			Settings.count("gifts", "armory", 5)
	if t is Wiggly:
		t.grabbed_by.erase(pid)
		BeastAI.dropped(world, t)
		Seats.dropped(world, t)
		# Drop a Wiggly onto one of the same kind to combine them.
		for o in world.wigglies():
			if o != t and o.kind == t.kind and o.com.distance_to(t.com) < (o.radius() + t.radius()) * 0.85 and not WorldPowers.just_popped(o, t):
				WorldPowers.merge_wigglies(world, o, t)
				break


static func drive_grabs(world: World, dt: float) -> void:
	var now := Time.get_ticks_msec()
	for pid in world.grabs.keys():
		var g: Dictionary = world.grabs[pid]
		var t = world.things.get(g.uid)
		if t == null or (pid != 0 and now - int(g.seen) > 1500):
			grab_end(world, pid)
			continue
		var target: Vector2 = g.target
		if t is Wiggly:
			if t.points.is_empty():
				continue
			if world.paused:
				# physics is stopped, so pushing won't move it: carry the whole Wiggly
				var mv: Vector2 = target + g.off - t.points[int(g.idx)].global_position
				t.teleport(t.com + mv)
				continue
			if g.whole or t.frozen_t > 0.0:
				var d: Vector2 = target - t.com
				for p in t.points:
					p.linear_velocity = d * 14.0
				continue
			var n := Wiggly.N
			for k in [-1, 0, 1]:
				var i: int = (int(g.idx) + k + n) % n
				var body: JellyPoint = t.points[i]
				var want: Vector2 = target + g.off
				var err := want - body.global_position
				body.linear_velocity = (err * (22.0 if k == 0 else 12.0)).limit_length(2800.0)
			if t.stretch > World.SPLIT_STRETCH:
				g.pull += dt
				if g.pull > 0.12:
					WorldPowers.split_wiggly(world, t, pid)
			else:
				g.pull = 0.0
		elif t is Fighter:
			if g.get("fwhole", false):
				_carry_fighter(world, t, target + (g.off as Vector2))
				continue
			var part = g.get("part")
			if part == null or not is_instance_valid(part):
				# (its bodies changed under the hand: it stood up, or was rebuilt) the same limb again
				var pn := String(g.get("pname", ""))
				part = null
				if t.state == "stand" and not world.paused:
					part = FighterRig.grabbed(t, pn)
				if part == null:
					if t.state == "stand":
						t.ragdoll()
					part = t.parts.get(pn) if t.parts.has(pn) else t.body_near(target)
				g.part = part
				g.local = Vector2.ZERO
			if part:
				var pa: Vector2 = part.to_global(g.local)
				if part is FighterPart and not world.paused:
					FighterTricks.pulled(t, part, g, target, dt)   # (stretchy limbs: pulled hard, it pops off)
					if int(g.uid) != t.uid:
						continue   # (🧩 it popped off, or YOINK! the weapon came away: the hand holds that now)
				if world.paused:
					if part is FighterPart and t.parts.get(part.part) == part:
						FighterRig.pose_drag(t, part.part, target, g.local)   # ⏸ posing a limb
					else:
						# physics is stopped: carry every piece of the ragdoll along
						for b in t.all_bodies():
							b.global_position += target - pa
				elif t.rig and t.rig_mode == "brace" and part is FighterPart:
					FighterRig.brace_pull(t, part, g.local, target, dt)   # digging in, tugging back
				else:
					part.linear_velocity = ((target - pa) * 16.0).limit_length(2600.0)
				t.down_t = 0.0
		elif t is Toy:
			var anchor: Vector2 = t.to_global(g.local)
			var delta: Vector2 = target - anchor
			world.wake_resting(t.global_position, t.bound_radius() + 40.0)   # (dragging it out from under one)
			if t.freeze or world.paused:
				t.global_position += delta
				if t.freeze:
					PhysicsServer2D.body_set_state(t.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, t.global_transform)
			else:
				t.linear_velocity = (delta * 16.0).limit_length(2600.0)
				t.angular_velocity *= 0.85


## ⇧ Shift-drag on a fighter: it goes where `want` is as a whole (standing:
## still standing, weapon in hand, legs kicking in the air; a ragdoll: every
## part along together).
static func _carry_fighter(world: World, t: Fighter, want: Vector2) -> void:
	var d := want - t.center()
	if not d.is_finite():
		return
	if world.paused or t.frozen_t > 0.0:
		for b in t.all_bodies():
			b.global_position += d
			b.linear_velocity = Vector2.ZERO
		return
	var v := (d * 16.0).limit_length(2600.0)
	for b in t.all_bodies():
		b.linear_velocity = v
		if b is RigidBody2D and t.state != "stand":
			b.angular_velocity *= 0.8
	if t.state == "stand":
		t.down_t = 0.0
		if not t.grounded and t.alive():
			t.lift_t = maxf(t.lift_t, 0.1)   # (in the air: legs kicking, not walking off)
	else:
		t.down_t = 0.0
