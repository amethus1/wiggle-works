extends TestBase
## 🧩 Contraption Challenges (Challenges, ChallengesUI): every challenge is
## solved by its scripted solution (tray parts put down with the same
## commands a player's clicks send) and isn't by doing nothing; the puzzle's
## own 🔒 things can't be touched; the tray's counts; ⭐ stars, saved
## progress, unlocking and the stickers; the panel, the cards and the title
## screen's picker; and over Wi-Fi a friend helps with the same tray.
## (CH=hoop,lava only solves those.)

## Each challenge's solution: spawn (id at p, turned to rot), move (part
## what: [part, which of its things], to p), link (kind, a to b: a tag or a
## part number), nail, kit (a gadget's pill).
const SOL := {
	"hoop": [{"do": "spawn", "id": "spring_pad", "p": Vector2(-300, 285)}],
	"portal": [{"do": "spawn", "id": "portal", "p": Vector2(-456, 250)}, {"do": "move", "what": [0, 1], "p": Vector2(-100, -490)}],
	"beam": [{"do": "spawn", "id": "saucer", "p": Vector2(-500, -230)}, {"do": "spawn", "id": "battery", "p": Vector2(-650, 270)},
		{"do": "link", "kind": "wire", "a": 1, "b": 0}],
	"splash": [{"do": "spawn", "id": "piston", "p": Vector2(340, 185)}, {"do": "spawn", "id": "battery", "p": Vector2(250, 170)},
		{"do": "link", "kind": "wire", "a": 1, "b": 0}],
	"lava": [{"do": "spawn", "id": "plank", "p": Vector2(-345, 190)}, {"do": "spawn", "id": "plank", "p": Vector2(-195, 190)}],
	"shrink": [{"do": "spawn", "id": "size_gate", "p": Vector2(100, 260)}, {"do": "kit", "what": 0, "kind": "mode", "id": "shrink"}],
	"zap": [{"do": "spawn", "id": "metal_beam", "p": Vector2(-620, 280)}, {"do": "spawn", "id": "metal_beam", "p": Vector2(-470, 280)},
		{"do": "spawn", "id": "metal_beam", "p": Vector2(-320, 280)}, {"do": "spawn", "id": "metal_beam", "p": Vector2(-170, 280)},
		{"do": "spawn", "id": "metal_beam", "p": Vector2(-20, 280)}, {"do": "spawn", "id": "metal_beam", "p": Vector2(130, 280)}],
	"bells": [{"do": "spawn", "id": "bullseye", "p": Vector2(-326, -3)}, {"do": "nail", "what": 0},
		{"do": "link", "kind": "wire", "a": 0, "b": "b1"}, {"do": "link", "kind": "wire", "a": 0, "b": "b2"}, {"do": "link", "kind": "wire", "a": 0, "b": "b3"}],
	"factory": [{"do": "spawn", "id": "dispenser", "p": Vector2(-500, 191)}, {"do": "spawn", "id": "timer", "p": Vector2(-650, 200)},
		{"do": "link", "kind": "wire", "a": 1, "b": 0}],
	"circus": [{"do": "spawn", "id": "circus_cannon", "p": Vector2(-660, 175), "rot": -0.7}, {"do": "nail", "what": 0},
		{"do": "spawn", "id": "battery", "p": Vector2(-800, 170)}, {"do": "link", "kind": "wire", "a": 1, "b": 0}],
	"disarm": [{"do": "spawn", "id": "saucer", "p": Vector2(0, -240)}, {"do": "nail", "what": 0}, {"do": "spawn", "id": "battery", "p": Vector2(-150, 270)},
		{"do": "link", "kind": "wire", "a": 1, "b": 0}, {"do": "spawn", "id": "magnet", "p": Vector2(0, -274)},
		{"do": "spawn", "id": "battery", "p": Vector2(150, 270)}, {"do": "link", "kind": "wire", "a": 3, "b": 2}],
	"shelter": [{"do": "spawn", "id": "brick", "p": Vector2(-170, 288), "rot": PI * 0.5}, {"do": "spawn", "id": "brick", "p": Vector2(-170, 240), "rot": PI * 0.5},
		{"do": "spawn", "id": "brick", "p": Vector2(-170, 192), "rot": PI * 0.5}, {"do": "spawn", "id": "brick", "p": Vector2(170, 288), "rot": PI * 0.5},
		{"do": "spawn", "id": "brick", "p": Vector2(170, 240), "rot": PI * 0.5}, {"do": "spawn", "id": "brick", "p": Vector2(170, 192), "rot": PI * 0.5},
		{"do": "spawn", "id": "metal_beam", "p": Vector2(-80, 160)}, {"do": "spawn", "id": "metal_beam", "p": Vector2(80, 160)}],
}

const FAST := 4

var w: World
var ch: Challenges
var said: Array = []
var _saved_counters := {}
var _saved_stickers := {}


func _init() -> void:
	frames_are_steps = true


func _ready() -> void:
	await get_tree().process_frame
	_saved_counters = Settings.counters.duplicate(true)
	_saved_stickers = Settings.stickers.duplicate(true)
	_fresh_progress()
	w = World.new()
	w.world_toys = false
	add_child(w)
	var fx := Effects.new()
	fx.world = w
	add_child(fx)
	w.fx.connect(fx.handle)
	w.fx.connect(_on_fx)
	_defs()
	_stars_logic()
	fast()
	await _gate()
	await _all_solved()
	slow()
	w.set_paused(false)
	w.queue_free()
	fx.queue_free()
	await frames(3)
	await _ui()
	await _menu()
	await _wifi()
	Settings.counters = _saved_counters
	Settings.stickers = _saved_stickers
	PhysicsServer2D.set_active(true)
	finish()


## Physics steps go by FAST times quicker (each one is still 1/120 s: the
## same contraptions do the same things).
func fast(k := FAST) -> void:
	Engine.physics_ticks_per_second = 120 * k
	Engine.max_physics_steps_per_frame = 4 * k
	Engine.time_scale = k


func slow() -> void:
	Engine.physics_ticks_per_second = 120
	Engine.max_physics_steps_per_frame = 8
	Engine.time_scale = 1.0


func _fresh_progress() -> void:
	Settings.counters.erase(Challenges.KEY)
	for s: Dictionary in Challenges.STICKERS:
		Settings.stickers.erase(String(s.id))


func _on_fx(name: String, a: Dictionary) -> void:
	if name == "chal" and String(a.get("k", "")) == "say":
		said.append(String(a.get("txt", "")))


# ------------------------------------------------------------ helpers
func ref_uid(r: Variant) -> int:
	if r is String:
		return int(ch.tags.get(r, -1))
	if r is int:
		return int(ch.parts[r].uids[0])
	if r is Array:
		return int(ch.parts[int(r[0])].uids[int(r[1])])
	return -1


## One step of a solution, as a player's clicks would send it.
func do_step(world: World, s: Dictionary, send: Callable) -> void:
	match String(s.do):
		"spawn":
			var p: Vector2 = s.p
			send.call({"cmd": "spawn", "id": s.id, "x": p.x, "y": p.y})
			if s.has("rot"):
				send.call({"cmd": "rotate", "uid": ref_uid(ch.parts.size() - 1), "to": float(s.rot)})
		"move":
			var u := ref_uid(s.what)
			var at: Vector2 = world._pos_of(world.things.get(u))
			var to: Vector2 = s.p
			send.call({"cmd": "grab", "uid": u, "x": at.x, "y": at.y})
			send.call({"cmd": "drag", "x": to.x, "y": to.y})
			await frames(2)
			send.call({"cmd": "release"})
		"link":
			var a := ref_uid(s.a)
			var b2 := ref_uid(s.b)
			var pa: Vector2 = world._pos_of(world.things.get(a))
			var pb: Vector2 = world._pos_of(world.things.get(b2))
			send.call({"cmd": "link", "kind": s.kind, "a": a, "b": b2, "ai": -1, "bi": -1, "ax": pa.x, "ay": pa.y, "bx": pb.x, "by": pb.y})
		"nail":
			send.call({"cmd": "nail", "uid": ref_uid(s.what)})
		"kit":
			send.call({"cmd": "kit", "uid": ref_uid(s.what), "kind": s.kind, "id": s.id})


func cmd(c: Dictionary) -> void:
	w.apply_command(0, c)


func start(cid: String) -> void:
	ch = Challenges.begin(w, cid)
	await wait_steps_for(func() -> bool: return ch.phase == "build", 3.0)


func toy_count(id: String) -> int:
	return w.toys().filter(func(t: Toy) -> bool: return t.id == id).size()


# ------------------------------------------------------------ the list
func _defs() -> void:
	print("🧩 the challenges")
	var ids := {}
	var ok := true
	var why := ""
	for d: Dictionary in Challenges.LIST:
		var cid := String(d.id)
		if ids.has(cid):
			ok = false
			why = "two called " + cid
		ids[cid] = true
		for k in ["emoji", "name", "world", "goal", "tip", "tray", "stars", "setup", "win", "view"]:
			if not d.has(k):
				ok = false
				why = "%s has no %s" % [cid, k]
		if Catalog.world_def(String(d.world)).is_empty():
			ok = false
			why = "%s: no world %s" % [cid, d.world]
		for e: Array in d.tray:
			var tid := String(e[0])
			if not (tid in Challenges.LINKS or tid == "nail" or not Catalog.toy(tid).is_empty()):
				ok = false
				why = "%s: no such part %s" % [cid, tid]
		if not SOL.has(cid):
			ok = false
			why = "%s has no scripted solution here" % cid
	check(Challenges.LIST.size() >= 12 and Challenges.LIST.size() <= 15, "%d challenges (12 to 15)" % Challenges.LIST.size())
	check(ok, "each has a goal, a hint, a tray of real parts, star rules, a setup and a scripted solution %s" % why)
	var gadgets := 0
	for d: Dictionary in Challenges.LIST:
		for e: Array in d.tray:
			if ToyKit.KIT.has(String(e[0])) or String(e[0]) in ["piston", "saucer", "magnet", "spring_pad"]:
				gadgets += 1
				break
	check(gadgets >= 6, "most use 🎛️ gadgets and machines (%d)" % gadgets)
	check(Challenges.def("hoop").tray.size() <= 2 and int(Challenges.def("shelter").stars[0]) >= 8, "easy ones first, hard ones last")


# ------------------------------------------------------------ ⭐ and progress
func _stars_logic() -> void:
	print("⭐ stars, saving and unlocking")
	check(Challenges.stars_for("hoop", 1, 2.0) == 3 and Challenges.stars_for("hoop", 1, 5.0) == 2 and Challenges.stars_for("hoop", 2, 1.0) == 1,
		"⭐⭐⭐ few parts and quick, ⭐⭐ few parts, ⭐ any way")
	check(Challenges.stars_for("shelter", 8, 99.0) == 3 and Challenges.stars_for("shelter", 9, 1.0) == 2 and Challenges.stars_for("shelter", 10, 1.0) == 1,
		"a goal that takes as long as it takes: ⭐⭐⭐ for even fewer parts")
	_fresh_progress()
	var open := []
	for d: Dictionary in Challenges.LIST:
		if Challenges.unlocked(String(d.id)):
			open.append(d.id)
	check(open.size() == Challenges.OPEN_FIRST and open[0] == Challenges.LIST[0].id, "the first %d are open from the start: %s" % [Challenges.OPEN_FIRST, open])
	var fourth := String(Challenges.LIST[Challenges.OPEN_FIRST].id)
	var fifth := String(Challenges.LIST[Challenges.OPEN_FIRST + 1].id)
	check(Challenges.save_stars("portal", 1) and Challenges.unlocked(fourth) and not Challenges.unlocked(fifth), "solving one opens one more")
	check(not Challenges.save_stars("portal", 1) and Challenges.save_stars("portal", 3) and Challenges.best("portal") == 3 and not Challenges.save_stars("portal", 2),
		"the best stars are kept")
	check((Settings.counters.get(Challenges.KEY, {}) as Dictionary).get("portal", 0) == 3, "in the saved counters")
	check(StickerBook.find("chal_all").size() > 0 and StickerBook.progress("chal_all") == [1, Challenges.LIST.size()], "the 🧩 sticker counts challenges solved")
	_fresh_progress()


# ------------------------------------------------------------ 🔒 and the tray
func _gate() -> void:
	print("🔒 the puzzle's own things and the tray")
	await start("bells")
	check(w.paused and ch.phase == "build", "the world waits while you build")
	var cannon: Toy = w.things.get(int(ch.tags.cannon))
	var at := cannon.global_position
	var rot0 := cannon.rotation
	said.clear()
	cmd({"cmd": "erase", "uid": cannon.uid})
	check(is_instance_valid(cannon) and w.things.has(cannon.uid) and said.size() == 1 and said[0].contains("🔒"), "🔒 the puzzle's cannon can't be erased")
	cmd({"cmd": "grab", "uid": cannon.uid, "x": at.x, "y": at.y})
	cmd({"cmd": "rotate", "uid": cannon.uid, "to": 1.0})
	cmd({"cmd": "nail", "uid": cannon.uid})
	cmd({"cmd": "unlink", "uid": cannon.uid})
	check(w.grabs.is_empty() and is_equal_approx(cannon.rotation, rot0) and cannon.nailed, "or grabbed, turned or unnailed")
	var n0 := w.things.size()
	said.clear()
	cmd({"cmd": "spawn", "id": "bowling_ball", "x": 0.0, "y": 0.0})
	cmd({"cmd": "spawn", "id": "w:bloop", "x": 0.0, "y": 0.0})
	check(w.things.size() == n0 and said.size() == 2 and said[0].contains("tray"), "only the tray's parts can be put down")
	cmd({"cmd": "spawn", "id": "plank", "x": 0.0, "y": 100.0})
	cmd({"cmd": "spawn", "id": "plank", "x": 200.0, "y": 100.0})
	check(int(ch.left.plank) == 0 and toy_count("plank") == 2, "two Planks down: none left")
	said.clear()
	cmd({"cmd": "spawn", "id": "plank", "x": 400.0, "y": 100.0})
	check(toy_count("plank") == 2 and said.size() == 1 and said[0].contains("left"), "a third one isn't there to put down")
	var first := int(ch.parts[0].uids[0])
	cmd({"cmd": "erase", "uid": first})
	check(int(ch.left.plank) == 1 and not w.things.has(first), "🧽 erase one of yours: it's back in the tray")
	cmd({"cmd": "spawn", "id": "bullseye", "x": -326.0, "y": -3.0})
	var be := int(ch.parts[ch.parts.size() - 1].uids[0])
	cmd({"cmd": "nail", "uid": be})
	check((w.things[be] as Toy).nailed and int(ch.left.nail) == 0, "📌 a nail from the tray")
	var plank2 := int(ch.parts[1].uids[0])
	said.clear()
	cmd({"cmd": "nail", "uid": plank2})
	check(not (w.things[plank2] as Toy).nailed and said.size() == 1, "and no more than the tray has")
	cmd({"cmd": "nail", "uid": be})
	check(int(ch.left.nail) == 1, "taking it out puts it back")
	cmd({"cmd": "nail", "uid": be})
	for tg: String in ["b1", "b2", "b3"]:
		var b: Toy = w.things[int(ch.tags[tg])]
		cmd({"cmd": "link", "kind": "wire", "a": be, "b": b.uid, "ai": -1, "bi": -1, "ax": -326.0, "ay": -3.0, "bx": b.global_position.x, "by": b.global_position.y})
	var wires := w.links.size()
	said.clear()
	cmd({"cmd": "link", "kind": "wire", "a": be, "b": cannon.uid, "ai": -1, "bi": -1, "ax": -326.0, "ay": -3.0, "bx": at.x, "by": at.y})
	cmd({"cmd": "link", "kind": "rope", "a": be, "b": plank2, "ai": -1, "bi": -1, "ax": -326.0, "ay": -3.0, "bx": 200.0, "by": 100.0})
	check(int(ch.left.wire) == 0 and w.links.size() == wires and wires == 3 and said.size() == 2, "🔌 3 wires and no more (and no rope in this tray)")
	var wid := w.world_id
	for c: Dictionary in [{"cmd": "undo"}, {"cmd": "clear"}, {"cmd": "world", "id": "meadow"}, {"cmd": "magic", "id": "rain"},
			{"cmd": "platform", "x0": 0.0, "y0": 0.0, "x1": 100.0, "y1": 20.0}, {"cmd": "clone", "uid": be}, {"cmd": "resize", "uid": be, "s": 2.0},
			{"cmd": "play", "uid": be}]:
		cmd(c)
	check(w.world_id == wid and w.things.has(cannon.uid) and toy_count("bullseye") == 1 and ch.parts_used() == 6, "no undo, clearing, other worlds, spells, platforms or copies")
	check(ch.parts_used() == 6 and ch.left == {"bullseye": 0, "wire": 0, "nail": 0, "plank": 1}, "the tray shows what's left: %s" % ch.left)
	var where := (w.things[plank2] as Toy).global_position
	cmd({"cmd": "pause"})
	check(ch.phase == "run" and not w.paused and ch.used == 6, "▶ Go (or Space): it runs, with 6 parts used")
	said.clear()
	cmd({"cmd": "spawn", "id": "plank", "x": 400.0, "y": 100.0})
	cmd({"cmd": "grab", "uid": plank2, "x": where.x, "y": where.y})
	check(toy_count("plank") == 1 and w.grabs.is_empty() and said.size() == 2, "hands off while it runs")
	await wait_steps_for(func() -> bool: return ch.phase == "won", 4.0)
	check(ch.phase == "won" and ch.stars_got == 1, "the bells ring: solved, ⭐ (6 parts: one too many for ⭐⭐)")
	await frames(30)
	cmd({"cmd": "chal", "k": "again"})
	await frames(3)
	check(ch.phase == "build" and w.paused and ch.parts_used() == 6 and w.links.size() == 3, "⏮ Try again: back to building, your parts and wires where you left them")
	var p2: Toy = w.things.get(plank2)
	check(p2 != null and p2.global_position.distance_to(where) < 1.0 and w.things.has(int(ch.tags.cannon)), "(the same things, in the same places)")
	cmd({"cmd": "chal", "k": "over"})
	await wait_steps_for(func() -> bool: return ch.phase == "build", 3.0)
	check(ch.parts.is_empty() and ch.parts_used() == 0 and w.links.is_empty() and int(ch.left.wire) == 3, "🔄 Start over: no parts, a full tray")
	await start("lava")
	check(not ch.lock_links.is_empty() and ch.parts_used() == 0 and ch.locked.size() >= 4, "a go-kart's own wheels are the puzzle's (not your parts)")
	said.clear()
	cmd({"cmd": "unplatform", "x": -1000.0, "y": 250.0})
	check(said.size() == 1 and w.platforms.size() >= 3, "and so is its ground")
	_fresh_progress()


# ------------------------------------------------------------ every challenge
func _all_solved() -> void:
	print("🏆 every challenge: doing nothing doesn't win, its solution does")
	var only := OS.get_environment("CH").split(",", false)
	var won := 0
	for d: Dictionary in Challenges.LIST:
		var cid := String(d.id)
		if not only.is_empty() and not only.has(cid):
			continue
		await start(cid)
		var lim := float(d.get("limit", 10.0)) + 1.0
		cmd({"cmd": "chal", "k": "go"})
		await wait_steps_for(func() -> bool: return ch.phase != "run", lim)
		await frames(60)
		check(ch.phase != "won", "%s %s: doing nothing doesn't solve it (%s)" % [d.emoji, cid, ch.phase])
		cmd({"cmd": "chal", "k": "over"})
		await wait_steps_for(func() -> bool: return ch.phase == "build", 3.0)
		for s: Dictionary in SOL.get(cid, []):
			await do_step(w, s, cmd)
		await frames(2)
		var n := ch.parts_used()
		cmd({"cmd": "chal", "k": "go"})
		await wait_steps_for(func() -> bool: return ch.phase == "won", lim)
		if ch.phase == "won":
			won += 1
		check(ch.phase == "won" and Challenges.best(cid) == ch.stars_got and ch.used == n,
			"%s %s: its scripted solution solves it (parts: %d, %.1f s, %s)" % [d.emoji, cid, n, ch.t_run, Challenges.star_text(ch.stars_got)])
	if only.is_empty():
		check(won == Challenges.LIST.size() and Challenges.solved_count() == Challenges.LIST.size() and Settings.stickers.has("chal_all"),
			"all %d solved: the 🧩 Puzzle Builder sticker" % won)


# ------------------------------------------------------------ on the screen
func _ui() -> void:
	print("🖥️ the panel and the cards")
	_fresh_progress()
	var g := Game.new()
	add_child(g)
	g.begin({"challenge": "hoop"})
	var cu: ChallengesUI = g.hud.chal
	ch = Challenges.of(g.world)
	await wait_steps_for(func() -> bool: return ch.phase == "build" and cu.active(), 3.0)
	await frames(2)
	check(cu.active() and cu.panel.visible and not g.hud.top_buttons.toybox.visible and not g.hud.top_buttons.undo.visible and g.hud.top_buttons.menu.visible,
		"the challenge panel shows; the Toy Box, ↶ and 🧹 are hidden (🏠 stays)")
	check(g.checklist == null and not g.world.world_toys, "no Play Checklist or 🎪 World toys in a challenge")
	g.hud.toggle_drawer("toybox")
	check(not g.hud.drawers.toybox.visible, "the Toy Box won't open (only the tray's parts)")
	var txt := texts(cu.panel)
	check(txt.contains(String(Challenges.def("hoop").goal)) and txt.contains("×1") and txt.contains("Sky Hoop"), "it says the goal and what's in the tray")
	var part: Button = cu.panel.find_child("Part_spring_pad", true, false)
	part.pressed.emit()
	check(g.placing == "spring_pad", "a tray part, clicked: ready to put down")
	g.send({"cmd": "spawn", "id": "spring_pad", "x": -300.0, "y": 285.0})
	g.placing = ""
	await frames(6)
	check(part.text.contains("×0") and part.disabled, "and then there are none left: %s" % part.text)
	check(not g.hud.paused_label.visible, "(no ⏸ Paused sign while building)")
	(cu.panel.find_child("Go", true, false) as Button).pressed.emit()
	await wait_steps_for(func() -> bool: return ch.phase == "won", 8.0)
	await frames(3)
	check(ch.phase == "won" and cu.card.visible and texts(cu.card).contains("You did it") and texts(cu.card).contains("⭐⭐⭐"), "🎉 You did it! with its stars")
	var nx: Button = cu.card.find_child("Next", true, false)
	check(nx != null and nx.text.contains(String(Challenges.def("portal").name)), "▶ Next: the next challenge")
	nx.pressed.emit()
	await wait_steps_for(func() -> bool: return ch.id == "portal" and ch.phase == "build", 3.0)
	await frames(3)
	check(ch.id == "portal" and not cu.card.visible and texts(cu.panel).contains("Portal"), "on to Portal Escape")
	(cu.panel.find_child("Go", true, false) as Button).pressed.emit()
	await wait_steps_for(func() -> bool: return ch.phase == "fail", 12.0)
	await frames(3)
	check(cu.card.visible and texts(cu.card).contains("Not quite") and cu.card.find_child("TryAgain", true, false) != null, "🤔 Not quite! with ⏮ Try again")
	(cu.card.find_child("TryAgain", true, false) as Button).pressed.emit()
	await frames(3)
	check(ch.phase == "build" and not cu.card.visible, "⏮ back to building")
	cu.show_picker()
	await frames(2)
	var grid: Node = g.hud.modal.find_child("ChallengeGrid", true, false) if g.hud.modal else null
	check(grid != null and grid.get_child_count() == Challenges.LIST.size(), "🧩 All challenges: the picker in the game")
	g.hud.close_top()
	g.world.set_paused(false)
	g.queue_free()
	await frames(3)


func _menu() -> void:
	print("🏠 the title screen's 🧩 Challenges")
	_fresh_progress()
	Challenges.save_stars("hoop", 3)
	Challenges.save_stars("portal", 2)
	var fake := _FakeMain.new()
	add_child(fake)
	var m = load("res://ui/menu.gd").new()
	m.main = fake
	add_child(m)
	await frames(3)
	var btn: Button = m.find_child("Challenges", true, false)
	check(btn != null, "the 2D card has a 🧩 Challenges button")
	btn.pressed.emit()
	await frames(2)
	var shade: Control = m.modal
	var grid: Node = shade.find_child("ChallengeGrid", true, false) if shade else null
	check(grid != null and grid.get_child_count() == Challenges.LIST.size(), "it opens the picker: every challenge")
	var hoop: Button = shade.find_child("C_hoop", true, false)
	var portal: Button = shade.find_child("C_portal", true, false)
	var last: Button = shade.find_child("C_" + String(Challenges.LIST[Challenges.LIST.size() - 1].id), true, false)
	check(hoop.text.contains("⭐⭐⭐") and portal.text.contains("⭐⭐☆") and last.disabled and last.text.contains("🔒"), "with your stars, and 🔒 on the ones not open yet")
	var fifth: Button = shade.find_child("C_" + String(Challenges.LIST[4].id), true, false)
	check(not fifth.disabled, "(2 solved: 5 open)")
	portal.pressed.emit()
	check(fake.opts == {"challenge": "portal"}, "picking one starts it (%s)" % str(fake.opts))
	m.queue_free()
	fake.queue_free()
	_fresh_progress()
	await frames(2)


class _FakeMain extends Node:
	var args := {}
	var opts := {}

	func start_game(o: Dictionary) -> void:
		opts = o


# ------------------------------------------------------------ 📡 Wi-Fi
func _wifi() -> void:
	print("📡 a friend helps")
	var host: Game = null
	for i in 6:
		# (another suite may be using the port for a moment: try again)
		host = Game.new()
		add_child(host)
		host.begin({"challenge": "lava", "mode": "host"})
		if host.net != null:
			break
		host.world.set_paused(false)
		host.queue_free()
		host = null
		await wait_real_for(func() -> bool: return false, 4.0)
	if host == null:
		check(false, "the host is hosting (couldn't open the port: is another test using it?)")
		return
	var hc := Challenges.of(host.world)
	host.world.fx.connect(_on_fx)
	await wait_real_for(func() -> bool: return hc.phase == "build", 3.0)
	var friend := Game.new()
	add_child(friend)
	friend.begin({"world": "meadow", "mode": "client", "ip": "127.0.0.1"})
	if not await wait_real_for(func() -> bool: return friend.net.connected and Challenges.running(friend.world) and friend.hud.chal.active(), 6.0):
		check(false, "a friend joins and sees the challenge (couldn't connect: is another test using the port?)")
		friend.queue_free()
		host.world.set_paused(false)
		host.queue_free()
		await frames(3)
		return
	var fc := Challenges.of(friend.world)
	var fu: ChallengesUI = friend.hud.chal
	await wait_real_for(func() -> bool: return friend.world.world_id == "canvas" and friend.world.platforms.size() == host.world.platforms.size(), 3.0)
	check(fc.id == "lava" and fc.phase == "build" and int(fc.left.get("plank", 0)) == 3 and friend.world.world_id == "canvas",
		"the friend sees the host's challenge: the world, the goal, the tray")
	check(texts(fu.panel).contains(String(Challenges.def("lava").goal)) and not fu._pick_btn.visible and not friend.hud.top_buttons.toybox.visible,
		"with the panel (the host picks the challenge)")
	friend.send({"cmd": "spawn", "id": "plank", "x": -345.0, "y": 190.0})
	check(await wait_real_for(func() -> bool: return hc.parts_used() == 1 and int(hc.left.plank) == 2, 3.0), "a friend puts down a Plank from the shared tray")
	check(await wait_real_for(func() -> bool: return int(fc.left.get("plank", 0)) == 2, 3.0), "and everyone's tray shows one fewer")
	said.clear()
	friend.send({"cmd": "spawn", "id": "bowling_ball", "x": 0.0, "y": 0.0})
	var locked_kart := int(hc.tags.kart)
	friend.send({"cmd": "erase", "uid": locked_kart})
	await wait_real_for(func() -> bool: return said.size() >= 2, 2.0)
	check(toy_count_in(host.world, "bowling_ball") == 0 and host.world.things.has(locked_kart) and said.size() >= 2, "a friend can't put down other things, or erase the puzzle's 🔒")
	host.send({"cmd": "spawn", "id": "plank", "x": -195.0, "y": 190.0})
	check(int(hc.left.plank) == 1 and hc.parts_used() == 2, "the host adds the other Plank")
	check(not NetHost.cmd_ok({"cmd": "chal", "k": "pick", "id": "hoop"}) and NetHost.cmd_ok({"cmd": "chal", "k": "go"}) and not NetHost.cmd_ok({"cmd": "chal", "k": "boom"}),
		"(a friend can press ▶ Go, ⏮ and 🔄, but not pick another challenge)")
	friend.send({"cmd": "chal", "k": "go"})
	check(await wait_real_for(func() -> bool: return hc.phase == "run", 3.0), "the friend presses ▶ Go")
	check(await wait_real_for(func() -> bool: return hc.phase == "won", 20.0), "the kart makes it over the lava (%s, %.1f s %s)" % [hc.phase, hc.t_run, hc.msg])
	check(await wait_real_for(func() -> bool: return fc.phase == "won" and fu.card.visible and texts(fu.card).contains("You did it"), 3.0), "the friend gets the 🎉 card too")
	check(Challenges.best("lava") >= 1, "and the stars are kept")
	friend.queue_free()
	await wait_real_for(func() -> bool: return false, 0.3)
	host.world.set_paused(false)
	host.queue_free()
	await wait_real_for(func() -> bool: return false, 0.3)


func toy_count_in(world: World, id: String) -> int:
	return world.toys().filter(func(t: Toy) -> bool: return t.id == id).size()
