extends TestBase
## 🏆 The mini-games (MiniGames): ⚽ Soccer Goals and the scoreboard they put
## up, the 🏀 Basketball Hoop, 🏁 Race Flags and their 📏 Launch Meter, and 🎳
## Bowling Pins. Scoring (and not scoring from behind or below), the pills,
## saves, undo, a 📦 build, a friend's screen, the pictures and a game left
## alone barely looking around.
## godot --headless --path . -- --test=minigames

var w: World
var fx: Effects
var events := {}


## (frames() waits physics steps here: the playground's clock)
func _init() -> void:
	frames_are_steps = true


func fresh() -> void:
	w._clear_all()
	w.clear_placed()
	w.battle_on = false
	w.set_gravity("normal")
	events.clear()
	await frames(2)


func _count(name: String, a: Dictionary) -> void:
	events[name] = int(events.get(name, 0)) + 1
	if name == "game":
		var k := "game:" + String(a.get("k", ""))
		events[k] = int(events.get(k, 0)) + 1


func ev(k: String) -> int:
	return int(events.get(k, 0))


func wait_for(cond: Callable, sec := 3.0) -> bool:
	return await wait_steps_for(cond, sec)


## Where the ground is under `x`.
func gy(x: float) -> float:
	return Builders._ground_y(w, Vector2(x, -900.0), 3000.0)


func kit(t: Toy, kind: String, v: String) -> void:
	w.apply_command(0, {"cmd": "kit", "uid": t.uid, "kind": kind, "id": v})


func all_of(id: String) -> Array:
	return w.toys().filter(func(t: Toy) -> bool: return t.id == id)


func one(id: String) -> Toy:
	var a := all_of(id)
	return a[0] as Toy if not a.is_empty() else null


func _t(uid: int) -> Toy:
	var o: Variant = w.things.get(uid)
	return o as Toy if o is Toy else null


func _x(uid: int, key: String, def: Variant = 0) -> Variant:
	var t := _t(uid)
	return t.extra.get(key, def) if t else null


func _score(sbu: int, team: String) -> int:
	var sb := _t(sbu)
	return int((sb.extra.get("score", {}) as Dictionary).get(team, 0)) if sb else -1


## A toy right at `p`, moving at `v`.
func toss(id: String, p: Vector2, v := Vector2.ZERO) -> int:
	var t := w.spawn_toy(id, p)
	t.global_position = p
	t.linear_velocity = v
	return t.uid


func _ready() -> void:
	seed(11)
	await get_tree().process_frame
	w = World.new()
	add_child(w)
	fx = Effects.new()
	fx.world = w
	add_child(fx)
	w.fx.connect(fx.handle)
	w.fx.connect(_count)
	w.load_world("canvas", false)

	await _catalog()
	await _soccer()
	await _hoop()
	await _race()
	await _launch()
	await _bowling()
	await _commands()
	await _save_load()
	await _build()
	await _friends()
	await _art()
	await _idle()
	check(w.blown == 0, "nothing was thrown miles out of the world in one step (%d)" % w.blown)
	finish()


# ------------------------------------------------------------------ catalog
func _catalog() -> void:
	print("🏆 the toy box")
	await fresh()
	var games := Catalog.ids_in("Games")
	var bad: Array = []
	for id: Variant in games:
		var d := Catalog.toy(String(id))
		if String(d.get("emoji", "")) == "" or String(d.get("name", "")) == "" or String(d.get("desc", "")) == "":
			bad.append(id)
	check(games.size() == 5 and bad.is_empty(), "five 🏆 Games cards, each with an emoji, a name and a kid's line (%s, bad: %s)" % [games, bad])
	check(HUD.TABS.has("Games") and Catalog.CATEGORY_ORDER.has("Games") and String(Catalog.CATEGORY_EMOJI.get("Games", "")) == "🏆", "a 🏆 Games tab")
	check(not Catalog.CATEGORY_ORDER.has("GameParts") and not Catalog.toy("race_finish").is_empty() and not Catalog.toy("bowling_pin").is_empty(),
		"the finish flag, scoreboard and pins come with their game (not cards of their own)")
	check(MiniGames.is_ball(w.spawn_toy("basketball", Vector2(-1400, gy(-1400) - 60.0))) and not MiniGames.is_ball(w.spawn_toy("wood_block", Vector2(-1300, gy(-1300) - 60.0))),
		"the 🏀 Basketball (and every Balls card) is a ball")
	var x := -1100.0
	for id: Variant in games:
		w.apply_command(0, {"cmd": "spawn", "id": String(id), "x": x, "y": gy(x) - 170.0})
		x += 520.0
	await frames(40)
	check(all_of("soccer_goal").size() == 1 and all_of("scoreboard").size() == 1, "⚽ a goal puts up its own scoreboard")
	var st := one("race_start")
	check(st != null and all_of("race_finish").size() == 1 and MiniGames.partner(w, st) == one("race_finish"), "🏁 Race Flags come as a start and a finish")
	check(all_of("bowling_pin").size() == MiniGames.PINS, "🎳 ten pins")
	for t: Toy in w.toys().duplicate():
		if w.things.get(t.uid) == t:
			w.apply_command(0, {"cmd": "use", "uid": t.uid})
	await frames(90)
	check(all_of("bowling_pin").size() == MiniGames.PINS and all_of("scoreboard").size() == 1 and all_of("race_finish").size() == 1,
		"each can be used (nothing breaks, nothing doubles)")
	w.remove(st.uid, false)
	await frames(2)
	check(all_of("race_finish").is_empty(), "taking the start flag away takes its finish flag too")
	var bs := one("bowling_set")
	w.remove(bs.uid, false)
	await frames(2)
	check(all_of("bowling_pin").is_empty(), "and the pins go with the pinsetter")


# ------------------------------------------------------------------- soccer
func _soccer() -> void:
	print("⚽ soccer")
	await fresh()
	var red := w.spawn_toy("soccer_goal", Vector2(-600, gy(-600) - 66.0))
	await frames(10)
	var boards := all_of("scoreboard")
	check(boards.size() == 1 and absf((boards[0] as Toy).global_position.x - red.global_position.x) < 5.0
		and (boards[0] as Toy).global_position.y < red.global_position.y - 120.0, "a goal on its own puts a scoreboard up above it")
	check(MiniGames.side(red) == "red" and red.facing == 1.0, "the first goal is 🔴 red, facing the middle")
	var blue := w.spawn_toy("soccer_goal", Vector2(600, gy(600) - 66.0))
	await frames(10)
	boards = all_of("scoreboard")
	var sb: Toy = boards[0]
	var sbu := sb.uid
	check(MiniGames.side(blue) == "blue" and blue.facing == -1.0, "the second is 🔵 blue, facing the first")
	check(boards.size() == 1 and absf(sb.global_position.x) < 5.0 and sb.extra.get("teams", []) == ["red", "blue"],
		"the scoreboard moves to the middle, 🔴 left and 🔵 right")
	await frames(30)
	# rolled into the blue goal's mouth
	var mouth := blue.global_position.x - blue.w * 0.5
	var b1 := toss("soccer_ball", Vector2(mouth - 160.0, gy(mouth - 160.0) - 23.0), Vector2(520, 0))
	check(await wait_for(func(): return _score(sbu, "red") == 1, 2.0), "⚽ a ball rolled into the blue goal is a point for 🔴 red")
	check(_score(sbu, "blue") == 0 and ev("game:goal") == 1 and String(_x(sbu, "hot", "")) == "red", "just the one, GOAL! (and red's number lights up)")
	check(await wait_for(func(): return _t(b1) != null and absf(_t(b1).global_position.x) < 150.0, 2.5) and ev("game:kickoff") == 1,
		"↩️ then the ball goes back to the middle")
	await frames(60)
	check(_score(sbu, "red") == 1, "and once there it doesn't count again")
	# from behind: the back net is solid
	var back_x := blue.global_position.x + blue.w * 0.5
	var b2 := toss("soccer_ball", Vector2(back_x + 200.0, gy(back_x + 200.0) - 23.0), Vector2(-650, 0))
	await frames(150)
	check(_score(sbu, "red") == 1 and _t(b2).global_position.x > back_x, "a ball from behind bounces off the net: no goal (%.0f)" % (_t(b2).global_position.x - back_x))
	w.remove(b2, false)
	# from above: it lands on the roof
	var b3 := toss("soccer_ball", blue.global_position + Vector2(0, -260.0))
	await frames(80)
	check(_score(sbu, "red") == 1 and _t(b3).global_position.y < blue.global_position.y - blue.h * 0.5, "one dropped on top lands on the roof: no goal")
	w.remove(b3, false)
	# and the other way: a point for blue
	var rm := red.global_position.x + red.w * 0.5
	toss("soccer_ball", Vector2(rm + 160.0, gy(rm + 160.0) - 23.0), Vector2(-520, 0))
	check(await wait_for(func(): return _score(sbu, "blue") == 1, 2.0), "one in the red goal is a point for 🔵 blue")
	# ⚽ Ball stays
	kit(blue, "mid", "off")
	check(not bool(blue.extra.get("mid", true)), "a pill: ⚽ the ball stays in the net")
	var b4 := toss("soccer_ball", Vector2(mouth - 160.0, gy(mouth - 160.0) - 23.0), Vector2(520, 0))
	check(await wait_for(func(): return _score(sbu, "red") == 2, 2.0), "another for 🔴 red (2)")
	await frames(240)
	check(_t(b4) != null and _t(b4).global_position.x > mouth - 30.0 and _score(sbu, "red") == 2, "and it stays in the net, counted once")
	w.apply_command(0, {"cmd": "use", "uid": sbu})
	check(_score(sbu, "red") == 0 and _score(sbu, "blue") == 0, "🔄 using the scoreboard starts it over")


# --------------------------------------------------------------------- hoop
func _hoop() -> void:
	print("🏀 the hoop")
	await fresh()
	var h := w.spawn_toy("hoop", Vector2(0, gy(0) - 150.0))
	var hu := h.uid
	await frames(30)
	var rim := MiniGames._to_world(h, Vector2(-h.w * 0.5 + MiniGames.BOARD_T + MiniGames.RIM_W * 0.5, -h.h * 0.5 + MiniGames.RIM_DOWN))
	for i in 3:
		var b := toss("basketball", rim + Vector2(0, -230.0))
		check(await wait_for(func(): return int(_x(hu, "n")) == i + 1, 2.0), "🏀 dropped through the hoop from above: basket %d" % (i + 1))
		await frames(30)
		w.remove(b, false)
	check(int(_x(hu, "streak")) == 3 and int(_x(hu, "best")) == 3 and ev("game:swish") == 3, "🔥 3 in a row")
	# up through it from below (and back down)
	var up := toss("basketball", rim + Vector2(0, 170.0), Vector2(0, -760))
	await frames(260)
	check(int(_x(hu, "n")) == 3, "thrown up through it from below doesn't count, nor falling back down (%d)" % int(_x(hu, "n")))
	w.remove(up, false)
	# beside it: so close!
	var x1 := MiniGames._to_world(h, Vector2(-h.w * 0.5 + MiniGames.BOARD_T + MiniGames.RIM_W, 0.0)).x
	var miss := toss("basketball", Vector2(x1 + 34.0, rim.y - 230.0))
	await frames(90)
	check(int(_x(hu, "n")) == 3 and int(_x(hu, "streak")) == 0 and ev("game:miss") == 1, "a miss just beside the rim ends the streak (best stays %d)" % int(_x(hu, "best")))
	w.remove(miss, false)
	# off the backboard: the board is solid
	var bank := toss("basketball", rim + Vector2(-140.0, -60.0), Vector2(420, 0))
	await frames(40)
	check(_t(bank).global_position.x < h.global_position.x - h.w * 0.5, "a ball thrown at the back of the backboard bounces off it")
	w.remove(bank, false)


# ---------------------------------------------------------------- race flags
## Sends a ball (or a ride) along the ground through the race flags at `v`
## px/s (kept at that speed) and gives back the finish flag's time for it
## (-1: none).
func _run(stu: int, fu: int, v: float, id := "bouncy_ball") -> float:
	var st := _t(stu)
	var foot := st.global_position.y + st.h * 0.5
	var r := w.spawn(id, Vector2(st.global_position.x - 170.0, foot - 40.0)) as Toy
	var bu := r.uid
	var n0 := ev("game:finish")
	for i in int((1000.0 / v + 0.5) * 120.0):
		var b := _t(bu)
		if b == null or ev("game:finish") > n0:
			break
		b.linear_velocity.x = v
		await frames(1)
	w.remove(bu, false)
	return float(_x(fu, "last_t", -1.0)) if ev("game:finish") > n0 else -1.0


func _race() -> void:
	print("🏁 race flags")
	await fresh()
	var st := w.spawn_toy("race_start", Vector2(-800, gy(-800) - 80.0))
	var stu := st.uid
	await frames(20)
	var fin := one("race_finish")
	check(fin != null and MiniGames.partner(w, st) == fin and MiniGames.partner(w, fin) == st and st.facing == 1.0
		and absf(fin.global_position.x - st.global_position.x - MiniGames.RACE_LEN) < 5.0, "🏁 the start flag puts its finish flag 7 m off, toward the middle")
	var fu := fin.uid
	var gap := fin.global_position.x - st.global_position.x
	var t1 := await _run(stu, fu, 500.0)
	check(absf(t1 - gap / 500.0) < 0.04, "a ball at 5 m/s: %.2f s from start to finish (%.2f expected)" % [t1, gap / 500.0])
	check(ev("game:go") == 1 and absf(float(_x(fu, "best_t")) - t1) < 0.001 and String(_x(fu, "who", "")) == String(Catalog.toy("bouncy_ball").name), "GO!, then its time is the best (and who did it)")
	var t2 := await _run(stu, fu, 350.0)
	check(absf(t2 - gap / 350.0) < 0.04 and absf(float(_x(fu, "best_t")) - t1) < 0.001, "a slower one: %.2f s, the best stays %.2f" % [t2, float(_x(fu, "best_t"))])
	var t3 := await _run(stu, fu, 800.0, "go_kart")
	check(absf(t3 - gap / 800.0) < 0.05 and absf(float(_x(fu, "best_t")) - t3) < 0.001, "a 🏎️ go-kart: %.2f s, a new best" % t3)
	var blk := w.spawn_toy("wood_block", Vector2(-1500, gy(-1500) - 40.0))
	check(MiniGames.racer(w, blk, false) == null and MiniGames.racer(w, blk, true) == blk, "a block doesn't race (but the Launch Meter would measure it)")
	# both flags moved: still a pair; the finish taken away: the start flag stops timing
	w.apply_command(0, {"cmd": "use", "uid": fu})
	kit(_t(fu), "reset", "go")
	check(not _t(fu).extra.has("best_t"), "🔄 the finish flag's times start over")


# ------------------------------------------------------------- launch meter
func _launch() -> void:
	print("📏 the Launch Meter")
	await fresh()
	var st := w.spawn_toy("race_start", Vector2(-900, gy(-900) - 80.0))
	var stu := st.uid
	await frames(20)
	kit(st, "race", "launch")
	check(String(st.extra.get("mode", "")) == "launch" and String(MiniGames.options(st)[0][1]) == "launch", "a pill turns the start flag into a 📏 Launch Meter")
	var foot := st.global_position.y + st.h * 0.5
	var bu := toss("steel_ball", Vector2(st.global_position.x - 60.0, foot - 30.0), Vector2(640, -460))
	var cross_x := INF
	var land_x := INF
	var top := 0.0
	var vy0 := 0.0
	for i in 400:
		var b := _t(bu)
		if b == null:
			break
		var v := b.linear_velocity
		if cross_x == INF and b.global_position.x >= st.global_position.x:
			cross_x = b.global_position.x
		if cross_x != INF:
			top = maxf(top, v.length())
		if cross_x != INF and land_x == INF and vy0 > 120.0 and v.y < vy0 * 0.35:
			land_x = b.global_position.x
		vy0 = v.y
		if ev("game:landed") > 0:
			break
		await frames(1)
	var far := float(st.extra.get("far", -1.0))
	var want := (land_x - cross_x) / MiniGames.PX_PER_M
	check(ev("game:launch") == 1 and ev("game:landed") == 1, "a ball flung across the flag: measured, then landed")
	check(absf(far - want) < 0.3 and far > 2.0, "📏 how far it flew: %.1f m (%.1f m)" % [far, want])
	check(absf(float(st.extra.get("top", -1.0)) - top / MiniGames.PX_PER_M * 3.6) < 2.0, "and its top speed: %.0f km/h (%.0f)" % [float(st.extra.get("top", -1.0)), top / MiniGames.PX_PER_M * 3.6])
	check(absf(float(st.extra.get("best_far", 0.0)) - far) < 0.01, "the farthest yet")
	var slow := toss("steel_ball", Vector2(st.global_position.x - 40.0, foot - 17.0), Vector2(120, 0))
	await frames(120)
	check(ev("game:launch") == 1, "one just rolling slowly across isn't a launch")
	w.remove(slow, false)
	w.remove(bu, false)
	kit(st, "race", "race")
	check(String(st.extra.get("mode", "")) == "race" and not st.extra.has("flights"), "and back to 🏁 racing")


# ------------------------------------------------------------------ bowling
## Knocks over pins `which` of pinsetter `bsu` (tips them over in place).
func _knock(bsu: int, which: Array) -> void:
	var bs := _t(bsu)
	for i: Variant in which:
		var p := MiniGames._pin(w, bs, int(i))
		if p:
			p.rotation = bs.rotation + 1.45
			p.linear_velocity = Vector2(0, 20)
			p.angular_velocity = 0.0


func _ready_for(bsu: int, sec := 5.0) -> bool:
	return await wait_for(func(): return String(_x(bsu, "st", "")) == "ready", sec)


func _counted(bsu: int) -> bool:
	return await wait_for(func(): return String(_x(bsu, "st", "")) == "wait", 6.0)


func _up(bsu: int) -> Array:
	return MiniGames._up(_t(bsu))


func _bowling() -> void:
	print("🎳 bowling")
	await fresh()
	var bs := w.spawn_toy("bowling_set", Vector2(-500, gy(-500) - 60.0))
	var bsu := bs.uid
	check(await _ready_for(bsu, 3.0) and all_of("bowling_pin").size() == 10, "🎳 ten pins stand up in a row")
	var standing := 0
	for i in 10:
		if not MiniGames.pin_down(w, bs, i):
			standing += 1
	check(standing == 10, "all standing (%d)" % standing)
	await frames(360)
	check(String(_x(bsu, "st", "")) == "ready" and int(_x(bsu, "score")) == 0, "left alone, nothing happens")
	# a real roll
	var end := MiniGames.pin_home(bs, 9)
	var ball := toss("bowling_ball", Vector2(end.x + 260.0, gy(end.x + 260.0) - 25.0), Vector2(-950, 0))
	check(await _counted(bsu), "a bowling ball rolled down the row: counted once the pins stop")
	w.remove(ball, false)
	var d1 := int(_x(bsu, "last", -1))
	check(d1 >= 1 and int(_x(bsu, "score")) == d1 and ev("game:clatter") == 1, "%d pins down, %d points" % [d1, int(_x(bsu, "score"))])
	var score := d1
	if d1 >= 10:
		check(String(_x(bsu, "msg", "")) == "strike" and ev("game:strike") == 1, "(a real STRIKE! ⭐)")
		check(await _ready_for(bsu), "then all ten are set up again")
		_knock(bsu, [0, 1, 2, 3])
		check(await _counted(bsu) and int(_x(bsu, "last")) == 4, "(4 down)")
		score += 4
		d1 = 4
	check(await _ready_for(bsu) and int(_x(bsu, "roll")) == 2 and all_of("bowling_pin").size() == 10 - d1 and _up(bsu).size() == 10 - d1,
		"the fallen pins are cleared away for the second roll (%d left)" % all_of("bowling_pin").size())
	_knock(bsu, _up(bsu))
	check(await _counted(bsu) and String(_x(bsu, "msg", "")) == "spare" and ev("game:spare") == 1, "the rest knocked down: SPARE! ✨")
	score += 10 - d1
	check(await _ready_for(bsu) and int(_x(bsu, "roll")) == 1 and all_of("bowling_pin").size() == 10, "then a fresh ten")
	var ns := ev("game:strike")
	_knock(bsu, [0, 1, 2, 3, 4, 5, 6, 7, 8, 9])
	check(await _counted(bsu) and String(_x(bsu, "msg", "")) == "strike" and ev("game:strike") == ns + 1, "all ten in one go: STRIKE! ⭐")
	score += 10
	check(int(_x(bsu, "score")) == score and int(_x(bsu, "spares")) == 1, "the score adds up (%d)" % int(_x(bsu, "score")))
	check(await _ready_for(bsu) and all_of("bowling_pin").size() == 10 and int(_x(bsu, "roll")) == 1, "and it sets itself up again")
	# a pin carried off: counts as down, then a new one
	_knock(bsu, [3])
	check(await _counted(bsu) and int(_x(bsu, "last")) == 1, "one pin knocked")
	kit(_t(bsu), "pins", "go")
	check(String(_x(bsu, "st", "")) == "settle" and int(_x(bsu, "roll")) == 1 and all_of("bowling_pin").size() == 10, "🎳 Set up pins: all ten up again, right away")
	check(await _ready_for(bsu), "(ready)")
	w.remove(MiniGames._pin(w, _t(bsu), 7).uid, false)
	check(await _counted(bsu) and int(_x(bsu, "last")) == 1, "a pin taken away counts as knocked down")
	check(await _ready_for(bsu) and int(_x(bsu, "roll")) == 2 and all_of("bowling_pin").size() == 9, "(nine left for the second roll)")
	kit(_t(bsu), "pins", "go")
	check(await _ready_for(bsu) and int(_x(bsu, "roll")) == 1 and all_of("bowling_pin").size() == 10, "and setting up brings a new one")
	kit(_t(bsu), "reset", "go")
	check(int(_x(bsu, "score")) == 0 and int(_x(bsu, "strikes")) == 0, "🔄 Start over")


# --------------------------------------------------------------- the pills
func _commands() -> void:
	print("💊 pills and undo")
	await fresh()
	var g := w.spawn_toy("soccer_goal", Vector2(0, gy(0) - 66.0))
	await frames(4)
	var opts := ToyKit.options(g)
	check(opts.size() == 2 and String(opts[0][0]) == "side" and String(opts[1][0]) == "mid", "a goal has its team's colour and ↩️ ball to middle pills")
	check(ToyKit.option_text("side", "green") == "🟢 Green" and ToyKit.option_text("race", "launch") == "📏 Launch Meter" and ToyKit.option_tip("pins", "go") != "",
		"with words and tips")
	kit(g, "side", "green")
	check(MiniGames.side(g) == "green", "a pill sets it (🟢)")
	w.undo()
	await frames(2)
	check(MiniGames.side(one("soccer_goal")) == "red" and all_of("scoreboard").size() == 1, "↩️ undo puts it back (and doesn't double the scoreboard)")
	kit(one("soccer_goal"), "side", "purple")
	check(MiniGames.side(one("soccer_goal")) == "red", "a made-up colour is ignored")
	check(NetHost.cmd_ok({"cmd": "kit", "uid": 5, "kind": "side", "id": "green"}) and NetHost.cmd_ok({"cmd": "kit", "uid": 5, "kind": "pins", "id": "go"})
		and not NetHost.cmd_ok({"cmd": "kit", "uid": 5, "kind": "side", "id": "purple"}) and not NetHost.cmd_ok({"cmd": "kit", "uid": 5, "kind": "race", "id": "fly"}),
		"Wi-Fi: friends can send a game's pill, but not a made-up one")
	# undo takes a score back
	var h := w.spawn_toy("hoop", Vector2(500, gy(500) - 150.0))
	var hu := h.uid
	await frames(20)
	var rim := MiniGames._to_world(h, Vector2(-h.w * 0.5 + MiniGames.BOARD_T + MiniGames.RIM_W * 0.5, -h.h * 0.5 + MiniGames.RIM_DOWN))
	toss("basketball", rim + Vector2(0, -230.0))
	await wait_for(func(): return int(_x(hu, "n")) == 1, 2.0)
	w.push_undo()
	toss("basketball", rim + Vector2(0, -230.0))
	check(await wait_for(func(): return int(_x(hu, "n")) == 2, 2.0), "(two baskets)")
	w.undo()
	await frames(2)
	check(int((one("hoop").extra.get("n", 0))) == 1, "↩️ undo takes a basket back")


# ------------------------------------------------------------------- saves
func _save_load() -> void:
	print("💾 saves")
	await fresh()
	var red := w.spawn_toy("soccer_goal", Vector2(-1200, gy(-1200) - 66.0))
	var blue := w.spawn_toy("soccer_goal", Vector2(-400, gy(-400) - 66.0))
	var h := w.spawn_toy("hoop", Vector2(100, gy(100) - 150.0))
	var st := w.spawn_toy("race_start", Vector2(400, gy(400) - 80.0))
	var bs := w.spawn_toy("bowling_set", Vector2(900, gy(900) - 60.0))
	await frames(10)
	kit(blue, "mid", "off")
	kit(red, "side", "yellow")
	var sb := one("scoreboard")
	sb.extra.score = {"yellow": 3, "blue": 1}
	h.extra.n = 5
	h.extra.streak = 2
	h.extra.best = 4
	var fin := one("race_finish")
	fin.extra.best_t = 1.5
	fin.extra.last_t = 1.75
	fin.extra.who = "Marble"
	st.extra.far = 3.2
	st.extra.best_far = 4.1
	await _ready_for(bs.uid)
	bs.extra.score = 17
	bs.extra.strikes = 1
	bs.extra.frames = 2
	var counts := {}
	for id: String in ["soccer_goal", "scoreboard", "race_start", "race_finish", "bowling_pin"]:
		counts[id] = all_of(id).size()
	var text := JSON.stringify(w.serialize())
	var d: Variant = JSON.parse_string(text)
	w.apply_command(0, {"cmd": "clear"})
	await frames(2)
	w.restore(d)
	await frames(80)
	var same := true
	for id: String in counts:
		same = same and all_of(id).size() == int(counts[id])
	check(same, "everything comes back, nothing doubled (no new scoreboard, finish flag or pins)")
	var goals := all_of("soccer_goal")
	goals.sort_custom(func(a: Toy, b: Toy) -> bool: return a.global_position.x < b.global_position.x)
	check(MiniGames.side(goals[0]) == "yellow" and (goals[0] as Toy).facing == 1.0 and MiniGames.side(goals[1]) == "blue"
		and (goals[1] as Toy).facing == -1.0 and not bool((goals[1] as Toy).extra.get("mid", true)), "the goals' colours, which way they face, ⚽ ball stays")
	check(_score(one("scoreboard").uid, "yellow") == 3 and _score(one("scoreboard").uid, "blue") == 1, "the score")
	check(int(one("hoop").extra.get("n", 0)) == 5 and int(one("hoop").extra.get("streak", 0)) == 2 and int(one("hoop").extra.get("best", 0)) == 4, "baskets and the streak")
	var nst := one("race_start")
	var nfin := one("race_finish")
	check(MiniGames.partner(w, nst) == nfin and float(nfin.extra.get("best_t", 0.0)) == 1.5 and String(nfin.extra.get("who", "")) == "Marble"
		and float(nst.extra.get("best_far", 0.0)) == 4.1, "the race flags (still a pair) and their best times")
	var nbs := one("bowling_set")
	check(int(nbs.extra.get("score", 0)) == 17 and int(nbs.extra.get("strikes", 0)) == 1 and String(nbs.extra.get("st", "")) == "ready"
		and range(10).all(func(i: int) -> bool: return MiniGames._pin(w, nbs, i) != null), "the bowling score, with its own ten pins")
	await frames(240)
	check(int(nbs.extra.get("score", 0)) == 17 and ev("game:pins") == 0 and ev("game:strike") == 0, "and loading doesn't count a roll")


## A 📦 build put down again: the copies pair up with each other, not the old ones.
func _build() -> void:
	print("📦 builds")
	await fresh()
	var st := w.spawn_toy("race_start", Vector2(-1000, gy(-1000) - 80.0))
	var bs := w.spawn_toy("bowling_set", Vector2(200, gy(200) - 60.0))
	await _ready_for(bs.uid)
	var uids: Array = [st.uid, bs.uid, MiniGames.partner(w, st).uid]
	for i in 10:
		uids.append(MiniGames._pin(w, bs, i).uid)
	var bp := Blueprints.capture(w, uids)
	check(Blueprints.validate(bp) == "", "a build with the games in it checks out (%s)" % Blueprints.validate(bp))
	w.apply_command(0, {"cmd": "blueprint", "bp": bp, "x": 0.0, "y": gy(0.0) - 600.0})
	await frames(60)
	var starts := all_of("race_start")
	var fins := all_of("race_finish")
	var sets := all_of("bowling_set")
	check(starts.size() == 2 and fins.size() == 2 and starts.all(func(s: Toy) -> bool: return MiniGames.partner(w, s) != null)
		and MiniGames.partner(w, starts[0]) != MiniGames.partner(w, starts[1]), "📦 each start flag has its own finish flag")
	var ns: Toy = sets[0] if sets[0] != bs else sets[1]
	var mine := true
	for i in 10:
		var p := MiniGames._pin(w, ns, i)
		mine = mine and p != null and not (bs.extra.made as Array).has(p.uid)
	check(sets.size() == 2 and mine and all_of("bowling_pin").size() == 20, "and the new pinsetter its own ten pins")
	# just a start flag copied: it puts down a new finish flag (a pinsetter, new pins)
	var bp2 := Blueprints.capture(w, [st.uid, bs.uid])
	w.apply_command(0, {"cmd": "blueprint", "bp": bp2, "x": -1400.0, "y": gy(-1400.0) - 300.0})
	await frames(30)
	check(all_of("race_start").size() == 3 and all_of("race_finish").size() == 3, "a start flag copied on its own gets a finish flag of its own")
	var bs3: Toy = null
	for t: Variant in all_of("bowling_set"):
		if t != bs and t != ns:
			bs3 = t
	check(bs3 != null and await _ready_for(bs3.uid) and range(10).all(func(i: int) -> bool: return MiniGames._pin(w, bs3, i) != null)
		and all_of("bowling_pin").size() == 30 and int(bs3.extra.get("roll", 0)) == 1, "and a pinsetter copied without its pins, ten new ones")


# ---------------------------------------------------------- a friend's screen
## Everything a friend needs to see the scores comes in the snapshots
## (through the real NetDelta packing).
func _friends() -> void:
	print("👥 a friend's screen")
	await fresh()
	var red := w.spawn_toy("soccer_goal", Vector2(-1200, gy(-1200) - 66.0))
	var blue := w.spawn_toy("soccer_goal", Vector2(-400, gy(-400) - 66.0))
	var h := w.spawn_toy("hoop", Vector2(100, gy(100) - 150.0))
	var st := w.spawn_toy("race_start", Vector2(400, gy(400) - 80.0))
	var bs := w.spawn_toy("bowling_set", Vector2(900, gy(900) - 60.0))
	await frames(10)
	var sb := one("scoreboard")
	sb.extra.score = {"red": 2, "blue": 1}
	sb.extra.hot = "red"
	sb.extra.flash = 1.0
	MiniGames._board_teams(w, sb)
	h.extra.n = 7
	h.extra.streak = 3
	var fin := one("race_finish")
	fin.extra.last_t = 2.34
	fin.extra.best_t = 1.98
	fin.extra.who = "Go-Kart"
	kit(st, "race", "launch")
	st.extra.far = 6.4
	st.extra.top = 31.0
	await _ready_for(bs.uid)
	bs.extra.score = 23
	bs.extra.msg = "strike"
	bs.extra.strikes = 2
	kit(blue, "mid", "off")
	for t: Toy in [red, blue, h, st, fin, bs, sb]:
		MiniGames._mark(t)
	var host := _Fake.new()
	host.world = w
	host.net = _FakeNet.new()
	var friend := _Fake.new()
	friend.world = World.new()
	friend.world.puppet = true
	add_child(friend.world)
	friend.world.load_world(w.world_id, false)
	var tx := NetDelta.Sender.new(NetCommon.TABLES)
	var rx := NetDelta.Receiver.new(NetCommon.TABLES)
	var send := func() -> void:
		var ds := NetCommon.delta_state(NetCommon.snapshot(host))
		tx.push(ds[0], ds[1])
		rx.take(NetCommon.decode(tx.packet(rx.last)))
		NetCommon.apply_snapshot(friend, NetCommon.from_delta(rx))
	send.call()
	await frames(2)
	var fw: World = friend.world
	var copy := func(t: Toy) -> Toy:
		return fw.things.get(t.uid) as Toy
	var csb: Toy = copy.call(sb)
	check(csb != null and int((csb.extra.get("score", {}) as Dictionary).get("red", 0)) == 2 and csb.extra.get("teams", []) == ["red", "blue"]
		and String(csb.extra.get("hot", "")) == "red" and csb.extra.has("flash"), "the scoreboard: 🔴 2, 🔵 1, red lit up")
	check(String(copy.call(red).extra.get("side", "")) == "red" and String(copy.call(blue).extra.get("side", "")) == "blue"
		and not bool(copy.call(blue).extra.get("mid", true)), "the goals' colours")
	check(int(copy.call(h).extra.get("n", 0)) == 7 and int(copy.call(h).extra.get("streak", 0)) == 3, "the hoop's baskets and 🔥 streak")
	var cf: Toy = copy.call(fin)
	check(absf(float(cf.extra.get("last_t", 0.0)) - 2.34) < 0.01 and absf(float(cf.extra.get("best_t", 0.0)) - 1.98) < 0.01 and String(cf.extra.get("who", "")) == "Go-Kart"
		and bool(cf.extra.get("linked", false)), "the finish flag's times and who")
	var cs: Toy = copy.call(st)
	check(String(cs.extra.get("mode", "")) == "launch" and absf(float(cs.extra.get("far", 0.0)) - 6.4) < 0.01 and absf(float(cs.extra.get("top", 0.0)) - 31.0) < 0.01,
		"the 📏 Launch Meter's numbers")
	var cb: Toy = copy.call(bs)
	check(int(cb.extra.get("score", 0)) == 23 and String(cb.extra.get("msg", "")) == "strike" and int(cb.extra.get("strikes", 0)) == 2, "the bowling score and STRIKE!")
	check(fw.toys().size() == w.toys().size() and fw.toys().filter(func(t: Toy) -> bool: return t.id == "bowling_pin").size() == 10,
		"the same things on their screen (their copy doesn't put up anything of its own)")
	var art0 := String(copy.call(h).extra.get("art", ""))
	var rim := MiniGames._to_world(h, Vector2(-h.w * 0.5 + MiniGames.BOARD_T + MiniGames.RIM_W * 0.5, -h.h * 0.5 + MiniGames.RIM_DOWN))
	var hu := h.uid
	toss("basketball", rim + Vector2(0, -230.0))
	await wait_for(func(): return int(_x(hu, "n")) == 8, 2.0)
	send.call()
	check(int(copy.call(h).extra.get("n", 0)) == 8 and String(copy.call(h).extra.get("art", "")) != art0, "a basket shows for them too (and redraws)")
	friend.world.queue_free()
	await frames(2)


# ---------------------------------------------------------------- pictures
## Every game draws (in the world, mid-game and as a toy-box picture), and
## every cheer plays, without an error.
func _art() -> void:
	print("🎨 pictures and cheers")
	await fresh()
	var pad := _Pad.new()
	add_child(pad)
	var x := -1400.0
	for id: String in ["soccer_goal", "hoop", "basketball", "race_start", "bowling_set", "scoreboard", "race_finish", "bowling_pin"]:
		w.spawn(id, Vector2(x, gy(x) - 160.0))
		x += 340.0
	await frames(30)
	var hp := one("hoop")
	hp.extra.streak = 4
	hp.extra.flash = 1.0
	one("race_start").extra.tick = 123
	one("race_finish").extra.last_t = 2.5
	one("race_finish").extra.best_t = 2.0
	one("bowling_set").extra.msg = "spare"
	one("bowling_set").extra.flash = 1.0
	for t: Toy in w.toys():
		pad.toys.append(t)
		var p := Toy.new()
		p.setup(t.id, Builders.part_def(t.id, t.r), Vector2.ZERO)
		pad.previews.append(p)
	pad.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	check(pad.drawn > 0 or DisplayServer.get_name() == "headless", "every game draws (%d drawn)" % pad.drawn)
	for p: Toy in pad.previews:
		p.free()
	pad.queue_free()
	var pops := fx.pops.size()
	var at := Vector2(0, gy(0) - 200.0)
	for a: Dictionary in [{"k": "goal", "team": "red", "n": 3}, {"k": "kickoff"}, {"k": "swish", "n": 1, "streak": 1}, {"k": "swish", "n": 4, "streak": 3},
			{"k": "miss", "n": 2}, {"k": "go"}, {"k": "launch"}, {"k": "finish", "t": 1.23, "best": true, "who": "Marble"}, {"k": "finish", "t": 2.0, "best": false},
			{"k": "landed", "m": 4.2, "kmh": 30.0, "best": true}, {"k": "clatter"}, {"k": "strike", "n": 10, "score": 10}, {"k": "spare", "n": 3, "score": 13},
			{"k": "pins", "n": 0, "score": 13}, {"k": "pins", "n": 1, "score": 14}, {"k": "pins", "n": 6, "score": 20}, {"k": "pinset"}, {"k": "nonsense"}]:
		var e := a.duplicate()
		e.p = at
		w.fx_event("game", e)
	await frames(2)
	check(fx.pops.size() > pops, "the cheers pop up (GOAL! ⚽, 🔥 3 in a row!, STRIKE! ⭐...)")
	var missing: Array = []
	for snd: String in ["cheer", "buzzer", "swish", "pin_clatter"]:
		if not FileAccess.file_exists("res://audio/sfx/%s.wav" % snd):
			missing.append(snd)
	check(missing.is_empty(), "with their own sounds: a cheer, a goal horn, a swish and a pin clatter (missing: %s)" % [missing])


# --------------------------------------------------------------- idle cost
## A game nobody is playing barely looks around: every few steps, and only
## near itself.
func _idle() -> void:
	print("💤 left alone")
	await fresh()
	w.spawn_toy("soccer_goal", Vector2(-1200, gy(-1200) - 66.0))
	w.spawn_toy("soccer_goal", Vector2(-400, gy(-400) - 66.0))
	w.spawn_toy("hoop", Vector2(100, gy(100) - 150.0))
	w.spawn_toy("race_start", Vector2(400, gy(400) - 80.0))
	var bs := w.spawn_toy("bowling_set", Vector2(900, gy(900) - 60.0))
	await _ready_for(bs.uid)
	await frames(60)
	var n0 := MiniGames.looks
	var t0 := Time.get_ticks_usec()
	var steps := 240
	await frames(steps)
	var looks := MiniGames.looks - n0
	var watchers := 5     # 2 goals, a hoop, 2 flags
	check(looks <= watchers * steps / MiniGames.IDLE_EVERY + watchers, "left alone, the games look around only every %d steps (%d looks in %d steps)" % [MiniGames.IDLE_EVERY, looks, steps])
	var b := toss("soccer_ball", Vector2(-1500, gy(-1500) - 23.0))
	await frames(60)
	var n1 := MiniGames.looks
	await frames(steps)
	check(MiniGames.looks - n1 <= watchers * steps / MiniGames.IDLE_EVERY + watchers, "and a ball far away doesn't change that")
	w.remove(b, false)
	var us := Time.get_ticks_usec() - t0
	print("  (%.2f ms a step for the whole playground)" % (us / 1000.0 / float(steps * 2 + 60)))


class _Pad extends Node2D:
	var toys: Array = []
	var previews: Array = []
	var drawn := 0

	func _draw() -> void:
		for t: Toy in toys:
			if is_instance_valid(t):
				Art.draw_toy(self, t, Vector2(0, 0), 1.0)
				drawn += 1
		for p: Toy in previews:
			Art.draw_toy(self, p, Vector2(0, 0), 1.0)
			drawn += 1


class _Fake extends RefCounted:
	var world: World
	var cam = null
	var hud = null
	var net = null


class _FakeNet extends RefCounted:
	func players_snapshot() -> Array:
		return []
