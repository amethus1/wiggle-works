extends TestBase
## 🌊 2D Trap Defense (Defense, DefenseHud): the waves (bigger and tougher,
## a boss every 5th), enemies marching and flying in from the right, the 🛒
## shop and 🪙 coins (bounties, the wave bonus), ⬆️ upgrades making walls
## harder to break, the 🏰 flag losing health and the run ending (🔄 Try
## again), the coin tricks that don't work (selling back, erasing and buying
## again, hands on the enemies, free stuff), runs starting fresh, a scripted
## defense holding several waves five times over, wave 15's speed, the
## title screen's pop-up, the best wave and the 🏰 sticker, and a friend's
## screen over Wi-Fi.
## godot --headless --path . -- --test=defense

const FAST := 6      # the long runs go this many times faster than real time (the same 120 steps a second)

var g: Game
var w: World
var d: Defense
var seen: Array = []     # the "dfs" events' args


## (frames() waits physics steps here: the playground's clock)
func _init() -> void:
	frames_are_steps = true


func _ready() -> void:
	seed(7)
	Settings.counters.erase(Defense.BEST_KEY)
	Settings.stickers.erase(Defense.STICKER)
	await get_tree().process_frame
	_waves()
	await _start_and_spawn()
	await _shop_and_coins()
	await _upgrades()
	await _traps_and_helpers()
	await _flag_and_lose()
	await _exploits()
	await _fresh_runs()
	await _scripted()
	await _wave15_speed()
	await _ten_and_sticker()
	await _menu()
	await _wifi()
	finish()


# ------------------------------------------------------------ helpers
func new_game(wid := "canvas", diff := "normal") -> void:
	if g and is_instance_valid(g):
		slow()
		g.queue_free()
		await frames(2)
	seen.clear()
	g = Game.new()
	add_child(g)
	g.begin({"world": wid, "mode": "solo", "defense": diff})
	w = g.world
	d = Defense.of(w)
	g.effects.hitstop_ok = false
	w.fx.connect(_saw)
	await frames(3)


func _saw(name: String, a: Dictionary) -> void:
	if name == "dfs":
		seen.append(a)


func saw(k: String) -> Array:
	return seen.filter(func(a: Dictionary) -> bool: return String(a.get("k", "")) == k)


func fast(k := FAST) -> void:
	Engine.physics_ticks_per_second = 120 * k
	Engine.max_physics_steps_per_frame = 4 * k
	Engine.time_scale = k
	if w:
		w.time_scale = k


func slow() -> void:
	Engine.physics_ticks_per_second = 120
	Engine.max_physics_steps_per_frame = 8
	Engine.time_scale = 1.0
	if w and is_instance_valid(w):
		w.time_scale = 1.0


## Somewhere on the ground at `x`.
func gp(x: float) -> Vector2:
	return Vector2(x, d.ground_at(x) - 60.0)


## Buys `id` at `x` (on the ground, or at `y`): "" if it worked, else what the player was told.
func buy(id: String, x: float, y := INF) -> String:
	var p := gp(x) if y == INF else Vector2(x, y)
	var n0 := saw("say").size()
	g.send({"cmd": "defense", "k": "buy", "id": id, "x": p.x, "y": p.y})
	var said := saw("say")
	return String(said.back().txt) if said.size() > n0 else ""


func blues(alive := true) -> Array:
	return w.fighters().filter(func(f: Fighter) -> bool: return f.team == "blue" and (f.alive() or not alive))


func reds() -> Array:
	return w.fighters().filter(func(f: Fighter) -> bool: return f.team == "red")


func owned_plats() -> Array:
	return w.platforms.filter(func(pl: Dictionary) -> bool: return d._group_of.has(int(pl.group)))


func go() -> void:
	g.send({"cmd": "defense", "k": "go"})


## Knocks out every enemy standing (as if a trap did it).
func ko_all() -> int:
	var n := 0
	for f: Fighter in blues():
		f.hurt(99999.0, Vector2(0, -50))
		n += 1
	return n


## Waits game time (up to `secs`) knocking every enemy out as it comes, until the wave is over.
func clear_wave(secs := 40.0) -> bool:
	return await wait_steps_for(func() -> bool:
		ko_all()
		return d.phase != "wave", secs)


# ------------------------------------------------------------ the waves
func _waves() -> void:
	print("🌊 the waves")
	var strength := func(n: int, diff: String) -> float:
		var wd := Defense.wave_def(n, diff)
		var s := 0.0
		for u: Array in wd.units:
			s += float(Catalog.fighter(String(u[0])).hp) * float(u[1])
		if String(wd.boss) != "":
			var b: Dictionary = Catalog.fighter(String(wd.boss))
			s += float(b.hp) * pow(float(b.get("scale", 1.0)) * float(Defense.BOSS_SIZE[String(wd.boss)]), 2.0) * 1.5
		return s * float(wd.hp)
	var blocks: Array = []
	for b in 5:
		var s := 0.0
		for n in range(b * 5 + 1, b * 5 + 6):
			s += float(strength.call(n, "normal"))
		blocks.append(s)
	var rising := true
	for i in blocks.size() - 1:
		rising = rising and float(blocks[i + 1]) > float(blocks[i])
	check(rising, "every five waves are tougher than the five before (%s)" % str(blocks.map(func(v: float) -> int: return int(v))))
	var hp_up := true
	for n in range(1, 30):
		hp_up = hp_up and Defense.wave_hp(n + 1) >= Defense.wave_hp(n)
	check(hp_up and Defense.wave_hp(10) > Defense.wave_hp(1) and Defense.wave_hp(40) <= 2.5, "enemies get tougher slowly (×%.2f at wave 10, at most ×2.5)" % Defense.wave_hp(10))
	check(Defense.wave_def(5).boss == "giant" and Defense.wave_def(10).boss == "trex" and Defense.wave_def(15).boss == "ptero",
		"bosses: the Giant at 5, the T-Rex at 10, a Pterodactyl swarm at 15")
	var bosses := true
	for n in range(1, 41):
		bosses = bosses and (String(Defense.wave_def(n).boss) != "") == (n % 5 == 0)
	check(bosses, "a boss every 5th wave (and only then), on and on")
	var swarm := 0
	for u: Array in Defense.wave_def(15).units:
		if u[0] == "ptero":
			swarm += int(u[1])
	check(swarm >= 6, "wave 15 is a swarm (%d pterodactyls and their boss)" % swarm)
	var easier := true
	for n in range(1, 21):
		easier = easier and Defense.wave_size(n, "easy") <= Defense.wave_size(n, "normal")
	check(easier and Defense.wave_size(4, "easy") < Defense.wave_size(4, "normal") and Defense.wave_hp(5, "easy") < Defense.wave_hp(5, "normal"),
		"Easy has fewer and softer enemies")
	check(Defense.wave_size(20) > Defense.wave_size(15) and Defense.wave_size(26) > Defense.wave_size(11), "after 15 the last five come round again, with more")
	check(Defense.bounty("trex") > Defense.bounty("raptor") and Defense.bounty("raptor") > Defense.bounty("chicken")
		and Defense.bounty("stick", true) > Defense.bounty("trex"), "bounties go by how tough an enemy is (a boss pays the most)")
	check(Defense.wave_bonus(1) == 7 and Defense.wave_bonus(10) > Defense.wave_bonus(5), "and holding a wave pays more each time")


# ------------------------------------------------------------ a run starts
func _start_and_spawn() -> void:
	print("🏰 a run: the fort, the shop, enemies coming")
	await new_game("canvas")
	check(d != null and d.on and d.phase == "build" and d.wave == 0, "a 🌊 run starts with building time")
	check(d.coins == 30 and d.flag_hp == 1000.0 and d.flag_max == 1000.0, "with 30🪙 and a full flag (Normal)")
	check(absf(d.flag_pos.y - 300.0) < 6.0 and d.flag_pos.x < d.zone.y and d.spawn_pos.x > 1000.0, "the flag stands on the ground on the left, the enemies' door is on the right")
	check(not w.world_toys and w.setpieces == null and g.checklist == null, "no 🎪 World toys and no 📋 checklist in a run")
	check(w.fighters().is_empty() and w.toys().is_empty() and w.wigglies().is_empty(), "the world starts empty (no starter toys)")
	await frames(2)
	var dh: DefenseHud = g.hud.defense
	check(dh.active() and dh.visible and dh.shop.visible, "the run's panel and 🛒 Shop are on screen")
	var hidden := true
	for id in ["toybox", "worlds", "magic", "fight", "undo", "clear", "saves"]:
		hidden = hidden and not g.hud.top_buttons[id].visible
	check(hidden and g.hud.top_buttons.pause.visible and g.hud.top_buttons.menu.visible, "the playground buttons that don't belong are hidden (⏸ and 🏠 stay)")
	check(not g.hud.tool_buttons.platform.visible and not g.hud.tool_buttons.wand.visible and g.hud.tool_buttons.erase.visible, "no free 🏗️ Platform or 🪄 Wand tools (🧽 stays)")
	check(texts(dh.panel).contains("30") and texts(dh.panel).contains("Wave 1 in"), "the panel shows the coins and the countdown")
	g.hud.toggle_drawer("toybox")
	check(not dh.shop.visible and not g.hud.drawers.toybox.visible, "Tab (the Toy Box) folds the shop away instead")
	g.hud.toggle_drawer("toybox")
	check(dh.shop.visible, "and opens it again")
	var shop_x := (dh.shop.get_global_transform_with_canvas() * Vector2.ZERO).x
	var info_y := (dh.panel.get_global_transform_with_canvas() * Vector2(0, dh.panel.size.y)).y
	var castle := w.get_global_transform_with_canvas() * (d.flag_pos + Vector2(-50, -120))
	var zone_end := (w.get_global_transform_with_canvas() * Vector2(d.zone.y, d.flag_pos.y)).x
	check(castle.x > 0.0 and castle.y > info_y and zone_end < shop_x,
		"the 🛒 Shop and the panel leave the 🏰 castle and your side in sight (castle %s, panel to y %.0f, zone to x %.0f, shop from x %.0f)" % [castle.round(), info_y, zone_end, shop_x])
	check(not g.hud.top_buttons.toybox.get_parent().get_parent().visible and g.hud.top_buttons.pause.get_parent().get_parent().visible,
		"(no empty button group left at the top)")
	# ▶ the first wave
	var t0 := d.t_left
	await frames(130)
	check(d.t_left < t0 - 0.5 and d.phase == "build", "the countdown counts down")
	go()
	check(d.phase == "wave" and d.wave == 1 and not saw("wave").is_empty(), "▶ Start: wave 1 begins")
	check(not dh.shop.visible, "the shop folds away for the wave (🛒 brings it back)")
	check(w.fight_on, "(the KO feed is on)")
	check(await wait_steps_for(func() -> bool: return blues().size() >= 1, 3.0), "an enemy comes in")
	var first: Fighter = blues()[0] if not blues().is_empty() else null
	check(first != null and first.center().x > d.spawn_pos.x - 150.0 and first.pers == "defend" and absf(first.home.x - d.flag_pos.x) < 200.0,
		"from the right, heading for the flag")
	fast()
	check(await wait_steps_for(func() -> bool: return blues().size() == 5 or d.left == 0, 8.0), "all of wave 1 come (%d)" % blues().size())
	var xs0 := 0.0
	for f: Fighter in blues():
		xs0 += f.center().x
	await wait_steps_for(func() -> bool: return false, 4.0)
	var xs1 := 0.0
	for f: Fighter in blues():
		xs1 += f.center().x
	check(xs1 < xs0 - 300.0, "and they march left, toward the flag")
	# flyers come in high
	d._tidy_enemies()
	d._start_wave(7)
	var flew := await wait_steps_for(func() -> bool:
		for f: Fighter in blues():
			if f.type == "ptero":
				return true
		return false, 12.0)
	var pt: Fighter = null
	for f: Fighter in blues():
		if f.type == "ptero":
			pt = f
	check(flew and pt != null and pt.center().y < d.spawn_pos.y - 150.0, "wave 7's pterodactyls fly in (%.0f px up)" % (d.spawn_pos.y - pt.center().y if pt else 0.0))
	slow()


# ------------------------------------------------------------ 🛒 and 🪙
func _shop_and_coins() -> void:
	print("🪙 the shop, bounties and the wave bonus")
	await new_game("canvas")
	check(buy("wall", -700.0) == "" and d.coins == 26 and owned_plats().size() == 1 and String(owned_plats()[0].style) == "wood", "🧱 a wall: 4🪙, a wooden wall")
	check(buy("soldier", -1100.0) == "" and d.coins == 22 and reds().size() == 1 and reds()[0].type == "soldier" and reds()[0].pers == "defend", "💂 a soldier: 4🪙, on guard")
	var why := buy("mine", 300.0)
	check(why.contains("your side") and d.coins == 22, "nothing on the enemies' side (\"%s\")" % why)
	check(buy("giant", -1000.0) == "" and d.coins == 10, "🔨 a giant (12🪙)")
	check(buy("ufo", -400.0) == "" and d.coins == 0 and w.toys().any(func(t: Toy) -> bool: return t.id == "saucer"), "🛸 a UFO Abductor (10🪙)")
	why = buy("stick", -1050.0)
	check(why.contains("Not enough") and d.coins == 0 and reds().size() == 2, "out of coins: no more (\"%s\")" % why)
	await frames(2)
	var dh: DefenseHud = g.hud.defense
	dh._refresh_shop()
	check((dh._items.stick as Button).disabled and (dh._items.wall as Button).disabled, "the shop greys out what you can't afford")
	# a bounty
	var sol: Fighter = reds().filter(func(f: Fighter) -> bool: return f.type == "soldier")[0]
	sol.hurt(sol.max_hp * 0.6)
	var hp0 := sol.hp
	var feed: Array = []
	w.fx.connect(func(n: String, a: Dictionary) -> void:
		if n == "ko_feed":
			feed.append(String(a.txt)))
	go()
	check(await wait_steps_for(func() -> bool: return blues().size() >= 1, 3.0), "wave 1 starts")
	var b: Fighter = blues()[0]
	b.hurt(99999.0, Vector2(0, -50))
	check(d.coins == 1 and d.kos == 1 and not saw("coin").is_empty(), "knocking an enemy out pays its bounty (🧍 1🪙)")
	check(not feed.is_empty() and String(feed.back()).contains("+1🪙"), "and the KO feed says so (%s)" % (String(feed.back()) if not feed.is_empty() else "nothing"))
	b.hurt(500.0)
	check(Defense.on_ko(w, b) == 0 and d.coins == 1, "but only once")
	fast()
	check(await clear_wave(40.0), "wave 1 is beaten")
	check(d.phase == "break" and d.held == 1 and d.coins == 5 + 7, "a 7🪙 bonus for holding it (%d🪙 in all)" % d.coins)
	check(sol.hp > hp0 + sol.max_hp * 0.25, "your defenders heal a bit between waves (%.0f → %.0f)" % [hp0, sol.hp])
	check(blues(false).is_empty(), "the knocked-out enemies are tidied away")
	check(Defense.best_for("canvas", "normal") == 1 and d.best == 1 and not saw("won").is_empty(), "the best wave here is saved (1)")
	slow()


# ------------------------------------------------------------ ⬆️ upgrades
func _upgrades() -> void:
	print("⬆️ upgrades: wood → stone → concrete")
	await new_game("canvas")
	d.coins = 100
	buy("wall", -700.0)
	buy("wall", -500.0)
	var walls := owned_plats()
	check(walls.size() == 2, "two wooden walls")
	var hp_wood := float(walls[1].max)
	var top := Vector2(-500.0, d.ground_at(-490.0) - 100.0)
	var c0 := d.coins
	check(buy("upgrade", -500.0, top.y) == "" and d.coins == c0 - 4, "⬆️ wood → stone costs 4🪙")
	var st: Dictionary = d._owned_platform(top)
	check(String(st.get("style", "")) == "stone" and float(st.hp) == float(st.max) and float(st.max) > hp_wood * 1.8, "stone: twice as strong (%.0f → %.0f)" % [hp_wood, float(st.get("max", 0.0))])
	check(buy("upgrade", -500.0, top.y) == "" and d.coins == c0 - 10, "⬆️ stone → concrete costs 6🪙")
	var co: Dictionary = d._owned_platform(top)
	check(String(co.get("style", "")) == "concrete" and float(co.max) > hp_wood * 3.0, "concrete: the strongest (%.0f)" % float(co.get("max", 0.0)))
	var why := buy("upgrade", -500.0, top.y)
	check(why.contains("strong") and d.coins == c0 - 10, "and that's as strong as it gets (\"%s\")" % why)
	why = buy("upgrade", -900.0, d.ground_at(-900.0) - 5.0)
	check(why != "" and d.coins == c0 - 10, "only what you bought can be upgraded")
	# the same blast: the wooden wall breaks, the concrete one stands
	var g_wood := int(walls[0].group)
	var g_con := int(co.group)
	w.damage_platforms(Vector2(-700.0, d.ground_at(-690.0) - 120.0), 60.0, hp_wood * 0.6)
	w.damage_platforms(Vector2(-500.0, d.ground_at(-490.0) - 120.0), 60.0, hp_wood * 0.6)
	await frames(2)
	var wood_left := w.platforms.any(func(pl: Dictionary) -> bool: return int(pl.group) == g_wood)
	var con_left := w.platforms.any(func(pl: Dictionary) -> bool: return int(pl.group) == g_con)
	check(not wood_left and con_left, "a blast that breaks a wooden wall only cracks a concrete one")
	# bashing: enemies stuck at a wall break wood much sooner than concrete
	var times := {}
	for style in ["wood", "concrete"]:
		await new_game("canvas")
		d.coins = 100
		buy("wall", -600.0)
		var gid := int(owned_plats()[0].group)
		if style == "concrete":
			buy("upgrade", -600.0, d.ground_at(-590.0) - 100.0)
			buy("upgrade", -600.0, d.ground_at(-590.0) - 100.0)
		fast()
		go()
		var t0 := w.vision_time
		await wait_steps_for(func() -> bool: return not w.platforms.any(func(pl: Dictionary) -> bool: return int(pl.group) == gid) or w.vision_time - t0 > 70.0, 80.0)
		times[style] = w.vision_time - t0
		slow()
	check(float(times.wood) < 45.0 and float(times.concrete) > float(times.wood) + 12.0,
		"enemies bash through wood in %.0f s, concrete holds much longer (%.0f s)" % [float(times.wood), float(times.concrete)])


# ------------------------------------------------------------ traps and helpers
func _traps_and_helpers() -> void:
	print("🔌 every shop item, the cannon trap, helpers, and giving up")
	await new_game("battle")
	d.coins = 999
	var all_ok := true
	var bad: Array = []
	var x := -1100.0
	for it: Dictionary in Defense.SHOP:
		if it.id == "upgrade":
			continue
		var n0 := w.things.size() + w.platforms.size()
		var c0 := d.coins
		var why := buy(String(it.id), x, d.ground_at(x) - 160.0 if it.id == "ledge" else INF)
		if why != "" or d.coins != c0 - int(it.cost) or w.things.size() + w.platforms.size() <= n0:
			all_ok = false
			bad.append("%s (%s)" % [it.id, why])
		x += 44.0
	check(all_ok, "everything in the shop can be bought and put down %s" % str(bad))
	var pst: Toy = null
	var plate: Toy = null
	await new_game("canvas")
	d.coins = 100
	buy("puncher", -600.0)
	for t: Toy in w.toys():
		if t.id == "piston":
			pst = t
		elif t.id == "button":
			plate = t
	check(pst != null and plate != null and pst.facing > 0.0 and plate.global_position.x > pst.global_position.x,
		"🥊 the Piston Puncher's plate is on the enemies' side and its glove punches them back")
	# 🎪 the cannon trap gobbles enemies up and fires them back
	await new_game("canvas")
	d.coins = 100
	buy("cannon", -500.0)
	var cannon: Toy = w.toys().filter(func(t: Toy) -> bool: return t.id == "circus_cannon")[0]
	fast()
	go()
	var fired := await wait_steps_for(func() -> bool: return not (cannon.extra.get("spat", {}) as Dictionary).is_empty(), 40.0)
	var shot: Array = (cannon.extra.get("spat", {}) as Dictionary).keys()
	var far := [-9999.0]
	await wait_steps_for(func() -> bool:
		for uid: Variant in shot:
			var f = w.things.get(int(uid))
			if f is Fighter:
				far[0] = maxf(float(far[0]), (f as Fighter).center().x)
		return false, 1.5)
	slow()
	check(fired and float(far[0]) > cannon.global_position.x + 250.0,
		"🎪 the cannon trap gobbles up an enemy and fires it back the way it came (%.0f px)" % (float(far[0]) - cannon.global_position.x))
	# 🫧 a helper uses its power on enemies that come close
	await new_game("canvas")
	d.coins = 100
	buy("zappy", -600.0)
	var z: Wiggly = w.wigglies()[0]
	fast()
	go()
	var zapped := await wait_steps_for(func() -> bool: return float(d._helper_cd.get(z.uid, 0.0)) > 0.5, 40.0)
	slow()
	check(zapped, "⚡ a Zappy helper zaps enemies that come close")
	# the last ones give up after a long time (no coins for them)
	await new_game("canvas")
	go()
	fast()
	await wait_steps_for(func() -> bool: return d._queue.is_empty() and blues().size() == 5, 10.0)
	var c0 := d.coins
	d.wave_t = Defense.give_up_after(1) * 1.6
	check(await wait_steps_for(func() -> bool: return d.phase == "break", 2.0), "a wave that goes on and on: the enemies give up and run home")
	check(d.coins == c0 + Defense.wave_bonus(1) and blues(false).is_empty() and saw("say").any(func(a: Dictionary) -> bool: return String(a.txt).contains("ran away")),
		"(no coins for them, just the wave bonus)")
	slow()


# ------------------------------------------------------------ 🏳️ the flag
func _flag_and_lose() -> void:
	print("🏳️ the flag gets hurt, and falls")
	await new_game("canvas")
	go()
	fast()
	check(await wait_steps_for(func() -> bool: return d.flag_hp < d.flag_max, 60.0), "enemies that reach the flag hurt it (%.0f)" % d.flag_hp)
	await wait_steps_for(func() -> bool: return d.flag_hp < d.flag_max - 60.0, 15.0)
	check(d.flag_hp < d.flag_max - 60.0 and d.phase == "wave", "more and more (%.0f)" % d.flag_hp)
	d.flag_hp = 20.0
	check(await wait_steps_for(func() -> bool: return d.phase == "lost", 6.0), "when it's down to nothing, the run is lost")
	slow()
	await frames(3)
	var dh: DefenseHud = g.hud.defense
	var txt := texts(dh.card)
	check(dh.card.visible and txt.contains("Flag down") and txt.contains("held 0 waves") and dh.card.find_child("Again", true, false) != null,
		"a friendly 🏳️ Flag down! card with 🔄 Try again")
	check(not saw("lost").is_empty() and Defense.best_for("canvas", "normal") == 1, "(the best wave stays: 1)")
	var c0 := d.coins
	check(buy("stick", -1100.0) != "" and d.coins == c0, "no shopping once the flag is down")
	g.send({"cmd": "defense", "k": "again"})
	await frames(3)
	check(d.phase == "build" and d.wave == 0 and d.coins == 30 and d.flag_hp == d.flag_max and blues(false).is_empty() and not dh.card.visible,
		"🔄 Try again: a fresh start in the same world")


# ------------------------------------------------------------ coin tricks
func _exploits() -> void:
	print("🙅 coin tricks that don't work")
	await new_game("canvas")
	var start := d.coins
	buy("wall", -700.0)
	g.send({"cmd": "unplatform", "x": -700.0, "y": d.ground_at(-690.0) - 100.0})
	check(d.coins == start and owned_plats().is_empty(), "erasing a wall before any wave: all your coins back")
	buy("minefield", -600.0)
	var mines := w.toys().filter(func(t: Toy) -> bool: return t.id == "landmine")
	check(mines.size() == 3 and d.coins == start - 9, "a 🔌 Minefield is three mines and a plate")
	g.send({"cmd": "erase", "uid": (mines[1] as Toy).uid})
	check(d.coins == start and w.toys().is_empty(), "erasing one of its mines takes it all back, and pays it all back")
	for i in 4:
		buy("soldier", -1100.0)
		g.send({"cmd": "erase", "uid": (reds()[0] as Fighter).uid})
	check(d.coins == start and reds().is_empty(), "buying and erasing over and over: no coins made")
	buy("minefield", -600.0)
	mines = w.toys().filter(func(t: Toy) -> bool: return t.id == "landmine")
	w.remove((mines[0] as Toy).uid)
	g.send({"cmd": "erase", "uid": (mines[1] as Toy).uid})
	check(d.coins == start - 9, "a minefield that's already lost a mine gives nothing back")
	# into a wave: no more coins back
	buy("wall", -700.0)
	buy("knight", -1100.0)
	var kn: Fighter = reds()[0]
	go()
	var c0 := d.coins
	g.send({"cmd": "unplatform", "x": -700.0, "y": d.ground_at(-690.0) - 100.0})
	check(owned_plats().is_empty() and d.coins == c0, "in a wave, erasing what you bought gives nothing back")
	buy("soldier", -1050.0)
	var so: Fighter = reds().filter(func(f: Fighter) -> bool: return f.type == "soldier")[0]
	g.send({"cmd": "erase", "uid": so.uid})
	check(d.coins == c0 - 4, "nor does something bought during the wave")
	# hands off the enemies
	check(await wait_steps_for(func() -> bool: return blues().size() >= 2, 4.0), "(enemies are here)")
	var e: Fighter = blues()[0]
	var e2: Fighter = blues()[1]
	g.send({"cmd": "grab", "uid": e.uid, "x": e.center().x, "y": e.center().y})
	check(not w.grabs.has(0), "✋ enemies can't be grabbed")
	g.send({"cmd": "erase", "uid": e.uid})
	g.send({"cmd": "team", "uid": e.uid, "team": "red"})
	g.send({"cmd": "resize", "uid": e.uid, "s": 0.3})
	g.send({"cmd": "nail", "uid": e.uid, "x": e.center().x, "y": e.center().y, "part": "torso"})
	g.send({"cmd": "play", "uid": e.uid})
	g.send({"cmd": "flop", "uid": e.uid, "on": true})
	var links0 := w.links.size()
	g.send({"cmd": "link", "kind": "rope", "a": e.uid, "b": e2.uid, "ax": e.center().x, "ay": e.center().y, "bx": e2.center().x, "by": e2.center().y})
	check(w.things.has(e.uid) and e.team == "blue" and is_equal_approx(e.size, float(e.def.get("scale", 1.0))) and e.nails.is_empty()
		and e.player_id < 0 and not e.flopped and w.links.size() == links0, "🧽 erasing, recoloring, shrinking, nailing, playing, flopping or tying enemies: none of it")
	# no free stuff
	var n0 := w.things.size()
	var p0 := w.platforms.size()
	g.send({"cmd": "spawn", "id": "f:giant", "x": -1000.0, "y": 200.0, "team": "red"})
	g.send({"cmd": "spawn", "id": "lava_tub", "x": -500.0, "y": 200.0})
	g.send({"cmd": "spawn", "id": "w:zappy", "x": -900.0, "y": 200.0})
	g.send({"cmd": "clone", "uid": kn.uid})
	g.send({"cmd": "platform", "x0": -900.0, "y0": 100.0, "x1": -700.0, "y1": 130.0, "style": "concrete"})
	g.send({"cmd": "blueprint", "x": -900.0, "y": 100.0, "bp": {}})
	g.send({"cmd": "magic", "id": "airstrike"})
	g.send({"cmd": "idea", "id": "zoo"})
	await frames(2)
	check(w.things.size() <= n0 + 2 and w.platforms.size() == p0 and not w.fighters().any(func(f: Fighter) -> bool: return f.type == "giant")
		and w.wigglies().is_empty() and reds().size() == 1, "no spawning, copying, 🌋 lava pools, free platforms, builds, spells or Play Ideas")
	kn.hurt(99999.0)
	g.send({"cmd": "revive", "uid": kn.uid})
	g.send({"cmd": "undo"})
	g.send({"cmd": "clear"})
	g.send({"cmd": "world", "id": "meadow"})
	g.send({"cmd": "world_toys", "on": true})
	g.send({"cmd": "fight", "on": false})
	await frames(2)
	check(not kn.alive() and w.world_id == "canvas" and not w.world_toys and w.battle_on and d.on, "no 💖 reviving, ↶ undo, 🧹 clear, other worlds, 🎪 or ⚔️ off")
	check(saw("say").size() >= 10, "and each time you're told why (%d)" % saw("say").size())
	# a Wiggly can't be pulled in two for a free one
	d.coins += 5
	buy("zappy", -1000.0)
	var z: Wiggly = w.wigglies()[0] if not w.wigglies().is_empty() else null
	g.send({"cmd": "grab", "uid": z.uid, "x": z.com.x, "y": z.com.y})
	g.send({"cmd": "drag", "x": z.com.x + 600.0, "y": z.com.y - 300.0, "whole": false})
	check(w.grabs.has(0) and bool(w.grabs[0].whole), "a Wiggly helper is always dragged whole (no splitting)")
	await frames(30)
	g.send({"cmd": "release"})
	check(w.wigglies().size() == 1, "(still one)")
	# a knocked-out enemy pays once, and its body pays nothing
	var c1 := d.coins
	e.hurt(99999.0)
	var paid := d.coins - c1
	g.send({"cmd": "erase", "uid": e.uid})
	e2.hurt(99999.0)
	e2.hurt(99999.0)
	check(paid == Defense.bounty(e.type) and d.coins == c1 + paid + Defense.bounty(e2.type) and not w.things.has(e.uid), "each enemy's bounty once (erasing its body pays nothing)")


# ------------------------------------------------------------ fresh runs
func _fresh_runs() -> void:
	print("💾 runs aren't saved: they start fresh")
	await new_game("canvas")
	check(not g.hud.top_buttons.saves.visible, "💾 is hidden in a run")
	buy("soldier", -1100.0)
	go()
	await frames(10)
	g.send({"cmd": "undo"})
	check(d.wave == 1 and reds().size() == 1, "and ↶ Undo is off")
	await new_game("canvas")
	check(d.wave == 0 and d.coins == 30 and reds().is_empty() and d.best == 1, "leaving and coming back: a new run (the best wave is still 1)")
	g.queue_free()
	await frames(2)
	g = Game.new()
	add_child(g)
	g.begin({"world": "canvas", "mode": "solo"})
	w = g.world
	await frames(4)
	check(Defense.of(w) == null and not g.hud.defense.active() and g.hud.top_buttons.toybox.visible and g.hud.tool_buttons.platform.visible,
		"the playground after a run is the plain playground")
	g.hud.toggle_drawer("toybox")
	check(g.hud.drawers.toybox.visible, "(with its Toy Box)")
	var nf := w.fighters().size()
	g.send({"cmd": "spawn", "id": "f:stick", "x": 0.0, "y": 200.0})
	check(w.fighters().size() == nf + 1, "(and spawning)")


# ------------------------------------------------------------ a scripted defense
## The same plan five times over: a minefield, a wall, soldiers, a knight and
## archers, more each break. Physics isn't the same twice, so it must hold
## waves 1 to 4 every time.
func _scripted() -> void:
	print("🛡️ a scripted defense, five times")
	var held: Array = []
	var flags: Array = []
	var plan := [["soldier", -1150.0], ["mine", -760.0], ["archer", -1250.0], ["knight", -1000.0], ["mine", -560.0], ["soldier", -1100.0],
		["barrel", -850.0], ["archer", -1200.0], ["soldier", -1050.0], ["mine", -660.0], ["knight", -950.0], ["sniper", -1300.0], ["mine", -460.0]]
	for run in 5:
		seed(100 + run)
		await new_game("canvas")
		buy("minefield", -420.0)
		buy("soldier", -1150.0)
		buy("soldier", -1100.0)
		buy("knight", -1000.0)
		buy("barrel", -800.0)
		buy("mine", -650.0)
		var next := 0
		fast()
		while d.held < 4 and d.phase != "lost":
			go()
			await wait_steps_for(func() -> bool: return d.phase != "wave", 150.0)
			if d.phase == "wave":
				break
			# spend the coins (round the plan again when it's done)
			var guard := 0
			while guard < 20 and d.coins >= d.price(String(plan[next % plan.size()][0])):
				buy(String(plan[next % plan.size()][0]), float(plan[next % plan.size()][1]))
				next += 1
				guard += 1
		slow()
		held.append(d.held)
		flags.append(int(d.flag_hp))
	var all4 := held.all(func(n: int) -> bool: return n >= 4)
	check(all4, "the defense holds 4 waves every time (held %s, flag left %s)" % [str(held), str(flags)])


# ------------------------------------------------------------ speed
func _wave15_speed() -> void:
	print("⏱️ wave 15 runs smoothly")
	await new_game("canvas")
	d.coins = 60
	for x in [-1150.0, -1100.0, -1050.0, -1000.0]:
		buy("soldier", x)
	buy("archer", -1200.0)
	buy("minefield", -500.0)
	d._start_wave(15)
	await wait_steps_for(func() -> bool: return d._queue.is_empty() or w.vision_time < 0.0, 15.0)
	var ms := await _step_ms(600)
	check(ms < 10.0, "wave 15 (the swarm, and your defenders): %.2f ms a physics step (median)" % ms)
	# a big late wave never has more on screen than the cap
	await new_game("canvas")
	var cap := int(Defense.DIFF.normal.cap)
	var big := 16
	while Defense.wave_size(big) <= cap + 4 and big < 100:
		big += 1
	d.flag_hp = 1.0e7     # (no defenders: the flag mustn't fall first)
	d._start_wave(big)
	var most := [0]     # (a lambda can't change a number outside it, but it can change what's in a list)
	fast()
	await wait_steps_for(func() -> bool:
		most[0] = maxi(int(most[0]), d._alive_count())
		return false, 30.0)
	slow()
	check(Defense.wave_size(big) > cap and int(most[0]) <= cap and int(most[0]) >= cap - 4, "a big wave (wave %d, %d enemies) has at most %d on screen at once (%d)" % [big, Defense.wave_size(big), cap, int(most[0])])


func _step_ms(n: int) -> float:
	var clock := _StepClock.new()
	add_child(clock)
	while clock.steps.size() < n:
		await get_tree().physics_frame
	clock.queue_free()
	var s: Array[float] = clock.steps.duplicate()
	s.sort()
	return s[s.size() / 2]


## Times physics steps: runs before everyone else's _physics_process and _process.
class _StepClock extends Node:
	var steps: Array[float] = []
	var _t0 := -1

	func _init() -> void:
		process_physics_priority = -1000000000
		process_priority = -1000000000

	func _physics_process(_d: float) -> void:
		var now := Time.get_ticks_usec()
		if _t0 >= 0:
			steps.append((now - _t0) / 1000.0)
		_t0 = now

	func _process(_d: float) -> void:
		if _t0 >= 0:
			steps.append((Time.get_ticks_usec() - _t0) / 1000.0)
			_t0 = -1


# ------------------------------------------------------------ 🏰 ten waves
func _ten_and_sticker() -> void:
	print("🏰 ten waves: the card and the sticker")
	await new_game("battle", "easy")
	Settings.stickers.erase(Defense.STICKER)     # (the speed test's waves 15 and up earned it already)
	var b0 := Defense.best_any()
	check(b0 >= 1 and b0 < 10 and StickerBook.progress(Defense.STICKER) == [b0, 10] and StickerBook.find(Defense.STICKER).name == "Fort Hero",
		"the 📒 book counts toward 🏰 Fort Hero (%d / 10)" % b0)
	d.held = 9
	d._start_wave(10)
	check(not Settings.stickers.has(Defense.STICKER), "(not yet at the start of wave 10)")
	d._tidy_enemies()
	d._queue.clear()
	await frames(40)
	check(Settings.stickers.has(Defense.STICKER), "holding wave 10 earns the 🏰 Fort Hero sticker")
	check(d.phase == "break" and d.held == 10 and Defense.best_for("battle", "easy") == 10 and Defense.best_for("canvas", "normal") < 10,
		"holding it saves 10 as the best here (each world and difficulty has its own)")
	await frames(3)
	var dh: DefenseHud = g.hud.defense
	check(dh.card.visible and texts(dh.card).contains("10 waves held") and texts(dh.card).contains("Keep going"), "a 🏰 winner's card, then ▶ Keep going")
	check(dh.shop.visible, "and the shop is open again for the break")
	check(Defense.best_any() == 10 and StickerBook.progress(Defense.STICKER).is_empty() and StickerBook.all().any(func(s: Dictionary) -> bool: return s.id == Defense.STICKER),
		"(it's in the book)")


# ------------------------------------------------------------ the title screen
func _menu() -> void:
	print("🏠 the title screen's 🌊 Trap Defense")
	slow()
	if g:
		g.queue_free()
		g = null
	await frames(2)
	var fake := _FakeMain.new()
	add_child(fake)
	var m = load("res://ui/menu.gd").new()
	m.main = fake
	add_child(m)
	await frames(3)
	var btn: Button = m.find_child("TrapDefense", true, false)
	check(btn != null, "the 2D card has a 🌊 Trap Defense button")
	btn.pressed.emit()
	await frames(2)
	var shade: Control = m.modal
	var ws: Node = shade.find_child("DefenseWorlds", true, false) if shade else null
	check(ws != null and ws.get_child_count() == Defense.WORLDS.size(), "it opens a pop-up with %d worlds to defend" % Defense.WORLDS.size())
	var cv: Button = shade.find_child("W_canvas", true, false)
	var bt: Button = shade.find_child("W_battle", true, false)
	check(cv != null and cv.text.contains("🏅 %d" % Defense.best_for("canvas", "normal")) and bt.text.contains("—"), "each with your best wave there (Normal)")
	(shade.find_child("D_easy", true, false) as Button).pressed.emit()
	check(bt.text.contains("🏅 10"), "(and on Easy)")
	bt.pressed.emit()
	(shade.find_child("StartDefense", true, false) as Button).pressed.emit()
	check(fake.opts == {"world": "battle", "defense": "easy"}, "▶ Start: the run in the world and difficulty picked (%s)" % str(fake.opts))
	m.queue_free()
	fake.queue_free()
	await frames(2)


class _FakeMain extends Node:
	var args := {}
	var opts := {}

	func start_game(o: Dictionary) -> void:
		opts = o


# ------------------------------------------------------------ 📡 Wi-Fi
func _wifi() -> void:
	print("📡 a friend's screen")
	var host := Game.new()
	add_child(host)
	host.begin({"world": "battle", "mode": "host", "defense": "normal"})
	g = host
	w = host.world
	d = Defense.of(w)
	w.fx.connect(_saw)
	if host.net == null:
		check(false, "the host is hosting (couldn't open the port: is another test using it?)")
		return
	var friend := Game.new()
	add_child(friend)
	friend.begin({"world": "meadow", "mode": "client", "ip": "127.0.0.1"})
	if not await wait_real_for(func() -> bool: return friend.net.connected and Defense.running(friend.world), 6.0):
		check(false, "a friend joins and sees the run (couldn't connect: is another test using the port?)")
		host.queue_free()
		friend.queue_free()
		await frames(3)
		return
	var fd: Defense = Defense.of(friend.world)
	var fh: DefenseHud = friend.hud.defense
	await wait_real_for(func() -> bool: return fh.active(), 2.0)
	check(friend.world.world_id == "battle" and fd.coins == 30 and fd.flag_pos.distance_to(d.flag_pos) < 1.0 and fh.active(),
		"the friend sees the host's run: the world, the coins, the flag")
	check(not friend.hud.top_buttons.toybox.visible and fh.shop.visible and not fh._go_btn.visible, "with the shop (but ▶ Start is the host's)")
	friend.send({"cmd": "defense", "k": "buy", "id": "soldier", "x": -950.0, "y": d.ground_at(-950.0) - 60.0})
	check(await wait_real_for(func() -> bool: return d.coins == 26 and reds().size() == 1, 3.0), "a friend buys a soldier with the shared coins")
	check(await wait_real_for(func() -> bool: return fd.coins == 26 and friend.world.fighters().size() == 1, 3.0), "and sees the coins go down")
	friend.send({"cmd": "spawn", "id": "f:giant", "x": -900.0, "y": 100.0, "team": "red"})
	friend.send({"cmd": "defense", "k": "go"})
	check(await wait_real_for(func() -> bool: return texts(friend.hud.toasts).contains("Shop"), 3.0), "a friend's spawning is turned down, and they're told why")
	check(w.fighters().size() == 1 and d.phase == "build", "(no giant, and only the host starts waves)")
	host.send({"cmd": "defense", "k": "go"})
	check(await wait_real_for(func() -> bool: return fd.phase == "wave" and fd.wave == 1 and texts(fh.panel).contains("Wave 1"), 3.0), "the host starts wave 1: the friend's panel says so")
	await wait_real_for(func() -> bool: return blues().size() >= 1, 3.0)
	blues()[0].hurt(99999.0)
	check(await wait_real_for(func() -> bool: return fd.coins == 27, 3.0), "a knock-out's coin shows on the friend's screen too")
	d.flag_hp = 1.0
	d._lose()
	check(await wait_real_for(func() -> bool: return fh.card.visible and texts(fh.card).contains("Flag down"), 3.0), "the friend gets the 🏳️ card too")
	check(fh.card.find_child("Again", true, false) == null and texts(fh.card).contains("Waiting for the host"), "(only the host can 🔄 Try again)")
	host.send({"cmd": "defense", "k": "again"})
	check(await wait_real_for(func() -> bool: return not fh.card.visible and fd.phase == "build" and fd.coins == 30, 3.0), "the host tries again: so does the friend")
	check(NetHost.cmd_ok({"cmd": "defense", "k": "buy", "id": "wall", "x": 0.0, "y": 0.0}) and not NetHost.cmd_ok({"cmd": "defense", "k": "buy", "id": "nuke", "x": 0.0, "y": 0.0})
		and not NetHost.cmd_ok({"cmd": "defense", "k": "cheat"}), "(the host only takes real shop items)")
	friend.queue_free()
	await wait_real_for(func() -> bool: return false, 0.3)
	host.queue_free()
	g = null
	await wait_real_for(func() -> bool: return false, 0.3)
