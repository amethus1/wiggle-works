class_name Defense
extends Node2D
## 🌊 2D Trap Defense (Fort Siege): keep the 🏰 castle flag on the left safe
## from waves of enemies marching (and flying) in from the right.
##
## A run lives in this node: a child of World called "Defense" (Defense.of).
## The host (or a game on its own) runs it in _physics_process; a friend's
## copy over Wi-Fi is a puppet that only shows what the host sends (net_state
## and apply_net, the "dfs" single in every snapshot).
##
##   - 🏗️ Build first, then waves with a short break between them. Each wave
##     is a little tougher, and every 5th is a 👑 boss (Giant, T-Rex, then a
##     Pterodactyl swarm). Easy has more coins, a stronger flag, fewer enemies.
##   - 🪙 Coins: a bounty for every enemy knocked out (by how tough it is) and
##     a bonus for each wave held. Coins are shared by everyone playing.
##   - 🛒 The shop (DefenseHud) is the only way to put things down: walls and
##     ledges (⬆️ upgrade wood → stone → concrete: much harder to bash or blow
##     up), traps, defenders and Wiggly helpers. No free building, no undo,
##     no spells while a run is on (command).
##   - Fair coins: whatever you buy remembers what it cost. Erasing it gives
##     the coins back only if it hasn't been in a wave yet (and is all still
##     there); after that it's just gone. Enemies are hands-off. Each enemy
##     pays its bounty once.
##   - Runs aren't saved: 💾 and ↶ Undo are off, leaving ends the run, and the
##     next one starts fresh. The best wave held is kept for each world and
##     difficulty (Settings.counters["defense_best"]), and holding wave 10
##     earns the 🏰 Fort Hero sticker.

const STICKER := "fort_hero"
const STICKERS := [{"id": "fort_hero", "emoji": "🏰", "name": "Fort Hero", "desc": "Hold off 10 waves in 🌊 Trap Defense."}]
const BEST_KEY := "defense_best"

## The worlds with room for a fort on the left and a long march from the
## right: where the flag is, the build zone, and where enemies come from (x).
const WORLDS := ["battle", "canvas", "toyroom", "meadow", "dino"]
const LAYOUT := {
	"battle": {"flag": -1010.0, "z0": -1150.0, "z1": -220.0, "spawn": 1000.0},
	"canvas": {"flag": -1380.0, "z0": -1540.0, "z1": -250.0, "spawn": 1330.0},
	"toyroom": {"flag": -1170.0, "z0": -1290.0, "z1": -200.0, "spawn": 1150.0},
	"meadow": {"flag": -1230.0, "z0": -1340.0, "z1": -150.0, "spawn": 1240.0},
	"dino": {"flag": -1520.0, "z0": -1690.0, "z1": -150.0, "spawn": 1520.0},
}
const DIFF := {
	"easy": {"name": "🙂 Easy", "coins": 40, "flag": 1600.0, "build": 60.0, "break": 30.0, "cap": 16, "count": 0.7, "hp": 0.8},
	"normal": {"name": "😤 Normal", "coins": 30, "flag": 1000.0, "build": 45.0, "break": 22.0, "cap": 22, "count": 1.0, "hp": 1.0},
}

## The waves. After the last one they go round the last five again, with
## more of everyone each time round (wave_def).
const WAVES := [
	{"name": "🧍 Stick Scouts", "units": [["stick", 5]]},
	{"name": "💂 Soldiers March", "units": [["stick", 5], ["soldier", 2]]},
	{"name": "🐕 Dog Pack", "units": [["dog", 4], ["stick", 4]]},
	{"name": "🪓 Viking Raid", "units": [["viking", 4], ["archer", 2], ["stick", 2]]},
	{"name": "👑 BOSS: the Giant!", "boss": "giant", "units": [["stick", 4], ["viking", 2]]},
	{"name": "🛡️ Knights and Archers", "units": [["knight", 4], ["archer", 3], ["soldier", 2]]},
	{"name": "🐺 Wolves from the Sky", "units": [["wolf", 5], ["ptero", 3]]},
	{"name": "🥷 Ninja Sneak", "units": [["ninja", 4], ["grenadier", 2], ["soldier", 3]]},
	{"name": "🦖 Raptor Rush", "units": [["raptor", 5], ["triceratops", 1], ["ptero", 2]]},
	{"name": "👑 BOSS: the T-Rex!", "boss": "trex", "units": [["raptor", 4], ["stick", 4]]},
	{"name": "🐂 Stampede", "units": [["bull", 2], ["bear", 2], ["viking", 4]]},
	{"name": "🚀 Rocket Squad", "units": [["rocketeer", 3], ["gunner", 2], ["knight", 4]]},
	{"name": "🐘 Elephant Parade", "units": [["elephant", 2], ["soldier", 5], ["archer", 3]]},
	{"name": "🦅 Sky Raid", "units": [["ptero", 5], ["rocketeer", 2], ["soldier", 5]]},
	{"name": "👑 BOSS: Pterodactyl Swarm!", "boss": "ptero", "units": [["ptero", 8]]},
]
const BOSS_WAVE := {"giant": 4, "trex": 9, "ptero": 14}
const BOSS_SIZE := {"giant": 1.2, "trex": 1.2, "ptero": 1.6}

## 🪙 Coins for knocking out each kind (about how tough it is). A boss pays
## twice that and 10 more.
const BOUNTY := {"stick": 1, "soldier": 2, "knight": 2, "viking": 2, "archer": 2, "sniper": 2, "rocketeer": 3,
	"grenadier": 2, "gunner": 3, "medic": 2, "ninja": 2, "giant": 6, "dog": 1, "wolf": 1, "bear": 4, "bull": 4,
	"elephant": 6, "chicken": 1, "trex": 10, "raptor": 2, "triceratops": 6, "stego": 6, "brachio": 8, "ptero": 2}

## 🛒 The shop. sec: build / trap / guard / helper. "f": a defender's kind,
## "w": a Wiggly helper's.
const SHOP := [
	{"id": "wall", "sec": "build", "emoji": "🧱", "name": "Wall", "cost": 4, "tip": "A tall wooden wall. Enemies have to bash their way through!"},
	{"id": "ledge", "sec": "build", "emoji": "🟫", "name": "Ledge", "cost": 3, "tip": "A wooden ledge in the air: put archers up there."},
	{"id": "upgrade", "sec": "build", "emoji": "⬆️", "name": "Upgrade", "cost": 4, "tip": "Click a wall or ledge you bought: wood → stone (4🪙) → concrete (6🪙). Much harder to break!"},
	{"id": "mine", "sec": "trap", "emoji": "💣", "name": "Landmine", "cost": 3, "tip": "Goes BOOM when someone steps on it."},
	{"id": "barrel", "sec": "trap", "emoji": "🛢️", "name": "Boom Barrel", "cost": 2, "tip": "An explosive barrel: hit it, shoot it... BOOM!"},
	{"id": "minefield", "sec": "trap", "emoji": "🔌", "name": "Minefield", "cost": 9, "tip": "A plate wired to three mines: step on any and they all go up."},
	{"id": "puncher", "sec": "trap", "emoji": "🥊", "name": "Piston Puncher", "cost": 8, "tip": "Step on the plate and POW! A boxing glove punches them back."},
	{"id": "disarm", "sec": "trap", "emoji": "🧲", "name": "Disarm Gate", "cost": 7, "tip": "A magnet over two plates yanks swords and guns away."},
	{"id": "ufo", "sec": "trap", "emoji": "🛸", "name": "UFO Abductor", "cost": 10, "tip": "Step on the plate and the saucer beams them up!"},
	{"id": "cannon", "sec": "trap", "emoji": "🎪", "name": "Cannon Trap", "cost": 9, "tip": "A circus cannon with an eye: it gobbles enemies up and fires them far away."},
	{"id": "stick", "sec": "guard", "emoji": "🧍", "name": "Stick Guard", "cost": 2, "f": "stick", "tip": "Cheap and brave."},
	{"id": "soldier", "sec": "guard", "emoji": "💂", "name": "Soldier", "cost": 4, "f": "soldier", "tip": "Shoots from far away."},
	{"id": "archer", "sec": "guard", "emoji": "🏹", "name": "Archer", "cost": 4, "f": "archer", "tip": "Arrows over walls. Great on a ledge!"},
	{"id": "knight", "sec": "guard", "emoji": "🛡️", "name": "Knight", "cost": 5, "f": "knight", "tip": "Tough, with a sword and shield."},
	{"id": "medic", "sec": "guard", "emoji": "⛑️", "name": "Medic", "cost": 5, "f": "medic", "tip": "Patches up your defenders."},
	{"id": "sniper", "sec": "guard", "emoji": "🎯", "name": "Sniper", "cost": 6, "f": "sniper", "tip": "Sees a very long way."},
	{"id": "rocketeer", "sec": "guard", "emoji": "🚀", "name": "Rocketeer", "cost": 7, "f": "rocketeer", "tip": "Rockets go BOOM (careful with your walls)."},
	{"id": "giant", "sec": "guard", "emoji": "🔨", "name": "Giant", "cost": 12, "f": "giant", "tip": "Huge, strong and slow."},
	{"id": "zappy", "sec": "helper", "emoji": "⚡", "name": "Zappy", "cost": 5, "w": "zappy", "tip": "Zaps enemies that come close."},
	{"id": "frosty", "sec": "helper", "emoji": "❄️", "name": "Frosty", "cost": 5, "w": "frosty", "tip": "Freezes enemies in ice blocks."},
	{"id": "blaze", "sec": "helper", "emoji": "🔥", "name": "Blaze", "cost": 5, "w": "blaze", "tip": "Sets enemies on fire."},
	{"id": "boulder", "sec": "helper", "emoji": "🪨", "name": "Boulder", "cost": 6, "w": "boulder", "tip": "Ground-pounds enemies flat."},
]
const SECTIONS := [["build", "🧱 Build"], ["trap", "🔌 Traps"], ["guard", "🛡️ Defenders"], ["helper", "🫧 Wiggly Helpers"]]
const UPGRADE := {"wood": ["stone", 4], "stone": ["concrete", 6]}

const TICK := 0.25             # s between looks round (spawning, the flag, coins)
const SPAWN_GAP := 0.6         # s between enemies coming in
const FLAG_FIX := 0.25         # the flag mends this share of its health after each wave held...
const HEAL_BREAK := 0.3        # ...and your defenders heal this share (knocked-out ones get back up)
const BODY_LIFE := 5.0         # s a knocked-out enemy lies there before it poofs
const MAX_BODIES := 12
const MAX_DEFENDERS := 16
const MAX_HELPERS := 6
const MAX_BUYS := 70           # things bought at once (walls, traps...: each purchase is one)
const SIEGE_X := 130.0         # px: enemies this close to the flag (sideways) hurt it
const SIEGE_UP := 460.0        # ...from the ground up to this high (flyers)
const BASH_K := 1.5            # an enemy pushing on a wall you built bashes it this hard (times its siege power)
const WALL_H := 280.0          # px: too tall to hop over (even standing on a friend's head)
const WALL_W := 30.0
const HELPER_CD := 4.0         # s between a helper's specials
const HELPER_SEE := 170.0

var on := false
var diff := "normal"
var world_id := "battle"
var phase := "build"           # build | wave | break | lost
var wave := 0                  # the wave on now (or the last one)
var held := 0                  # waves held
var coins := 0
var flag_hp := 1000.0
var flag_max := 1000.0
var t_left := 0.0              # s until the next wave (build, break)
var wave_t := 0.0              # s the wave has been going
var left := 0                  # enemies still to beat this wave
var boss := ""                 # the boss of this wave ("" if none)
var best := 0                  # best wave held here before (and now)
var kos := 0                   # enemies knocked out this run
var earned := 0                # coins earned this run
var flag_pos := Vector2.ZERO   # the foot of the flag pole (on the ground)
var spawn_pos := Vector2.ZERO
var zone := Vector2.ZERO       # x from, x to: where you can build
var hit_t := -9.0              # when the flag was last hurt (it shakes)

var _w: World = null
var _queue: Array = []         # [kind, boss?] still to come this wave
var _spawn_t := 0.0
var _tick_t := 0.0
var _attackers := {}           # uid -> true: enemies of this wave (still in the world, or in a cannon)
var _ever := {}                # uid -> [kind, boss?]: every enemy of the run (their dropped weapons get tidied)
var _seen := {}                # uid -> where it was last seen (for its coins, if it's flung out of the world)
var _paid := {}                # uid -> true: its bounty is paid
var _dead_at := {}             # uid -> vision_time when seen knocked out
var _buys := {}                # buy number -> {id, cost, uids, groups, fought}
var _owner := {}               # uid -> buy number
var _group_of := {}            # platform group -> buy number
var _next_buy := 1
var _helper_cd := {}           # Wiggly uid -> s until its next special
var _siege_fx := 0.0
var _placed := false           # the flag's spot was worked out again on the first step (the ground is all in by then)


# ------------------------------------------------------------ finding it
static func of(w: Node) -> Defense:
	if w == null or not is_instance_valid(w):
		return null
	return w.get_node_or_null(^"Defense") as Defense


## Is a Trap Defense run on in world `w`?
static func running(w: Node) -> bool:
	var d := of(w)
	return d != null and d.on


static func diff_ok(d: String) -> bool:
	return DIFF.has(d)


## Starts a run in `w` (just loaded, World toys off): a new Defense node.
static func begin(w: World, difficulty: String) -> Defense:
	var d := of(w)
	if d == null:
		d = Defense.new()
		d.name = "Defense"
		w.add_child(d)
	d._w = w
	d.diff = difficulty if DIFF.has(difficulty) else "normal"
	d.world_id = w.world_id if LAYOUT.has(w.world_id) else "battle"
	d._fresh()
	return d


func _ready() -> void:
	z_index = 1
	if _w == null:
		_w = get_parent() as World


## A brand-new run (a new world load already emptied the playground).
func _fresh() -> void:
	on = true
	phase = "build"
	wave = 0
	held = 0
	coins = int(DIFF[diff].coins)
	flag_max = float(DIFF[diff].flag)
	flag_hp = flag_max
	t_left = float(DIFF[diff].build)
	wave_t = 0.0
	left = 0
	boss = ""
	kos = 0
	earned = 0
	best = best_for(world_id, diff)
	_queue = []
	_attackers = {}
	_ever = {}
	_seen = {}
	_paid = {}
	_dead_at = {}
	_buys = {}
	_owner = {}
	_group_of = {}
	_helper_cd = {}
	_placed = false
	_place()


## Where the flag, the build zone and the enemies' door are in this world.
func _place() -> void:
	var lay: Dictionary = LAYOUT.get(world_id, LAYOUT.battle)
	zone = Vector2(float(lay.z0), float(lay.z1))
	flag_pos = Vector2(float(lay.flag), ground_at(float(lay.flag)))
	spawn_pos = Vector2(float(lay.spawn), ground_at(float(lay.spawn)))
	if _w:
		_w.view_rect = view_rect()


func view_rect() -> Rect2:
	var x0 := flag_pos.x - 260.0
	var x1 := spawn_pos.x + 240.0
	var h := (x1 - x0) * 0.42
	return Rect2(x0, flag_pos.y - h * 0.72, x1 - x0, h)


## The ground's top at `x` (the world's, not the shelves high up).
func ground_at(x: float) -> float:
	if _w == null or not _w.is_inside_tree():
		return 300.0
	var y0 := Worlds.ground_y(world_id) - 300.0
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, y0), Vector2(x, y0 + 1400.0), Toy.LAYER_GROUND)
	var skip: Array[RID] = []
	for i in 8:
		q.exclude = skip
		var hit := _w.get_world_2d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			break
		var col: Object = hit.collider
		if col is Ground and _group_of.has(int(col.get_meta("group", 0))):
			skip.append((col as Ground).get_rid())    # (not the walls and ledges you built)
			continue
		return float(hit.position.y)
	return Worlds.ground_y(world_id)


# ------------------------------------------------------------ the waves
## Wave `n`: {n, name, boss, units: [[kind, how many]], hp (how tough)}.
static func wave_def(n: int, difficulty := "normal") -> Dictionary:
	n = maxi(1, n)
	var base: Dictionary
	var more := 1.0
	var round_n := 0
	if n <= WAVES.size():
		base = WAVES[n - 1]
	else:
		round_n = (n - WAVES.size() - 1) / 5 + 1
		more = 1.0 + 0.25 * round_n
		if n % 5 == 0:
			var bk: String = ["giant", "trex", "ptero"][(n / 5) % 3]
			base = WAVES[int(BOSS_WAVE[bk])]
		else:
			base = WAVES[WAVES.size() - 5 + (n - WAVES.size() - 1) % 5]
	var k: float = float(DIFF.get(difficulty, DIFF.normal).count)
	var units: Array = []
	for u: Array in base.units:
		units.append([String(u[0]), maxi(1, roundi(float(u[1]) * more * k))])
	var nm := String(base.name)
	if round_n > 0:
		nm += "  ×%d" % (round_n + 1)
	return {"n": n, "name": nm, "boss": String(base.get("boss", "")), "units": units, "hp": wave_hp(n, difficulty)}


## How tough wave `n`'s enemies are (their health is this many times as much).
static func wave_hp(n: int, difficulty := "normal") -> float:
	return minf(1.0 + 0.05 * float(n - 1), 2.5) * float(DIFF.get(difficulty, DIFF.normal).hp)


static func wave_bonus(n: int) -> int:
	return 5 + 2 * n


static func bounty(kind: String, is_boss := false) -> int:
	var b := int(BOUNTY.get(kind, 2))
	return b * 2 + 10 if is_boss else b


## How many enemies come in wave `n` (the boss too).
static func wave_size(n: int, difficulty := "normal") -> int:
	var d := wave_def(n, difficulty)
	var s := 1 if String(d.boss) != "" else 0
	for u: Array in d.units:
		s += int(u[1])
	return s


static func give_up_after(n: int) -> float:
	return 100.0 + 4.0 * float(n)


func _start_wave(n: int) -> void:
	var d := wave_def(n, diff)
	phase = "wave"
	wave = n
	wave_t = 0.0
	_spawn_t = 0.0
	boss = String(d.boss)
	_queue = []
	for u: Array in d.units:
		for i in int(u[1]):
			_queue.append([String(u[0]), false])
	if boss != "":
		_queue.insert(_queue.size() / 2, [boss, true])
	left = _queue.size()
	for b in _buys:
		_buys[b].fought = true     # (in a wave now: no coins back for it)
	_w.last_winner = ""
	WorldBattle.start(_w, WorldBattle.standing(_w))   # (the KO feed)
	_w.fx_event("dfs", {"k": "wave", "n": n, "name": String(d.name), "boss": boss})


func _wave_won() -> void:
	held = wave
	var bonus := wave_bonus(wave)
	coins += bonus
	earned += bonus
	flag_hp = minf(flag_max, flag_hp + flag_max * FLAG_FIX)
	_tidy_enemies()
	for f: Fighter in _w.fighters():
		if f.team == "red":
			if f.alive():
				f.hp = minf(f.max_hp, f.hp + f.max_hp * HEAL_BREAK)
			else:
				f.revive()
				f.hp = f.max_hp * 0.5
	_w.fight_on = false
	_w.fight = {}
	_w.last_winner = ""
	phase = "break"
	t_left = float(DIFF[diff].break)
	boss = ""
	left = 0
	var was := best
	if save_best(world_id, diff, held):
		best = held
	if held >= 10:
		Settings.award(STICKER)      # (🏰 Fort Hero: ten waves held)
	_w.fx_event("dfs", {"k": "won", "n": wave, "bonus": bonus, "best": best, "new": held > was})


func _lose() -> void:
	flag_hp = 0.0
	phase = "lost"
	_queue = []
	_w.fight_on = false
	_w.fight = {}
	if save_best(world_id, diff, held):
		best = held
	_w.fx_event("dfs", {"k": "lost", "n": wave, "held": held, "best": best, "kos": kos, "earned": earned})


## 🔄 Try again: the same world and difficulty, from the start.
func restart() -> void:
	_w.load_world(world_id, false)
	_fresh()
	_w.fx_event("dfs", {"k": "reset"})


# ------------------------------------------------------------ each step
func _physics_process(dt: float) -> void:
	if _w == null or not on:
		return
	if _w.puppet:
		queue_redraw()
		return
	# no 📣 CHARGE! stand-offs here: the enemies always come for the flag
	_w.quiet_t = 0.0
	_w.brave = false
	if not _placed:
		_placed = true
		_place()
	if _w.paused:
		return
	queue_redraw()
	_tick_t -= dt
	if phase == "wave":
		_spawn_t -= dt
		if _spawn_t <= 0.0 and not _queue.is_empty() and _alive_count() < int(DIFF[diff].cap):
			_spawn_t = SPAWN_GAP
			_spawn_next()
	if _tick_t > 0.0:
		return
	_tick_t = TICK
	_tick(TICK)


func _tick(dt: float) -> void:
	match phase:
		"build", "break":
			t_left -= dt
			if t_left <= 0.0:
				_start_wave(wave + 1)
		"wave":
			wave_t += dt
	_helpers(dt)
	if phase != "wave" and phase != "lost":
		return
	_look_after_enemies(dt)
	if phase != "wave":
		return
	left = _queue.size() + _attackers.size()
	if flag_hp <= 0.0:
		_lose()
		return
	if _queue.is_empty() and _attackers.is_empty():
		_wave_won()
		return
	if _queue.is_empty() and wave_t > give_up_after(wave) and (_alive_count() <= 3 or wave_t > give_up_after(wave) * 1.5):
		# the last few won't come any closer: they give up and run home (no coins)
		_w.fx_event("dfs", {"k": "say", "txt": "🏃 The last ones ran away!", "pid": -1})
		_tidy_enemies()
		_wave_won()


func _spawn_next() -> void:
	var e: Array = _queue.pop_front()
	var kind := String(e[0])
	var is_boss := bool(e[1])
	var flies := bool(Catalog.fighter(kind).get("flies", false))
	var at := spawn_pos + Vector2(randf_range(-50.0, 50.0), -400.0 if flies else -60.0)
	var s: float = float(BOSS_SIZE.get(kind, 1.3)) if is_boss else 1.0
	var f := _w.spawn_fighter(kind, at, "blue", "defend", s)
	if f == null:
		_queue.push_front(e)   # (the world is full of fighters: in a moment)
		return
	var k := wave_hp(wave, diff) * (1.5 if is_boss else 1.0)
	f.max_hp *= k
	f.hp = f.max_hp
	var base_hp := float(f.def.get("hp", 100.0)) * f.size * f.size
	f.set_meta("dfs_dps", clampf(base_hp / 25.0, 3.0, 14.0) * (2.5 if is_boss else 1.0) * (1.0 + 0.03 * float(wave - 1)))
	f.set_meta("dfs_boss", is_boss)
	_attackers[f.uid] = true
	_ever[f.uid] = [kind, is_boss]
	_aim_home(f)
	if is_boss:
		_w.fx_event("dfs", {"k": "boss", "p": f.center(), "kind": kind})


## Every enemy's "home" is the flag: they guard it from you, so they march
## on it and stay there (fighting whoever gets in the way).
func _aim_home(f: Fighter) -> void:
	f.pers = "defend"
	f.home = Vector2(flag_pos.x + 40.0 + float(f.uid % 6) * 16.0, flag_pos.y - 40.0)


func _alive_count() -> int:
	var n := 0
	for uid: int in _attackers:
		var f = _w.things.get(uid)
		if f is Fighter and f.alive():
			n += 1
		elif f == null:
			n += 1    # (inside a cannon)
	return n


## The enemies: knocked out (a bounty, then they poof), at the flag (it gets
## hurt), at a wall you built (they bash it), gone (a bounty too, unless
## they're just inside a cannon).
func _look_after_enemies(dt: float) -> void:
	var now := _w.vision_time
	var gone: Array = []
	var dead: Array = []
	var siege := 0.0
	var space := _w.get_world_2d().direct_space_state
	for uid: int in _attackers:
		var f = _w.things.get(uid)
		if not (f is Fighter):
			if not ToyKit.inside_cannon(_w, uid):
				gone.append(uid)
			continue
		if not f.alive():
			if not _paid.has(uid):
				on_ko(_w, f)     # (knocked out some way that didn't tell us)
			if not _dead_at.has(uid):
				_dead_at[uid] = now
			dead.append(uid)
			continue
		if f.team != "blue":
			f.team = "blue"
		if f.pers != "defend" or absf(f.home.x - flag_pos.x) > 200.0:
			_aim_home(f)       # (a cannon put it back somewhere else)
		var c: Vector2 = f.center()
		_seen[uid] = c
		var dps: float = float(f.get_meta("dfs_dps", 4.0))
		if absf(c.x - flag_pos.x) < SIEGE_X + f.radius() * 0.5 and c.y > flag_pos.y - SIEGE_UP and c.y < flag_pos.y + 90.0:
			siege += dps
		elif f.state == "stand" and not bool(f.def.get("flies", false)) and phase == "wave":
			_bash(f, c, dps * dt, space)
	for uid: int in gone:
		# thrown right out of the world: that counts as beaten
		_attackers.erase(uid)
		_dead_at.erase(uid)
		if not _paid.has(uid):
			var e: Array = _ever.get(uid, ["stick", false])
			_pay(uid, String(e[0]), bool(e[1]), _seen.get(uid, spawn_pos))
	# knocked-out enemies poof after a while (and the oldest ones when there are lots)
	dead.sort_custom(func(a: int, b: int) -> bool: return float(_dead_at[a]) < float(_dead_at[b]))
	var over := dead.size() - MAX_BODIES
	var drop := {}
	for uid: int in dead:
		if now - float(_dead_at[uid]) > BODY_LIFE or over > 0:
			over -= 1
			drop[uid] = true
	if not drop.is_empty():
		_remove_enemies(drop)
	if siege > 0.0 and phase == "wave":
		flag_hp -= siege * dt
		hit_t = now
		_siege_fx -= dt
		if _siege_fx <= 0.0:
			_siege_fx = 1.2
			_w.fx_event("dfs", {"k": "hit", "p": flag_pos + Vector2(0, -120)})


## An enemy pushing against a wall you built bashes at it.
func _bash(f: Fighter, c: Vector2, dmg: float, space: PhysicsDirectSpaceState2D) -> void:
	var dir := signf(flag_pos.x - c.x)
	if dir == 0.0:
		return
	var reach := f.half_size().x + 26.0
	for dy: float in [0.0, f.half_size().y * 0.6]:
		var from := c + Vector2(0, dy)
		var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(dir * reach, 0), Toy.LAYER_GROUND)
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			continue
		var col: Object = hit.collider
		var g := int(col.get_meta("group", 0)) if col else 0
		if g > 0 and _group_of.has(g):
			_w.damage_platforms(Vector2(hit.position) + Vector2(dir * 4.0, 0), 6.0, dmg * BASH_K / 2.2)
			return


## Takes knocked-out enemies (and the weapons they dropped) away with a poof.
func _remove_enemies(uids: Dictionary) -> void:
	for t in _w.toys():
		if t.has_meta("dropped_by") and uids.has(int(t.get_meta("dropped_by"))) and not t.extra.has("held_by"):
			_w.remove(t.uid, false)
	for uid: int in uids:
		_attackers.erase(uid)
		_dead_at.erase(uid)
		if _w.things.has(uid):
			_w.remove(uid, true)


## End of a wave: the bodies go, and anyone of this wave still standing
## too (they've given up and run home: no coins for them).
func _tidy_enemies() -> void:
	var drop := {}
	for uid: int in _attackers:
		var f = _w.things.get(uid)
		if f is Fighter:
			_paid[uid] = true
			drop[uid] = true
	_remove_enemies(drop)
	_attackers.clear()
	_dead_at.clear()
	# enemies still inside a cannon don't come out again
	for t in _w.toys():
		if t.id == "circus_cannon" and t.extra.get("belly") is Array:
			t.extra.belly = (t.extra.belly as Array).filter(func(e: Variant) -> bool:
				return not (e is Dictionary and _ever.has(int((e as Dictionary).get("uid", 0)))))
	# and weapons enemies dropped earlier that nobody picked up
	for t in _w.toys():
		if t.has_meta("dropped_by") and _ever.has(int(t.get_meta("dropped_by"))) and not t.extra.has("held_by"):
			_w.remove(t.uid, false)


## 🫧 Wiggly helpers you bought use their power on enemies that come close
## (unless someone is playing as them), and don't wander off your side.
func _helpers(dt: float) -> void:
	for w: Wiggly in _w.wigglies():
		if not _owner.has(w.uid):
			continue
		var cd := float(_helper_cd.get(w.uid, 0.0)) - dt
		_helper_cd[w.uid] = cd
		if w.player_id >= 0:
			continue
		if w.com.x > zone.y and w.grounded:
			w.hop(-1.0, 0.8)
		if cd > 0.0 or phase != "wave":
			continue
		for uid: int in _attackers:
			var f = _w.things.get(uid)
			if f is Fighter and f.alive() and f.center().distance_to(w.com) < HELPER_SEE + w.radius():
				w.special_cd = 0.0
				w.use_special()
				_helper_cd[w.uid] = HELPER_CD
				break


# ------------------------------------------------------------ 🪙 coins
## An enemy was knocked out (WorldBattle.on_ko): its bounty, once. Returns
## the coins (0 if it wasn't an enemy, or was paid for already).
static func on_ko(w: World, f: Fighter) -> int:
	var d := of(w)
	if d == null or not d.on or w.puppet or not d._ever.has(f.uid) or d._paid.has(f.uid):
		return 0
	return d._pay(f.uid, f.type, bool(f.get_meta("dfs_boss", false)), f.center())


func _pay(uid: int, kind: String, is_boss: bool, p: Vector2) -> int:
	_paid[uid] = true
	if phase == "lost":
		return 0
	var b := bounty(kind, is_boss)
	coins += b
	earned += b
	kos += 1
	_w.fx_event("dfs", {"k": "coin", "p": p + Vector2(0, -60), "n": b})
	return b


# ------------------------------------------------------------ the shop
static func item(id: String) -> Dictionary:
	for it: Dictionary in SHOP:
		if it.id == id:
			return it
	return {}


func in_zone(p: Vector2) -> bool:
	return p.x >= zone.x and p.x <= zone.y


func defenders() -> int:
	var n := 0
	for f: Fighter in _w.fighters():
		if _owner.has(f.uid):
			n += 1
	return n


func helpers() -> int:
	var n := 0
	for w: Wiggly in _w.wigglies():
		if _owner.has(w.uid):
			n += 1
	return n


## What buying `id` at `at` would cost now (-1: can't buy it there).
func price(id: String, at := Vector2.INF) -> int:
	if id == "upgrade":
		if at == Vector2.INF:
			return int(item("upgrade").cost)
		var pl := _owned_platform(at)
		if pl.is_empty() or not UPGRADE.has(String(pl.style)):
			return -1
		return int(UPGRADE[String(pl.style)][1])
	var it := item(id)
	return int(it.cost) if not it.is_empty() else -1


func _owned_platform(at: Vector2) -> Dictionary:
	for pl: Dictionary in _w.platforms:
		if _group_of.has(int(pl.group)) and Geometry2D.is_point_in_polygon(at, pl.poly):
			return pl
	return {}


## Buys `id` at `at` for player `pid`. "" if it worked, else why not (kid words).
func buy(pid: int, id: String, at: Vector2) -> String:
	var it := item(id)
	if it.is_empty() or not at.is_finite():
		return "Hmm, that's not in the shop."
	if phase == "lost":
		return "🏳️ The flag is down. Try again!"
	if id == "upgrade":
		return _upgrade(pid, at)
	var cost := int(it.cost)
	if coins < cost:
		return "Not enough coins! You need %d🪙." % cost
	if not in_zone(at):
		return "Build on your side! 🏰 (inside the dashed line)"
	if _buys.size() >= MAX_BUYS:
		return "That's lots of stuff! Erase something first."
	if it.has("f") and defenders() >= MAX_DEFENDERS:
		return "That's all the defenders you can have (%d)." % MAX_DEFENDERS
	if it.has("w") and helpers() >= MAX_HELPERS:
		return "That's all the Wiggly helpers you can have (%d)." % MAX_HELPERS
	var u0 := _w.next_uid
	var g0 := _w.next_group
	var why := _make(id, at)
	var uids: Array = []
	for u in range(u0 + 1, _w.next_uid + 1):
		if _w.things.has(u):
			uids.append(u)
	var groups: Array = []
	for g in range(g0 + 1, _w.next_group + 1):
		if _w.platforms.any(func(pl: Dictionary) -> bool: return int(pl.group) == g):
			groups.append(g)
	if why != "" or (uids.is_empty() and groups.is_empty()):
		for u: int in uids:
			_w.remove(u, false)
		for g: int in groups:
			WorldTerrain.remove_platform_group(_w, g)
		return why if why != "" else "No room there!"
	coins -= cost
	var b := _next_buy
	_next_buy += 1
	_buys[b] = {"id": id, "cost": cost, "uids": uids, "groups": groups, "fought": phase == "wave", "pid": pid}
	for u: int in uids:
		_owner[u] = b
	for g: int in groups:
		_group_of[g] = b
	_w.fx_event("build", {"p": at})
	_w.fx_event("dfs", {"k": "buy", "p": at + Vector2(0, -50), "cost": cost})
	return ""


func _upgrade(_pid: int, at: Vector2) -> String:
	var pl := _owned_platform(at)
	if pl.is_empty():
		return "Click a wall or ledge you bought to make it stronger."
	if not UPGRADE.has(String(pl.style)):
		return "That's as strong as it gets! 🧱"
	var to := String(UPGRADE[String(pl.style)][0])
	var cost := int(UPGRADE[String(pl.style)][1])
	if coins < cost:
		return "Not enough coins! You need %d🪙." % cost
	coins -= cost
	var g := int(pl.group)
	restyle(_w, g, to)
	var b := int(_group_of[g])
	_buys[b].cost = int(_buys[b].cost) + cost
	_w.fx_event("dfs", {"k": "buy", "p": at + Vector2(0, -50), "cost": cost, "up": to})
	_w.fx_event("build", {"p": at})
	return ""


## Platform group `g` made of `style` instead (as good as new: full strength).
static func restyle(w: World, g: int, style: String) -> void:
	var polys: Array = []
	var keep: Array = []
	for pl: Dictionary in w.platforms:
		if int(pl.group) == g:
			polys.append(pl.poly)
			if is_instance_valid(pl.node):
				pl.node.queue_free()
		else:
			keep.append(pl)
	w.platforms = keep
	for poly: PackedVector2Array in polys:
		WorldTerrain.add_platform(w, poly, style, g)


## Puts down what `id` is at `at` ("" if it worked).
func _make(id: String, at: Vector2) -> String:
	var it := item(id)
	var gy := ground_at(at.x)
	if it.has("f"):
		var p := _w.lift_out_of_ground(Vector2(at.x, minf(at.y, gy - 50.0)), 30.0)
		var f := _w.spawn_fighter(String(it.f), p, "red", "defend")
		return "" if f else "No room for more fighters!"
	if it.has("w"):
		var p := Vector2(at.x, minf(at.y, gy - 40.0))
		var wg := _w.spawn_wiggly(String(it.w), p)
		return "" if wg else "No room for more Wigglies!"
	match id:
		"wall":
			_w.add_platform(WorldTerrain.rect_poly(Rect2(at.x - WALL_W * 0.5, gy - WALL_H, WALL_W, WALL_H + 30.0)), "wood")
		"ledge":
			if _w.in_ground(at) or at.y > gy - 40.0:
				return "Put a ledge up in the air."
			_w.add_platform(WorldTerrain.rect_poly(Rect2(at.x - 80.0, at.y - 10.0, 160.0, 20.0)), "wood")
		"mine":
			Builders._nailed_on_ground(_w, "landmine", at.x, gy)
		"barrel":
			_w.spawn_toy("barrel", Vector2(at.x, gy - 30.0))
		"minefield":
			Builders.build(_w, "trap_minefield", Vector2(at.x, gy - 20.0))
		"disarm":
			Builders.build(_w, "disarm_gate", Vector2(at.x, gy - 20.0))
		"ufo":
			Builders.build(_w, "ufo_abductor", Vector2(at.x, gy - 20.0))
		"puncher":
			_puncher(at.x, gy)
		"cannon":
			_cannon(at.x, gy)
		_:
			return "Hmm, that's not in the shop."
	return ""


## 🥊 The Punch Trap, the other way round: the plate on the right where the
## enemies come from, the glove on the left punching them back.
func _puncher(x: float, gy: float) -> void:
	var plate := Builders._nailed_on_ground(_w, "button", x + 40.0, gy)
	if plate == null:
		return
	plate.paint = Color("ff9f43")
	var block := Builders._nailed_on_ground(_w, "wood_block", x - 120.0, gy, 36.0)
	var top := block.global_position.y - 18.0 if block else plate.global_position.y
	var pst := Builders.piston(_w, Vector2(x - 120.0, top - 15.0), 0.0, 1.0, true)
	if pst:
		pst.global_position = Vector2(x - 120.0, top - 15.0)
		pst.nailed = true
		pst.update_freeze()
		_w.add_link("wire", plate, pst, plate.global_position, pst.global_position)


## 🎪 A Circus Cannon aimed back the way the enemies come, with a 👁️ motion
## sensor that only sees the blue team wired to it: an enemy walks into its
## mouth, gets gobbled up and fired far away.
func _cannon(x: float, gy: float) -> void:
	var ang := -0.45
	var cannon := _w.spawn_toy("circus_cannon", Vector2(x, gy - 34.0), ang)
	if cannon == null:
		return
	cannon.nailed = true
	cannon.update_freeze()
	var eye := _w.spawn_toy("motion_sensor", Vector2(x - 80.0, gy - 22.0))
	if eye:
		eye.nailed = true
		eye.update_freeze()
		ToyKit.set_option(eye, "team", "blue")
		_w.add_link("wire", eye, cannon, eye.global_position, cannon.global_position)


# ------------------------------------------------------------ commands
## Every command goes through here first while a run is on (WorldBattle.command).
## True if it was handled (or not allowed: the player hears why).
static func command(w: World, pid: int, c: Dictionary) -> bool:
	var d := of(w)
	if d == null or not d.on or w.puppet:
		return false
	return d._command(pid, c)


const NOT_HERE := {
	"spawn": "In 🌊 Trap Defense you buy things in the 🛒 Shop!",
	"clone": "No copying here: buy another one in the 🛒 Shop!",
	"blueprint": "No builds here: buy things in the 🛒 Shop!",
	"platform": "Buy walls and ledges in the 🛒 Shop!",
	"resize": "No resizing in 🌊 Trap Defense!",
	"magic": "No spells in 🌊 Trap Defense!",
	"wand": "No magic wand in 🌊 Trap Defense!",
	"gravity": "No spells in 🌊 Trap Defense!",
	"undo": "No undo in 🌊 Trap Defense!",
	"clear": "No clearing in 🌊 Trap Defense!",
	"world": "Go back to the 🏠 menu to pick another world.",
	"team": "Your defenders stay on your side!",
	"revive": "Defenders get back up after each wave.",
	"fight": "The fight's always on in 🌊 Trap Defense!",
}
const BLOCKED := ["spawn", "clone", "resize", "blueprint", "magic", "wand", "gravity", "undo", "clear", "world", "rematch",
	"idea", "platform", "move", "erase_many", "team", "revive", "fight", "world_toys", "sp"]
const TOUCHY := ["grab", "use", "drop", "flop", "nail", "pers", "give", "kit", "setting", "rotate", "flip", "play", "unlink", "paint", "clone"]


func _command(pid: int, c: Dictionary) -> bool:
	var cmd := String(c.get("cmd", ""))
	if cmd == "defense":
		_defense_cmd(pid, c)
		return true
	if cmd in BLOCKED:
		_say(pid, String(NOT_HERE.get(cmd, "Not in 🌊 Trap Defense!")))
		return true
	match cmd:
		"erase":
			_erase(pid, int(c.get("uid", -1)))
			return true
		"unplatform":
			var g := WorldTerrain.platform_at(_w, Vector2(float(c.get("x", 0.0)), float(c.get("y", 0.0))))
			if g == 0:
				return true
			if not _group_of.has(g):
				_say(pid, "That's part of the world: you can only erase what you bought.")
				return true
			_sell(pid, int(_group_of[g]))
			return true
		"link":
			if _enemy(int(c.get("a", -1))) or _enemy(int(c.get("b", -1))):
				_say(pid, "Hands off the enemies! Stop them with traps 💣")
				return true
		"drag":
			var gr: Dictionary = _w.grabs.get(pid, {})
			if _w.things.get(int(gr.get("uid", -1))) is Wiggly:
				c["whole"] = true      # (no pulling a Wiggly in two for a free one)
	if cmd in TOUCHY and _enemy(int(c.get("uid", -1))):
		_say(pid, "Hands off the enemies! Stop them with traps 💣")
		return true
	if cmd == "grab" and _w.things.get(int(c.get("uid", -1))) is Wiggly:
		c["whole"] = true
	return false


func _enemy(uid: int) -> bool:
	return _ever.has(uid) and _w.things.has(uid)


func _defense_cmd(pid: int, c: Dictionary) -> void:
	match String(c.get("k", "")):
		"buy":
			var why := buy(pid, String(c.get("id", "")), Vector2(float(c.get("x", 0.0)), float(c.get("y", 0.0))))
			if why != "":
				_say(pid, why)
		"go":
			# ▶ the next wave now (the host decides when)
			if pid == 0 and (phase == "build" or phase == "break"):
				t_left = 0.0
				_start_wave(wave + 1)
		"again":
			if pid == 0:
				restart()


## 🧽 Erasing something you bought: all your coins back if it hasn't been in
## a wave yet (and it's all still there), else it just goes.
func _erase(pid: int, uid: int) -> void:
	var t = _w.things.get(uid)
	if t == null:
		return
	if _ever.has(uid):
		if t is Fighter and t.alive():
			_say(pid, "Hands off the enemies! Stop them with traps 💣")
			return
		_w.remove(uid)       # (a knocked-out one: it's paid for already)
		_attackers.erase(uid)
		_dead_at.erase(uid)
		return
	if _owner.has(uid):
		_sell(pid, int(_owner[uid]))
		return
	_w.remove(uid)    # (a dropped weapon, an arrow...)


func _sell(pid: int, b: int) -> void:
	var by: Dictionary = _buys.get(b, {})
	if by.is_empty():
		return
	var whole := true
	for u: int in by.uids:
		if not _w.things.has(u):
			whole = false
	for g: int in by.groups:
		if not _w.platforms.any(func(pl: Dictionary) -> bool: return int(pl.group) == g):
			whole = false
	var back := 0
	if not bool(by.fought) and whole and phase != "wave":
		back = int(by.cost)
	for u: int in by.uids:
		_owner.erase(u)
		if _w.things.has(u):
			_w.remove(u)
	for g: int in by.groups:
		_group_of.erase(g)
		WorldTerrain.remove_platform_group(_w, g)
	_buys.erase(b)
	if back > 0:
		coins += back
		_w.fx_event("dfs", {"k": "refund", "n": back, "pid": pid})


func _say(pid: int, txt: String) -> void:
	_w.fx_event("dfs", {"k": "say", "txt": txt, "pid": pid})
	_w.fx_event("nope", {})


## A friend's "defense" command is checked before it gets here (NetHost).
static func cmd_ok(c: Dictionary) -> bool:
	match String(c.get("k", "")):
		"buy":
			return not item(String(c.get("id", ""))).is_empty() and c.has("x") and c.has("y")
		"go", "again":
			return true
	return false


# ------------------------------------------------------------ the best wave
static func best_for(wid: String, difficulty: String) -> int:
	var all: Variant = Settings.counters.get(BEST_KEY, {})
	if not (all is Dictionary):
		return 0
	return int((all as Dictionary).get("%s:%s" % [wid, difficulty], 0))


## The best wave held anywhere (the 🏰 sticker's progress).
static func best_any() -> int:
	var all: Variant = Settings.counters.get(BEST_KEY, {})
	var n := 0
	if all is Dictionary:
		for k: Variant in all:
			n = maxi(n, int((all as Dictionary)[k]))
	return n


## Keeps `n` waves held if it's the best yet here. True if it was.
static func save_best(wid: String, difficulty: String, n: int) -> bool:
	if n <= best_for(wid, difficulty):
		return false
	var all: Variant = Settings.counters.get(BEST_KEY, {})
	var d: Dictionary = all if all is Dictionary else {}
	d["%s:%s" % [wid, difficulty]] = n
	Settings.counters[BEST_KEY] = d
	Settings.save()
	return true


# ------------------------------------------------------------ Wi-Fi
## What a friend's screen needs (the "dfs" single in every snapshot), or null.
static func net_state(w: World) -> Variant:
	var d := of(w)
	if d == null or not d.on:
		return null
	return {"w": d.world_id, "d": d.diff, "ph": d.phase, "n": d.wave, "c": d.coins, "hp": int(ceilf(d.flag_hp)),
		"mx": int(d.flag_max), "t": int(ceilf(maxf(0.0, d.t_left))), "l": d.left, "b": d.best, "h": d.held,
		"bo": d.boss, "f": d.flag_pos, "z": d.zone, "s": d.spawn_pos, "k": d.kos, "e": d.earned,
		"hit": d.hit_t > w.vision_time - 0.6}


## A friend's copy follows the host's run (made when the first one comes).
static func apply_net(game, s: Variant) -> void:
	var w: World = game.world
	var d := of(w)
	if not (s is Dictionary):
		if d != null:
			d.on = false
			d.queue_free()
			d.name = "DefenseGone"
		return
	var st: Dictionary = s
	var fresh := d == null
	if fresh:
		d = Defense.new()
		d.name = "Defense"
		d._w = w
		w.add_child(d)
	d.on = true
	d.world_id = String(st.get("w", d.world_id))
	d.diff = String(st.get("d", d.diff))
	d.phase = String(st.get("ph", d.phase))
	d.wave = int(st.get("n", d.wave))
	d.coins = int(st.get("c", d.coins))
	d.flag_hp = float(st.get("hp", d.flag_hp))
	d.flag_max = float(st.get("mx", d.flag_max))
	d.t_left = float(st.get("t", d.t_left))
	d.left = int(st.get("l", d.left))
	d.best = int(st.get("b", d.best))
	d.held = int(st.get("h", d.held))
	d.boss = String(st.get("bo", d.boss))
	d.kos = int(st.get("k", d.kos))
	d.earned = int(st.get("e", d.earned))
	if st.get("f") is Vector2:
		d.flag_pos = st.f
	if st.get("z") is Vector2:
		d.zone = st.z
	if st.get("s") is Vector2:
		d.spawn_pos = st.s
	if bool(st.get("hit", false)):
		d.hit_t = w.vision_time
	if fresh:
		w.view_rect = d.view_rect()
		if game.cam:
			game.cam.fit(w.view_rect, game.get_viewport_rect().size)


## The music: the battle tune while a wave is on.
static func mood(w: World) -> String:
	var d := of(w)
	return "battle" if d != null and d.phase == "wave" else "sandbox"


# ------------------------------------------------------------ drawing
func _draw() -> void:
	if not on:
		return
	var tm := Art.now()
	var gy := flag_pos.y
	# 🏗️ your side: a tint and a dashed edge while you can build
	if phase != "wave":
		var top := gy - 700.0
		draw_rect(Rect2(zone.x, top, zone.y - zone.x, 720.0), Color(1.0, 0.85, 0.35, 0.05))
	var y := gy - 700.0
	while y < gy + 20.0:
		draw_line(Vector2(zone.y, y), Vector2(zone.y, minf(y + 22.0, gy + 20.0)), Color(1.0, 0.85, 0.35, 0.55), 4.0)
		y += 40.0
	# ➡️ where they come from
	if phase != "lost":
		var a := spawn_pos + Vector2(0, -150 + sin(tm * 3.0) * 8.0)
		Art.text(self, "⬅️", a, 46, Color.WHITE)
		if phase != "wave":
			Art.text(self, "Next: wave %d" % (wave + 1), a + Vector2(0, -56), 28, Color("ffd43b"))
	_draw_castle(tm)


func _draw_castle(tm: float) -> void:
	var p := flag_pos
	var shake := Vector2(sin(tm * 60.0) * 3.0, 0) if _w and _w.vision_time - hit_t < 0.4 and phase == "wave" else Vector2.ZERO
	p += shake
	# the tower
	var tw := Rect2(p.x - 50.0, p.y - 150.0, 100.0, 160.0)
	draw_colored_polygon(Art.rr(tw, 6.0), Color("9aa3ad"))
	for i in 4:
		draw_rect(Rect2(p.x - 50.0 + i * 28.0, p.y - 172.0, 18.0, 24.0), Color("9aa3ad"))
	for r in 4:
		for k in 3:
			var off := 0.0 if r % 2 == 0 else 16.0
			draw_rect(Rect2(p.x - 44.0 + k * 32.0 + off * 0.5, p.y - 136.0 + r * 34.0, 26.0, 2.0), Color(0, 0, 0, 0.12))
	draw_colored_polygon(Art.rr(Rect2(p.x - 18.0, p.y - 50.0, 36.0, 60.0), 16.0), Color("5d4037"))
	draw_polyline(Art.closed(Art.rr(tw, 6.0)), Color("6c757d"), 3.0, true)
	# the pole and the flag
	var top := Vector2(p.x, p.y - 290.0)
	draw_line(Vector2(p.x, p.y - 172.0), top, Color("dfe6e9"), 5.0, true)
	draw_circle(top, 7.0, Color("ffd43b"), true, -1.0, true)
	var share := clampf(flag_hp / maxf(1.0, flag_max), 0.0, 1.0)
	var down := phase == "lost"
	var col := Catalog.team_color("red") if not down else Color("b2bec3")
	var fy := top.y + 10.0 if not down else p.y - 196.0
	var pts := PackedVector2Array()
	var n := 10
	for i in n + 1:
		var u := float(i) / n
		var wav := sin(tm * 5.0 - u * 5.0) * 7.0 * u * (1.0 if not down else 0.3)
		pts.append(Vector2(p.x + u * 90.0, fy + wav + (u * 22.0 if down else 0.0)))
	for i in range(n, -1, -1):
		var u := float(i) / n
		var wav := sin(tm * 5.0 - u * 5.0) * 7.0 * u * (1.0 if not down else 0.3)
		pts.append(Vector2(p.x + u * 90.0, fy + 56.0 + wav + (u * 22.0 if down else 0.0)))
	draw_colored_polygon(pts, col)
	draw_polyline(Art.closed(pts), col.darkened(0.35), 2.0, true)
	Art.text(self, "🏳️" if down else "🏰", Vector2(p.x + 42.0, fy + 30.0 + (10.0 if down else 0.0)), 26, Color.WHITE)
	# its health
	var bar := Rect2(p.x - 90.0, p.y - 340.0, 180.0, 18.0)
	draw_colored_polygon(Art.rr(bar, 9.0), Color(0.08, 0.07, 0.16, 0.8))
	var fill := (bar.size.x - 6.0) * share
	if fill >= 2.0:
		var hc := Color("5ad66a") if share > 0.5 else (Color("ffcf4a") if share > 0.25 else Color("ff6b6b"))
		draw_colored_polygon(Art.rr(Rect2(bar.position + Vector2(3, 3), Vector2(fill, bar.size.y - 6.0)), minf(5.0, fill * 0.5 - 0.5)), hc)
	draw_polyline(Art.closed(Art.rr(bar, 9.0)), Color(1, 1, 1, 0.8), 2.0, true)


## The shop item's ghost under the mouse while you're putting it down.
static func draw_ghost(ci: CanvasItem, w: World, id: String, at: Vector2) -> void:
	var d := of(w)
	var ok := d != null and d.in_zone(at)
	var it := item(id)
	ci.modulate = Color(1, 1, 1, 1) if ok else Color(1, 0.5, 0.5, 0.8)
	if it.has("f"):
		Preview.draw_ghost(ci, "f:" + String(it.f), at, "red")
	elif it.has("w"):
		Preview.draw_ghost(ci, "w:" + String(it.w), at)
	else:
		var gy := d.ground_at(at.x) if d else at.y
		match id:
			"wall":
				var r := Rect2(at.x - WALL_W * 0.5, gy - WALL_H, WALL_W, WALL_H)
				ci.draw_colored_polygon(WorldTerrain.rect_poly(r), Color(0.85, 0.6, 0.33, 0.55))
				ci.draw_polyline(Art.closed(WorldTerrain.rect_poly(r)), Color(1, 0.85, 0.4, 0.95), 2.0, true)
			"ledge":
				var r := Rect2(at.x - 80.0, at.y - 10.0, 160.0, 20.0)
				ci.draw_colored_polygon(WorldTerrain.rect_poly(r), Color(0.85, 0.6, 0.33, 0.55))
				ci.draw_polyline(Art.closed(WorldTerrain.rect_poly(r)), Color(1, 0.85, 0.4, 0.95), 2.0, true)
			"upgrade":
				Art.text(ci, "⬆️", at + Vector2(0, -30), 40, Color.WHITE)
			"mine":
				Preview.draw_ghost(ci, "landmine", Vector2(at.x, gy - 5.0))
			"barrel":
				Preview.draw_ghost(ci, "barrel", Vector2(at.x, gy - 28.0))
			"minefield":
				Preview.draw_ghost(ci, "build:trap_minefield", Vector2(at.x, gy - 40.0))
			"disarm":
				Preview.draw_ghost(ci, "build:disarm_gate", Vector2(at.x, gy - 60.0))
			"ufo":
				Preview.draw_ghost(ci, "build:ufo_abductor", Vector2(at.x, gy - 80.0))
			"puncher":
				Preview.draw_ghost(ci, "build:punch_trap", Vector2(at.x, gy - 40.0))
			"cannon":
				Preview.draw_ghost(ci, "circus_cannon", Vector2(at.x, gy - 34.0))
	ci.modulate = Color(1, 1, 1, 1)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
