class_name WorldBattle
## ⚔️ 2D fights, for World: noticing when a fight starts and ends, ⏮ Rematch
## (the playground as it was when the fight started), what knocked each
## fighter out (the KO feed) and the numbers on the 🏆 winner card.
## Everything here takes the world; all the state stays in World (rematch,
## fight, fight_on, fight_t, ko_by).
##
## A fight is two sides with someone standing while ⚔️ fighting is on: two
## teams, or a team against the wild beasts (wild counts as a side of its own
## here). It ends when one side is left, or nobody. Combat.battle_check names
## the winner of team against team (and cheers); a team against wild beasts,
## which Combat leaves out, is decided here.
##
## Friends over Wi-Fi get it all as effect events: "fight_start", "ko_feed",
## "fight_over", "fight_reset" and "rematch" (see Battle2DHud), and whether
## there's a ⏮ Rematch comes with every snapshot (NetCommon).

## How long after a boom threw a fighter a knock-out still counts as the
## boom's (thrown, then landing hard).
const BOOM_MEMORY := 4.0
## Each kind of fighter's picture, for the KO feed and the 🏆 MVP.
const ICON := {
	"stick": "🧍", "soldier": "💂", "knight": "🛡️", "viking": "🪓", "archer": "🏹", "sniper": "🎯",
	"rocketeer": "🚀", "grenadier": "💣", "gunner": "🔫", "medic": "⛑️", "ninja": "🥷", "giant": "🔨",
	"dog": "🐕", "wolf": "🐺", "bear": "🐻", "bull": "🐂", "elephant": "🐘", "chicken": "🐔",
	"trex": "🦖", "raptor": "🦖", "triceratops": "🦕", "stego": "🦕", "brachio": "🦕", "ptero": "🦅",
}
## Booms a kid puts down: a knock-out by one of these is a 🔌 trap KO. (Not
## rockets and grenades a fighter fires: those are the fighter's.)
const TRAP_BOOMS := ["landmine", "c4", "barrel", "boom_barrel", "dynamite", "nuke", "grenade", "cluster",
	"napalm", "acid_bomb", "mega_boom", "firework"]
## What the KO feed calls each boom.
const BOOM_NAME := {
	"landmine": "💣 Landmine", "c4": "💣 C4", "barrel": "🛢️ Barrel", "boom_barrel": "🛢️ Boom Barrel",
	"dynamite": "🧨 Dynamite", "nuke": "☢️ Nuke", "grenade": "💣 Grenade", "cluster": "💣 Cluster Bomb",
	"napalm": "🔥 Napalm", "acid_bomb": "🧪 Acid Bomb", "mega_boom": "💥 Mega Boom", "firework": "🎆 Firework",
	"meteor": "☄️ Meteor", "shell": "💣 Bomb", "rocket": "🚀 Rocket",
}


# ------------------------------------------------------------- the sides
## Who's still standing: team -> how many (wild beasts are "wild").
static func standing(w: World) -> Dictionary:
	var s := {}
	for f in w.fighters():
		if f.alive():
			s[f.team] = int(s.get(f.team, 0)) + 1
	return s


## Is that a fight? Two teams, or a team and some wild beasts.
static func fightable(s: Dictionary) -> bool:
	var teams := s.size() - (1 if s.has("wild") else 0)
	return teams >= 2 or (teams == 1 and s.has("wild"))


# ---------------------------------------------------------- start and end
## Every half second of play (World._physics_process, after Combat.battle_check).
static func check(w: World) -> void:
	if w.puppet or Defense.running(w):
		return     # (🌊 Trap Defense starts and ends its own fights: Defense)
	if not w.fight_on:
		maybe_start(w, false)
		return
	var s := standing(w)
	if w.last_winner != "":
		finish(w, w.last_winner, false)     # Combat named the winner (and cheered)
	elif not fightable(s):
		var win := ""
		if s.size() == 1:
			win = String(s.keys()[0])
		finish(w, win, true)


## Starts a fight if there's one to have (and takes the ⏮ Rematch picture
## first if `snap`). Not while a team that just won is still cheering next
## to some wild beasts.
static func maybe_start(w: World, snap: bool) -> void:
	if w.fight_on or not w.battle_on or w.puppet:
		return
	var s := standing(w)
	if not fightable(s):
		return
	if w.last_winner != "":
		var teams := s.size() - (1 if s.has("wild") else 0)
		if teams >= 2 or bool(w.fight.get("mine", false)):
			w.last_winner = ""      # (Combat.battle_check does the same for two teams)
		else:
			return
	if snap:
		take_snapshot(w)
	start(w, s)


static func start(w: World, s: Dictionary) -> void:
	w.fight_on = true
	w.fight_t = 0.0
	var brought := {}
	for k in s:
		brought[k] = int(s[k])
	w.fight = {"booms0": w.booms, "kos": {}, "who": {}, "trap": 0, "n": 0, "brought": brought, "scored": {}}
	w.fx_event("fight_start", {})
	w.battle_event.emit("start", {})


## The fight's over: `win` is the team left ("" if nobody is). `mine`: the
## winner wasn't named by Combat (a team against wild beasts, or nobody
## left), so the cheering is done here.
static func finish(w: World, win: String, mine: bool) -> void:
	w.fight_on = false
	if mine and win != "":
		w.last_winner = win
		w.fx_event("victory", {"team": win})
	w.fight["over"] = true
	w.fight["win"] = win
	w.fight["mine"] = mine
	var info := score(w)
	w.fx_event("fight_over", info)
	w.battle_event.emit("win", info)


## The 🏆 winner card's numbers (plain data: it goes to friends too).
static func score(w: World) -> Dictionary:
	var f := w.fight
	var s := standing(w)
	var teams: Array = []
	var brought: Dictionary = f.get("brought", {})
	var scored: Dictionary = f.get("scored", {})
	for tid in Catalog.TEAM_ORDER:
		if brought.has(tid) or s.has(tid):
			teams.append({"team": tid, "brought": int(brought.get(tid, 0)), "left": int(s.get(tid, 0)), "kos": int(scored.get(tid, 0))})
	var mvp := {}
	var kos: Dictionary = f.get("kos", {})
	var who: Dictionary = f.get("who", {})
	for uid in kos:
		if int(kos[uid]) > int(mvp.get("kos", 0)):
			var wh: Array = who.get(uid, ["stick", "red"])
			mvp = {"type": String(wh[0]), "team": String(wh[1]), "kos": int(kos[uid])}
	return {"win": String(f.get("win", "")), "secs": int(w.fight_t), "booms": maxi(0, w.booms - int(f.get("booms0", w.booms))),
		"trap": int(f.get("trap", 0)), "kos": int(f.get("n", 0)), "mvp": mvp, "teams": teams, "rm": can_rematch(w)}


## The playground was emptied (a clear, an undo, a load, ⏮ Rematch): no
## fight is going on any more.
static func cleared(w: World) -> void:
	var was := w.fight_on or not w.fight.is_empty()
	w.fight_on = false
	w.fight_t = 0.0
	w.fight = {}
	w.ko_by = {}
	w.clear_frame = Engine.get_physics_frames()
	if was and not w.puppet:
		w.fx_event("fight_reset", {})


## A new world: the ⏮ Rematch picture is of the old one.
static func forget(w: World) -> void:
	w.rematch = {}
	w.rematch_mark = null


# ------------------------------------------------------------ ⏮ Rematch
## Remembers the playground as it is now, to put back with ⏮ Rematch (not on
## the undo list). It comes back with fighting off, so you can change things
## before ⚔️ again.
static func take_snapshot(w: World) -> void:
	if w.puppet:
		return
	w.rematch = WorldSave.serialize(w)
	w.rematch["battle"] = false
	w.rematch_mark = w._undo.back() if not w._undo.is_empty() else null


## Is there a ⏮ Rematch to press? (A friend's copy hears it from the host.)
static func can_rematch(w: World) -> bool:
	if w.puppet:
		return w.rematch_ready
	return not w.rematch.is_empty() and (w.battle_on or w.fight_on or not w.fight.is_empty())


## ⏮ Puts the playground back the way it was when the fight started. What
## was done during the fight drops off the undo list, and the battlefield as
## it is now is one step back (↶ Undo brings it back).
static func rematch(w: World) -> void:
	if w.rematch.is_empty():
		w.fx_event("nope", {})
		return
	var keep := 0
	if w.rematch_mark != null:
		for i in w._undo.size():
			if is_same(w._undo[i], w.rematch_mark):
				keep = i + 1
	w._undo.resize(keep)
	w._undo_key = ""
	WorldSave.push_undo(w)
	w.rematch_mark = w._undo.back() if not w._undo.is_empty() else null
	w.restore(w.rematch.duplicate(true))
	w.fx_event("rematch", {})
	w.battle_event.emit("rematch", {})
	w.world_changed.emit(false)


# -------------------------------------------------------------- commands
## The commands that are about fights and ⚡ Play Ideas (true if it was one).
## Like 🧹 Clear, a friend can only use them if the host lets friends change things.
static func command(w: World, pid: int, c: Dictionary) -> bool:
	if Defense.command(w, pid, c):
		return true    # (🌊 Trap Defense: the shop, and what isn't allowed in a run)
	match String(c.get("cmd", "")):
		"rematch":
			if w.allow_world_actions or pid == 0:
				rematch(w)
			return true
		"idea":
			if w.allow_world_actions or pid == 0:
				if Scenarios.idea(w, String(c.get("id", ""))):
					w.battle_event.emit("idea", {"id": String(c.get("id", ""))})
				else:
					w.fx_event("nope", {})
			return true
	return false


## After a player's command: ⚔️ turned on takes the ⏮ Rematch picture (unless
## a fight was only paused), and putting down the fighter that makes it a
## fight while fighting is on starts one (with its picture, before anyone moves).
static func after_command(w: World, _pid: int, c: Dictionary) -> void:
	if w.puppet:
		return
	match String(c.get("cmd", "")):
		"fight":
			if w.battle_on and not w.fight_on:
				take_snapshot(w)
				maybe_start(w, false)
		"spawn", "clone", "team":
			maybe_start(w, true)
		"undo":
			# undone back past the ⏮ picture: what's left on the list is from
			# before it, and stays there when ⏮ Rematch tidies the list up
			if w.rematch_mark != null and not w._undo.any(func(e): return is_same(e, w.rematch_mark)):
				w.rematch_mark = w._undo.back() if not w._undo.is_empty() else null


# ------------------------------------------------------------ knock-outs
## A boom is going off right now (ToyLogic): a fighter knocked out while it
## does (or thrown by it, and landing hard soon after) is the boom's.
static func boom_begin(w: World, t: Toy) -> void:
	var wired := false
	for l in w.links:
		if l.kind == "wire" and (l.uid_a == t.uid or l.uid_b == t.uid) and not l.broken:
			wired = true
			break
	w.boom_n += 1
	w.ko_by = {"id": t.id, "owner": int(t.extra.get("owner", 0)), "wired": wired, "n": w.boom_n,
		"f": Engine.get_physics_frames(), "t": w.vision_time}
	w.battle_event.emit("boom", {"id": t.id})


## The boom going off right now ({} if none: see boom_begin).
static func boom_now(w: World) -> Dictionary:
	return w.ko_by if int(w.ko_by.get("f", -1)) == Engine.get_physics_frames() else {}


## A fighter was knocked out (Fighter._ko). `from`: the fighter who did it, if one did.
static func on_ko(w: World, f: Fighter, from) -> void:
	if w.puppet or Engine.get_physics_frames() == w.clear_frame:
		return     # (a playground just loaded with someone already knocked out)
	var c := cause(w, f, from)
	var coins := Defense.on_ko(w, f)    # 🌊 Trap Defense: an enemy's bounty
	w.battle_event.emit("ko", {"type": f.type, "team": f.team, "at": f.center(), "key": String(c.key),
		"trap": bool(c.trap), "boom": String(c.get("boom", "")), "n": int(c.get("n", 0))})
	if not w.fight_on:
		return
	w.fight.n = int(w.fight.n) + 1
	if c.trap:
		w.fight.trap = int(w.fight.trap) + 1
	var killer = c.get("killer")
	if killer is Fighter and is_instance_valid(killer):
		var kos: Dictionary = w.fight.kos
		kos[killer.uid] = int(kos.get(killer.uid, 0)) + 1
		w.fight.who[killer.uid] = [killer.type, killer.team]
		var sc: Dictionary = w.fight.scored
		sc[killer.team] = int(sc.get(killer.team, 0)) + 1
	w.fx_event("ko_feed", {"key": String(c.key), "txt": String(c.txt) + ("  +%d🪙" % coins if coins > 0 else ""), "trap": bool(c.trap)})


## What knocked `f` out: {key, txt (for the feed), trap, killer (a Fighter
## to thank, or null), boom (the boom's toy), n (which boom it was)}.
static func cause(w: World, f: Fighter, from) -> Dictionary:
	if from is Fighter and is_instance_valid(from) and from != f and foes(from, f):
		return _by(from)
	var kb := boom_now(w)
	if kb.is_empty() and f.has_meta("ko_by"):
		var m: Dictionary = f.get_meta("ko_by")
		if w.vision_time - float(m.get("t", -99.0)) < BOOM_MEMORY:
			kb = m
	if not kb.is_empty():
		var owner = w.things.get(int(kb.owner)) if int(kb.owner) != 0 else null
		var c: Dictionary
		if owner is Fighter and owner != f and foes(owner, f):
			c = _by(owner)    # a rocket or grenade a fighter fired
		else:
			var id := String(kb.id)
			var nm := String(BOOM_NAME.get(id, "💥 " + String(Catalog.toy(id).get("name", "Boom"))))
			if bool(kb.wired):
				nm = "🔌 " + ("Minefield" if id == "landmine" else nm.split(" ", false, 1)[-1])
			c = {"key": "b:%s:%s" % [id, "w" if kb.wired else ""], "txt": nm, "trap": bool(kb.wired) or id in TRAP_BOOMS and int(kb.owner) == 0, "killer": null}
		c.boom = String(kb.id)
		c.n = int(kb.n)
		return c
	match w.in_liquid(f.center() + Vector2(0, f.half_size().y * 0.6)):
		"lava":
			return {"key": "lava", "txt": "🌋 Lava", "trap": true, "killer": null}
		"acid":
			return {"key": "acid", "txt": "🧪 Acid", "trap": true, "killer": null}
	if f.acid > 0.0:
		return {"key": "acid", "txt": "🧪 Acid", "trap": true, "killer": null}
	if f.burning > 0.0:
		var zone := false
		for z in w.fires:
			if f.center().distance_to(z.p) < float(z.r) + 30.0:
				zone = true
		return {"key": "fire", "txt": "🔥 Fire", "trap": zone, "killer": null}
	return {"key": "bonk", "txt": "💫 Bonk", "trap": false, "killer": null}


## On different sides? (Fighter.enemy_of says no once `b` is knocked out.)
static func foes(a: Fighter, b: Fighter) -> bool:
	return a.team != b.team or (a.team == "wild" and a.type != b.type)


static func _by(k: Fighter) -> Dictionary:
	return {"key": "f:" + k.type, "txt": "%s %s" % [icon(k.type), k.display_name()], "trap": false, "killer": k}


static func icon(type: String) -> String:
	return String(ICON.get(type, "⚔️"))


## The 🏆 card's line for the most knock-outs: "🦖 Red T-Rex".
static func who_text(type: String, team: String) -> String:
	var tn := String(Catalog.TEAMS.get(team, {"name": team}).name)
	return "%s %s %s" % [icon(type), tn, String(Catalog.fighter(type).get("name", type))]
