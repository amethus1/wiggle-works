class_name Challenges
extends Node2D
## 🧩 Contraption Challenges: short 2D puzzles. Each one sets up a world with
## things that belong to the puzzle (🔒: they can't be moved, erased or
## changed), a goal in kid words, and a tray of parts. You build with the
## tray's parts while the world waits (paused), press ▶ Go and watch: the
## goal is checked from what really happens. ⭐ solved, ⭐⭐ with few parts,
## ⭐⭐⭐ with few parts and quick. Stars are kept (Settings.counters["chal"]),
## solving one opens the next, and finishing them all is a sticker.
##
## The node lives in the World (named "Challenges"). The host's (or your own)
## runs the challenge; a friend's copy follows the host's "chal" fx (state:
## apply_net) and just draws the goal. Every command goes through command()
## first (World.apply_command): only the tray's parts can be put down, only
## while building, and everyone shares the same tray.

const KEY := "chal"              # Settings.counters[KEY] = {challenge id: best stars}
const OPEN_FIRST := 3            # challenges open from the start (each one solved opens one more)
const READY_STEPS := 45          # physics steps the setup settles before building starts
const SYNC_EVERY := 1.0          # s between state fx (a friend who just joined catches up)
const LINKS := ["glue", "hinge", "rope", "spring", "wire"]
const STICKERS := [
	{"id": "chal_all", "emoji": "🧩", "name": "Puzzle Builder", "desc": "Solve every 🧩 Contraption Challenge."},
	{"id": "chal_stars", "emoji": "🌟", "name": "Star Tinkerer", "desc": "Get ⭐⭐⭐ on every 🧩 Contraption Challenge."},
]

## The challenges, easy to hard. Each: id, emoji, name, world, goal (kid
## words), tip (a 💡 hint), tray [[part id, how many]...] ("wire", "rope"...
## are links, "nail" is 📌 nails on your parts), stars [⭐⭐: at most this many
## parts, ⭐⭐⭐: and done in this many seconds], limit (s before "Not quite!"),
## view (what the camera shows), setup (what's there: see _make), win (the
## goal: see _check), lose (an early "oh no": see _lost), marks (drawn goals).
const LIST := [
	{"id": "hoop", "emoji": "🎯", "name": "Sky Hoop", "world": "canvas",
		"goal": "Bounce Bloop up through the ⭐ ring!",
		"tip": "Put the Spring Pad right under Bloop.",
		"tray": [["spring_pad", 1], ["plank", 2]], "stars": [1, 3.0], "limit": 8.0,
		"view": Rect2(-900, -620, 1300, 980),
		"setup": [
			{"k": "wig", "kind": "bloop", "p": Vector2(-300, -100), "tag": "bloop"},
		],
		"win": {"k": "reach", "who": "bloop", "c": Vector2(-300, -400), "r": 75.0},
		"marks": [{"k": "ring", "c": Vector2(-300, -400), "r": 75.0}]},
	{"id": "portal", "emoji": "🌀", "name": "Portal Escape", "world": "toyroom",
		"goal": "Get Bloop out of the toy box and up onto the top ⭐ shelf!",
		"tip": "Things that go into one Portal come out of the other one.",
		"tray": [["portal", 1], ["spring_pad", 1], ["plank", 2]], "stars": [1, 3.0], "limit": 10.0,
		"view": Rect2(-900, -560, 1300, 900),
		"setup": [
			{"k": "plat", "r": Rect2(-700, 140, 24, 180), "style": "wood"},
			{"k": "plat", "r": Rect2(-476, 140, 24, 180), "style": "wood"},
			{"k": "plat", "r": Rect2(-700, 116, 248, 24), "style": "wood"},
			{"k": "wig", "kind": "bloop", "p": Vector2(-576, 250), "tag": "bloop"},
		],
		"win": {"k": "reach", "who": "bloop", "zone": Rect2(-260, -560, 360, 130), "stay": 0.5},
		"marks": [{"k": "zone", "r": Rect2(-260, -560, 360, 130), "txt": "⭐"}]},
	{"id": "beam", "emoji": "🛸", "name": "Beam Me Up", "world": "lagoon",
		"goal": "Lift the knight up into the ⭐ ring!",
		"tip": "A Hover Saucer's beam lifts whoever is under it, when it has power. A Battery and a Wire give it power.",
		"tray": [["saucer", 1], ["battery", 1], ["wire", 1], ["plank", 2]], "stars": [3, 3.0], "limit": 8.0,
		"view": Rect2(-1100, -480, 1300, 880),
		"setup": [
			{"k": "fighter", "kind": "knight", "p": Vector2(-500, 240), "team": "blue", "tag": "knight"},
		],
		"win": {"k": "reach", "who": "knight", "c": Vector2(-500, -170), "r": 85.0},
		"marks": [{"k": "ring", "c": Vector2(-500, -170), "r": 85.0}]},
	{"id": "splash", "emoji": "💦", "name": "Splash the Knight", "world": "meadow",
		"goal": "Push the knight into the pond! 💦",
		"tip": "A Piston pushes when it gets power. A Battery gives power: join them with a Wire.",
		"tray": [["piston", 1], ["battery", 1], ["wire", 1], ["brick", 2]], "stars": [3, 2.5], "limit": 10.0,
		"view": Rect2(-200, -300, 1300, 800),
		"setup": [
			{"k": "plat", "r": Rect2(200, 200, 300, 40), "style": "wood"},
			{"k": "fighter", "kind": "knight", "p": Vector2(420, 150), "team": "blue", "tag": "knight"},
		],
		"win": {"k": "wet", "who": ["knight"]},
		"marks": [{"k": "zone", "r": Rect2(520, 250, 300, 120), "txt": "💦"}]},
	{"id": "lava", "emoji": "🌋", "name": "Bridge the Lava", "world": "canvas",
		"goal": "Help the go-kart drive over the lava to the 🏁 flag!",
		"tip": "Lay Planks across the gaps. The rock in the middle can hold them up.",
		"tray": [["plank", 3]], "stars": [2, 10.0], "limit": 16.0,
		"view": Rect2(-1100, -300, 1700, 650),
		"setup": [
			{"k": "plat", "r": Rect2(-1300, 200, 880, 100)},
			{"k": "plat", "r": Rect2(-290, 214, 40, 86)},
			{"k": "plat", "r": Rect2(-120, 200, 700, 100)},
			{"k": "liquid", "r": Rect2(-420, 240, 300, 60), "kind": "lava"},
			{"k": "ride", "id": "go_kart", "p": Vector2(-900, 160), "tag": "kart", "go": "on", "at": 0.3},
			{"k": "wig", "kind": "bloop", "p": Vector2(-900, 90), "s": 0.8, "tag": "bloop"},
		],
		"win": {"k": "reach", "who": "kart", "zone": Rect2(150, -100, 400, 300)},
		"lose": {"k": "liquid", "who": "kart", "txt": "Oh no, into the lava! 🌋"},
		"marks": [{"k": "zone", "r": Rect2(150, -100, 400, 300), "txt": "🏁"}]},
	{"id": "shrink", "emoji": "🔬", "name": "Tiny Door", "world": "toyroom",
		"goal": "The ball is too big for the mouse hole! Get it through to the 🧀 cheese.",
		"tip": "A Grow/Shrink Gate changes the size of whatever goes through it. Pick it, then set it to Shrink.",
		"tray": [["size_gate", 1], ["plank", 2]], "stars": [1, 8.0], "limit": 12.0,
		"view": Rect2(-700, -280, 1500, 680),
		"setup": [
			{"k": "poly", "pts": [Vector2(-640, 110), Vector2(-180, 320), Vector2(-640, 320)]},
			{"k": "plat", "r": Rect2(300, -60, 40, 332), "style": "wood"},
			{"k": "toy", "id": "soccer_ball", "p": Vector2(-560, 116), "s": 1.18, "nail": true, "tag": "ball", "go": "unnail", "at": 0.2},
		],
		"win": {"k": "reach", "who": "ball", "zone": Rect2(360, 180, 400, 140)},
		"marks": [{"k": "zone", "r": Rect2(360, 180, 400, 140), "txt": "🧀"}]},
	{"id": "zap", "emoji": "⚡", "name": "Zap the Whole Squad", "world": "canvas",
		"goal": "Zappy's zap can't reach far. Make it zap all 6 knights! ⚡",
		"tip": "Zaps run along metal. Lay Metal Beams in a line on the ground.",
		"tray": [["metal_beam", 6], ["plank", 2]], "stars": [6, 2.0], "limit": 6.0,
		"view": Rect2(-1100, -250, 1400, 650),
		"setup": [
			{"k": "wig", "kind": "zappy", "p": Vector2(-700, 260), "tag": "zappy", "go": "special", "at": 0.6},
			{"k": "fighter", "kind": "knight", "p": Vector2(-880, 240), "team": "blue", "tag": "k1"},
			{"k": "fighter", "kind": "knight", "p": Vector2(-820, 240), "team": "blue", "tag": "k2"},
			{"k": "fighter", "kind": "knight", "p": Vector2(-420, 240), "team": "blue", "tag": "k3"},
			{"k": "fighter", "kind": "knight", "p": Vector2(-360, 240), "team": "blue", "tag": "k4"},
			{"k": "fighter", "kind": "knight", "p": Vector2(20, 240), "team": "blue", "tag": "k5"},
			{"k": "fighter", "kind": "knight", "p": Vector2(80, 240), "team": "blue", "tag": "k6"},
		],
		"win": {"k": "zap", "who": ["k1", "k2", "k3", "k4", "k5", "k6"]}},
	{"id": "bells", "emoji": "🔔", "name": "Bullseye Bells", "world": "toyroom",
		"goal": "The cannon fires one ball. Make all 3 bells ring! 🔔",
		"tip": "A Bullseye makes power when something hits it. Wire it to the bells, and nail it where the ball flies.",
		"tray": [["bullseye", 1], ["wire", 3], ["nail", 1], ["plank", 2]], "stars": [5, 3.0], "limit": 8.0,
		"view": Rect2(-1250, -480, 2100, 860),
		"setup": [
			{"k": "toy", "id": "cannon", "p": Vector2(-1150, 250), "rot": -0.6, "nail": true, "tag": "cannon", "go": "use", "at": 0.3},
			{"k": "toy", "id": "bell", "p": Vector2(400, -150), "nail": true, "tag": "b1"},
			{"k": "toy", "id": "bell", "p": Vector2(550, -150), "nail": true, "tag": "b2"},
			{"k": "toy", "id": "bell", "p": Vector2(700, -150), "nail": true, "tag": "b3"},
		],
		"win": {"k": "ding", "who": ["b1", "b2", "b3"]}},
	{"id": "factory", "emoji": "📦", "name": "Toy Factory", "world": "factory",
		"goal": "There's only one ball. Fill the 🧺 basket with 3 balls!",
		"tip": "Drop the ball into a Toy Dispenser: power makes a copy each time it comes on. A Blinky Timer comes on again and again.",
		"tray": [["dispenser", 1], ["timer", 1], ["battery", 1], ["wire", 1]], "stars": [3, 9.0], "limit": 15.0,
		"view": Rect2(-1000, -250, 1500, 650),
		"setup": [
			{"k": "plat", "r": Rect2(-1000, 220, 670, 100), "style": "metal"},
			{"k": "plat", "r": Rect2(-130, 220, 1130, 100), "style": "metal"},
			{"k": "toy", "id": "soccer_ball", "p": Vector2(-500, 30), "nail": true, "tag": "ball", "go": "unnail", "at": 0.2},
		],
		"win": {"k": "count", "id": "soccer_ball", "n": 3, "zone": Rect2(-330, 200, 200, 125)},
		"marks": [{"k": "zone", "r": Rect2(-330, 200, 200, 125), "txt": "🧺"}]},
	{"id": "circus", "emoji": "🎪", "name": "Circus Star", "world": "clouds",
		"goal": "Shoot Bloop over to the middle cloud island! 🎪",
		"tip": "A Circus Cannon gobbles whoever is at its mouth. Give it power and BOOM! Turn it to aim, and nail it so it stays that way.",
		"tray": [["circus_cannon", 1], ["battery", 1], ["wire", 1], ["nail", 1], ["spring_pad", 1]], "stars": [4, 3.0], "limit": 10.0,
		"view": Rect2(-1050, -500, 1500, 900),
		"setup": [
			{"k": "wig", "kind": "bloop", "p": Vector2(-620, 160), "s": 0.8, "tag": "bloop"},
		],
		"win": {"k": "reach", "who": "bloop", "zone": Rect2(-250, -200, 600, 260), "stay": 0.6},
		"marks": [{"k": "zone", "r": Rect2(-250, -200, 600, 260), "txt": "🏁"}]},
	{"id": "disarm", "emoji": "🧲", "name": "Disarm & Beam Up", "world": "canvas",
		"goal": "Take the knight's sword away AND lift him into the ⭐ ring!",
		"tip": "A Hover Saucer with power lifts whoever is under it, and a Magnet with power yanks swords away. Nail the saucer, and put the magnet on top.",
		"tray": [["magnet", 1], ["saucer", 1], ["battery", 2], ["wire", 2], ["nail", 1], ["plank", 2]], "stars": [7, 4.0], "limit": 10.0,
		"view": Rect2(-650, -520, 1300, 900),
		"setup": [
			{"k": "fighter", "kind": "knight", "p": Vector2(0, 240), "team": "blue", "tag": "knight"},
		],
		"win": {"k": "disarm", "who": "knight", "c": Vector2(0, -200), "r": 85.0},
		"marks": [{"k": "ring", "c": Vector2(0, -200), "r": 85.0}]},
	{"id": "shelter", "emoji": "☄️", "name": "Meteor Shelter", "world": "canvas",
		"goal": "Meteors are coming! Build a roof so the Wigglies stay in their 🏠 home!",
		"tip": "Stand Bricks up as walls, then lay Metal Beams on top as a roof.",
		"tray": [["brick", 6], ["metal_beam", 2], ["plank", 2]], "stars": [9, 0.0], "fewest": 8, "limit": 9.0,
		"view": Rect2(-700, -700, 1400, 1050),
		"setup": [
			{"k": "wig", "kind": "bloop", "p": Vector2(-80, 250), "s": 0.8, "tag": "w1"},
			{"k": "wig", "kind": "gummy", "p": Vector2(0, 250), "s": 0.8, "tag": "w2"},
			{"k": "wig", "kind": "puffy", "p": Vector2(80, 250), "s": 0.8, "tag": "w3"},
			{"k": "meteors", "n": 14, "x0": -160.0, "x1": 170.0, "gap": 0.6},
		],
		"win": {"k": "safe", "who": ["w1", "w2", "w3"], "zone": Rect2(-260, 100, 520, 220), "secs": 9.0},
		"marks": [{"k": "zone", "r": Rect2(-260, 100, 520, 220), "txt": "🏠"}]},
]


# ------------------------------------------------------------ the run
var on := false
var id := ""
var phase := "ready"            # ready | build | run | won | fail
var t_run := 0.0                # s since ▶ Go
var used := 0                   # parts used when ▶ Go was pressed
var stars_got := 0
var best_was := 0               # the best stars before this win
var msg := ""                   # what the "Not quite!" card says
var tags := {}                  # tag -> uid of what the setup made
var locked := {}                # uid -> true: the puzzle's own things (🔒)
var lock_links: Array = []      # [kind, uid a, uid b] of the setup's own links
var parts: Array = []           # [{id, uids}] the tray parts put down
var left := {}                  # tray id -> how many are left (a friend's copy: from the host)
var prog := [0, 0]              # how far along a goal with several things is (bells rung...)
var snap := {}                  # the world as it was at ▶ Go (⏮ Try again)
var _w: World = null
var _ready_n := 0
var _done := {}                 # tags already rung / zapped
var _stay := 0.0
var _hard := false              # lost for good (into the lava...): no late win
var _sync_t := 0.0
var _gos: Array = []            # [{at, tag, what}] what ▶ Go sets off, and when
var _meteors: Array = []        # [{at, x}] the meteor shower still to come
var _fx_on := false


# ------------------------------------------------------------ finding it
static func of(w: Node) -> Challenges:
	if w == null or not is_instance_valid(w):
		return null
	return w.get_node_or_null(^"Challenges") as Challenges


## Is a challenge on in world `w` (yours, or the host's on a friend's copy)?
static func running(w: Node) -> bool:
	var c := of(w)
	return c != null and c.on


static func def(cid: String) -> Dictionary:
	for d: Dictionary in LIST:
		if String(d.id) == cid:
			return d
	return {}


static func index_of(cid: String) -> int:
	for i in LIST.size():
		if String(LIST[i].id) == cid:
			return i
	return -1


## The one after `cid` ("" after the last).
static func next_id(cid: String) -> String:
	var i := index_of(cid)
	return String(LIST[i + 1].id) if i >= 0 and i + 1 < LIST.size() else ""


# ------------------------------------------------------------ stars and progress
static func _saved() -> Dictionary:
	var v: Variant = Settings.counters.get(KEY, {})
	return v if v is Dictionary else {}


## The most stars you've got on `cid` (0: not solved yet).
static func best(cid: String) -> int:
	return clampi(int(_saved().get(cid, 0)), 0, 3)


static func solved_count() -> int:
	var n := 0
	for d: Dictionary in LIST:
		if best(String(d.id)) > 0:
			n += 1
	return n


static func star_total() -> int:
	var n := 0
	for d: Dictionary in LIST:
		n += best(String(d.id))
	return n


## Can you play it yet? The first few are open; each one solved opens one more.
static func unlocked(cid: String) -> bool:
	var i := index_of(cid)
	return i >= 0 and (i < OPEN_FIRST + solved_count() or best(cid) > 0)


## ⭐ solved, ⭐⭐ in at most stars[0] parts, ⭐⭐⭐ that and in stars[1] s
## (or, with "fewest", in at most that many parts).
static func stars_for(cid: String, n_parts: int, secs: float) -> int:
	var d := def(cid)
	if d.is_empty():
		return 0
	var st: Array = d.get("stars", [99, 99.0])
	if n_parts > int(st[0]):
		return 1
	if d.has("fewest"):
		return 3 if n_parts <= int(d.fewest) else 2     # (a goal that takes as long as it takes: ⭐⭐⭐ for even fewer parts)
	return 3 if secs <= float(st[1]) else 2


## Keeps `n` stars on `cid` if it's better than before (and the stickers).
## True if it was.
static func save_stars(cid: String, n: int) -> bool:
	if index_of(cid) < 0 or n <= best(cid):
		return false
	var all := _saved().duplicate()
	all[cid] = clampi(n, 1, 3)
	Settings.counters[KEY] = all
	Settings.save()
	if solved_count() >= LIST.size():
		Settings.award("chal_all")
	if star_total() >= LIST.size() * 3:
		Settings.award("chal_stars")
	return true


static func star_text(n: int) -> String:
	return "⭐".repeat(clampi(n, 0, 3)) + "☆".repeat(3 - clampi(n, 0, 3))


## The tray part's name and emoji for the panel.
static func part_name(tid: String) -> String:
	match tid:
		"wire":
			return "🔌 Wire"
		"rope":
			return "🪢 Rope"
		"glue":
			return "🧴 Glue"
		"hinge":
			return "📍 Hinge"
		"spring":
			return "🌀 Spring"
		"nail":
			return "📌 Nail"
	var d := Catalog.toy(tid)
	var e := String(d.get("emoji", ""))
	return ("%s %s" % [e, Catalog.spawn_name(tid)]).strip_edges()


# ------------------------------------------------------------ starting
## Starts challenge `cid` in `w`: a new Challenges node (or the old one, on
## to a new challenge). The world is loaded fresh with 🎪 World toys off.
static func begin(w: World, cid: String) -> Challenges:
	if def(cid).is_empty():
		cid = String(LIST[0].id)
	var c := of(w)
	if c == null:
		c = Challenges.new()
		c.name = "Challenges"
		w.add_child(c)
	c._w = w
	c.id = cid
	c.on = true
	c._build()
	return c


func _ready() -> void:
	z_index = 2
	if _w == null:
		_w = get_parent() as World


## (The game closed while you were building: the world was waiting, paused,
## and physics mustn't stay stopped for whatever comes next.)
func _exit_tree() -> void:
	if _w != null and is_instance_valid(_w) and not _w.puppet and _w.paused:
		PhysicsServer2D.set_active(true)


## Everything as the challenge starts: the world, the puzzle's own things,
## no parts down yet.
func _build() -> void:
	var d := def(id)
	if not _fx_on and not _w.puppet:
		_w.fx.connect(_on_world_fx)
		_fx_on = true
	Worlds.set_world_toys(_w, false)
	_w.set_paused(false)
	_w.load_world(String(d.world), false)
	_w.battle_on = false
	_w.set_meta("erupt_t", 1.0e9)     # (no 🌋 eruptions in a puzzle)
	_w.view_rect = d.get("view", _w.view_rect)
	tags.clear()
	locked.clear()
	lock_links.clear()
	parts.clear()
	snap = {}
	_reset_run()
	_gos.clear()
	for e: Dictionary in d.get("setup", []):
		_make(e)
	phase = "ready"
	_ready_n = 0
	_count_left()
	_sync()


func _reset_run() -> void:
	t_run = 0.0
	stars_got = 0
	msg = ""
	_done.clear()
	_stay = 0.0
	_hard = false
	_meteors.clear()
	for g: Dictionary in _gos:
		g.erase("done")
	var w := def(id).get("win", {}) as Dictionary
	var who: Variant = w.get("who", [])
	prog = [0, (who as Array).size() if who is Array else 1]
	match String(w.get("k", "")):
		"count":
			prog = [0, int(w.n)]
		"disarm":
			prog = [0, 2]


## One thing of the setup. Its kind (k): plat (a stone ledge: r, style),
## poly (a ledge of any shape: pts, style), liquid (r, kind), toy (id, p, rot, nail, s), wig (kind, p, s), fighter
## (kind, p, team), ride (id, p), link (kind, a, b: tags), meteors (a
## shower at ▶ Go: n, x0, x1, gap). A tag names it for the goal; go (on,
## use, special, unnail: held still until then) is what ▶ Go does to it,
## `at` s after.
func _make(e: Dictionary) -> void:
	var from := _w.next_uid
	var had := _w.links.size()
	var made: Variant = null
	var p: Vector2 = e.get("p", Vector2.ZERO)
	match String(e.k):
		"plat":
			_w.add_platform(World.rect_poly(e.r), String(e.get("style", "stone")), -100 - _w.platforms.size())
		"poly":
			var pts := PackedVector2Array()
			for v: Vector2 in e.pts:
				pts.append(v)
			_w.add_platform(pts, String(e.get("style", "stone")), -100 - _w.platforms.size())
		"liquid":
			_w.add_liquid(e.r, String(e.get("kind", "water")), -50 - _w.water.size())
			_w._cut_water()
		"toy":
			var t := _w.spawn_toy(String(e.id), p, float(e.get("rot", 0.0)), float(e.get("s", 1.0)))
			if t:
				t.global_position = p
				t.rotation = float(e.get("rot", 0.0))
				if bool(e.get("nail", false)):
					t.nailed = true
					t.update_freeze()
			made = t
		"wig":
			made = _w.spawn_wiggly(String(e.kind), p, float(e.get("s", 1.0)))
		"fighter":
			made = _w.spawn_fighter(String(e.kind), p, String(e.get("team", "blue")), String(e.get("pers", "peaceful")), float(e.get("s", 1.0)), true)
		"ride":
			made = Builders.ride(_w, String(e.id), p)
		"link":
			var a: Variant = _w.things.get(int(tags.get(String(e.a), -1)))
			var b: Variant = _w.things.get(int(tags.get(String(e.b), -1)))
			if a is Toy and b is Toy:
				_w.add_link(String(e.kind), a, b, (a as Toy).global_position, (b as Toy).global_position)
		"meteors":
			pass     # (falls at ▶ Go: see go)
	for u in range(from + 1, _w.next_uid + 1):
		if _w.things.has(u):
			locked[u] = true
	for i in range(had, _w.links.size()):
		var l: Link = _w.links[i]
		if not _locked_link(l):
			lock_links.append([l.kind, l.uid_a, l.uid_b])     # (a kart's wheels, and the setup's own links)
	if made != null and e.has("tag"):
		tags[String(e.tag)] = int(made.uid)
	if made != null and e.has("go"):
		_gos.append({"at": float(e.get("at", 0.0)), "tag": String(e.get("tag", "")), "what": String(e.go)})


# ------------------------------------------------------------ the tray
## How many of tray part `tid` are down now.
func used_of(tid: String) -> int:
	if tid in LINKS:
		var n := 0
		for l: Link in _w.links:
			if l.kind == tid and not l.broken and not _locked_link(l):
				n += 1
		for e: Variant in _w.links_due():
			if e is Dictionary and String((e as Dictionary).get("k", "")) == tid and not _locked_pair(String(e.k), int(e.get("a", 0)), int(e.get("b", 0))):
				n += 1
		return n
	if tid == "nail":
		var n := 0
		for pt: Dictionary in parts:
			for u: int in pt.uids:
				var t: Variant = _w.things.get(u)
				if t is Toy and (t as Toy).nailed:
					n += 1
		return n
	var k := 0
	for pt: Dictionary in parts:
		if String(pt.id) == tid and _part_here(pt):
			k += 1
	return k


func _part_here(pt: Dictionary) -> bool:
	for u: int in pt.uids:
		if _w.things.has(u):
			return true
	return false


func _locked_link(l: Link) -> bool:
	return _locked_pair(l.kind, l.uid_a, l.uid_b)


func _locked_pair(kind: String, a: int, b: int) -> bool:
	for e: Array in lock_links:
		if String(e[0]) == kind and ((int(e[1]) == a and int(e[2]) == b) or (int(e[1]) == b and int(e[2]) == a)):
			return true
	return false


func tray() -> Array:
	return def(id).get("tray", [])


func tray_count(tid: String) -> int:
	for e: Array in tray():
		if String(e[0]) == tid:
			return int(e[1])
	return 0


## All the parts down now (what the stars count).
func parts_used() -> int:
	var n := 0
	for e: Array in tray():
		n += mini(used_of(String(e[0])), int(e[1]))
	return n


func _count_left() -> void:
	left = {}
	for e: Array in tray():
		left[String(e[0])] = maxi(0, int(e[1]) - used_of(String(e[0])))


## Is `uid` a part you put down (not the puzzle's own)?
func mine(uid: int) -> bool:
	for pt: Dictionary in parts:
		if (pt.uids as Array).has(uid):
			return true
	return false


# ------------------------------------------------------------ commands
## Every command comes here first (World.apply_command). True: dealt with
## here (or not allowed), so the world doesn't do it.
static func command(w: World, pid: int, c: Dictionary) -> bool:
	var ch := of(w)
	if ch == null or not ch.on or w.puppet:
		return false
	return ch._command(pid, c)


const NOT_HERE := {
	"clone": "No copying here: use the parts in your tray!",
	"blueprint": "No builds here: use the parts in your tray!",
	"platform": "No drawing platforms here: use the parts in your tray!",
	"unplatform": "That's part of the puzzle! 🔒",
	"resize": "No resizing in a challenge!",
	"magic": "No spells in a challenge!",
	"wand": "No magic wand in a challenge!",
	"gravity": "No spells in a challenge!",
	"night": "No night time in a challenge!",
	"pause": "Press ▶ Go to start it!",
	"speed": "No slow motion in a challenge!",
	"world": "Pick another challenge with 🧩.",
	"clear": "Press 🔄 Start over to clear your parts.",
	"undo": "Press ⏮ Try again to put things back, or 🧽 erase a part.",
	"world_toys": "No world toys in a challenge!",
	"play": "Just watch it go! 👀",
	"input": "Just watch it go! 👀",
	"snip": "Use the 🧽 Eraser on your own parts.",
	"move": "Move your parts one at a time.",
	"erase_many": "Erase your parts one at a time.",
	"detonate": "No booms here!",
}
const BLOCKED := ["clone", "blueprint", "platform", "unplatform", "resize", "magic", "wand", "gravity", "night", "pause",
	"speed", "world", "clear", "undo", "rematch", "idea", "world_toys", "sp", "fight", "team", "pers", "give", "drop",
	"revive", "flop", "play", "input", "snip", "move", "erase_many", "detonate"]
## Only on your own parts, and only while building.
const YOURS := ["grab", "use", "rotate", "flip", "nail", "setting", "kit", "erase", "unlink"]


func _command(pid: int, c: Dictionary) -> bool:
	var cmd := String(c.get("cmd", ""))
	if cmd == "chal":
		_chal_cmd(pid, c)
		return true
	if cmd == "pause" and phase == "build":
		go()      # (Space: ▶ Go)
		return true
	if cmd in BLOCKED:
		_say(pid, String(NOT_HERE.get(cmd, "Not in a challenge!")))
		return true
	if cmd in ["drag", "release", "paint"]:
		return false
	var building := phase == "build"
	if cmd in ["spawn", "link"] or cmd in YOURS:
		if not building:
			var why := "Press ⏮ Try again to change things."
			if phase == "run":
				why = "Wait for it… or press ⏮ Try again to change things."
			elif phase == "ready":
				why = "Just a moment: getting ready…"
			_say(pid, why)
			return true
	match cmd:
		"spawn":
			_spawn(pid, c)
			return true
		"link":
			_link(pid, c)
			return true
	if cmd in YOURS:
		var uid := int(c.get("uid", -1))
		if locked.has(uid):
			_say(pid, "That's part of the puzzle! 🔒 Use your tray's parts.")
			return true
		if not mine(uid):
			return true     # (nothing there, or something the run made: a cannon ball...)
		if cmd == "nail":
			var t: Variant = _w.things.get(uid)
			if t is Toy and not (t as Toy).nailed and used_of("nail") >= tray_count("nail"):
				_say(pid, "No 📌 Nails in this tray!" if tray_count("nail") == 0 else "No 📌 Nails left!")
				return true
		if cmd == "grab" and _w.things.get(uid) is Wiggly:
			c["whole"] = true     # (no pulling a Wiggly in two for a free one)
		WorldCommands.apply(_w, pid, c)
		if cmd in ["erase", "nail", "unlink"]:
			_count_left()
			_sync()
		return true
	return true      # (anything else: not here)


func _spawn(pid: int, c: Dictionary) -> void:
	var tid := String(c.get("id", ""))
	var n := tray_count(tid)
	if n <= 0 or tid in LINKS or tid == "nail":
		_say(pid, "Only the parts in your tray! 🧩")
		return
	if used_of(tid) >= n:
		_say(pid, "No %s left! Erase one, or move it instead." % part_name(tid))
		return
	var from := _w.next_uid
	WorldCommands.apply(_w, pid, c)
	var uids: Array = []
	for u in range(from + 1, _w.next_uid + 1):
		if _w.things.has(u) and not locked.has(u):
			uids.append(u)
	if not uids.is_empty():
		parts.append({"id": tid, "uids": uids})
	_count_left()
	_sync()


func _link(pid: int, c: Dictionary) -> void:
	var kind := String(c.get("kind", ""))
	var n := tray_count(kind)
	if n <= 0:
		_say(pid, "No %s in this tray! 🧩" % part_name(kind))
		return
	if used_of(kind) >= n:
		_say(pid, "No %s left!" % part_name(kind))
		return
	WorldCommands.apply(_w, pid, c)
	_count_left()
	_sync()


func _chal_cmd(pid: int, c: Dictionary) -> void:
	match String(c.get("k", "")):
		"go":
			go()
		"again":
			again()
		"over":
			start_over()
		"pick":
			# (another challenge: the host picks)
			var cid := String(c.get("id", ""))
			if pid == 0 and not def(cid).is_empty():
				id = cid
				_build()


## A friend's "chal" command is checked before it gets here (NetHost).
static func cmd_ok(c: Dictionary) -> bool:
	match String(c.get("k", "")):
		"go", "again", "over":
			return true
	return false


func _say(pid: int, txt: String) -> void:
	_w.fx_event("chal", {"k": "say", "txt": txt, "pid": pid})
	_w.fx_event("nope", {})


# ------------------------------------------------------------ ▶ Go, ⏮, 🔄
## ▶ Go: the world starts, and the goal is watched.
func go() -> void:
	if phase != "build":
		return
	for gp: Variant in _w.grabs.keys():
		_w.grab_end(int(gp))
	used = parts_used()
	snap = _w.serialize()
	snap["chal_parts"] = parts.duplicate(true)
	_reset_run()
	phase = "run"
	_w.set_paused(false)
	_w.battle_on = bool(def(id).get("battle", false))
	for e: Dictionary in def(id).get("setup", []):
		if String(e.k) == "meteors":
			for i in int(e.get("n", 10)):
				var x := lerpf(float(e.get("x0", -150.0)), float(e.get("x1", 150.0)), float((i * 7) % 11) / 10.0)
				_meteors.append({"at": 0.4 + i * float(e.get("gap", 0.6)), "x": x})
	_w.fx_event("click", {"p": _w.view_rect.get_center(), "on": true})
	_sync()


## ⏮ Try again: back to just before ▶ Go, your parts where you put them.
func again() -> void:
	if phase == "build" or phase == "ready":
		return
	if snap.is_empty():
		start_over()
		return
	_w.set_paused(true)
	_w.restore(snap)
	parts = (snap.get("chal_parts", []) as Array).duplicate(true)
	_reset_run()
	phase = "build"
	_count_left()
	_sync()


## 🔄 Start over: the challenge as it was at the very start (no parts).
func start_over() -> void:
	_build()


# ------------------------------------------------------------ each step
func _physics_process(dt: float) -> void:
	if not on or _w == null or _w.puppet:
		if on:
			queue_redraw()
		return
	_sync_t -= dt
	if _sync_t <= 0.0:
		_sync()
	match phase:
		"ready":
			_keep_still()
			_ready_n += 1
			if _ready_n >= READY_STEPS:
				_w.set_paused(true)
				phase = "build"
				_sync()
		"run", "fail", "won":
			if _w.paused:
				return
			_keep_still()
			t_run += dt
			_fire(dt)
			if phase == "won":
				return
			if phase == "run" and _lost():
				phase = "fail"
				_hard = true
				_sync()
				return
			if not _hard and _check(dt):
				_win()
				return
			if phase == "run" and t_run > float(def(id).get("limit", 12.0)):
				phase = "fail"
				msg = "Not quite! Change your contraption and try again."
				_sync()
	queue_redraw()


## The setup's Wigglies wait where they are (no hopping off).
func _keep_still() -> void:
	for tg: String in tags:
		var t: Variant = _w.things.get(int(tags[tg]))
		if t is Wiggly:
			(t as Wiggly).ai_t = maxf((t as Wiggly).ai_t, 1.0)


## What ▶ Go sets off (a kart drives, the cannon fires, Zappy zaps) and the
## meteors still to fall.
func _fire(_dt: float) -> void:
	for g: Dictionary in _gos:
		if bool(g.get("done", false)) or t_run < float(g.at):
			continue
		g["done"] = true
		var t: Variant = _w.things.get(int(tags.get(String(g.tag), -1)))
		match String(g.what):
			"on":
				if t is Toy:
					(t as Toy).on = true
			"use":
				if t is Toy:
					ToyLogic.use(_w, t)
			"special":
				if t is Wiggly:
					(t as Wiggly).use_special()
			"unnail":
				if t is Toy:
					(t as Toy).nailed = false
					(t as Toy).update_freeze()
	while not _meteors.is_empty() and t_run >= float(_meteors[0].at):
		var m: Dictionary = _meteors.pop_front()
		_w._strikes.append({"t": 0.0, "p": Vector2(float(m.x), _w.view_rect.position.y - 150.0), "v": Vector2(0, 300), "kind": "meteor"})


## Where a tagged thing is now (INF if it's gone).
func pos_of(tg: String) -> Vector2:
	var t: Variant = thing(tg)
	if t == null:
		return Vector2.INF
	return _w._pos_of(t)


## The tagged thing. A Wiggly that went through a grow/shrink gate is a new
## one: the nearest of its kind stands in.
func thing(tg: String) -> Variant:
	var t: Variant = _w.things.get(int(tags.get(tg, -1)))
	if t != null:
		return t
	var e := _setup_of(tg)
	if String(e.get("k", "")) == "wig":
		for o: Wiggly in _w.wigglies():
			if o.kind == String(e.kind) and not locked.has(o.uid):
				tags[tg] = o.uid
				locked[o.uid] = true
				return o
	return null


func _setup_of(tg: String) -> Dictionary:
	for e: Dictionary in def(id).get("setup", []):
		if String(e.get("tag", "")) == tg:
			return e
	return {}


## Has the goal happened? Kinds: reach (who's middle in zone, or within r of
## c, for `stay` s), wet (all of who in water), zap (all of who zapped at
## some point), ding (all the bells in who rung), safe (all of who still in
## zone after secs), count (n toys of id in zone), disarm (who has no weapon
## and is within r of c).
func _check(dt: float) -> bool:
	var wd: Dictionary = def(id).get("win", {})
	match String(wd.get("k", "")):
		"reach":
			var p := pos_of(String(wd.who))
			var inside := false
			if p.is_finite():
				inside = (wd.zone as Rect2).has_point(p) if wd.has("zone") else p.distance_to(wd.c) <= float(wd.r)
			_stay = _stay + dt if inside else 0.0
			return inside and _stay >= float(wd.get("stay", 0.0))
		"wet":
			for tg: String in wd.who:
				var p := pos_of(tg)
				if p.is_finite() and _w.in_water(p) != Rect2() and _w.in_liquid(p) == "water":
					_done[tg] = true
			return _progress(wd.who)
		"zap":
			for tg: String in wd.who:
				var f: Variant = thing(tg)
				if f is Fighter and (f as Fighter).stun_t > 0.0:
					_done[tg] = true
			return _progress(wd.who)
		"ding":
			return _progress(wd.who)    # (rung: see _on_world_fx)
		"count":
			var n := 0
			for t: Toy in _w.toys():
				if t.id == String(wd.id) and (wd.zone as Rect2).has_point(t.global_position):
					n += 1
			if n != int(prog[0]):
				prog = [mini(n, int(wd.n)), int(wd.n)]
				_sync()
			return n >= int(wd.n)
		"disarm":
			var f: Variant = thing(String(wd.who))
			if not (f is Fighter):
				return false
			var armed := (f as Fighter).weapon_toy != null and is_instance_valid((f as Fighter).weapon_toy)
			if not armed and not _done.has("sword"):
				_done["sword"] = true
				prog = [1, 2]
				_sync()
			var up := (f as Fighter).center().distance_to(wd.c) <= float(wd.r)
			return up and not armed
		"safe":
			for tg: String in wd.who:
				var p := pos_of(tg)
				if not p.is_finite() or not (wd.zone as Rect2).has_point(p):
					phase = "fail"
					_hard = true
					msg = "Oh no, a Wiggly got blasted out of its home! ☄️"
					_sync()
					return false
			prog = [int(minf(t_run, float(wd.secs))), int(wd.secs)]
			return t_run >= float(wd.secs)
	return false


func _progress(who: Array) -> bool:
	var n := 0
	for tg: String in who:
		if _done.has(tg):
			n += 1
	if n != int(prog[0]):
		prog = [n, who.size()]
		_sync()
	return n >= who.size()


## An early "oh no" (lose: liquid: who fell into lava or acid).
func _lost() -> bool:
	var ld: Dictionary = def(id).get("lose", {})
	match String(ld.get("k", "")):
		"liquid":
			var p := pos_of(String(ld.who))
			var lq := _w.in_liquid(p) if p.is_finite() else ""
			if lq == "lava" or lq == "acid" or not p.is_finite():
				msg = String(ld.get("txt", "Oh no!"))
				return true
	return false


func _on_world_fx(fx_name: String, a: Dictionary) -> void:
	if fx_name != "ding" or phase != "run" or not on:
		return
	var wd: Dictionary = def(id).get("win", {})
	if String(wd.get("k", "")) != "ding":
		return
	var p: Vector2 = a.get("p", Vector2.INF)
	for tg: String in wd.who:
		var b := pos_of(tg)
		if b.is_finite() and b.distance_to(p) < 40.0:
			_done[tg] = true


func _win() -> void:
	phase = "won"
	stars_got = stars_for(id, used, t_run)
	best_was = best(id)
	save_stars(id, stars_got)
	var wd: Dictionary = def(id).get("win", {})
	var at := _goal_spot()
	for i in 3:
		_w.fx_event("confetti", {"p": at + Vector2((i - 1) * 90.0, 0), "dir": Vector2.UP})
	_w.fx_event("chal", state().merged({"k": "won"}, true))


func _goal_spot() -> Vector2:
	var wd: Dictionary = def(id).get("win", {})
	if wd.has("zone"):
		return (wd.zone as Rect2).get_center()
	if wd.has("c"):
		return wd.c
	var who: Variant = wd.get("who", "")
	var tg := String((who as Array)[0]) if who is Array and not (who as Array).is_empty() else String(who)
	var p := pos_of(tg)
	return p if p.is_finite() else _w.view_rect.get_center()


# ------------------------------------------------------------ Wi-Fi
## What a friend's screen needs.
func state() -> Dictionary:
	return {"k": "state", "on": on, "id": id, "ph": phase, "t": snappedf(t_run, 0.1), "u": used, "st": stars_got,
		"bw": best_was, "m": msg, "l": left.duplicate(), "pr": prog.duplicate(), "lk": locked.keys()}


func _sync() -> void:
	_sync_t = SYNC_EVERY
	if _w and not _w.puppet:
		_w.fx_event("chal", state())


## A friend's copy follows the host's challenge (made when the first state
## comes). A "won" one keeps the stars here too (you helped!).
static func apply_net(game: Node, s: Dictionary) -> void:
	var w: World = game.world
	if w == null or String(s.get("k", "")) == "say":
		return
	var c := of(w)
	if not bool(s.get("on", false)):
		if c != null:
			c.on = false
			c.queue_free()
			c.name = "ChallengesGone"
		return
	var cid := String(s.get("id", ""))
	if def(cid).is_empty():
		return
	var fresh := c == null or c.id != cid
	if c == null:
		c = Challenges.new()
		c.name = "Challenges"
		c._w = w
		w.add_child(c)
	c.on = true
	c.id = cid
	c.phase = String(s.get("ph", c.phase))
	c.t_run = float(s.get("t", 0.0))
	c.used = int(s.get("u", 0))
	c.stars_got = int(s.get("st", 0))
	c.best_was = int(s.get("bw", 0))
	c.msg = String(s.get("m", ""))
	var l: Variant = s.get("l", {})
	c.left = l if l is Dictionary else {}
	var pr: Variant = s.get("pr", [0, 0])
	c.prog = pr if pr is Array and (pr as Array).size() == 2 else [0, 0]
	c.locked = {}
	var lk: Variant = s.get("lk", [])
	if lk is Array:
		for u: Variant in lk:
			c.locked[int(u)] = true
	var view: Rect2 = def(cid).get("view", w.view_rect)
	if fresh or w.view_rect != view:
		w.view_rect = view      # (the world may have just loaded under it: its own view)
		if game.get("cam"):
			game.cam.fit(w.view_rect, game.get_viewport_rect().size)
	if String(s.get("k", "")) == "won":
		save_stars(cid, int(s.get("st", 0)))


# ------------------------------------------------------------ drawing
func _draw() -> void:
	if not on:
		return
	var d := def(id)
	var tm := Time.get_ticks_msec() / 1000.0
	var won := phase == "won"
	for m: Dictionary in d.get("marks", []):
		match String(m.k):
			"ring":
				var c: Vector2 = m.c
				var r := float(m.r)
				var col := Color("5ad66a") if won else Color("ffd43b")
				draw_arc(c, r, 0.0, TAU, 48, Color(0, 0, 0, 0.35), 14.0)
				draw_arc(c, r, 0.0, TAU, 48, col, 8.0)
				for i in 8:
					var a := tm * 0.8 + i * TAU / 8.0
					draw_circle(c + Vector2.from_angle(a) * r, 5.0, Color.WHITE)
				_label(c + Vector2(0, -r - 18), "⭐", 34)
			"zone":
				var r: Rect2 = m.r
				var col := Color("5ad66a") if won else Color("ffd43b")
				draw_rect(r, Color(col.r, col.g, col.b, 0.12 + 0.05 * sin(tm * 3.0)))
				_dashed_rect(r, col)
				_label(Vector2(r.get_center().x, r.position.y - 10), String(m.get("txt", "🏁")), 38)
	# the bells and knights still to go get a little mark
	var wd: Dictionary = d.get("win", {})
	if String(wd.get("k", "")) in ["ding", "zap", "wet"] and not _w.puppet:
		for tg: String in wd.who:
			var p := pos_of(tg)
			if p.is_finite():
				_label(p + Vector2(0, -56), "✅" if _done.has(tg) else "❔", 24)
	# 🔒 the puzzle's own things, while you build
	if phase == "build":
		for u: Variant in locked:
			var t: Variant = _w.things.get(int(u))
			if t is Toy and int((t as Toy).parent_uid) > 0:
				continue
			if t != null:
				_label(_w._pos_of(t) + Vector2(26, -26), "🔒", 16)


func _label(at: Vector2, txt: String, fs: int) -> void:
	var sz := Art.font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var p := at - Vector2(sz.x * 0.5, -fs * 0.35)
	draw_string_outline(Art.font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0.1, 0.08, 0.2, 0.9))
	draw_string(Art.font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)


func _dashed_rect(r: Rect2, col: Color) -> void:
	var pts := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]
	for i in 4:
		draw_dashed_line(pts[i], pts[i + 1], col, 5.0, 18.0)
