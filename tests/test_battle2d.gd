extends TestBase
## ⚔️ 2D fights as a game: ⏮ Rematch (the playground exactly as it was, twice
## in a row, and a tidy undo list), the team tug-of-war bar, the KO feed
## (trap KOs too), the 🏆 winner card's numbers, every ⚡ Play Idea in every
## kind of world, each world's 📋 Play Checklist (all 36 things, done for
## real) and its stickers, and the bar, feed and card for a friend over Wi-Fi.
## godot --headless --path . -- --test=battle2d

var g: Game
var w: World
var bh: Battle2DHud
var seen: Array = []      # [name, args] of the fight's effect events


## (frames() waits physics steps here: the playground's clock)
func _init() -> void:
	frames_are_steps = true


func _ready() -> void:
	seed(5)
	await get_tree().process_frame
	g = Game.new()
	add_child(g)
	g.begin({"world": "canvas", "mode": "solo"})
	w = g.world
	bh = g.hud.battle
	w.fx.connect(_saw)
	check(bh != null and g.checklist != null, "the 2D playground has the fight widgets and the Play Checklist")
	await _rematch()
	await _feed_and_card()
	await _ideas()
	await _checklist()
	g.queue_free()
	await frames(4)
	await _wifi()
	finish()


func _saw(name: String, a: Dictionary) -> void:
	if name in ["fight_start", "ko_feed", "fight_over", "fight_reset", "rematch", "victory"]:
		seen.append([name, a])


## The args of every `name` event seen.
func saw(name: String) -> Array:
	var out: Array = []
	for e in seen:
		if e[0] == name:
			out.append(e[1])
	return out


func fresh(wid := "canvas") -> void:
	if w.world_id != wid:
		w.load_world(wid, false)
	w._clear_all()
	w.clear_placed()
	w._undo.clear()
	w.battle_on = false
	w.last_winner = ""
	bh.hide_card()
	bh.clear_feed()
	seen.clear()
	await frames(3)


func toy(id: String) -> Toy:
	for t in w.toys():
		if t.id == id:
			return t
	return null


func fighter(type: String, team := "") -> Fighter:
	for f in w.fighters():
		if f.type == type and (team == "" or f.team == team) and f.alive():
			return f
	return null


## The playground in a nutshell: every thing's kind and place, and the links.
func sig() -> Dictionary:
	var out := {}
	for t in w.all_things():
		var p: Vector2
		var what := ""
		if t is Fighter:
			p = (t as Fighter).center()
			what = "F:%s:%s" % [t.type, t.team]
		elif t is Wiggly:
			p = (t as Wiggly).com
			what = "W:" + String(t.kind)
		else:
			p = (t as Node2D).global_position
			what = "T:" + String(t.id)
		out[t.uid] = [what, p]
	var ls: Array = []
	for l in w.links:
		if not l.broken:
			ls.append("%s:%d:%d" % [l.kind, l.uid_a, l.uid_b])
	ls.sort()
	out["links"] = ls
	return out


## "" if the two nutshells are the same (things within `tol` px), else what isn't.
func differ(a: Dictionary, b: Dictionary, tol := 4.0) -> String:
	if a.size() != b.size():
		return "%d things vs %d" % [a.size() - 1, b.size() - 1]
	for k in a:
		if not b.has(k):
			return "%s is missing" % str(a[k][0] if k is int else k)
		if k is String:
			if str(a[k]) != str(b[k]):
				return "the links differ (%d vs %d)" % [(a[k] as Array).size(), (b[k] as Array).size()]
		elif a[k][0] != b[k][0]:
			return "%s became %s" % [a[k][0], b[k][0]]
		elif (a[k][1] as Vector2).distance_to(b[k][1]) > tol:
			return "%s moved %.0f px" % [a[k][0], (a[k][1] as Vector2).distance_to(b[k][1])]
	return ""


func wires() -> int:
	var n := 0
	for l in w.links:
		if l.kind == "wire" and not l.broken:
			n += 1
	return n


## A red soldier, two blue knights by a wired 🔌 Minefield (that knocks them
## out) and another blue knight further off. Everyone stays at their post.
func setup_fight() -> void:
	g.send({"cmd": "spawn", "id": "f:soldier", "x": -700.0, "y": 200.0, "team": "red", "pers": "defend"})
	g.send({"cmd": "spawn", "id": "build:trap_minefield", "x": 300.0, "y": 300.0})
	g.send({"cmd": "spawn", "id": "f:knight", "x": 520.0, "y": 220.0, "team": "blue", "pers": "defend"})
	g.send({"cmd": "spawn", "id": "f:knight", "x": 565.0, "y": 220.0, "team": "blue", "pers": "defend"})
	g.send({"cmd": "spawn", "id": "f:knight", "x": 1100.0, "y": 220.0, "team": "blue", "pers": "defend"})
	g.send({"cmd": "spawn", "id": "wood_block", "x": -150.0, "y": 260.0})
	await frames(180)
	for f in w.fighters():
		if f.type == "knight" and f.center().x < 800.0:
			f.hp = 5.0     # (one boom is enough)


func last_mine() -> Toy:
	var best: Toy = null
	for t in w.toys():
		if t.id == "landmine" and (best == null or t.global_position.x > best.global_position.x):
			best = t
	return best


# ---------------------------------------------------------------- ⏮ Rematch
func _rematch() -> void:
	print("⏮ Rematch")
	await fresh()
	await setup_fight()
	var before := sig()
	check(wires() == 3 and w.fighters().size() == 4, "set up: 4 fighters and a Minefield with 3 wires (%d, %d)" % [w.fighters().size(), wires()])
	check(not WorldBattle.can_rematch(w) and not g.hud.top_buttons.rematch.visible, "no ⏮ Rematch before there's been a fight")
	var u0 := w._undo.size()
	g.send({"cmd": "fight", "on": true})
	await frames(2)
	check(w.fight_on and WorldBattle.can_rematch(w), "⚔️ starts a fight, and remembers the playground for ⏮ Rematch")
	check(w._undo.size() == u0, "(which isn't put on the undo list)")
	await frames(40)
	check(g.hud.top_buttons.rematch.visible, "the top bar's ⏮ shows up")
	# the fight changes everything: the Minefield goes off, more things come along
	g.send({"cmd": "use", "uid": last_mine().uid})
	g.send({"cmd": "spawn", "id": "beach_ball", "x": 0.0, "y": 0.0})
	g.send({"cmd": "spawn", "id": "f:viking", "x": -400.0, "y": 150.0, "team": "red", "pers": "defend"})
	await frames(150)
	var during := sig()
	check(differ(before, during) != "", "the fight changed the playground (%s)" % differ(before, during))
	var u1 := w._undo.size()
	check(u1 > u0, "things done during the fight went on the undo list (%d → %d)" % [u0, u1])
	g.send({"cmd": "rematch"})
	await frames(3)
	var d1 := differ(before, sig())
	check(d1 == "", "⏮ Rematch puts every fighter, toy and wire back where it was (%s)" % ("same" if d1 == "" else d1))
	check(not w.battle_on and not w.fight_on, "and waits for ⚔️ (fighting is off)")
	check(w._undo.size() == u0 + 1, "the undo list keeps what came before, plus one step for the battlefield, not every step of the fight (%d → %d)" % [u0, w._undo.size()])
	check(saw("rematch").size() == 1, "a ⏮ Rematch effect plays")
	# ↶ Undo brings the battlefield back
	g.send({"cmd": "undo"})
	await frames(3)
	check(toy("beach_ball") != null and fighter("viking") != null and wires() < 3, "↶ Undo brings the battlefield back (the ball, the viking, the Minefield gone off)")
	g.send({"cmd": "rematch"})
	await frames(3)
	var d2 := differ(before, sig())
	check(d2 == "" and w._undo.size() == u0 + 1, "and ⏮ again goes back to the start, the list still tidy (%s, %d)" % ["same" if d2 == "" else d2, w._undo.size()])
	# the second fight, and its rematch
	g.send({"cmd": "fight", "on": true})
	await frames(30)
	var u2 := w._undo.size()
	check(w.fight_on, "⚔️ again: the rematch starts")
	g.send({"cmd": "use", "uid": last_mine().uid})
	for f in w.fighters():
		if f.team == "blue" and f.alive():
			f.hurt(99999.0, Vector2(0, -200), fighter("soldier", "red"))
	await frames(150)
	check(not w.fight_on and saw("fight_over").size() >= 1, "the rematch is fought and won")
	g.send({"cmd": "rematch"})
	await frames(3)
	var d3 := differ(before, sig())
	check(d3 == "" and wires() == 3, "⏮ Rematch a second time: everything exactly as it was again (%s)" % ("same" if d3 == "" else d3))
	check(w._undo.size() == u2 + 1, "(and one more undo step: %d → %d)" % [u2, w._undo.size()])
	g.send({"cmd": "fight", "on": true})
	await frames(20)
	g.send({"cmd": "rematch"})
	await frames(3)
	var d4 := differ(before, sig())
	check(d4 == "", "⏮ straight after ⚔️ works too (%s)" % ("same" if d4 == "" else d4))
	# a new world forgets it
	w.load_world("meadow")
	await frames(3)
	check(w.rematch.is_empty() and not WorldBattle.can_rematch(w), "a new world forgets the ⏮ picture")


# ---------------------------------------------------- the bar, feed and card
func _feed_and_card() -> void:
	print("📊 Tug-of-war bar, KO feed and 🏆 winner card")
	await fresh()
	await setup_fight()
	var soldier := fighter("soldier", "red")
	g.send({"cmd": "fight", "on": true})
	await frames(60)
	var shares := bh._share.duplicate()
	var total := 0.0
	for k in shares:
		total += float(shares[k])
	check(bh.tug.visible and shares.has("red") and shares.has("blue") and absf(total - 1.0) < 0.01,
		"⚔️ on: the tug-of-war bar shows both teams' strength (%s)" % str(shares))
	var st := Battle2DHud.strength(w)
	var want := float(st.red[1]) / (float(st.red[1]) + float(st.blue[1]))
	check(absf(float(shares.get("red", 0.0)) - want) < 0.03, "each colour's share is its team's health (red %.2f of %.2f)" % [float(shares.get("red", 0.0)), want])
	check(g.hud.toasts.position.y > 100.0, "toasts move down out of the bar's way")
	var t0 := Time.get_ticks_usec()
	for i in 100:
		Battle2DHud.strength(w)
	check(Time.get_ticks_usec() - t0 < 200000, "(working the bar out is quick: %d µs a look)" % ((Time.get_ticks_usec() - t0) / 100))
	var booms0 := w.booms
	g.send({"cmd": "use", "uid": last_mine().uid})
	await frames(90)
	var feed := saw("ko_feed")
	var mf := feed.filter(func(a): return String(a.txt).contains("Minefield"))
	check(mf.size() == 2 and bool(mf[0].trap), "the Minefield's two knock-outs are 🔌 trap KOs (%s)" % str(feed))
	var line: Dictionary = bh._lines[0] if not bh._lines.is_empty() else {}
	check(not line.is_empty() and (line.l as Label).text == "🔌 Minefield ×2!", "the feed says it once: %s" % ((line.l as Label).text if not line.is_empty() else "(nothing)"))
	check(float(bh._share.get("red", 0.0)) > float(shares.get("red", 1.0)) + 0.01, "the bar tips toward red (%s → %s)" % [str(shares), str(bh._share)])
	var k3 := fighter("knight", "blue")
	k3.hurt(99999.0, Vector2(300, -200), soldier)
	await frames(3)
	check(bh._lines.size() == 2 and (bh._lines[1].l as Label).text == "💂 Soldier KO!", "a fighter's knock-out has its own line: %s" % ((bh._lines.back().l as Label).text if not bh._lines.is_empty() else ""))
	check(await wait_steps_for(func(): return not saw("fight_over").is_empty(), 2.0), "one team left: the fight's over")
	var info: Dictionary = saw("fight_over")[0] if not saw("fight_over").is_empty() else {}
	var mvp: Dictionary = info.get("mvp", {})
	check(String(info.get("win", "")) == "red" and int(info.get("kos", 0)) == 3 and int(info.get("trap", 0)) == 2,
		"the numbers: red wins, 3 knock-outs, 2 by traps (%s)" % str(info))
	check(int(info.get("booms", 0)) == w.booms - booms0 and int(info.get("booms", 0)) >= 1, "the booms are counted (%d)" % int(info.get("booms", 0)))
	check(String(mvp.get("type", "")) == "soldier" and String(mvp.get("team", "")) == "red" and int(mvp.get("kos", 0)) == 1, "MVP: the red soldier (%s)" % str(mvp))
	var teams: Array = info.get("teams", [])
	var ok_teams := teams.size() == 2 and int(teams[0].brought) == 1 and int(teams[0].left) == 1 and int(teams[0].kos) == 1 \
		and int(teams[1].brought) == 3 and int(teams[1].left) == 0
	check(ok_teams, "each team: who came, who's left, its knock-outs (%s)" % str(teams))
	check(int(info.get("secs", -1)) >= 1 and bool(info.get("rm", false)), "the fight's time (%d s), and there's a ⏮ Rematch" % int(info.get("secs", -1)))
	check(await wait_steps_for(func(): return bh.card.visible, 2.0), "the 🏆 winner card comes up")
	var txt := texts(bh.card)
	check(txt.contains("Red Team wins") and txt.contains("MVP") and txt.contains("Red Soldier") and txt.contains("Trap KOs") and txt.contains("Keep Playing"),
		"it says who won, the MVP, the trap KOs and Keep Playing")
	var rb := bh.card.find_child("Rematch", true, false) as Button
	check(rb != null, "and has a big ⏮ Rematch button")
	if rb:
		rb.pressed.emit()
		await frames(3)
		check(not bh.card.visible and w.fighters().size() == 4 and wires() == 3 and fighter("knight", "blue") != null,
			"⏮ on the card: the card goes and everyone's back for another go")
	# Keep Playing just closes it; a fight against wild beasts, and nobody left
	await fresh()
	var r := w.spawn_fighter("soldier", Vector2(-300, 200), "red", "defend")
	var rex := w.spawn_fighter("trex", Vector2(300, 150), "wild", "defend")
	w.battle_on = true
	check(await wait_steps_for(func(): return w.fight_on, 1.5), "a team against a wild T-Rex is a fight too")
	rex.hurt(999999.0, Vector2(0, -100), r)
	check(await wait_steps_for(func(): return bh.card.visible, 3.0) and texts(bh.card).contains("Red Team wins"), "red beats the T-Rex: the card says so")
	(bh.card.find_child("Keep", true, false) as Button).pressed.emit()
	check(not bh.card.visible, "▶ Keep Playing closes the card")
	await fresh()
	var a := w.spawn_fighter("soldier", Vector2(-100, 200), "red", "defend")
	var b2 := w.spawn_fighter("soldier", Vector2(100, 200), "blue", "defend")
	w.battle_on = true
	await wait_steps_for(func(): return w.fight_on, 1.5)
	seen.clear()
	a.hurt(99999.0, Vector2(0, -100), null)
	b2.hurt(99999.0, Vector2(0, -100), null)
	check(await wait_steps_for(func(): return not saw("fight_over").is_empty(), 2.0) and String(saw("fight_over")[0].win) == "", "both knocked out at once: a draw")
	check(await wait_steps_for(func(): return bh.card.visible, 2.0) and texts(bh.card).contains("Nobody"), "the card says nobody's left standing")
	await fresh()
	check(not bh.card.visible and bh._lines.is_empty(), "emptying the playground clears the card and the feed")


# -------------------------------------------------------------- ⚡ Play Ideas
## What's wrong with the Play Idea just loaded ("" if nothing).
func idea_trouble(d: Dictionary) -> String:
	if w.things.is_empty():
		return "empty"
	if d.get("fight", false) and w.battle_on:
		return "already fighting"
	var floor_y := float(Scenarios.STAGES[w.world_id][2])
	for f in w.fighters():
		if not f.alive() and d.get("fight", false):
			return "a %s got knocked out" % f.type     # (a fight waits for ⚔️; a show may start at once)
		if w.in_liquid(f.center()) in ["lava", "acid"]:
			return "a %s is in the %s" % [f.type, w.in_liquid(f.center())]
		if f.center().y > floor_y + 250.0:
			return "a %s fell" % f.type
	for t in w.toys():
		if w.in_liquid(t.global_position) in ["lava", "acid"] or t.extra.has("melt_how"):
			return "a %s is melting" % t.id
		if t.global_position.y > floor_y + 250.0 and not t.freeze:
			return "a %s fell (%.0f)" % [t.id, t.global_position.y]
		if (t as RigidBody2D).linear_velocity.length() > 4000.0:
			return "a %s was flung" % t.id
	return ""


func _ideas() -> void:
	print("⚡ Play Ideas")
	check(Scenarios.IDEAS.size() >= 15, "%d Play Ideas" % Scenarios.IDEAS.size())
	var ids := {}
	for d in Scenarios.IDEAS:
		ids[d.id] = true
		if String(d.emoji) == "" or String(d.name) == "" or String(d.desc).length() > 80:
			check(false, "idea %s has an emoji, a name and a short line" % d.id)
	check(ids.size() == Scenarios.IDEAS.size() and not ids.has("ui") and not ids.has("battle"), "each idea once; the screenshot-only scenes aren't ideas")
	# every idea in the worlds with the trickiest stages
	for wid in ["volcano", "clouds", "frosty", "dino"]:
		await fresh(wid)
		var bad: Array = []
		var big: Array = []
		for d in Scenarios.IDEAS:
			if not Scenarios.fits(wid, String(d.id)):
				big.append(d.id)
				var n := w.things.size()
				g.send({"cmd": "idea", "id": d.id})
				await frames(2)
				if w.things.size() != n:
					bad.append("%s loaded but doesn't fit" % d.id)
				continue
			g.send({"cmd": "idea", "id": d.id})
			await frames(90)
			var why := idea_trouble(d)
			if why != "":
				bad.append("%s: %s" % [d.id, why])
		check(bad.is_empty() and Scenarios.IDEAS.size() - big.size() >= 6,
			"every Play Idea that fits sets up right in %s %s (too big there: %s)" % [wid, str(bad), ", ".join(big)])
	# the biggest ones everywhere else
	var bad2: Array = []
	for wid in ["meadow", "toyroom", "candy", "lagoon", "moon", "battle", "factory", "canvas"]:
		await fresh(wid)
		for id in ["army", "zoo", "showcase", "builds", "trap_builds", "dinos", "combos"]:
			if not Scenarios.fits(wid, id):
				continue
			g.send({"cmd": "idea", "id": id})
			await frames(90)
			var why := idea_trouble(Scenarios.idea_def(id))
			if why != "":
				bad2.append("%s/%s: %s" % [wid, id, why])
	check(bad2.is_empty(), "the biggest ideas fit every other world too %s" % str(bad2))
	# one step of ↶ Undo brings your playground back
	await fresh("canvas")
	g.send({"cmd": "spawn", "id": "beach_ball", "x": 0.0, "y": 100.0})
	g.send({"cmd": "spawn", "id": "w:bloop", "x": 200.0, "y": 100.0})
	await frames(5)
	var n0 := w.things.size()
	g.send({"cmd": "idea", "id": "dinos"})
	await frames(5)
	check(w.things.size() != n0 and fighter("trex") != null, "🦖 Dino Attack loads")
	g.send({"cmd": "undo"})
	await frames(5)
	check(w.things.size() == n0 and toy("beach_ball") != null, "↶ Undo brings back what was there")
	g.send({"cmd": "idea", "id": "nope_not_one"})
	await frames(2)
	check(w.things.size() == n0, "a made-up idea does nothing")
	# a fight idea is a real fight: ⚔️ then ⏮
	g.send({"cmd": "idea", "id": "army"})
	await frames(60)
	var army := sig()
	g.send({"cmd": "fight", "on": true})
	await frames(4)
	check(w.fight_on and WorldBattle.can_rematch(w), "⚔️ Army Clash: the fight starts")
	await frames(120)
	check(bh.tug.visible, "with the tug-of-war bar")
	g.send({"cmd": "rematch"})
	await frames(3)
	check(differ(army, sig()) == "", "⏮ puts the armies back (%s)" % differ(army, sig()))
	# the ⚡ pop-up
	var ib := g.hud.drawers.toybox.find_child("Ideas", true, false) as Button
	check(ib != null, "the Toy Box has a ⚡ Play Ideas button")
	if ib:
		ib.pressed.emit()
	await frames(2)
	check(g.hud.has_modal() and g.hud.modal.has_meta("ideas"), "it opens the ⚡ Play Ideas pop-up")
	var cards: Array = g.hud.modal.find_children("Idea_*", "Button", true, false) if g.hud.has_modal() else []
	check(cards.size() == Scenarios.IDEAS.size(), "a card for each idea (%d)" % cards.size())
	var bc: Button = g.hud.modal.find_child("Idea_booms", true, false) as Button if g.hud.has_modal() else null
	if bc:
		bc.pressed.emit()
	await frames(3)
	check(not g.hud.has_modal() and toy("confetti") != null, "picking 💥 Boom Row closes it and sets the bombs out")


# --------------------------------------------------------- 📋 the checklist
## Puts the fighters (and the world's beasts) against red, then knocks out
## everyone who isn't red: red wins.
func red_wins() -> void:
	var sp: Array = w.spawn_points
	var r := w.spawn_fighter("soldier", (sp[0] as Vector2) + Vector2(0, -40), "red", "defend")
	w.spawn_fighter("soldier", (sp[sp.size() - 1] as Vector2) + Vector2(40, -40), "blue", "defend")
	w.battle_on = true
	await wait_steps_for(func(): return w.fight_on, 1.5)
	for f in w.fighters():
		if f.alive() and f.team != "red":
			f.hurt(999999.0, Vector2(0, -100), r)


func done(id: String, sec := 3.0) -> bool:
	var wid := w.world_id
	return await wait_steps_for(func(): return Checklist.is_done(wid, id), sec)


func soldier_at(p: Vector2, hp := 100.0, pers := "defend") -> Fighter:
	var f := w.spawn_fighter("soldier", p, "red", pers)
	f.hp = hp
	return f


func _checklist() -> void:
	print("📋 Play Checklist")
	Settings.counters.erase("checks")
	Settings.counters.erase("chk_shut")
	for s in Checklist.stickers():
		Settings.stickers.erase(s.id)
	check(Checklist.LIST.size() == 12 and Checklist.stickers().size() == 12, "a checklist and a sticker for each of the 12 worlds")
	var three := true
	for wid in Checklist.LIST:
		three = three and (Checklist.LIST[wid] as Array).size() == 3
	check(three, "three things in each")
	check(StickerBook.all().size() == Catalog.STICKERS.size() + 12 + StickerBook.extra().size() and StickerBook.find("chk_moon").name == "Moon Star", "the Sticker Book has them")
	var res := {}
	for wid in ["meadow", "toyroom", "candy", "frosty", "lagoon", "moon", "clouds", "battle", "factory", "volcano", "dino", "canvas"]:
		g.send({"cmd": "world", "id": wid})
		await frames(30)
		w._undo.clear()
		var r: Array = []
		match wid:
			"meadow":
				w.spawn_wiggly("gummy", Vector2(680, 150))
				r.append(["pond", await done("pond")])
				var pad := toy("spring_pad")
				w.spawn_toy("bouncy_ball", pad.global_position + Vector2(0, -160))
				r.append(["spring", await done("spring")])
				await red_wins()
				r.append(["win", await done("win")])
			"toyroom":
				g.send({"cmd": "use", "uid": toy("go_kart").uid})
				r.append(["kart", await done("kart")])
				soldier_at(Vector2(-80, -520))
				r.append(["shelf", await done("shelf")])
				var reds: Array = []
				for i in 5:
					reds.append(w.spawn_fighter("soldier", Vector2(-1100 + i * 50, 200), "red", "defend"))
					w.spawn_fighter("soldier", Vector2(1100 - i * 50, 200), "blue", "defend")
				await wait_steps_for(func(): return w.fight_on, 1.5)
				for f in w.fighters():
					if f.team == "blue":
						f.hurt(999999.0, Vector2(0, -100), reds[0])
				r.append(["big", await done("big")])
			"candy":
				var bl: Wiggly = null
				for wg in w.wigglies():
					if wg.kind == "bloop":
						bl = wg
				soldier_at(bl.com + Vector2(0, -280))
				r.append(["bloop", await done("bloop")])
				soldier_at(Vector2(420, -330))
				r.append(["gumdrop", await done("gumdrop")])
				await red_wins()
				r.append(["win", await done("win")])
			"frosty":
				var fr: Wiggly = null
				for wg in w.wigglies():
					if wg.kind == "frosty":
						fr = wg
				soldier_at(fr.com + Vector2(70, -30))
				g.send({"cmd": "use", "uid": fr.uid})
				r.append(["freeze", await done("freeze")])
				var truck := Builders.ride(w, "monster_truck", Vector2(640, 150))   # (dropped in, so it lands on its wheels)
				var ice := soldier_at(Vector2(960, 240))
				await frames(60)
				ice.set_frozen(20.0)
				g.send({"cmd": "use", "uid": truck.uid})
				r.append(["smash", await done("smash", 6.0)])
				w.remove(truck.uid, false)     # (out of the go-kart's way)
				var kart := Builders.ride(w, "go_kart", Vector2(-200, -40))
				g.send({"cmd": "use", "uid": kart.uid})
				r.append(["jump", await done("jump", 6.0)])
			"lagoon":
				soldier_at(Vector2(1350, 150))
				r.append(["island", await done("island")])
				soldier_at(Vector2(700, 450))
				r.append(["sea", await done("sea")])
				await red_wins()
				r.append(["win", await done("win")])
			"moon":
				g.send({"cmd": "use", "uid": toy("firework").uid})
				r.append(["firework", await done("firework", 6.0)])
				var sau := toy("saucer")
				soldier_at(Vector2(sau.global_position.x, 200))
				await frames(30)
				g.send({"cmd": "use", "uid": sau.uid})
				r.append(["beam", await done("beam")])
				var up := soldier_at(Vector2(600, 150))
				await frames(30)
				up.shove(Vector2(0, -2600))
				r.append(["space", await done("space", 5.0)])
			"clouds":
				w.spawn_toy("balloon", Vector2(860, 120))
				var m := w.spawn_toy("landmine", Vector2(900, 190))
				g.send({"cmd": "use", "uid": m.uid})
				r.append(["balloon", await done("balloon", 2.0)])
				soldier_at(Vector2(-240, -40))
				r.append(["bridge", await done("bridge")])
				soldier_at(Vector2(1350, 0))
				r.append(["fall", await done("fall")])
			"battle":
				var b0 := fighter("soldier", "blue")
				b0.hp = 5.0
				var lm := w.spawn_toy("landmine", b0.center() + Vector2(-60, 20))
				await frames(20)
				g.send({"cmd": "use", "uid": lm.uid})
				r.append(["trap", await done("trap")])
				fighter("sniper", "blue").hurt(999999.0, Vector2(0, -100), fighter("archer", "red"))
				r.append(["sniper", await done("sniper")])
				g.send({"cmd": "fight", "on": true})
				await wait_steps_for(func(): return w.fight_on, 1.5)
				var rr := fighter("soldier", "red")
				for f in w.fighters():
					if f.alive() and f.team != "red":
						f.hurt(999999.0, Vector2(0, -100), rr)
				r.append(["win", await done("win")])
			"factory":
				g.send({"cmd": "use", "uid": toy("barrel").uid})
				r.append(["barrel", await done("barrel")])
				soldier_at(Vector2(0, -220))
				r.append(["catwalk", await done("catwalk")])
				soldier_at(Vector2(-600, 120), 5.0, "")
				r.append(["acid", await done("acid", 6.0)])
			"volcano":
				soldier_at(Vector2(-600, 150), 5.0, "")
				r.append(["lava", await done("lava", 6.0)])
				var vic := soldier_at(Vector2(220, 200), 5.0)
				await frames(40)
				var met := w.spawn_toy("meteor", vic.center() + Vector2(0, -140), 0.0, 1.0, Combat.PROJ.meteor)
				met.extra.proj = "bomb"
				met.extra.meteor = true
				met.extra.life = 8.0
				met.linear_velocity = Vector2(0, 700)
				r.append(["meteor", await done("meteor")])
				await red_wins()
				r.append(["win", await done("win")])
			"dino":
				var pt := fighter("ptero")
				var snack := soldier_at(pt.center() + Vector2(0, 60))
				FighterAI.snatch(pt, snack)
				r.append(["snatch", await done("snatch", 1.0)])
				var poke := soldier_at(Vector2(-500, 200))
				fighter("brachio").hurt(5.0, Vector2.ZERO, poke)
				r.append(["angry", await done("angry", 1.0)])
				fighter("trex").hurt(999999.0, Vector2(0, -100), poke)
				r.append(["trex", await done("trex")])
			"canvas":
				for i in 3:
					g.send({"cmd": "platform", "x0": -900.0 + i * 500.0, "y0": 0.0, "x1": -700.0 + i * 500.0, "y1": 20.0})
				r.append(["build", await done("build", 1.0)])
				for x in [-80.0, 75.0, 130.0]:
					soldier_at(Vector2(x, 220), 5.0)
				await frames(60)
				var cm := w.spawn_toy("landmine", Vector2(0, 280))
				g.send({"cmd": "use", "uid": cm.uid})
				r.append(["combo", await done("combo")])
				g.send({"cmd": "idea", "id": "booms"})
				r.append(["idea", await done("idea", 1.0)])
		var missed: Array = []
		for e in r:
			if not e[1]:
				missed.append(e[0])
		var stk := Settings.stickers.has("chk_" + wid)
		res[wid] = missed.is_empty() and stk
		check(missed.is_empty() and r.size() == 3, "%s: all 3 things on the checklist tick by themselves %s" % [wid, "" if missed.is_empty() else "(not: %s)" % ", ".join(missed)])
		check(stk, "%s: its sticker (%s)" % [wid, String(Checklist.STAR[wid])])
		if wid == "meadow":
			await frames(8)
			check(texts(bh.chk).contains("3/3") and texts(bh.chk).contains("All done"), "the card shows them ticked: %s" % texts(bh.chk).replace("\n", " | "))
			var got: Array = []
			Settings.sticker_earned.connect(func(id: String): got.append(id))
			Settings.stickers.erase("chk_meadow")
			Settings.award("chk_meadow")
			g.hud._sticker_queue.clear()
			g.hud._sticker_on = false
			g.hud.show_sticker("chk_meadow")
			await frames(2)
			var pops: Array = g.hud.root.find_children("StickerPop*", "", true, false).filter(func(n): return texts(n).contains("Meadow Star"))
			# (other stickers can turn up meanwhile: a Wiggly bounced sky-high is ☁️ "sky")
			check(got.count("chk_meadow") == 1 and not pops.is_empty(), "the Meadow Star sticker pops up")
			var counted: Array = StickerBook.progress("chk_toyroom")
			check(counted == [0, 3], "the Sticker Book counts a world's checklist (%s)" % str(counted))
	# the card folds up, and stays folded (saved)
	(bh._chk_head as Button).pressed.emit()
	await frames(2)
	check(Checklist.folded() and not bh._chk_body.visible, "the 📋 card folds up (and remembers)")
	(bh._chk_head as Button).pressed.emit()
	g.hud.toggle_drawer("toybox", true)
	await frames(2)
	check(not bh.chk.visible, "it gets out of the Toy Box's way")
	g.hud.toggle_drawer("toybox", false)
	await frames(2)
	check(bh.chk.visible, "and comes back")


# ----------------------------------------------------------------- 📡 Wi-Fi
func _wifi() -> void:
	print("📡 Over Wi-Fi")
	var host := Game.new()
	add_child(host)
	host.begin({"world": "canvas", "mode": "host"})
	w = host.world
	bh = host.hud.battle
	w._clear_all()
	w.clear_placed()
	w.battle_on = false
	w.allow_world_actions = false
	var hs := host.send
	g = host
	await setup_fight()
	var friend := Game.new()
	add_child(friend)
	friend.begin({"world": "meadow", "mode": "client", "ip": "127.0.0.1"})
	var fb: Battle2DHud = friend.hud.battle
	if not await wait_real_for(func(): return friend.net.connected and friend.world.fighters().size() == 4, 6.0):
		check(false, "a friend joins (couldn't connect: is another test using the port?)")
		return
	check(friend.checklist == null and not fb.chk.visible, "a friend's copy has no Play Checklist of its own")
	hs.call({"cmd": "fight", "on": true})
	check(await wait_real_for(func(): return fb.tug.visible and fb._share.has("red") and fb._share.has("blue"), 3.0), "the friend sees the tug-of-war bar")
	check(await wait_real_for(func(): return friend.world.rematch_ready, 2.0), "and hears there's a ⏮ Rematch")
	check(not friend.hud.top_buttons.rematch.visible, "but can't press it while the host doesn't let friends change things")
	hs.call({"cmd": "use", "uid": last_mine().uid})
	check(await wait_real_for(func(): return fb._lines.size() >= 1 and (fb._lines[0].l as Label).text.contains("Minefield"), 3.0),
		"the friend's KO feed shows the Minefield's knock-outs: %s" % ((fb._lines[0].l as Label).text if not fb._lines.is_empty() else "(nothing)"))
	fighter("knight", "blue").hurt(99999.0, Vector2(0, -100), fighter("soldier", "red"))
	check(await wait_real_for(func(): return fb.card.visible, 4.0), "the friend gets the 🏆 winner card")
	var txt := texts(fb.card)
	check(txt.contains("Red Team wins") and txt.contains("MVP") and txt.contains("Trap KOs"), "with the same numbers")
	check(fb.card.find_child("Rematch", true, false) == null, "(no ⏮ on a friend's card while changes are locked)")
	var n0 := w.fighters().filter(func(f): return f.alive()).size()
	friend.send({"cmd": "rematch"})
	friend.send({"cmd": "idea", "id": "zoo"})
	await wait_real_for(func(): return false, 0.6)
	check(w.fighters().filter(func(f): return f.alive()).size() == n0 and toy("landmine") == null, "a locked friend's ⏮ and ⚡ are ignored")
	w.allow_world_actions = true
	check(await wait_real_for(func(): return friend.hud.top_buttons.rematch.visible, 3.0), "let friends change things: the friend's ⏮ shows")
	friend.send({"cmd": "rematch"})
	check(await wait_real_for(func(): return wires() == 3 and w.fighters().size() == 4 and not fb.card.visible, 3.0), "the friend's ⏮ Rematch puts the host's playground back")
	friend.send({"cmd": "idea", "id": "dinos"})
	check(await wait_real_for(func(): return fighter("trex") != null and friend.world.fighters().size() == w.fighters().size(), 3.0), "and a friend can load a ⚡ Play Idea")
	check(not NetHost.cmd_ok({"cmd": "idea", "id": "made_up"}) and NetHost.cmd_ok({"cmd": "idea", "id": "army"}) and NetHost.cmd_ok({"cmd": "rematch"}),
		"(the host only takes real Play Ideas)")
	friend.queue_free()
	await wait_real_for(func(): return false, 0.3)
	host.queue_free()
	await wait_real_for(func(): return false, 0.3)
