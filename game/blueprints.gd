class_name Blueprints
## 📦 Builds you keep. A build ("blueprint") is a group of toys, Wigglies and
## fighters with the glue, hinges, ropes, springs and wires between them, as
## plain data: made from what's in the playground (capture), checked
## (validate: a friend's copy of the game sends one over Wi-Fi), put down again
## anywhere (stamp), and kept in user://blueprints/ (🛠️ My Builds in the Toy
## Box: save_build, list, rename, delete).
##
## It's WorldSave's own data for just those things (WorldSave.serialize and
## add_things), so every toy kind and whatever it remembers comes along. Each
## one's place is measured from the build's foot: the middle of the ground it
## stands on (or of its bottom, up in the air). Saved numbers are small ones of
## its own (1, 2, 3...). {"v", "toys", "wigglies", "fighters", "links", "box":
## [left, top, right, bottom] from the foot}; a saved one also has its "name"
## and "when"; capture adds "at", where its foot was in the world.

const VERSION := 1
const MAX_TOYS := 100
const MAX_WIGGLIES := 12
const MAX_FIGHTERS := 40
const MAX_LINKS := 200
const MAX_SPAN := 4000.0          # px from the foot: no build is wider than this
const MAX_BYTES := 96 * 1024      # a whole build, packed to go over Wi-Fi
const THUMB := Vector2i(220, 150)
const NAME_MAX := 24
const LINK_KINDS := ["glue", "hinge", "rope", "spring", "wire"]
## What a build keeps of a toy or a fighter is a fresh one: not how fast it
## was going, nor the ice, bubbles, zaps or knocks it had.
const TOY_NOW := ["vx", "vy", "va", "ice", "bub"]
const FIGHTER_NOW := ["hp", "ice", "bub", "zap", "goo", "wet", "burn", "acid"]


# ---------------------------------------------------------------- picking
## `uids` and everything joined to them: glue, hinges, ropes, springs and
## wires, toys that pass through each other, a ride's parts (one click on a
## car's wheel brings the whole car), a fighter's weapon. A weapon in someone's
## hands counts as them. In `things` order.
static func gather(world: World, uids: Array) -> Array:
	var adj := {}
	var join := func(a: int, b: int) -> void:
		if a <= 0 or b <= 0 or a == b:
			return
		if not adj.has(a):
			adj[a] = []
		if not adj.has(b):
			adj[b] = []
		(adj[a] as Array).append(b)
		(adj[b] as Array).append(a)
	if world.puppet:
		# (a friend's copy: the host's links, by the things at their ends)
		for l: Dictionary in world.link_view.remote_links:
			join.call(int(l.ends[0][0]), int(l.ends[1][0]))
	else:
		for l in world.links:
			if not l.broken:
				join.call(l.uid_a, l.uid_b)
	for t in world.toys():
		for o in t.extra.get("nc", []):
			join.call(t.uid, int(o))
		if t.parent_uid != 0:
			join.call(t.uid, t.parent_uid)
	for f in world.fighters():
		for n: Dictionary in f.nails:
			join.call(f.uid, int(n.get("on", 0)))      # (📌 nailed to a toy)
	for sr: Array in Seats.pairs(world):
		join.call(int(sr[0]), int(sr[1]))      # (🪑 whoever's sitting in a seat)
	var seen := {}
	var todo: Array = []
	for u in uids:
		todo.append(int(u))
	while not todo.is_empty():
		var u: int = todo.pop_back()
		var t = world.things.get(u)
		if t == null or seen.has(u):
			continue
		if t is Toy and t.extra.has("held_by") and world.things.get(int(t.extra.held_by)) is Fighter:
			u = int(t.extra.held_by)      # (the weapon in someone's hands: them)
			t = world.things[u]
			if seen.has(u):
				continue
		seen[u] = true
		todo.append_array(adj.get(u, []))
		if t is Fighter and t.weapon_toy and is_instance_valid(t.weapon_toy):
			var wu := (t.weapon_toy as Toy).uid      # (their weapon comes along)
			if not seen.has(wu):
				seen[wu] = true
				todo.append_array(adj.get(wu, []))
	var out: Array = []
	for t in world.all_things():
		if seen.has(t.uid):
			out.append(t.uid)
	return out


## True if toy `t` is joined to anything (a contraption: 📦 Save shows for it).
static func joined(world: World, t) -> bool:
	if not (t is Toy):
		return false
	if t.parent_uid != 0 or not world.ride_parts(t.uid).is_empty() or not (t.extra.get("nc", []) as Array).is_empty():
		return true
	if world.puppet:
		for l: Dictionary in world.link_view.remote_links:
			if int(l.ends[0][0]) == t.uid or int(l.ends[1][0]) == t.uid:
				return true
		return false
	for l in world.links:
		if not l.broken and (l.uid_a == t.uid or l.uid_b == t.uid):
			return true
	return false


## The toys, Wigglies and fighters whose middle is inside `r` (a weapon in
## someone's hands goes with them, so it isn't picked on its own).
static func things_in(world: World, r: Rect2) -> Array:
	var out: Array = []
	for t in world.all_things():
		if t is Toy and t.extra.has("held_by"):
			continue
		if r.has_point(world._pos_of(t)):
			out.append(t.uid)
	return out


# ---------------------------------------------------------------- capture
## Things `uids` as a build (see the top). Works on a friend's copy too, from
## what the host sends (it can't see which toys pass through each other, so
## those don't come along there).
static func capture(world: World, uids: Array) -> Dictionary:
	var want := {}
	for u in uids:
		if world.things.has(int(u)):
			want[int(u)] = true
	var all := WorldSave.serialize(world)
	var skip := _puppet_weapons(world, want) if world.puppet else {}
	var ids := {}            # world number -> the build's own number
	var raw := {"toys": [], "wigglies": [], "fighters": []}
	for key: String in raw:
		for e: Dictionary in all.get(key, []):
			var u := int(e.uid)
			if want.has(u) and not skip.has(u):
				ids[u] = ids.size() + 1
				(raw[key] as Array).append(e)
	if ids.is_empty():
		return {}
	# how much room it takes, and its foot
	var box := Rect2()
	var first := true
	for u: int in ids:
		var r := _bounds_of(world.things[u])
		box = r if first else box.merge(r)
		first = false
	var foot := Vector2(box.get_center().x, box.end.y)
	var q := PhysicsRayQueryParameters2D.create(Vector2(foot.x, box.position.y), Vector2(foot.x, box.end.y + 40.0), Toy.LAYER_GROUND)
	var hit := world.get_world_2d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		foot.y = float(hit.position.y)     # standing on the ground (or a trap set into it): from there
	var toys: Array = []
	for e: Dictionary in raw.toys:
		var n := e.duplicate(true)
		for k in TOY_NOW:
			n.erase(k)
		n.uid = ids[int(e.uid)]
		n.parent = ids.get(int(e.get("parent", 0)), 0)
		var nc: Array = []
		for o in e.get("nc", []):
			if ids.has(int(o)):
				nc.append(ids[int(o)])
		if nc.is_empty():
			n.erase("nc")
		else:
			n.nc = nc
		if n.get("kit") is Dictionary:
			_kit_numbers(n.kit, ids)
		if n.has("rider"):
			n.rider = ids.get(int(n.rider), 0)     # (🪑 who's in its seat: only if they come along)
			if int(n.rider) == 0:
				n.erase("rider")
		_from_foot(n, foot)
		toys.append(n)
	var wigs: Array = []
	for e: Dictionary in raw.wigglies:
		var n := e.duplicate(true)
		n.uid = ids[int(e.uid)]
		_from_foot(n, foot)
		var pts: Array = []
		for p in e.get("pts", []):
			pts.append([snappedf(float(p[0]) - foot.x, 0.01), snappedf(float(p[1]) - foot.y, 0.01)])
		n.pts = pts
		wigs.append(n)
	var fs: Array = []
	for e: Dictionary in raw.fighters:
		var n := e.duplicate(true)
		for k in FIGHTER_NOW:
			n.erase(k)
		n.uid = ids[int(e.uid)]
		n.weapon = ids.get(int(e.get("weapon", 0)), 0)
		var f = world.things[int(e.uid)]
		if int(n.weapon) == 0 and f is Fighter and f.weapon_id != "":
			n.wid = f.weapon_id     # (a friend's copy can't tell which toy is its weapon: one like it)
		_limbs_from_foot(world, n, foot, ids)
		_from_foot(n, foot)
		fs.append(n)
	var ls: Array = []
	for e: Dictionary in (_puppet_links(world) if world.puppet else all.get("links", [])):
		if ids.has(int(e.a)) and ids.has(int(e.b)):
			var n := e.duplicate(true)
			n.a = ids[int(e.a)]
			n.b = ids[int(e.b)]
			ls.append(n)
	if world.puppet:
		_guess_parents(world, toys, ls)
	return {"v": VERSION, "toys": toys, "wigglies": wigs, "fighters": fs, "links": ls,
		"box": [snappedf(box.position.x - foot.x, 0.1), snappedf(box.position.y - foot.y, 0.1), snappedf(box.end.x - foot.x, 0.1), snappedf(box.end.y - foot.y, 0.1)],
		"at": [foot.x, foot.y]}


static func _from_foot(e: Dictionary, foot: Vector2) -> void:
	e.x = snappedf(float(e.x) - foot.x, 0.01)
	e.y = snappedf(float(e.y) - foot.y, 0.01)
	if e.has("a"):
		e.a = snappedf(float(e.a), 0.0001)


## A kit toy's numbers (ToyKit.save_state: a portal's other half, what a
## dispenser made) as the build's own ones.
static func _kit_numbers(kit: Dictionary, ids: Dictionary) -> void:
	if kit.has("pair"):
		kit.pair = ids.get(int(kit.pair), 0)
	if kit.get("made") is Array:
		var made: Array = []
		for u in kit.made:
			if ids.has(int(u)):
				made.append(ids[int(u)])
		kit.made = made


## A fighter lying down or 📌 nailed (WorldSave._save_limbs): where its
## parts and nails are, from the foot too (a nail in a toy of the build: by
## its number in the build; in a toy left behind: where it is).
static func _limbs_from_foot(world: World, n: Dictionary, foot: Vector2, ids: Dictionary) -> void:
	if n.get("rag") is Array:
		var rag: Array = []
		for r in n.rag:
			if r is Array and (r as Array).size() >= 4:
				rag.append([String(r[0]), snappedf(float(r[1]) - foot.x, 0.01), snappedf(float(r[2]) - foot.y, 0.01), snappedf(float(r[3]), 0.0001)])
		n.rag = rag
	if n.get("nails") is Array:
		var nails: Array = []
		for r in n.nails:
			if not (r is Array) or (r as Array).size() < 4:
				continue
			var on := int(r[1])
			var spot := Vector2(float(r[2]), float(r[3]))
			if on != 0 and ids.has(on):
				nails.append([String(r[0]), ids[on], spot.x, spot.y])
				continue
			if on != 0 and world.things.get(on) is Toy:
				spot = (world.things[on] as Toy).to_global(spot)
			nails.append([String(r[0]), 0, snappedf(spot.x - foot.x, 0.01), snappedf(spot.y - foot.y, 0.01)])
		n.nails = nails


## The room a toy, Wiggly or fighter takes.
static func _bounds_of(t) -> Rect2:
	if t is Toy:
		var r: float = t.bound_radius()
		return Rect2(t.global_position - Vector2(r, r), Vector2(r, r) * 2.0)
	if t is Wiggly:
		var r: float = t.radius()
		return Rect2(t.com - Vector2(r, r), Vector2(r, r) * 2.0)
	if t is Fighter:
		var hs: Vector2 = t.half_size()
		return Rect2(t.center() - hs, hs * 2.0)
	return Rect2()


## A friend's copy: the toy each picked fighter holds (the host doesn't say
## which it is): the nearest one like its weapon, close to it.
static func _puppet_weapons(world: World, want: Dictionary) -> Dictionary:
	var out := {}
	for u: int in want:
		var f = world.things[u]
		if not (f is Fighter) or f.weapon_id == "":
			continue
		var best := -1
		var bd: float = f.radius() + 40.0
		for t in world.toys():
			if t.id == f.weapon_id and want.has(t.uid) and not out.has(t.uid) and t.global_position.distance_to(f.center()) < bd:
				bd = t.global_position.distance_to(f.center())
				best = t.uid
		if best > 0:
			out[best] = true
	return out


## A friend's copy: the links the host sends, as WorldSave link data.
static func _puppet_links(world: World) -> Array:
	var out: Array = []
	for l: Dictionary in world.link_view.remote_links:
		var ends: Array = []
		for en: Array in l.ends:
			var idx := int(en[1])
			var local: Vector2 = en[2] if en[2] is Vector2 and idx == NetCommon.ON_TOY else Vector2.ZERO
			ends.append([int(en[0]), idx if idx >= 0 else -1, [local.x, local.y]])
		out.append({"k": String(l.k), "a": ends[0][0], "ai": ends[0][1], "b": ends[1][0], "bi": ends[1][1],
			"la": ends[0][2], "lb": ends[1][2], "rest": float(l.get("r", 20.0))})
	return out


## A friend's copy: a wheel, balloon or sail joined to a car, basket or boat
## is its part (the host doesn't send which ride a part belongs to).
static func _guess_parents(world: World, toys: Array, links: Array) -> void:
	var by_id := {}
	for e: Dictionary in toys:
		by_id[int(e.uid)] = e
	for l: Dictionary in links:
		for pair in [[l.a, l.b], [l.b, l.a]]:
			var part: Dictionary = by_id.get(int(pair[0]), {})
			var ride: Dictionary = by_id.get(int(pair[1]), {})
			if not part.is_empty() and not ride.is_empty() and float(part.get("pr", 0.0)) > 0.0 and int(part.get("parent", 0)) == 0 \
					and Catalog.toy(String(ride.id)).has("build"):
				part.parent = int(ride.uid)


# ---------------------------------------------------------------- checking
## "" if `bp` is a build the playground can make, else what's wrong with it.
## A friend's copy of the game sends builds over Wi-Fi: anything odd (a toy
## nobody's heard of, a mile-wide build, hundreds of things, text where a
## number goes, NaN) is turned away, so a broken or hacked copy can't hurt the host.
static func validate(bp: Variant) -> String:
	if not (bp is Dictionary):
		return "not a build"
	var d: Dictionary = bp
	if not NetCommon.num_ok(d.get("v"), 1000.0) or int(d.v) < 1 or int(d.v) > VERSION:
		return "version"
	for k in ["toys", "wigglies", "fighters", "links"]:
		if d.has(k) and not (d[k] is Array):
			return k
	var toys: Array = d.get("toys", [])
	var wigs: Array = d.get("wigglies", [])
	var fs: Array = d.get("fighters", [])
	var ls: Array = d.get("links", [])
	if toys.size() > MAX_TOYS or wigs.size() > MAX_WIGGLIES or fs.size() > MAX_FIGHTERS or ls.size() > MAX_LINKS:
		return "too many"
	if toys.size() + wigs.size() + fs.size() == 0:
		return "empty"
	if var_to_bytes(d).size() > MAX_BYTES:
		return "too big"
	var ids := {}
	for e in toys:
		var why := _thing_ok(e, ids)
		if why != "":
			return "toy: " + why
		if not (e.get("id") is String) or (e.id as String).length() > 40 or Builders.part_def(String(e.id), 0.0).is_empty():
			return "toy kind"
		if not _nums(e, {"a": 1000.0, "s": 3.5, "pr": 300.0, "f": 2.0, "vx": 1.0e5, "vy": 1.0e5, "va": 1.0e4, "ice": 1.0e4, "bub": 1.0e4, "parent": 1.0e6, "rider": 1.0e6}):
			return "toy numbers"
		if float(e.get("s", 1.0)) < 0.2:
			return "toy size"
		if not _flags(e, ["on", "nail"]) or not _text(e, "letter", 4):
			return "toy flags"
		if e.has("nc") and not (e.nc is Array and (e.nc as Array).size() <= 40 and (e.nc as Array).all(func(o): return NetCommon.num_ok(o, 1.0e6))):
			return "toy nc"
		if e.has("set") and not _settings_ok(e.set):
			return "toy settings"
		if e.has("kit") and not _kit_ok(e.kit):
			return "toy gadget"
	for e in wigs:
		var why := _thing_ok(e, ids)
		if why != "":
			return "wiggly: " + why
		if not (e.get("kind") is String) or not Catalog.WIGGLIES.has(String(e.kind)):
			return "wiggly kind"
		if not _nums(e, {"s": 6.0}) or float(e.get("s", 1.0)) < 0.2:
			return "wiggly size"
		var pts: Variant = e.get("pts", [])
		if not (pts is Array) or (pts as Array).size() > Wiggly.N * 2:
			return "wiggly shape"
		for p in pts:
			if not (p is Array) or (p as Array).size() != 2 or not NetCommon.num_ok(p[0], MAX_SPAN) or not NetCommon.num_ok(p[1], MAX_SPAN):
				return "wiggly shape"
	for e in fs:
		var why := _thing_ok(e, ids)
		if why != "":
			return "fighter: " + why
		if not (e.get("type") is String) or Catalog.fighter(String(e.type)).is_empty():
			return "fighter kind"
		if not (e.get("team") is String and Catalog.TEAM_ORDER.has(String(e.team))) or not (e.get("pers") is String and Catalog.PERS.has(String(e.pers))):
			return "fighter team"
		if not _nums(e, {"s": 3.0, "armor": 1.0e4, "f": 2.0, "weapon": 1.0e6, "hp": 1.0e6}) or float(e.get("s", 1.0)) < 0.3:
			return "fighter numbers"
		if not _flags(e, ["body_armor", "shield", "flop"]) or not _text(e, "helmet", 40) or not _text(e, "rig", 12):
			return "fighter flags"
		if not _text(e, "hat", 12) or not _text(e, "wrap", 12):
			return "fighter style"     # (🎩 FighterCharm: unknown ones are left off when it's put down)
		for k in ["rag", "nails"]:
			var lim := MAX_SPAN if k == "rag" else 1.0e6      # ([part, x, y, turned] / [part, toy number, x, y])
			if e.has(k) and not (e[k] is Array and (e[k] as Array).size() <= 24 and (e[k] as Array).all(func(r): return _limb_ok(r, lim))):
				return "fighter limbs"
		if e.has("wid") and not (e.wid is String and (String(e.wid) == "" or Catalog.toy(String(e.wid)).has("weapon"))):
			return "fighter weapon"
	for e in ls:
		if not (e is Dictionary) or not _plain(e):
			return "link"
		if not _text(e, "pa", 24) or not _text(e, "pb", 24):
			return "link limbs"
		for k in ["ka", "kb"]:
			if e.has(k) and not (e[k] is Array and (e[k] as Array).size() == 2 and NetCommon.num_ok(e[k][0], MAX_SPAN) and NetCommon.num_ok(e[k][1], MAX_SPAN)):
				return "link limbs"
		if not (e.get("k") is String) or not LINK_KINDS.has(String(e.k)):
			return "link kind"
		if not _nums(e, {"a": 1.0e6, "b": 1.0e6, "ai": 64.0, "bi": 64.0, "rest": MAX_SPAN * 3.0}) or not ids.has(int(e.get("a", 0))) or not ids.has(int(e.get("b", 0))):
			return "link ends"
		for k in ["la", "lb"]:
			var v: Variant = e.get(k)
			if not (v is Array) or (v as Array).size() != 2 or not NetCommon.num_ok(v[0], MAX_SPAN) or not NetCommon.num_ok(v[1], MAX_SPAN):
				return "link spots"
	if d.has("box"):
		var b: Variant = d.box
		if not (b is Array) or (b as Array).size() != 4 or not (b as Array).all(func(x): return NetCommon.num_ok(x, MAX_SPAN * 2.0)):
			return "box"
	return ""


## The bits every toy, Wiggly and fighter has: a number of its own, a place
## near the foot, and a paint colour.
static func _thing_ok(e: Variant, ids: Dictionary) -> String:
	if not (e is Dictionary):
		return "not one"
	if not _plain(e):
		return "data"      # (only plain numbers, words, lists: nothing odd for anything to trip on)
	var uid: Variant = (e as Dictionary).get("uid")
	if not NetCommon.num_ok(uid, 1.0e6) or int(uid) < 1 or ids.has(int(uid)):
		return "number"
	ids[int(uid)] = true
	if not NetCommon.num_ok((e as Dictionary).get("x"), MAX_SPAN) or not NetCommon.num_ok((e as Dictionary).get("y"), MAX_SPAN):
		return "place"
	var paint: Variant = (e as Dictionary).get("paint", "")
	if not (paint is String) or (paint as String).length() > 12 or (paint != "" and not Color.html_is_valid(paint)):
		return "paint"
	for k in ["team", "pers"]:
		if (e as Dictionary).has(k) and not ((e as Dictionary)[k] is String):
			return k
	return ""


## Plain, small data all the way down: sensible numbers, short words, short
## lists (what a toy, Wiggly, fighter or link of a build is made of).
static func _plain(v: Variant, depth := 0) -> bool:
	if v is bool or (v is String and (v as String).length() <= 64):
		return true
	if v is int or v is float:
		return NetCommon.num_ok(v, 1.0e7)
	if depth >= 6:
		return false
	if v is Array:
		return (v as Array).size() <= 64 and (v as Array).all(func(x): return _plain(x, depth + 1))
	if v is Dictionary:
		if (v as Dictionary).size() > 48:
			return false
		for k in v:
			if not (k is String or k is StringName) or String(k).length() > 24 or not _plain(v[k], depth + 1):
				return false
		return true
	return false


## A fighter's part lying somewhere ([part, x, y, turned]), or a 📌 nail
## ([part, toy number, x, y]): `lim`, how big the first number can be.
static func _limb_ok(r: Variant, lim: float) -> bool:
	return r is Array and (r as Array).size() >= 4 and r[0] is String and (r[0] as String).length() <= 24 \
		and NetCommon.num_ok(r[1], lim) and NetCommon.num_ok(r[2], MAX_SPAN) and NetCommon.num_ok(r[3], MAX_SPAN)


## A gadget's settings (ToyKit.save_state): plain values, and the lists and
## records only where it keeps them.
static func _kit_ok(v: Variant) -> bool:
	if not (v is Dictionary) or (v as Dictionary).size() > 12:
		return false
	for k in v:
		var x: Variant = v[k]
		match String(k):
			"rec":
				if not (x is Dictionary):
					return false
			"made", "belly":
				if not (x is Array) or (x as Array).size() > 40:
					return false
			_:
				if not (x is bool or x is String or NetCommon.num_ok(x, 1.0e6)):
					return false
	return true


## Each of `keys` in `e` that's there is a sensible number up to its limit.
static func _nums(e: Dictionary, keys: Dictionary) -> bool:
	for k in keys:
		if e.has(k) and not NetCommon.num_ok(e[k], float(keys[k])):
			return false
	return true


static func _flags(e: Dictionary, keys: Array) -> bool:
	for k in keys:
		if e.has(k) and not (e[k] is bool):
			return false
	return true


static func _text(e: Dictionary, k: String, most: int) -> bool:
	return not e.has(k) or (e[k] is String and (e[k] as String).length() <= most)


## A machine's setting pills (ToyLogic.save_settings): a few short plain values.
static func _settings_ok(v: Variant) -> bool:
	if not (v is Dictionary) or (v as Dictionary).size() > 16:
		return false
	for k in v:
		var x: Variant = v[k]
		if not (k is String or k is StringName) or String(k).length() > 24:
			return false
		if not (x is bool or (x is String and (x as String).length() <= 24) or NetCommon.num_ok(x, 1.0e6)):
			return false
	return true


## A list of things' numbers sent with a command (move, erase many): sensible
## numbers, and not too many.
static func uids_ok(v: Variant) -> bool:
	return v is Array and (v as Array).size() <= MAX_TOYS + MAX_WIGGLIES + MAX_FIGHTERS + 200 \
		and (v as Array).all(func(u): return NetCommon.num_ok(u, 2.0e9))


# ---------------------------------------------------------------- putting down
## The team a build's fighters take when it's put down with `team` picked:
## a build whose fighters are all on one team joins yours (like one fighter
## from the Toy Box); one with two teams in it keeps them. "" = keep.
static func team_for(bp: Dictionary, team: String) -> String:
	if team == "" or not Catalog.TEAM_ORDER.has(team):
		return ""
	var teams := {}
	for e in bp.get("fighters", []):
		teams[String(e.get("team", ""))] = true
	return team if teams.size() == 1 else ""


## Makes build `bp` (checked: validate) with its foot at `at`: lifted as a
## whole until it's clear of the ground (parts nailed into the ground stay
## in it), everything joined up again. `team`, `pers`: the fighters' team
## (see team_for) and mood ("" keeps theirs). Gives back what it made.
static func stamp(world: World, bp: Dictionary, at: Vector2, team := "", pers := "") -> Array:
	var join_team := team_for(bp, team)
	var fs: Array = []
	for e: Dictionary in bp.get("fighters", []):
		var n := e.duplicate()
		if join_team != "":
			n.team = join_team
		if pers != "" and Catalog.PERS.has(pers):
			n.pers = pers
		fs.append(n)
	var parts: Array = []
	for e: Dictionary in bp.get("toys", []):
		if not bool(e.get("nail", false)):
			parts.append([Builders.part_def(String(e.id), float(e.get("pr", 0.0))), Vector2(float(e.x), float(e.y)), float(e.get("a", 0.0)), float(e.get("s", 1.0))])
	at = Builders._clear_spot(world, at, parts)
	var made := WorldSave.add_things(world, {"toys": bp.get("toys", []), "wigglies": bp.get("wigglies", []), "fighters": fs}, at, true)
	for e: Dictionary in fs:
		var f = made.get(int(e.uid))
		if f is Fighter and f.weapon_toy == null and String(e.get("wid", "")) != "":
			var wt := world.spawn_toy(String(e.wid), f.center())
			if wt:
				f.equip(wt)
	WorldSave.add_links(world, bp.get("links", []), made)
	world.fx_event("build", {"p": at})
	return made.values()


## Moves things `uids` by `d` all at once (📦 dragging a box-picked group): a
## jump, not a throw, so whatever joins them stays joined.
static func move_things(world: World, uids: Array, d: Vector2) -> void:
	var moved := {}
	for u in uids:
		var t = world.things.get(int(u))
		if t is Toy:
			if t.extra.has("held_by") and world.things.has(int(t.extra.held_by)):
				continue      # (goes with whoever holds it)
			_move_body(t, d)
			if t.extra.has("hover_y"):
				t.extra.hover_y = float(t.extra.hover_y) + d.y      # (a hover saucer hovers where it's put)
		elif t is Wiggly:
			if not t.points.is_empty():
				t.teleport(t.com + d)
		elif t is Fighter:
			t.wake()
			for b in t.all_bodies():
				_move_body(b, d)
			t.home += d
			if t.weapon_toy and is_instance_valid(t.weapon_toy):
				_move_body(t.weapon_toy, d)
		else:
			continue
		moved[int(u)] = true
	# the pins of glue and hinges between them go along too
	for l in world.links:
		if moved.has(l.uid_a) and moved.has(l.uid_b):
			for j in l.pins:
				if is_instance_valid(j):
					(j as Node2D).global_position += d
	world.wake_resting()      # (anyone knocked out lying on them falls)


static func _move_body(b: RigidBody2D, d: Vector2) -> void:
	b.global_position += d
	b.linear_velocity = Vector2.ZERO
	b.angular_velocity = 0.0
	if b.freeze:
		PhysicsServer2D.body_set_state(b.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, b.global_transform)


## Takes things `uids` away (🗑 on a box-picked group: one ↶ Undo brings
## them all back).
static func erase_things(world: World, uids: Array) -> void:
	var n := 0
	for u in uids:
		if world.things.has(int(u)):
			world.remove(int(u), n < 12)     # (a dozen poofs is plenty)
			n += 1


## Where a build put down at `p` stands: on the ground (or a platform, or the
## top of a pool) under `p`, as a ready-made build does; inside the ground,
## on top of it; with nothing under it, right at `p`.
static func foot_at(world: World, p: Vector2) -> Vector2:
	var q := p
	for i in 80:
		if not world.in_ground(q):
			break
		q.y -= 12.0
	var gy := Builders._ground_y(world, q, 900.0)
	for r: Rect2 in world.water:
		if r.position.x <= q.x and q.x <= r.end.x and r.position.y >= q.y and r.position.y < gy:
			gy = r.position.y
	if gy >= q.y + 899.0:
		return p
	return Vector2(p.x, gy)


# ---------------------------------------------------------------- ready-made
static var _templates := {}
static var _ground: World = null      # (a little world of flat ground, off screen, for making them in)
static var _ground_frame := -1


## A ready-made Build or ride (Builders) as a build, for its true-size ghost:
## made once in a little world of its own, on flat ground, put down the way a
## click on the ground puts it. "click": where to click, from its foot, to
## make it right there ({} if it can't be made, or for a moment while the
## little world gets going: see template_ready).
static func template(id: String) -> Dictionary:
	if _templates.has(id):
		return _templates[id]
	if not template_ready():
		return {}
	var vp := _ground.get_parent()
	var bp := {}
	var at := Vector2.ZERO
	for i in 8:
		var w := World.new()      # (its own World node, in the same 2D world as the ground)
		vp.add_child(w)
		w.add_platform(World.rect_poly(Rect2(-4000, 0, 8000, 800)), "stone")
		w.spawn(id, at)
		bp = capture(w, w.things.keys()) if not w.things.is_empty() else {}
		var sunk := not bp.is_empty() and _sunk(w)
		w.free()
		if not sunk:
			break
		at.y -= 12.0       # (a ride's wheels in the ground: a bit higher, so it stands on it)
	if not bp.is_empty():
		bp.click = [at.x - float(bp.at[0]), at.y - float(bp.at[1])]
	_templates[id] = bp
	return bp


## True if a toy of world `w` (not one nailed into it, like a trap's) is in the ground.
static func _sunk(w: World) -> bool:
	var parts: Array = []
	for t in w.toys():
		if not t.nailed:
			parts.append([t.def, t.global_position, t.rotation, t.size_scale])
	return Builders._clear_spot(w, Vector2.ZERO, parts) != Vector2.ZERO


## True once the little world for making ready-made builds' ghosts in can be
## used. (Its ground can only be found a physics step after it's made, so the
## first ask makes it and says "not yet".)
static func template_ready() -> bool:
	if _ground == null or not is_instance_valid(_ground):
		var tree := Engine.get_main_loop() as SceneTree
		if tree == null or tree.root == null:
			return false
		var vp := SubViewport.new()     # (its own 2D world: nothing in it touches the playground)
		vp.name = "BuildTemplates"
		vp.size = Vector2i(2, 2)
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		vp.process_mode = Node.PROCESS_MODE_DISABLED
		tree.root.add_child(vp)
		_ground = World.new()
		vp.add_child(_ground)
		var gr := _ground.add_platform(World.rect_poly(Rect2(-4000, 0, 8000, 800)), "stone")
		if gr:
			gr.process_mode = Node.PROCESS_MODE_ALWAYS      # (only its ground is solid, for Builders to find)
		_ground_frame = Engine.get_physics_frames()
		return false
	return Engine.get_physics_frames() > _ground_frame + 1


# ---------------------------------------------------------------- 🛠️ My Builds
static var _cache := {}        # id -> {t: the file's time, d: the build}


static func dir() -> String:
	return "user://blueprints_test" if Settings.testing else "user://blueprints"


static func _path(id: String) -> String:
	return "%s/%s.json" % [dir(), id]


static func _thumb_path(id: String) -> String:
	return "%s/%s.png" % [dir(), id]


## A file name of our own making (letters, numbers and _ only).
static func _id_ok(id: String) -> bool:
	if id == "" or id.length() > 40:
		return false
	for ch in id:
		if not (ch == "_" or (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9")):
			return false
	return true


## "My Build 3": the next number no saved build is called yet.
static func next_name() -> String:
	var used := {}
	for e in list():
		used[String(e.name)] = true
	var n := 1
	while used.has("My Build %d" % n):
		n += 1
	return "My Build %d" % n


## Keeps build `bp` in My Builds, called `name` ("" = the next "My Build N"),
## with a picture of it (or none). Gives back its id ("" if it couldn't).
static func save_build(bp: Dictionary, name := "", thumb: Image = null) -> String:
	if validate(bp) != "":
		return ""
	DirAccess.make_dir_recursive_absolute(dir())
	var id := "b%d" % int(Time.get_unix_time_from_system() * 1000.0)
	while FileAccess.file_exists(_path(id)):
		id += "_%d" % (randi() % 10)
	var d := bp.duplicate(true)
	for k in ["at", "click"]:
		d.erase(k)
	d.v = VERSION
	d.name = name.strip_edges().left(NAME_MAX) if name.strip_edges() != "" else next_name()
	d.when = Time.get_datetime_string_from_system(false, true)
	if not Settings.write_text(_path(id), JSON.stringify(d)):
		return ""
	if thumb != null and not thumb.is_empty():
		var img := thumb.duplicate() as Image
		img.save_png(_thumb_path(id))
	_cache.erase(id)
	return id


## Every saved build, newest first: [{id, name, when, bp}].
static func list() -> Array:
	var out: Array = []
	var da := DirAccess.open(dir())
	if da == null:
		return out
	for f in da.get_files():
		if f.get_extension() != "json":
			continue
		var id := f.get_basename()
		var bp := load_build(id)
		if not bp.is_empty():
			out.append({"id": id, "name": String(bp.get("name", "My Build")), "when": String(bp.get("when", "")), "bp": bp})
	out.sort_custom(func(a, b): return String(a.when) > String(b.when) or (String(a.when) == String(b.when) and String(a.id) > String(b.id)))
	return out


## Saved build `id` ({} if there's no such one, or it's broken).
static func load_build(id: String) -> Dictionary:
	if not _id_ok(id):
		return {}
	var p := _path(id)
	Settings.recover(p)
	if not FileAccess.file_exists(p):
		_cache.erase(id)
		return {}
	var t := FileAccess.get_modified_time(p)
	if _cache.has(id) and int(_cache[id].t) == t:
		return _cache[id].d
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		return {}
	var v: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	var d: Dictionary = v if v is Dictionary and validate(v) == "" else {}
	if not d.is_empty():
		_cache[id] = {"t": t, "d": d}
	return d


## Gives saved build `id` a new name (kept short).
static func rename(id: String, name: String) -> bool:
	var d := load_build(id)
	if d.is_empty() or name.strip_edges() == "":
		return false
	d = d.duplicate(true)
	d.name = name.strip_edges().left(NAME_MAX)
	_cache.erase(id)
	return Settings.write_text(_path(id), JSON.stringify(d))


## Throws saved build `id` away (and its picture).
static func delete(id: String) -> bool:
	if not _id_ok(id) or not FileAccess.file_exists(_path(id)):
		return false
	_cache.erase(id)
	_thumbs.erase(id)
	if FileAccess.file_exists(_thumb_path(id)):
		DirAccess.remove_absolute(_thumb_path(id))
	return DirAccess.remove_absolute(_path(id)) == OK


static var _thumbs := {}


## Saved build `id`'s picture, or null (then its card draws it).
static func thumb(id: String) -> Texture2D:
	if not _id_ok(id):
		return null
	var p := _thumb_path(id)
	if not FileAccess.file_exists(p):
		return null
	if not _thumbs.has(id):
		var img := Image.load_from_file(p)
		_thumbs[id] = ImageTexture.create_from_image(img) if img and not img.is_empty() else null
	return _thumbs[id]


static func delete_all_test_builds() -> void:
	if not Settings.testing:
		return
	var da := DirAccess.open(dir())
	if da == null:
		return
	for f in da.get_files():
		DirAccess.remove_absolute(dir() + "/" + f)
	_cache.clear()
	_thumbs.clear()
