class_name Checklist
extends Node
## 📋 Each 2D world's Play Checklist: three little things to try there, ticked
## by themselves when they really happen (from the world's effect events, its
## fight events and a look around four times a second). All three earn that
## world's sticker. Nothing has to be done: it's just ideas.
##
## Lives in Game (solo and hosting: a friend's copy of the world doesn't run
## the game, so it has none). What's ticked is saved in Settings.counters
## ("checks": "world:id" -> true), and whether the card is folded up too.

signal changed                   # something was ticked (the card redraws)
signal ticked(txt: String)       # ...and what it was ("✅ ..." toast)

## world -> [[id, what to do], ...] (three each).
const LIST := {
	"meadow": [["pond", "💦 Splash a Wiggly into the pond"], ["spring", "🦘 Bounce something on the Spring Pad"], ["win", "🏆 Win a fight in the Meadow"]],
	"toyroom": [["kart", "🏎️ Drive the go-kart"], ["shelf", "📚 Get a fighter up on the top shelf"], ["big", "🎖️ Win a battle with 5 or more on each side"]],
	"candy": [["bloop", "🦘 Bounce a fighter off a Bloop"], ["gumdrop", "🍬 Get a fighter onto a gumdrop island"], ["win", "🍭 Win a fight in Candy Canyon"]],
	"frosty": [["jump", "🎿 Zoom a go-kart off the ski jump"], ["freeze", "🧊 Freeze a fighter solid"], ["smash", "🚚 Smash a frozen fighter with a monster truck"]],
	"lagoon": [["island", "🏝️ Get a fighter onto the little island"], ["sea", "🌊 Drop a fighter in the sea"], ["win", "🏴‍☠️ Win a fight on the beach"]],
	"moon": [["firework", "🎆 Set off a firework"], ["beam", "🛸 Beam up a fighter with the Hover Saucer"], ["space", "🚀 Send a fighter way up into space"]],
	"clouds": [["balloon", "🎈 Pop a balloon"], ["bridge", "🌈 Get a fighter onto the rainbow bridge"], ["fall", "☁️ Knock a fighter off the clouds"]],
	"battle": [["win", "🏆 Win the battle"], ["sniper", "🎯 Knock out a sniper"], ["trap", "🔌 Knock someone out with a trap"]],
	"factory": [["barrel", "🛢️ Blow up a barrel"], ["catwalk", "🧗 Get a fighter up on a catwalk"], ["acid", "🧪 Knock someone out in the acid"]],
	"volcano": [["lava", "🌋 Knock someone out in the lava"], ["meteor", "☄️ Let a volcano rock knock someone out"], ["win", "🏆 Win a fight by the volcano"]],
	"dino": [["snatch", "🦅 Watch a Pterodactyl snatch someone"], ["angry", "😠 Make the Brachiosaurus grumpy"], ["trex", "🦖 Knock out a T-Rex"]],
	"canvas": [["build", "🏗️ Draw 3 platforms"], ["combo", "💥 Knock out 3 at once with one boom"], ["idea", "⚡ Try a Play Idea"]],
}
## Each world's sticker's name (the sticker is "chk_" + the world's id).
const STAR := {
	"meadow": "Meadow Star", "toyroom": "Toy Room Star", "candy": "Candy Star", "frosty": "Frosty Star",
	"lagoon": "Lagoon Star", "moon": "Moon Star", "clouds": "Cloud Star", "battle": "Battle Star",
	"factory": "Factory Star", "volcano": "Volcano Star", "dino": "Dino Star", "canvas": "Canvas Star",
}
## The ones that are looked for (four times a second) rather than heard about.
const POLLED := ["meadow:pond", "toyroom:kart", "toyroom:shelf", "candy:gumdrop", "frosty:jump", "frosty:freeze",
	"lagoon:island", "lagoon:sea", "moon:beam", "moon:space", "clouds:bridge", "clouds:fall", "factory:catwalk", "canvas:build"]
## Places a fighter has to be standing on: world:id -> the rects (x range,
## and how high above the floor's top it may be).
const SPOTS := {
	"toyroom:shelf": [Rect2(-260, -700, 360, 270)],
	"candy:gumdrop": [Rect2(-605, -360, 210, 300), Rect2(315, -460, 210, 300)],
	"lagoon:island": [Rect2(1180, 100, 340, 230)],
	"clouds:bridge": [Rect2(-350, -200, 220, 415)],
	"factory:catwalk": [Rect2(-1300, -160, 500, 200), Rect2(-200, -320, 420, 200), Rect2(700, -140, 500, 200)],
}
const POLL_EVERY := 0.25

var game: Game = null
var world: World = null
var _t := 0.0
var _combo := {}         # canvas: boom number -> knock-outs by it
var _ramp := {}          # frosty: car -> when it was last seen going up the ski jump


func _ready() -> void:
	if world == null and game:
		world = game.world
	world.fx.connect(_on_fx)
	world.battle_event.connect(_on_battle)


# ------------------------------------------------------------ what's done
static func items(wid: String) -> Array:
	var out: Array = []
	for it in LIST.get(wid, []):
		out.append({"id": String(it[0]), "txt": String(it[1]), "done": is_done(wid, String(it[0]))})
	return out


static func is_done(wid: String, id: String) -> bool:
	var s: Variant = Settings.counters.get("checks", {})
	return s is Dictionary and (s as Dictionary).has(wid + ":" + id)


static func done_count(wid: String) -> int:
	var n := 0
	for it in LIST.get(wid, []):
		if is_done(wid, String(it[0])):
			n += 1
	return n


## The checklist stickers, one per world (for the 📒 Sticker Book).
static func stickers() -> Array:
	var out: Array = []
	for w in Catalog.WORLDS:
		if LIST.has(w.id):
			out.append({"id": "chk_" + String(w.id), "emoji": String(w.emoji), "name": String(STAR.get(w.id, "Star")),
				"desc": "Do all 3 things on the %s checklist." % String(w.name)})
	return out


## Is the card folded up?
static func folded() -> bool:
	return int(Settings.counters.get("chk_shut", 0)) == 1


static func set_folded(on: bool) -> void:
	Settings.counters["chk_shut"] = 1 if on else 0
	Settings.save_soon()


## Ticks `id` in the world you're in (once). All three earn the sticker.
func tick(id: String) -> void:
	var wid := world.world_id
	if is_done(wid, id):
		return
	var txt := ""
	for it in LIST.get(wid, []):
		if it[0] == id:
			txt = String(it[1])
	if txt == "":
		return
	Settings.mark("checks", wid + ":" + id)
	ticked.emit(txt)
	if done_count(wid) >= 3:
		Settings.award("chk_" + wid)
	changed.emit()


func _want(id: String) -> bool:
	return not world.puppet and LIST.has(world.world_id) and not is_done(world.world_id, id)


# ---------------------------------------------------------- hearing about it
func _on_fx(name: String, args: Dictionary) -> void:
	if world.puppet:
		return
	var p: Vector2 = args.get("p", Vector2.ZERO)
	match [world.world_id, name]:
		["meadow", "boing"]:
			if bool(args.get("big", false)) and _want("spring") and _toy_near("spring_pad", p, 100.0):
				tick("spring")
		["candy", "boing"]:
			if bool(args.get("big", false)) and _want("bloop") and _bloop_near(p) and _fighter_near(p, 170.0):
				tick("bloop")
		["frosty", "ice_smash"]:
			tick("smash")
		["moon", "firework_burst"]:
			tick("firework")
		["clouds", "balloon_pop"]:
			tick("balloon")
		["dino", "snatch"]:
			tick("snatch")
		["dino", "angry"]:
			tick("angry")


func _on_battle(kind: String, info: Dictionary) -> void:
	if world.puppet or not LIST.has(world.world_id):
		return
	var wid := world.world_id
	match kind:
		"win":
			var win := String(info.get("win", ""))
			if win == "" or win == "wild":
				return
			if wid in ["meadow", "candy", "lagoon", "battle", "volcano"]:
				tick("win")
			if wid == "toyroom":
				var big := 0
				for t in info.get("teams", []):
					if int(t.get("brought", 0)) >= 5:
						big += 1
				if big >= 2:
					tick("big")
		"ko":
			var type := String(info.get("type", ""))
			var key := String(info.get("key", ""))
			match wid:
				"battle":
					if type == "sniper":
						tick("sniper")
					if bool(info.get("trap", false)):
						tick("trap")
				"factory":
					if key == "acid":
						tick("acid")
				"volcano":
					if key == "lava":
						tick("lava")
					if String(info.get("boom", "")) == "meteor":
						tick("meteor")
				"dino":
					if type == "trex":
						tick("trex")
				"canvas":
					var n := int(info.get("n", 0))
					if n != 0 and _want("combo"):
						if _combo.size() > 50:
							_combo.clear()
						_combo[n] = int(_combo.get(n, 0)) + 1
						if int(_combo[n]) >= 3:
							tick("combo")
		"boom":
			if wid == "factory" and String(info.get("id", "")) in ["barrel", "boom_barrel"]:
				tick("barrel")
		"idea":
			if wid == "canvas":
				tick("idea")


# ------------------------------------------------------------ looking for it
func _process(dt: float) -> void:
	_t += dt
	if _t < POLL_EVERY:
		return
	_t = 0.0
	if world == null or world.puppet or world.paused or not LIST.has(world.world_id):
		return
	var wid := world.world_id
	for key: String in POLLED:
		if key.begins_with(wid + ":"):
			var id := key.substr(wid.length() + 1)
			if not is_done(wid, id) and _see(key):
				tick(id)


## Is `key` (world:id) happening right now?
func _see(key: String) -> bool:
	if SPOTS.has(key):
		for f in world.fighters():
			if f.alive() and f.state == "stand" and f.grounded:
				var c: Vector2 = f.center()
				for r: Rect2 in SPOTS[key]:
					if r.has_point(c):
						return true
		return false
	match key:
		"meadow:pond":
			for wg in world.wigglies():
				if wg.has_meta("in_water"):
					return true
		"toyroom:kart":
			for t in world.toys():
				if String(t.def.get("build", "")) == "car" and t.is_on() and t.linear_velocity.length() > 30.0:
					return true
		"frosty:jump":
			# seen going up the ramp (x 300-475) fast, then past its lip (x 470) a
			# moment later: it went off the jump (even if it lands on something)
			var now := world.vision_time
			if _ramp.size() > 20:
				_ramp.clear()
			for t in world.toys():
				if String(t.def.get("build", "")) != "car":
					continue
				var p: Vector2 = t.global_position
				if p.x > 300.0 and p.x < 475.0 and p.y < 290.0 and t.linear_velocity.x > 150.0:
					_ramp[t.uid] = now
				elif p.x > 490.0 and p.x < 1300.0 and now - float(_ramp.get(t.uid, -99.0)) < 2.0:
					return true
		"frosty:freeze":
			for f in world.fighters():
				if f.frozen_t > 0.0:
					return true
		"lagoon:sea":
			for f in world.fighters():
				if world.in_water(f.center()).size != Vector2.ZERO:
					return true
		"moon:beam":
			for f in world.fighters():
				if f.lift_t > 0.0:
					return true
		"moon:space":
			for f in world.fighters():
				if f.center().y < -1200.0:
					return true
		"clouds:fall":
			for f in world.fighters():
				if f.center().y > 700.0:
					return true
		"canvas:build":
			var groups := {}
			for pl in world.platforms:
				if int(pl.group) > 0:
					groups[int(pl.group)] = true
			return groups.size() >= 3
	return false


func _toy_near(id: String, p: Vector2, r: float) -> bool:
	for t in world.toys():
		if t.id == id and t.global_position.distance_to(p) < r:
			return true
	return false


func _bloop_near(p: Vector2) -> bool:
	for wg in world.wigglies():
		if wg.kind == "bloop" and wg.com.distance_to(p) < wg.radius() + 80.0:
			return true
	return false


func _fighter_near(p: Vector2, r: float) -> bool:
	for f in world.fighters():
		if f.center().distance_to(p) < r:
			return true
	return false
