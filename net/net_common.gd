class_name NetCommon
## Shared network constants and packet packing.

const PORT := 24700
const BEACON_PORT := 24701
const GAME_ID := "wiggle-works"
const VERSION := 5             # 2: fighters' health, personality and weapon are in snapshots; 3: small snapshots (NetDelta);
                               # 4: links are a table, fighters' yes/noes are one field, a uid can come back as something else;
                               # 5: new commands (📦 blueprint, move, erase_many...); fighters' nails, links on their limbs;
                               #    🎮 a played fighter's weapon readiness, gamepad aim (rx, ry)
## What both sides are told when a friend's copy of the game isn't the same version.
const WRONG_VERSION := "Your friend has a different version: update both games."
const MAX_FRIENDS := 7
const SNAP_HZ := 20.0
const EMOJI := ["👋", "😂", "😮", "🎉", "❤️", "👍", "🔥", "💥"]
const MAX_UNPACKED := 4 * 1024 * 1024   # biggest packet we'll unpack (real snapshots are far smaller)


static func encode(d: Dictionary) -> PackedByteArray:
	var raw := var_to_bytes(d)
	if raw.size() > 400:
		var z := raw.compress(FileAccess.COMPRESSION_ZSTD)
		var out := PackedByteArray([1])
		out.append_array(PackedByteArray([raw.size() & 0xff, (raw.size() >> 8) & 0xff, (raw.size() >> 16) & 0xff, (raw.size() >> 24) & 0xff]))
		out.append_array(z)
		return out
	var plain := PackedByteArray([0])
	plain.append_array(raw)
	return plain


## Unpacks a packet from encode(). Anything broken, empty or suspiciously
## big comes back as {} (and is ignored).
static func decode(pkt: PackedByteArray) -> Dictionary:
	if pkt.size() < 2 or pkt[0] > 1:
		return {}
	var raw: PackedByteArray
	if pkt[0] == 1:
		if pkt.size() < 6:
			return {}
		var n := pkt[1] | (pkt[2] << 8) | (pkt[3] << 16) | (pkt[4] << 24)
		if n <= 0 or n > MAX_UNPACKED:
			return {}
		raw = pkt.slice(5).decompress(n, FileAccess.COMPRESSION_ZSTD)
	else:
		raw = pkt.slice(1)
	if raw.size() < 4:
		return {}
	var v: Variant = bytes_to_var(raw)
	return v if typeof(v) == TYPE_DICTIONARY else {}


## True for a real, sensible number (not NaN or infinity, not huge).
static func num_ok(v: Variant, limit := 1.0e6) -> bool:
	if not (v is float or v is int):
		return false
	var f := float(v)
	return is_finite(f) and absf(f) <= limit


static func vec2_ok(v: Variant, limit := 1.0e5) -> bool:
	return v is Vector2 and (v as Vector2).is_finite() and absf((v as Vector2).x) <= limit and absf((v as Vector2).y) <= limit


static func vec3_ok(v: Variant, limit := 1.0e5) -> bool:
	if not (v is Vector3) or not (v as Vector3).is_finite():
		return false
	var p: Vector3 = v
	return absf(p.x) <= limit and absf(p.y) <= limit and absf(p.z) <= limit


## A friend's name from a hello packet: short plain text, or "Friend".
static func clean_name(v: Variant) -> String:
	var nm := String(v).strip_edges().substr(0, 16) if v is String else ""
	return nm if nm != "" else "Friend"


## Rate limit: true if `who` (a friend's info) may do another `what` now.
## Lets `burst` happen at once, then `per_s` a second, so a stuck key or a
## broken copy of the game can't flood the host.
static func allow(who: Dictionary, what: String, per_s: float, burst: float) -> bool:
	var now := Time.get_ticks_msec() / 1000.0
	var key := "rate_" + what
	var b: Array = who.get(key, [burst, now])
	var tokens := minf(burst, float(b[0]) + (now - float(b[1])) * per_s)
	if tokens < 1.0:
		who[key] = [tokens, now]
		return false
	who[key] = [tokens - 1.0, now]
	return true


## Takes `n` more from `who`'s `what` allowance (see allow), for what a
## command turned out to make: a whole block of fighters, or a ready-made
## contraption of many toys, costs one each. It can go below nothing: then
## nothing more gets through until it has filled back up.
static func charge(who: Dictionary, what: String, per_s: float, burst: float, n: float) -> void:
	if n <= 0.0:
		return
	var now := Time.get_ticks_msec() / 1000.0
	var key := "rate_" + what
	var b: Array = who.get(key, [burst, now])
	var tokens := minf(burst, float(b[0]) + (now - float(b[1])) * per_s)
	who[key] = [maxf(tokens - n, -burst * 4.0), now]


static func local_addresses() -> Array:
	var out: Array = []
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."):
			out.append(a)
	return out


## The tables of a snapshot (see NetDelta): what each field of a toy,
## Wiggly, fighter and link entry in snapshot() is, and how it's rounded.
## (KEY: what a toy, Wiggly or fighter is. If a number comes back as
## something else, a friend gets all of it and makes its copy again.)
const TOYS := [NetDelta.STR | NetDelta.KEY, NetDelta.V2, NetDelta.ANG, NetDelta.F32, NetDelta.FIX16, NetDelta.STR, NetDelta.STR,
	NetDelta.U32, NetDelta.F32 | NetDelta.KEY, NetDelta.FIX32, NetDelta.STR, NetDelta.STR]
const WIGS := [NetDelta.STR | NetDelta.KEY, NetDelta.F32, NetDelta.STR, NetDelta.PTS, NetDelta.STR, NetDelta.V2S, NetDelta.U32,
	NetDelta.FIX32, NetDelta.V2, NetDelta.FIX16]
## A fighter: the fields that change all the time come first (a row where
## only they changed says so in one byte), and its yes/noes are one field
## (F_*), so there's room for more (a table can have NetDelta.MAX_FIELDS).
##   0 middle, 1 walk (how far round its legs' swing is), 2 aim, 3 move, 4 swing, 5 facing, 6 flags,
##   7 state, 8 ragdoll part names, 9 their pose (see _pose), 10 mood, 11 health, 12 size,
##   13 type, 14 team, 15 helmet, 16 paint, 17 most health, 18 personality, 19 weapon,
##   20 its nailed limbs (a bit each, FighterArt.NAIL_PARTS, a beast's too: nearly always 0, so free),
##   21 🎮 how ready its weapon is, only for one someone plays (PlayAim.ready_state: null otherwise, so free),
##   22 🧩 its limb tricks: popped-off limbs, band-aids, a jetpack... (FighterTricks.net_look: "" nearly always, so free)
##   23 🎩 its style: a hat, a scarf or cape ("crown/cape", FighterCharm.net_style: "" nearly always, so free)
const FIGHTERS := [NetDelta.V2, NetDelta.ANG, NetDelta.FIX16, NetDelta.FIX16, NetDelta.FIX16, NetDelta.FIX16, NetDelta.U16,
	NetDelta.STR, NetDelta.STR, NetDelta.POSE, NetDelta.STR, NetDelta.FIX32, NetDelta.F32,
	NetDelta.STR | NetDelta.KEY, NetDelta.STR, NetDelta.STR, NetDelta.STR, NetDelta.FIX32, NetDelta.STR, NetDelta.STR,
	NetDelta.U32, NetDelta.NUMS, NetDelta.STR, NetDelta.STR]
const F_GROUNDED := 1
const F_ARMOR := 2
const F_SHIELD := 4
const F_BURNING := 8
const F_PLAYED := 16        # someone's playing it
const F_FLOP := 32          # 🤸 flopped (stays down)
## A rope, spring, glue, hinge or wire, by its own number (see _link_id):
##   0, 1 where each end is, only if it's loose on a fighter (see _link_end), 2 power on (wires), 3 kind,
##   4 end a's thing, 5 which jelly point of a Wiggly (or ON_TOY, LOOSE, or ON_PART - which limb),
##   6 where on the toy (or on the limb),
##   7, 8, 9 the same for end b, 10 how long a rope is (so it sags)
## A friend puts an end on a toy or a Wiggly where its own copy of that is
## (so a contraption swinging about costs nothing, and the rope stays on it).
const LINKS := [NetDelta.V2, NetDelta.V2, NetDelta.BOOL, NetDelta.STR, NetDelta.U32, NetDelta.INT, NetDelta.V2,
	NetDelta.U32, NetDelta.INT, NetDelta.V2, NetDelta.FIX32]
const ON_TOY := -1
const LOOSE := -2           # (where it is goes in the snapshot)
const ON_PART := -10        # on a fighter's limb: ON_PART - its place in FighterArt.NAIL_PARTS
## ...and the single values (sent only when they change).
const SINGLES := ["players", "plats", "liqs", "st", "sp", "dfs"]
static var TABLES: Array = [["toys", PackedInt32Array(TOYS)], ["wigs", PackedInt32Array(WIGS)], ["fighters", PackedInt32Array(FIGHTERS)],
	["links", PackedInt32Array(LINKS)]]


## snapshot() split for NetDelta.Sender.push: [each table's entries, the single values].
static func delta_state(s: Dictionary) -> Array:
	var t := {}
	for tp: Array in TABLES:
		t[tp[0]] = s.get(tp[0], [])
	var g := {}
	for k: String in SINGLES:
		g[k] = s.get(k)
	return [t, g]


## The newest whole snapshot a NetDelta.Receiver has, back the way snapshot() made it.
static func from_delta(rx: NetDelta.Receiver) -> Dictionary:
	var out := rx.snapshot()
	out["m"] = "snap"
	return out


## A ragdoll's parts {name: [where, angle, half height]} from the names and
## rounded numbers in a snapshot (see _pose), around the fighter's middle `c`.
static func parts_from(names: PackedStringArray, pose: Variant, c: Variant) -> Dictionary:
	var out := {}
	var a: PackedInt32Array = pose if pose is PackedInt32Array else PackedInt32Array()
	var mid: Vector2 = c if c is Vector2 else Vector2.ZERO
	for i in mini(names.size(), a.size() / 4):
		out[names[i]] = [mid + Vector2(a[i * 4], a[i * 4 + 1]) * 0.5, a[i * 4 + 2] * TAU / 256.0, float(a[i * 4 + 3])]
	return out


## A ragdoll's parts for a snapshot: their names, and each one's place
## (from the fighter's middle `c`, to half a pixel), angle and half height,
## rounded so a ragdoll lying still is the same in every snapshot.
## (The third thing it gives back is the same, much rougher: 4 pixels and
## 1/32 of a turn. snapshot() only sends a new pose when that changes, or
## the middle moves, so a heap that's only jiggling sends nothing.)
static func _pose(f, c: Vector2) -> Array:
	var names: Array = f.parts.keys()
	names.sort()
	var ns := PackedStringArray()
	var a := PackedInt32Array()
	var rough := PackedInt32Array()
	for k in names:
		var p = f.parts[k]
		if not is_instance_valid(p):
			continue
		var d := Vector2i(((p.global_position - c) * 2.0).round()).clamp(Vector2i(-32768, -32768), Vector2i(32767, 32767))
		var ang := posmod(roundi(float(p.rotation) * 256.0 / TAU), 256)
		ns.append(String(k))
		a.append_array([d.x, d.y, ang, clampi(roundi(float(p.half.y)), 0, 255)])
		rough.append_array([d.x >> 3, d.y >> 3, ang >> 3])
	return [",".join(ns), a, rough]


## A link's own number, for snapshots: given the first time it's sent, and
## never used again (a link made by an undo or a load gets a new one).
static func _link_id(w: World, l: Link) -> int:
	if l.has_meta("net_id"):
		return int(l.get_meta("net_id"))
	var n := int(w.get_meta("net_link_ids", 0)) + 1
	w.set_meta("net_link_ids", n)
	l.set_meta("net_id", n)
	return n


## One end of a link for a snapshot: [the thing it's on, which jelly point
## (or ON_TOY, LOOSE, or ON_PART - a fighter's limb), where on the toy (or
## the limb), where it is]. Where it is is only sent for an end a friend
## can't put on its own copy (glue on someone standing...): for the rest
## it's always nothing, so it never changes.
static func _link_end(body: PhysicsBody2D, local: Vector2, at: Vector2, part := "", k := Vector2.ZERO, kind := "") -> Array:
	if body is Toy:
		return [(body as Toy).uid, ON_TOY, local, Vector2.ZERO]
	if body is JellyPoint and body.wiggly is Wiggly:
		return [int(body.wiggly.uid), int(body.index), Vector2.ZERO, Vector2.ZERO]
	if body is FighterPart and body.fighter is Fighter:
		# on a limb: a friend puts it on that limb of its copy (moving with it, for nothing)
		var i := FighterArt.NAIL_PARTS.find(part)
		if i >= 0 and (body as FighterPart).part == part:
			return [int(body.fighter.uid), ON_PART - i, local, Vector2.ZERO]
		if i >= 0 and (body as FighterPart).part == "body" and not (kind in ["glue", "hinge"]):
			return [int(body.fighter.uid), ON_PART - i, k, Vector2.ZERO]
		return [int(body.fighter.uid), LOOSE, Vector2.ZERO, at]
	return [0, LOOSE, Vector2.ZERO, at]


## Everything a friend needs to draw the world this tick.
static func snapshot(game) -> Dictionary:
	var w: World = game.world
	var toys: Array = []
	var wigs: Array = []
	for t in w.things.values():
		if t is Toy:
			var bits := int(t.on) | (int(t.is_on()) << 1) | (int(t.frozen_t > 0.0) << 2) | (int(t.bubble_t > 0.0) << 3) \
				| (int(t.electric > 0.05) << 4) | (int(t.nailed) << 5) | (int(t.fuse >= 0.0) << 6) \
				| (int(t.extra.get("pressed", false)) << 7) | (int(t.extra.get("blink", false)) << 8) \
				| ToyLogic.pack_settings(t)   # (a machine's setting pills, from bit 20)
			toys.append([t.uid, t.id, t.global_position, t.rotation, t.size_scale, t.facing, t.paint.to_html() if t.paint.a > 0.0 else "",
				t.letter, bits, t.r if t.def.get("part", false) else 0.0, float(t.extra.get("tt", t.extra.get("rider", 0))), t.color.to_html(),
				ToyKit.net_state(t)])   # (🎛️ a gadget's look: "" for other toys)
		elif t is Wiggly:
			var bits := int(t.frozen_t > 0.0) | (int(t.bubble_t > 0.0) << 1) | (int(t.electric > 0.0) << 2) | (int(t.special_t > 0.0) << 3)
			wigs.append([t.uid, t.kind, t.size, t.paint.to_html() if t.paint.a > 0.0 else "", t.pts, t.mood, t.look, bits, t.angle, t.com_vel, t.puff])
	var fs: Array = []
	for f in w.fighters():
		var flags := (F_GROUNDED if f.grounded else 0) | (F_ARMOR if f.body_armor else 0) | (F_SHIELD if f.shield else 0) \
			| (F_BURNING if f.burning > 0.0 else 0) | (F_PLAYED if f.player_id >= 0 else 0) | (F_FLOP if f.flopped else 0)
		var nailed := 0
		for n: Dictionary in f.nails:
			nailed |= 1 << maxi(0, FighterArt.NAIL_PARTS.find(String(n.part)))
		var e := [f.uid, f.center(), f.walk, f.aim, f.move, f.swing, f.facing, flags,
			f.state, "", PackedInt32Array(), f.mood, f.hp, f.size,
			f.type, f.team, f.helmet, f.paint.to_html() if f.paint.a > 0.0 else "", f.max_hp, f.pers, f.weapon_id, nailed,
			PlayAim.ready_state(f) if f.player_id >= 0 else null, FighterTricks.net_look(f), FighterCharm.net_style(f)]
		# a ragdoll's parts: their names, and where each is from its middle (see _pose)
		if f.state != "stand":
			var c := Vector2((f.center() * 8.0).round()) / 8.0
			var pose := _pose(f, c)
			var was: Variant = f.get_meta("net_pose") if f.has_meta("net_pose") else null
			if was is Array and (was as Array)[0] == pose[0] and (was as Array)[2] == pose[2] and ((was as Array)[3] as Vector2).distance_to(c) < 2.0:
				# a heap that's only jiggling a little: the same as last time (nothing to send)
				e[1] = (was as Array)[3]
				e[9] = (was as Array)[0]
				e[10] = (was as Array)[1]
			else:
				f.set_meta("net_pose", [pose[0], pose[1], pose[2], c])
				e[9] = pose[0]
				e[10] = pose[1]
		fs.append(e)
	var plats: Array = []
	for pl in w.platforms:
		# (and how cracked it is, if blasts have been at it)
		plats.append([pl.poly, pl.style, pl.group, pl.node.cracks if is_instance_valid(pl.node) else 0])
	var liqs: Array = []
	for i in w.water.size():
		liqs.append([w.water[i], w.liquid_kinds[i] if i < w.liquid_kinds.size() else "water"])
	var links: Array = []
	for l: Link in w.links:
		if not l.broken and l.valid():
			var ea := _link_end(l.a, l.la, l.world_a(), l.part_a, l.ka, l.kind)
			var eb := _link_end(l.b, l.lb, l.world_b(), l.part_b, l.kb, l.kind)
			links.append([_link_id(w, l), ea[3], eb[3], l.signal_on, l.kind, ea[0], ea[1], ea[2], eb[0], eb[1], eb[2], l.rest])
	return {"m": "snap", "toys": toys, "wigs": wigs, "links": links, "players": game.net.players_snapshot(),
		"fighters": fs, "plats": plats, "liqs": liqs, "sp": Setpieces.snapshot(w), "dfs": Defense.net_state(w),
		"st": [w.paused, w.night, w.gravity_id, w.time_scale, w.allow_world_actions, w.world_id, w.battle_on,
			WorldBattle.can_rematch(w)]}


## Applies a host snapshot to a puppet world.
static func apply_snapshot(game, s: Dictionary) -> void:
	var w: World = game.world
	var st: Array = s.get("st", [])
	if st.size() >= 6:
		if String(st[5]) != w.world_id:
			w.load_world(String(st[5]), false)
			game.cam.fit(w.view_rect, game.get_viewport_rect().size)
		var changed: bool = w.paused != bool(st[0]) or w.night != bool(st[1]) or w.gravity_id != String(st[2]) or absf(w.time_scale - float(st[3])) > 0.01 or w.allow_world_actions != bool(st[4])
		w.paused = bool(st[0])
		if w.night != bool(st[1]):
			w.set_night(bool(st[1]))
		w.gravity_id = String(st[2])
		if absf(w.time_scale - float(st[3])) > 0.001:
			# 🐢 slow motion: our effects, animations and sounds go at the host's speed too
			w.time_scale = clampf(float(st[3]), 0.1, 2.0)
			Engine.time_scale = w.time_scale
		w.allow_world_actions = bool(st[4])
		if st.size() > 6:
			changed = changed or w.battle_on != bool(st[6])
			w.battle_on = bool(st[6])
		if st.size() > 7:
			changed = changed or w.rematch_ready != bool(st[7])
			w.rematch_ready = bool(st[7])     # (is there a ⏮ Rematch: WorldBattle.can_rematch)
		if changed and game.hud:
			game.hud.refresh()
	# first take away what the host no longer has, so nothing new lands on its number
	var seen := {}
	for key in ["toys", "wigs", "fighters"]:
		for e in s.get(key, []):
			seen[int(e[0])] = true
	for uid in w.things.keys():
		if not seen.has(uid):
			_drop_puppet(w, uid)
	# (a number can come back as something else: a save loaded over the
	# playground, or an undo. Then our copy is made again.)
	for e in s.get("toys", []):
		var uid: int = e[0]
		var t = w.things.get(uid)
		if t != null and not (t is Toy and t.id == String(e[1]) and float(t.get_meta("net_pr", 0.0)) == float(e[9])):
			_drop_puppet(w, uid)
			t = null
		if t == null:
			var id: String = e[1]
			var d := Catalog.toy(id)
			if float(e[9]) > 0.0:
				d = Builders.part_def(id, float(e[9]))
			_free_uid(w)
			t = w.spawn_toy(id, e[2], e[3], float(e[4]), d)
			if t == null:
				continue
			w.renumber(t, uid)
			t.set_meta("net_pr", float(e[9]))
			t.global_position = e[2]
			t.rotation = e[3]
		t.set_meta("net_pos", e[2])
		t.set_meta("net_rot", e[3])
		if absf(t.size_scale - float(e[4])) > 0.001:
			t.set_size(float(e[4]))
		if t.facing != float(e[5]):
			t.set_facing(float(e[5]))
		t.paint = Color(String(e[6])) if String(e[6]) != "" else Color(0, 0, 0, 0)
		t.letter = String(e[7])
		t.color = Color(String(e[11]))
		var bits: int = e[8]
		t.on = bits & 1 != 0
		t.powered = bits & 2 != 0 and not t.on
		t.frozen_t = 1.0 if bits & 4 else 0.0
		t.bubble_t = 1.0 if bits & 8 else 0.0
		t.electric = 1.0 if bits & 16 else 0.0
		t.nailed = bits & 32 != 0
		t.fuse = 1.0 if bits & 64 else -1.0
		t.extra.pressed = bits & 128 != 0
		t.extra.blink = bits & 256 != 0
		ToyLogic.unpack_settings(t, bits)
		t.extra.tt = float(e[10])
		var kit := String(e[12]) if (e as Array).size() > 12 else ""
		if kit != "":
			ToyKit.apply_net(t, kit)
		t.extra.art = str(bits) + kit
		ToyLogic.update_light(w, t)
	for e in s.get("wigs", []):
		var uid: int = e[0]
		var wg = w.things.get(uid)
		# (a Wiggly made bigger or smaller is a new one with the old one's number)
		if wg != null and not (wg is Wiggly and wg.kind == String(e[1]) and absf(wg.size - float(e[2])) < 0.001):
			_drop_puppet(w, uid)
			wg = null
		var pts: PackedVector2Array = e[4]
		if wg == null:
			var c := Vector2.ZERO
			for p in pts:
				c += p
			c /= maxf(1.0, pts.size())
			_free_uid(w)
			wg = w.spawn_wiggly(String(e[1]), c, float(e[2]))
			if wg == null:
				continue
			w.renumber(wg, uid)
			wg.pts = pts
		wg.set_meta("net_pts", pts)
		wg.paint = Color(String(e[3])) if String(e[3]) != "" else Color(0, 0, 0, 0)
		wg.mood = String(e[5])
		wg.look = e[6]
		var bits: int = e[7]
		wg.frozen_t = 1.0 if bits & 1 else 0.0
		wg.bubble_t = 1.0 if bits & 2 else 0.0
		wg.electric = 1.0 if bits & 4 else 0.0
		wg.special_t = 1.0 if bits & 8 else 0.0
		wg.angle = float(e[8])
		wg.com_vel = e[9]
		wg.puff = float(e[10])
	for e in s.get("fighters", []):
		var uid: int = e[0]
		var f = w.things.get(uid)
		if f != null and not (f is Fighter and f.type == String(e[14])):
			_drop_puppet(w, uid)
			f = null
		if f == null:
			_free_uid(w)
			f = w.spawn_fighter(String(e[14]), e[1], String(e[15]), "", 1.0, false)
			if f == null:
				continue
			w.renumber(f, uid)
			f.net = {"c": e[1]}
		var flags: int = e[7]
		var st_now := String(e[8])
		f.team = String(e[15])
		f.size = float(e[13])
		f.facing = float(e[6])
		f.aim = float(e[3])
		f.walk = float(e[2])
		f.move = float(e[4])
		f.swing = float(e[5])
		f.grounded = flags & F_GROUNDED != 0
		f.helmet = String(e[16])
		f.body_armor = flags & F_ARMOR != 0
		f.shield = flags & F_SHIELD != 0
		f.burning = 1.0 if flags & F_BURNING else 0.0
		f.player_id = 0 if flags & F_PLAYED else -1
		f.flopped = flags & F_FLOP != 0
		f.net["nails"] = int(e[21]) if e.size() > 21 and e[21] is int else 0
		f.net["hud"] = e[22] if e.size() > 22 and e[22] is Array else null     # (🎮 the play bar: PlayAim.ready_state)
		var tl := String(e[23]) if e.size() > 23 and e[23] is String else ""   # (🧩 limb tricks: FighterTricks.net_look)
		if tl != String(f.net.get("tl", "")):
			f.net["tl"] = tl
			f.net["look"] = FighterTricks.parse_look(tl)
		f.tricks = tl != ""
		var sty := String(e[24]) if e.size() > 24 and e[24] is String else ""   # (🎩 FighterCharm.net_style)
		if sty != String(f.net.get("sty", "")):
			f.net["sty"] = sty
			FighterCharm.net_apply(f, sty)
		f.paint = Color(String(e[17])) if String(e[17]) != "" else Color(0, 0, 0, 0)
		f.net["st"] = st_now
		if st_now in ["stand", "ragdoll", "dead"]:
			f.state = st_now      # knocked out: alive() is false for the HUD, the controls and the grey look
		f.hp = float(e[12])
		f.max_hp = float(e[18])
		f.net["hp"] = clampf(f.hp / maxf(1.0, f.max_hp), 0.0, 1.0)
		f.net["mood"] = String(e[11])
		f.net["tc"] = e[1]
		f.pers = String(e[19])
		f.weapon_id = String(e[20])
		# a ragdoll's parts: {name: [where, angle, half]} from their names and
		# rounded numbers (see _pose)
		var names := String(e[9]).split(",", false)
		if not names.is_empty():
			var tparts := parts_from(names, e[10], e[1])
			f.net["tparts"] = tparts
			if not f.net.has("parts") or String(f.net.get("prev_st", "")) == "stand":
				f.net["parts"] = tparts.duplicate(true)
		else:
			f.net.erase("tparts")
			f.net.erase("parts")
		f.net["prev_st"] = st_now
	var plats: Array = s.get("plats", [])
	if str(plats).hash() != int(w.get_meta("plats_hash", 0)):
		w.set_meta("plats_hash", str(plats).hash())
		for pl in w.platforms:
			if is_instance_valid(pl.node):
				pl.node.queue_free()
		w.platforms.clear()
		for e in plats:
			var g := w.add_platform(e[0], String(e[1]), int(e[2]))
			if e.size() > 3 and NetCommon.num_ok(e[3], 4.0):
				g.set_damage(float(e[3]) / 4.0 + 0.01)
	var liqs: Array = s.get("liqs", [])
	if str(liqs).hash() != int(w.get_meta("liqs_hash", 0)):
		w.set_meta("liqs_hash", str(liqs).hash())
		w.water.clear()
		w.liquid_kinds.clear()
		w.liquid_groups.clear()
		for e in liqs:
			w.add_liquid(e[0], String(e[1]))
		w._cut_water()
	_apply_links(w, s.get("links", []))
	Seats.apply_net(w)   # 🪑 who's in which seat (a seat's spare number: its rider)
	Setpieces.apply_snapshot(w, s.get("sp"))   # 🎪 World toys: on or off, their clock, a lever, eggs...
	Defense.apply_net(game, s.get("dfs"))      # 🌊 Trap Defense: the wave, coins, the flag


## The links for LinkView ({k, a, b, on, r, id}), each kept from one
## snapshot to the next by its number (so a rope's sag carries on). An end on
## a toy or Wiggly we don't have (yet) leaves that link out for now.
static func _apply_links(w: World, entries: Array) -> void:
	var had: Dictionary = w.get_meta("net_links", {})
	var now := {}
	var ls: Array = []
	for e: Array in entries:
		var id := int(e[0])
		var l: Dictionary = had.get(id, {})
		var fresh := l.is_empty()
		l.id = id
		l.k = String(e[4])
		l.on = bool(e[3])
		l.r = float(e[11]) if NetCommon.num_ok(e[11], 1.0e5) else 0.0
		l.ends = [[int(e[5]), int(e[6]), e[7], e[1]], [int(e[8]), int(e[9]), e[10], e[2]]]
		var pa: Variant = _end_at(w, l.ends[0], l.get("a"), 1.0 if fresh else 0.0)
		var pb: Variant = _end_at(w, l.ends[1], l.get("b"), 1.0 if fresh else 0.0)
		if pa == null or pb == null:
			continue
		l.a = pa
		l.b = pb
		now[id] = l
		ls.append(l)
	w.set_meta("net_links", now)
	w.link_view.remote_links = ls


## Where a link's end is on our screen: on our copy of the toy (or Wiggly)
## it's on, or (on a fighter) moving smoothly (`k`) from `cur` to where the
## host says. null: on something we don't have.
static func _end_at(w: World, end: Array, cur: Variant, k: float) -> Variant:
	var idx: int = end[1]
	var t = w.things.get(int(end[0])) if int(end[0]) > 0 else null
	if idx == ON_TOY:
		return (t as Toy).to_global(end[2]) if is_instance_valid(t) and t is Toy else null
	if idx >= 0:
		return t.pts[idx] if is_instance_valid(t) and t is Wiggly and idx < t.pts.size() else null
	if idx <= ON_PART:
		# on a fighter's limb: where that limb of our copy is (standing or a ragdoll)
		var pi := ON_PART - idx
		if is_instance_valid(t) and t is Fighter and pi < FighterArt.NAIL_PARTS.size() and end[2] is Vector2:
			return (t as Fighter).limb_point(FighterArt.NAIL_PARTS[pi], end[2])
		return null
	var to: Vector2 = end[3]
	if cur is Vector2 and (cur as Vector2).distance_to(to) < 300.0:
		return (cur as Vector2).lerp(to, k)
	return to


## Removes a puppet the host no longer has (node and all).
static func _drop_puppet(w: World, uid: int) -> void:
	var t = w.things.get(uid)
	w.forget(uid)
	if t != null and is_instance_valid(t):
		(t as Node).queue_free()


## A new puppet is spawned under a number of our own, then renumbered to the
## host's. Skips numbers already in use here, so making it can't knock
## another puppet out of the list (it would be left behind as a frozen ghost).
static func _free_uid(w: World) -> void:
	while w.things.has(w.next_uid + 1):
		w.next_uid += 1


## Smoothly moves puppets toward the latest snapshot (call every frame on a
## client). `dt` is game time (slow in slow motion: Wigglies' wobbles and
## blinks go slow too); `real_dt` is real time, as snapshots come in real
## time (20 a second, slow motion or not).
static func interpolate(w: World, dt: float, real_dt := -1.0) -> void:
	var k := minf(1.0, (real_dt if real_dt >= 0.0 else dt) * 16.0)
	for t in w.things.values():
		if t is Toy and t.has_meta("net_pos"):
			# (from where we drew it last frame: a puppet is a frozen physics
			# body, and each physics step puts it back where it was the frame
			# before, so going on from global_position jerked it back and forth)
			var target: Vector2 = t.get_meta("net_pos")
			var at: Vector2 = t.get_meta("net_at", t.global_position)
			var rot: float = t.get_meta("net_at_rot", t.rotation)
			at = target if at.distance_to(target) > 300.0 else at.lerp(target, k)
			rot = lerp_angle(rot, float(t.get_meta("net_rot")), k)
			t.set_meta("net_at", at)
			t.set_meta("net_at_rot", rot)
			t.global_position = at
			t.rotation = rot
		elif t is Fighter and t.puppet:
			var tc: Vector2 = t.net.get("tc", t.net.get("c", Vector2.ZERO))
			var cc: Vector2 = t.net.get("c", tc)
			t.net["c"] = tc if cc.distance_to(tc) > 300.0 else cc.lerp(tc, k)
			if t.net.has("tparts") and t.net.has("parts"):
				var cur: Dictionary = t.net.parts
				for name in t.net.tparts:
					var tp: Array = t.net.tparts[name]
					if cur.has(name):
						var cp: Array = cur[name]
						cp[0] = tp[0] if (cp[0] as Vector2).distance_to(tp[0]) > 300.0 else (cp[0] as Vector2).lerp(tp[0], k)
						cp[1] = lerp_angle(float(cp[1]), float(tp[1]), k)
						cp[2] = tp[2]
					else:
						cur[name] = tp.duplicate()
		elif t is Wiggly and t.has_meta("net_pts"):
			var np: PackedVector2Array = t.get_meta("net_pts")
			if np.size() != t.pts.size():
				t.pts = np
			else:
				for i in np.size():
					t.pts[i] = np[i] if t.pts[i].distance_to(np[i]) > 300.0 else t.pts[i].lerp(np[i], k)
			var c := Vector2.ZERO
			for p in t.pts:
				c += p
			t.com = c / maxf(1.0, t.pts.size())
			t.t += dt
			t.blink_t -= dt
			if t.blink_t < -0.12:
				t.blink_t = randf_range(1.8, 4.5)
	Seats.puppet_tilt(w)   # (🪑 riders tip over with their seats)
	# links: their ends go with the toys and Wigglies they're on
	for l: Dictionary in w.link_view.remote_links:
		var pa: Variant = _end_at(w, l.ends[0], l.a, k)
		var pb: Variant = _end_at(w, l.ends[1], l.b, k)
		if pa != null:
			l.a = pa
		if pb != null:
			l.b = pb
