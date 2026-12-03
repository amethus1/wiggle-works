# 🫧 Wiggle Works

A physics sandbox and battle simulator made in **Godot 4.7**. Drop in **stick-figure soldiers, knights, ninjas, animals and dinosaurs**, give them swords, guns and armor, put them on teams and watch them fight. Blow everything up with grenades, C4, napalm and nukes, build platforms and forts, and dig lava pits and acid vats. There's also a **3D battlefield** you watch from above at an angle (isometric view), plus the squishy **Wigglies**, toys, machines and gadgets, twelve worlds with their own toys, 🧩 contraption puzzles, 🌊 a trap defense game, stickers, and play together with friends on the same Wi-Fi.

It stays cartoony: no blood. Knocked-out fighters get X eyes and spinning stars.

## Play it

### Install on Windows

1. Open **https://github.com/amethus1/wiggle-works/releases/latest** and, under **Assets**, click **WiggleWorks-Windows.exe**. If the browser says the file isn't commonly downloaded, choose **Keep**.
2. Make a folder for it, for example **Documents\Wiggle Works**, and move the `.exe` there. Don't use Program Files: the game updates itself, so it needs a folder it's allowed to change.
3. Double-click it. The first time, Windows may say **"Windows protected your PC"** because the game isn't signed. Click **More info → Run anyway**.
4. To play together over Wi-Fi, click **Allow** if Windows Firewall asks.
5. For a desktop icon, right-click the `.exe` → **Show more options → Send to → Desktop (create shortcut)**.

### Updates

When the game starts, it asks GitHub whether there's a newer version. If there is, **✨ New version!** pops up. **⬇️ Update now** downloads it, checks it arrived whole, swaps it in and restarts the game; **Later** skips it until next time. It only installs a file from this game's own GitHub releases whose SHA-256 fingerprint matches (the one GitHub gives, or else the one in the release's `SHA256SUMS.txt`; with no fingerprint it doesn't update), and if the download stalls for 30 seconds it gives up and says so. **⚙️ Settings → 🔄 Updates** has **Check for updates now** and a switch to stop checking when the game starts. The title screen shows the version in the bottom corner.

On a Mac, the update button opens the download page instead. The updater only ever opens this game's own GitHub pages.

### Other ways

- **Mac:** download **WiggleWorks-Mac.zip** from the same page (or unzip `build/mac/Wiggle Works.zip`), then **right-click Wiggle Works.app → Open**. Double-clicking the first time says it can't check the developer, because the app isn't signed by Apple.
- **Windows, without the internet:** copy `build/windows/Wiggle Works.exe` to the other computer and run it.
- **From the project:**
  ```bash
  godot --path .            # title screen
  godot -e --path .         # open it in the Godot editor
  ```

### Title screen and ⚙️ Settings

The title screen has two cards: **🫧 Playground** (**▶ Play** goes to the world named under it, or pick one of the 12 worlds) and **⚔️ 3D Battle**. The Playground card also has the **🎪 World toys** switch, **🌊 Trap Defense** and **🧩 Challenges** (see below). **📂 Load** carries on with a saved playground, and **📒 Stickers** shows how many you've got. Esc or a click outside closes a pop-up. Arrow keys, Tab or a gamepad move between buttons, and Enter (or the pad's A) presses one.

**⚙️ Settings** is the same pop-up everywhere (**⚙️ Me** on the title screen, **⚙️** in the playground, **🔧 Settings** inside 3D Battle's ⚙️ Battle Rules): your name and color, 🔊 Sound, 🎵 Music, 🧩 Pop-off limbs for the playground (turn it off and pulled arms and legs only stretch), 🖥️ Full screen, 🔍 Button size (Small, Normal, Big, Huge), 📳 Screen shake for the playground, ✨ Smooth edges for 3D Battle (on to start with; turn it off if 3D is slow), and 🔄 Updates.

🔊 Sounds come from where things are: left or right on screen, and in first person from where you're looking. A big battle never gets distorted, and the important sounds (a nuke, the victory tune, a sticker) are never cut off by gunfire.

## Fighters

Open the **Toy Box** (Tab) and pick **People**, **Animals** or **Dinos**. Before placing one, choose its **team** and **personality** at the top of the Toy Box.

- **People:** Stick Figure, Soldier (rifle), Knight (sword and shield), Viking (axe), Archer (bow), Sniper, Rocketeer (bazooka), Grenadier, Gunner (machine gun), Medic (heals teammates), Ninja (katana) and Giant (big hammer).
- **Animals:** Dog, Wolf, Bear, Bull, Elephant and Chicken.
- **Dinos:** T-Rex, Raptor, Triceratops, Stegosaurus, Brachiosaurus and Pterodactyl (flies).
  - The Brachiosaurus is gentle, but hurt it on purpose and it gets angry and stomps you (GRRR!) for a few seconds.
  - The Pterodactyl swoops, snatches up people and small animals, carries them up and drops them (they land softly). A T-Rex is too heavy.

**Teams:** 🔴 Red, 🔵 Blue, 🟢 Green, 🟡 Yellow and 🐾 Wild. Wild beasts fight everyone. Teammates never hurt each other. If two or more teams are still up and 15 seconds go by with nobody getting hurt (say, two archers with a wall between them), everyone shouts **📣 CHARGE!** and runs straight at the enemy, so a battle never gets stuck.

**Personalities:**

| Personality | What it does |
|---|---|
| ⚔️ Attack | Charges the nearest enemy |
| 🛡️ Defend | Stands guard at its post (even on a tower) and fights whoever comes close |
| 🎯 Ranged | Keeps its distance and shoots |
| 😡 Berserk | Runs in fast and hits hard, never retreats |
| 😱 Coward | Runs away when it's hurt (📣 CHARGE! makes even cowards brave) |
| 🌼 Peaceful | Never starts a fight |

**Fighters have feelings too:**
- 👀 **Eyes:** fighters blink every few seconds. They look at who they're fighting, at a big BOOM, or at a toy whizzing past. Play a fighter and its eyes follow your mouse!
- 🎉 **Cheering:** when a team wins a fight, the winners hop up and down, wave both arms and grin.
- 🥶 **Brrr:** a fighter stuck in ice shivers in its ice block. On a snowy night everyone shivers now and then.
- 💦 **Feelings:** scared fighters break out in a panic sweat. Angry ones squint, ready to go!
- 🦘 **Squash and stretch:** fighters stretch tall when they jump and squash down when they land.
- 💨 **Speed trail:** a fighter sent flying really fast leaves a few see-through copies behind it.

**🎩 Style:** pick a fighter and press **🎩 Style**. Pick a 🎩 top hat, 👑 crown, 🧢 cap, 🎀 bow or 🥳 party hat, and a 🧣 scarf or 🦸 cape that flaps as they run. Tap the same one again to take it off.
- 🐕 Dogs and dinosaurs can dress up too. A T-Rex in a crown!
- 🪖 A hat pops a helmet off (it lands nearby to put back on). Put the helmet back on and it goes over the hat.
- 👥 Your dressed-up fighters are saved, kept in your 📦 builds, and friends see them too.

**Start the battle** with the **⚔️ button** at the top of the screen. Press it again to pause the fighting while you set things up. When only one team is left, it wins: 🏆 and confetti! 2D battles get the battle music. Swords swoosh, and blasts and big blows jolt the screen (📳 Screen shake in ⚙️ Settings says how much). When you play a fighter, big blows stop the game for a blink.

- **📊 Tug-of-war bar:** during a fight, a bar under the top buttons shows which team is stronger. Watch it tip!
- **💥 Knock-outs** pop up on the right, like "🦖 T-Rex KO!" or "🔌 Minefield ×3!". Traps get a gold border.
- **🏆 Winner card:** when one team is left, it shows who won, the ⭐ MVP (most knock-outs), the knock-outs, 🔌 trap KOs, 💥 booms and how long it took.
- **⏮ Rematch:** when you press ⚔️, the game remembers how everything was. After the fight, press **⏮** (top bar) or the big **⏮ Rematch** on the winner card, and everyone, every trap and every wire is back where it started. Change something and fight again! (↶ Undo brings back the battlefield the way the fight left it.)

**What you can do with a fighter (click it to select it):**
- **Play as it:** see 🎮 Playing a fighter below.
- **Arm it:** drag a weapon or armor onto a person ("🤝 Equip" shows who'll get it), or select the weapon and press **🤝 Give**. When a person gets back up with empty hands, they grab a weapon lying nearby.
- Change its team or personality, revive it, 🫳 drop its weapon, resize, copy or delete it. **🤸 Flop** makes it go all floppy, **🧍 Stand** gets it back up, and **✂️** cuts its ropes, glue and nails.
- Grab and throw it, pull it about and pose it: see 🤸 Grab, pull and pose below.

### 🎮 Playing a fighter

- Select one and press **🎮 Play** (or **C**). **A/D** walk, **W** (or Space) jumps, aim with the mouse, and click or hold **F** to attack. **⏹ Stop** (or Esc) hands it back.
- A bar at the bottom shows your ❤️ health, your armor (⛑️ 🦺 🛡️) and when your weapon is ready again.
- 🎯 A target shows where you aim, and a ring round it fills up when you can attack again.
- 🏹 💣 Dotted lines show where an arrow or a grenade will land, even on the 🌙 Moon or 🙃 Upside Down! 🗡️ A faint arc shows how far your sword, hammer or bite can reach, and ✨ little sparkle ticks pop up where your hits land.
- 📷 The camera peeks a little ahead toward where you aim.
- Knocked out? You jump into the nearest teammate and keep going. If nobody is left on your team, press **💖 Revive** (or **R**) to get back up.
- **🎮 Gamepad:** the left stick walks, the right stick aims, RT attacks and A jumps. Start plays the one you picked, and Back stops.

### 🤸 Grab, pull and pose

Fighters are like wooden toy action figures. No blood, ever!

- ✋ Grab a fighter by a hand, a foot or the head: they dangle from it, kicking their legs and waving their arms (a soldier keeps shooting!). Let go and they scramble back up. Grab someone standing by an arm and they dig in and tug back for a moment before they tumble.
- Throw them and they go floppy, then get back up a moment later (unless they were knocked out).
- ⇧ Shift-drag a fighter to carry them somewhere still standing, weapon and all.
- 🪢 Ropes, glue, hinges, springs and wires go on the arm or leg you let go on. Tie three 🎈 balloons to one foot and watch someone float away upside down! Tie their two wrists (or ankles) together and they stand there tied up.
- 📌 Nail a hand or a foot to a wall or a Spinny Wheel and they hang there swinging. Click it again to pull the nail out.
- ⏸ Pause, then drag an arm or a leg to pose it. Press play and they hold the pose for a moment.
- 🧩 Pull an arm or a leg hard and it stretches like rubber (creak!). Pull more and it POPS off with stars and confetti. It's a real toy you can throw, glue or wave about, and after a little while it floats back and clicks in: CLICK-BOING! A War Hammer can knock one off too. (Turn off 🧩 Pop-off limbs in ⚙️ Settings and they only stretch.)
- 🦵 Someone missing a leg hops along on the other one, and with one arm they can't hold a two-handed weapon like a rifle. A Medic puts the missing piece straight back.
- ⚔️ Trip a fighter over or pick one up by the hand and they really grip their weapon: swords CLANG when they meet, a War Hammer knocks blocks and balls flying, and grabbing the sword YOINKs it out of their hand.
- 🪖 A big bonk on the head knocks a helmet off. DING! Drop it on someone else to wear it (even a T-Rex!). Knock off a Knight's shield arm and the shield comes off too.
- 🎯 Where a hit lands matters: on the head it's a BONK with dizzy stars, on the weapon arm they shake a sore hand (or drop their weapon), and on a leg they hop about on one foot. Band-aids show where it hurt, and a Medic sticks on glowing heart plasters.
- 🤲 Falling past a ledge or a rope, fighters grab it with a hand, swing, and climb up.

### 🐾 Beast tricks

- 🦕 Knock a Brachiosaurus over and its long neck bends in three places, and its tail in two. Grab it by the head and the whole neck follows! Tie a rope to its head to hang a swing from it.
- 🛝 Drop a fighter on a Brachiosaurus's long neck and they slide down it into the saddle on its back. Let go of a fighter or a Wiggly over the saddle and they ride along.
- 🐕 Throw a ball near a dog: it runs after it, carries it back in its mouth and drops it by you.
- 🦖 A T-Rex can CHOMP someone (or a go-kart!), shake them about and toss them sky-high. They come down seeing stars.
- 🐘 An elephant's trunk grabs toys and fighters and throws them. Get an elephant wet (🌧️ rain!) and it sprays water that puts out fires.
- 🦕 A Stegosaurus turns its back and whips its spiky tail: blocks and squads go flying. THWACK!
- 🐾 Beasts' legs, tails, necks and wings can be grabbed and 📌 nailed, just like people's arms and legs.

### Weapons and armor

- **🗡️ Weapons:**
  - Melee: sword, katana, axe, spear, war hammer, club and laser sword. The laser sword glows at night, and a fighter holding one, facing the shooter, bats shots away (PING!), sometimes right back.
  - Guns: pistol, rifle, shotgun, machine gun, sniper rifle and laser blaster.
  - Others: bazooka (rockets), bow (arrows), flamethrower and a bag of grenades.
- **🛡️ Armor:** helmet, body armor and shield. Each one blocks part of every hit.
- **🎒 Things to wear** (in the Armor tab; drop one on a fighter): 🚀 Jetpack (whoosh, up! Playing someone, hold W or Space), 🪂 Parachute (pops open when you fall fast and floats you down) and 🟢 Bouncy Boots (jump much higher and land with a BOING).

### Explosives and hazards

- **💣 Booms:**
  - Grenade, dynamite, C4 (double-click or press F to set it off) and landmine (goes off when stepped on).
  - Explosive barrel, cluster bomb, napalm (leaves fire), acid bomb, and the ☢️ **Nuke**. The nuke counts down, then flattens everything.
- **🌋 Hazards:** lava pit, acid vat and water tank. Lava sets things on fire, acid fizzes them, and water puts fires out.
- **💣 button (top bar):** sets off every C4 in the world at once.
- **✨ Magic:** Airstrike, Artillery, Meteor Shower and Heal Everyone.

### Platforms

Pick the **🏗️ Platform** tool (**P**), choose a kind, then **drag a rectangle** to build a platform:
- 🪵 Wood, 🔩 Metal, 🪨 Stone or 🧱 Concrete.
- 🛝 **Ramp:** a slope things roll down. Drag up or down to tip it the way you want.
- 🍬 **Bouncy Candy:** everything bounces off it. Boing!
- 🧊 **Slippery Ice:** everyone slides right along. Wheee!
- ⬆️ **One-Way:** jump up through it from below, then stand on top.

Explosions don't move platforms, but enough booms crack and break the ones you build (wood first, concrete last). The world's own forts and the walls of pits and tanks don't break. The Toy Box **Platforms** tab has ready-made pieces: small and big platforms, wall, tower, bunker and bridge. Erase a platform with the 🧽 Eraser.

## 🧩 Contraption Challenges

Press **🧩 Challenges** on the title screen (on the 🫧 Playground card) and pick one of 12 short puzzles, from 🎯 Sky Hoop to ☄️ Meteor Shelter.

- Each one gives you a goal and a **tray of parts** (it shows how many of each you have). Only tray parts can go in, and things with a 🔒 belong to the puzzle and can't be moved.
- The world waits while you build. Press **▶ Go!** (or Space) and watch your contraption work!
- **⏮ Try again** puts everything back to just before ▶ Go, and your parts stay where you put them. **🔄** starts over with a full tray. Stuck? Press **💡 Hint**.
- ⭐ for solving it, ⭐⭐ for using only a few parts, and ⭐⭐⭐ for doing even better (the panel says how).
- The first 3 are open, and every challenge you solve opens another one. Solving them all earns the 🧩 Puzzle Builder sticker, and ⭐⭐⭐ on every one earns 🌟 Star Tinkerer.
- Playing together: the host picks the challenge, and friends put down parts from the same tray and can press ▶ Go too.

## 🌊 Trap Defense

Keep your 🏰 castle flag safe! Press **🌊 Trap Defense** on the title screen (on the 🫧 Playground card), pick a world (Battle Valley, Blank Canvas, Toy Room, Sunny Meadow or Dino Valley) and 🙂 Easy or 😤 Normal, then **▶ Start!**.

- Enemies march (and fly) in from the right, one wave after another, and each wave is a bit tougher. Every 5th wave has a 👑 boss: a Giant, then a T-Rex, then a whole swarm of pterodactyls!
- Open the **🛒 Shop** (or press Tab) to buy walls and ledges, traps (a landmine, a boom barrel, a 🔌 Minefield, a 🥊 Piston Puncher, a 🧲 Disarm Gate, a 🛸 UFO Abductor and a 🎪 Cannon Trap), defenders and Wiggly helpers. Click on your side of the dashed line to put them down.
- ⬆️ Upgrade a wall or a ledge from wood to stone to concrete: it gets much harder to bash or blow up.
- You get 🪙 coins for every enemy knocked out and for every wave you hold. Erase something before the next wave starts and you get your coins back. After a wave, it's yours for good.
- The first wave comes by itself after a little time to build. **▶ Start!** (or **▶ Go!** between waves) brings the next one sooner.
- If the flag falls it's 🏳️ "Flag down!": press 🔄 Try again. A run isn't saved, but your best wave is kept for each world (on Easy and on Normal), and holding 10 waves earns the 🏰 Fort Hero sticker.
- Playing together on Wi-Fi? Friends share the coins and build with you, and the host starts the waves.

## ⚔️ 3D Battle

Click **⚔️ 3D Battle** on the title screen. It's a 3D battlefield you look down on at an angle (isometric view). Place armies, animals and dinosaurs, press **▶ Fight!** and watch them battle it out. Fighters get blasted into the air, fly all over the place, and land as floppy ragdolls. They get back up unless they've been knocked out.

1. Pick something in the **Toy Box** on the left (People, Animals, Dinos, Vehicles, History, Booms, Hazards or Build).
2. For fighters, choose a **team** color, a **mood** and a **size** (🐜 Tiny, Normal, Big or 🦖 Huge). ✨ Auto lets each fighter do what it's best at. Big fighters are tougher, heavier and harder to knock over.
3. Click the ground to place one. **Drag** to place a whole line, and **Shift-drag** for a big block (lined up with the camera, however it's turned).
4. Press **▶ Fight!** (Space). The team counts at the top right show who's left. The 🏁 Battle goal in ⚙️ Battle Rules decides who wins: the last team standing (the usual), whoever keeps their 👑 King safe, or whoever holds the 🚩 hill. 🏆

**What's in it:**
- **New in 3D only:**
  - 🧙 **Wizard:** casts fireballs that set things alight.
  - 🤖 **Robot:** an armored laser blaster that falls apart into tin pieces.
  - 🦍 **Gorilla:** punches, ground-pounds and throws boulders.
  - 🦣 **Mammoth:** charges with its tusks.
  - 🐉 **Dragon** (in the Dinos tab): flies, circles and breathes fire.
- **🚜 Vehicles:** each is painted in its team color, and you can drive or fly every one of them (see Play as a fighter).
  - **Tank:** turret cannon plus a small machine gun.
  - **Jeep:** a fast machine-gun jeep that runs people over.
  - **🏎️ Race Car:** no gun, just speed. Fighters it rams go flying with a "BONK!", and it honks.
  - **🚁 Helicopter:** spinning rotors, a swivelling chin gun and rocket pods. It hovers, circles and shoots.
  - **🛩️ Fighter Plane:** a propeller fighter that starts in the air, makes strafing dives and bomb runs, and dogfights other aircraft.
  - **Cannon:** lobs cannonballs from far away.
  - **MG Turret:** a sandbag machine-gun nest.

  Bullets bounce off vehicles, but rockets and bombs hurt. Big blasts flip them, and they bounce back onto their wheels. When destroyed they blow apart into smoking pieces; shot-down aircraft trail smoke, spin down and crash, and their crews bail out under little team-colored 🪂 parachutes. Tanks and jeeps going fast smash crates, History fences and stakes, and small trees, and kick up dust behind their wheels and treads; the tank rocks back when it fires, and mines go off under its treads. You can pick ground vehicles up with ✋ Grab and drop them somewhere else.
- **People, animals and dinos:** the same 24 as the 2D game, as chunky 3D models with their own moves:
  - Knights block with their shields and medics heal their friends.
  - Ninjas dodge, and snipers aim with a red laser.
  - Bulls and triceratops charge, the T-Rex roars and tosses things, and pterodactyls swoop.
  - 💦 Fighters splash as they wade through water.
- **🧠 Smarter fighters:** swords and claws go for enemies they can reach, and if only archers up a tower are left, they chop the tower's legs until it comes down. Shooters up a tower or hill shoot a bit further and steadier. Rocketeers and tanks won't fire into a wall in the way: they go round it. Shield fighters and musket lines march in a loose line, and shooters under fire duck behind nearby sandbags, crates or low walls and keep shooting.
- **🔥 Burning wood:** napalm, fireballs and dragon fire set wooden towers, ramps, bridges, History fences and stakes, and trees alight. They burn with cartoon flames, turn charcoal black, set fighters touching them on fire and spread to wood nearby, then collapse (trees fall over). Stone, concrete and sandbags don't burn, and lava pools don't set wood alight. The ❓ Help has a 🔥 What happens in a battle page about all this.
- **💣 Booms:** grenade, dynamite, C4 (press 💥 Detonate or **B**), landmine, boom barrel (they set each other off), cluster bomb, napalm, acid bomb, ✈️ airstrike, ☄️ artillery and the ☢️ **NUKE**. The nuke makes a white flash, shock rings and a mushroom cloud, knocks over whole armies, and flattens buildings.
- **🌋 Hazards:** lava pool, lava lake, acid pool and acid swamp. Drag to make them bigger. Fighters walk around them (unless they're berserk). Anything that falls in sinks with a sizzle.
- **🧱 Build:** block, wall, ramp, tower (archers can stand on top), bunker, bridge, sandbags and crates. Explosions knock buildings apart, and pieces with nothing under them fall.
- **🗺️ Maps** (each is 384 m across, with hills, forests, dirt roads, lakes and farms around the middle, and mountains or the sea on the horizon):
  - Grassland, Desert, Snow and Volcano (8 lava pools and a smoking volcano).
  - 🌾 **Farmland:** striped fields, fences, stone walls, barns and a windmill.
  - 🏖️ **Beach:** the sea on one side, sand, then bluffs with gullies, fields and a village.
  - ⛰️ **Mountain Pass:** a narrow valley between tall cliffs that opens out at each end.
  - 🏘️ **Town:** a square, a street grid, about 150 buildings and a church.

**🎮 Play as a fighter or vehicle:** select one and press **🎮 Play as me!** (or **P**).
- **WASD** moves and the **mouse** aims. **Click** (or hold F) to attack, and press **Space** to jump.
- Click on an enemy to lock on. Click the ground to shoot at that spot.
- The camera follows you, and a spinning ring marks your fighter. **Esc** hands it back to the computer.
- **👀 First person (V):** look out of its eyes. The mouse looks around, W walks where you're looking, and a crosshair shows where your shots go. A bar under the crosshair shows your weapon reloading. You see your own weapon in your hands. Fighters standing right in front of your face fade away so they don't block the view. Press **V** again for the overhead view. If you get knocked out (or your vehicle is wrecked), you jump straight into the nearest teammate and keep going: a fighter takes over before a vehicle does. When nobody is left on your team, you go back to the overhead view. Playing overhead, a knock-out just goes back to watching. When the battle ends, the mouse is let go so you can click ⏮ Play it again.
- **⇥ Tab (or N):** jump into the nearest teammate, in first person or overhead. Press it again for the next one, round and round. Teammates a friend is playing, or lying knocked down, are skipped. Neither Tab nor a knock-out ever puts you in a plane that's going down.
- **🖱️ Right-click powers:** every fighter, animal and dinosaur has one (vehicles use right-click for their second gun). The keys at the top of the screen show yours. A power needs a moment to recharge: overhead, a pill under your keys fills up and says when it's ready; in first person, a glowing ring round the crosshair fills up and pings.
  - 🛡️ Knights, hoplites, legionaries, Saxons, Gauls and Immortals: hold to block. It stops hits from the front and sides much better, but you walk slower, and it's block or swing: let go of right-click to attack (the shield drops while you swing).
  - 🎯 Sniper: in first person, right-click looks through the scope (right-click again to stop). Overhead, hold it for a steady aim with a red laser.
  - 🗡️ Redcoats, line infantry, Union and Confederate soldiers: a quick bayonet stab, even while reloading.
  - 🐂 Bulls, triceratops, mammoths and horsemen: charge where you aim (in first person, steer with the mouse).
  - 🦎 Raptor: pounce. 🐉 Dragon and 🦅 pterodactyl: swoop down and bite.
  - 💚 Medic: a healing pulse for teammates close by.
  - 🦍 Gorilla: a ground pound when enemies are close (or you aim close by), otherwise a boulder thrown where you aim. Gorillas, T-Rexes and elephants use their power with their feet on the ground.
  - 🦖 T-Rex roar and 🐘 elephant trumpet: push enemies back and stun them for a moment.
  - Everyone else: a kick (or a shove) that pushes an enemy back.
- **Driving and flying** (both views; the help line at the top shows the keys for what you're in):

  | Vehicle | Overhead view | First person |
  |---|---|---|
  | Tank, jeep | WASD drives, the turret follows the mouse | W/S gas and reverse, A/D steer, the turret follows the crosshair |
  | Race car | WASD drives, Space or click honks | W/S gas and reverse, A/D steer |
  | Helicopter | WASD flies, Space/Shift up and down, the nose follows the mouse | W/S forward and back, A/D sidestep, the mouse turns, Space/Shift up and down |
  | Fighter plane | flies to the mouse and circles it, Space/Shift change height | steers to where you look, W/S throttle |
  | Cannon, MG turret | aim with the mouse | aim with the crosshair |

  Click fires the main weapon and right-click the other one (machine gun, rockets, or a bomb from the plane). In first person you sit in the driver's seat, the tank hatch or the cockpit, and a gauge at the bottom left shows your height (in a fighter plane, also the throttle and whether the bomb is loaded). Flying a fighter plane, in either view, an orange ring on the ground shows where a bomb dropped now would land (grey while the next one loads).

**🎥 Follow (F):** keeps the camera on any fighter you select, so you can watch it battle. Moving the camera stops following.

**⚙️ Battle Rules** (the top bar; it lights up when you've changed something). Your choices are remembered:

| Rule | Choices |
|---|---|
| 🏁 Battle goal | ⚔️ Last team standing; 👑 Defend the King (at Fight! each team gets a big crowned King with four times its usual health and a few guards, never more than half its army; if your King falls, your team is out, even with others still standing, and its army runs off home with its arms waving; if nobody gets hurt for 12 seconds, the guards and Kings charge); 🚩 King of the Hill (a glowing circle in the middle of the fighting, on a hill if there's one close by, never in lava or on top of a building; fighters and vehicles head for it, except ones you set to 🛡️ Defend or 🌼 Peaceful; a team scores while it's the only one in it, and the first to 100 wins). A panel at the top right shows the Kings' health or the score bars. |
| 🌍 Gravity | Normal, 🌙 Moon, 🪐 Floaty, 🪨 Heavy. Low gravity makes blasts send everyone sky-high. |
| 💥 Explosions | Normal, Big, ☄️ MEGA |
| 💨 Knockback | Normal, Big, 🌪️ Crazy |
| ❤️ Toughness | 🥚 Fragile, Normal, 💪 Tough, 🦾 Super |
| 👟 Fighter speed | 🐌 Slow, Normal, ⚡ Fast |
| 🤝 Blasts hurt teammates | Yes / No |
| ♾️ Reinforcements | Off / Endless battle (knocked-out fighters come back where you placed them) |
| 🌞 Time of day | Day, 🌅 Sunset, 🌙 Night (explosions and gunfire light up the dark) |
| 🌦️ Weather | Clear, 🌧️ Rain, 🌨️ Snow |
| 📳 Screen shake | Off, A little (the start), 📳 Lots. Small bumps and gunfire never shake the screen. ↺ Back to normal leaves this one alone. |

Battle Rules also has a **🔧 Settings** button: the same ⚙️ Settings as on the title screen, where you can turn ✨ Smooth edges off if 3D is slow on your computer.

**🎲 Surprise Battle:** builds a random battle and starts it a moment later. You get a random map, 2–4 equal armies (every army gets the same 🪙 points, priced like the puzzles: soldiers, knights and vikings, animals, dinosaur attacks, or total chaos), plus some cover, barrels, mines and maybe a lava pool.

**⏮ Reset:** when you press Fight!, the game remembers where everything was. **⏮** (next to Fight!) or **⏮ Play it again** on the winner screen puts every fighter, vehicle, building, barrel and pool back, ready to play the same battle again.

**💾 Save:** six save slots. Each keeps the whole battle: map, rules, fighters (with their team, mood, size and health), buildings, barrels, C4, mines and pools, and which 📜 History battle it is (a loaded one still earns its ⭐ stars), and how high planes and helicopters fly (parked ones stay parked). Saving during or after a fight saves the setup from when you pressed Fight!, so loading it gives you the same battle to play again.

**📜 Pick a battle:** press **📜** in the top bar. The **📜 History** tab has real battles from long ago. Each one comes with a short, true story and what to watch for. It sets up both armies in their real formations, with the walls, stakes, earth forts, fences, beach obstacles and landing boats, then waits for you to press **Fight!** (or pick a soldier to play).

| Battle | Year | Sides | Map |
|---|---|---|---|
| 🏛️ Thermopylae | 480 BC | Spartans and Greeks hold a narrow pass against the Persians | Mountain Pass |
| 🦅 Alesia | 52 BC | Romans behind their walls against the Gauls | Grassland |
| 👑 Hastings | 1066 | a Saxon shield wall on a hill against Norman knights and archers | Grassland |
| 🏹 Agincourt | 1415 | English longbowmen behind sharpened stakes against French knights in the mud | Farmland |
| 🎩 Bunker Hill | 1775 | redcoats march uphill against the militia's earth fort | Grassland |
| 🎖️ Waterloo | 1815 | British squares against French cavalry and cannons | Farmland |
| 🧢 Gettysburg | 1863 | Pickett's Charge: Union behind a stone wall against Confederate lines | Farmland |
| ✈️ Battle of Britain | 1940 | a dogfight between fighter planes | Grassland |
| 🌊 D-Day: Omaha Beach | 1944 | troops and tanks land on a beach against bunkers | Beach |
| ❄️ Battle of the Bulge | 1944 | tanks and soldiers in the snowy woods | Snow |

The **📜 History** Toy Box tab has the 14 soldiers they use, so you can put them in your own battles too: hoplite, Persian immortal, Roman legionary, Gaul, Saxon, longbowman, knight on horseback, redcoat, minuteman, line infantry, cavalry, Union and Confederate soldiers, and a WWII GI. Muskets fire together in big smoky volleys and switch to bayonets up close; horsemen charge, and when knocked over, horse and rider tumble separately. There are no flags or symbols, just team colours.

**👥 Play together:** see below.

**🎯 Ready-made battles:** the **🎯 Ready-made** tab in the same pop-up has 15 battles to try: Skirmish, 🌊 Wave Defense, Dino Attack, Nuke!, Lava Bridge, Storm the Fort, Wild Animals, Total Chaos, Huge Battle (150 fighters), C4 Surprise, Tank Line, Monster Mash, Air Show, Road Trip and Hangar (every vehicle parked, ready to drive). **▶ Set it up** builds it on its own map and waits for **Fight!**. In Nuke! and C4 Surprise the boom comes once you press Fight!. The nuke and C4 that these battles set off by themselves don't earn stickers. Only the host can pick one when playing together.

**🧩 Army Puzzles:** the third tab in the 📜 pop-up. A blue army is already waiting, and you get some 🪙 points and your side of the map (the glowing area). Buy a red army from the Toy Box (each card shows its price; fighters are Normal size; a pool costs what it really is, a Pool up to 10 m across and a Lake above that; a stack of crates is one buy), then press ▶ Fight!. Win for ⭐, spend three quarters of the points or less for ⭐⭐, half or less for ⭐⭐⭐. Each win opens the next puzzle, and your stars are saved. If you lose, ⏮ Try again puts the blue army back and keeps yours so you can change it.

Erasing anything you bought before the fight, mines and C4 too, gives back exactly what you paid, even after ⏮ Try again. Everything you build has to fit on your side: a dragged wall stops at the edge. The puzzle's army can't be erased, grabbed, launched, healed, played or changed, even during the fight. Your own army plays fair too: it stays red, there's no free 💚 Heal or 🚀 Launch, and before ▶ Fight! ✋ Grab only moves it about your side. Small booms cost points and only go on your side; the ☢️ Nuke, ✈️ Airstrike and ☄️ Artillery are switched off (🚫) because they'd blow up the whole puzzle. Anything that hurts the blue army before ▶ Fight! is put right when you press it. Puzzles always use the normal ⚙️ Battle Rules (only Screen shake is yours), and your own rules come back when you leave the puzzle. If nobody is knocked out for a while, the blue army charges. Solve them all for the 🧩 Puzzle Master sticker. Clearing, changing the map or picking another battle ends the puzzle. Only the host can start one.

| # | Puzzle | Map | Goal | 🪙 |
|---|---|---|---|---|
| 1 | 🧍 Stick Fight | Grassland | Beat 10 stick figures | 12 |
| 2 | 🏹 Arrow Rain | Farmland | Beat 10 archers behind sandbags | 10 |
| 3 | 🐺 Wolf Pack | Snow | Stop 8 hungry wolves | 18 |
| 4 | 🛡️ Shield Wall | Grassland | Break a shield wall of 5 knights | 16 |
| 5 | 🐉 Dragon Attack | Snow | A dragon and 6 vikings | 24 |
| 6 | 🗼 Tower Archers | Farmland | Knock out the archers in the towers | 24 |
| 7 | ⛰️ Hold the Pass | Mountain Pass | 12 vikings | 28 |
| 8 | 🦏 Dino Stampede | Grassland | 2 triceratops and 4 raptors | 30 |
| 9 | 🏘️ Town Square | Town | 8 soldiers and 2 MG turrets | 30 |
| 10 | 🌉 Hold the Bridge | Volcano | 21 wild vikings at a bridge over lava | 30 |
| 11 | 🪖 Tank Trouble | Desert | Stop 3 tanks | 36 |
| 12 | 🦖 T-Rex! | Farmland | A T-Rex and 4 raptors | 36 |
| 13 | 🏖️ Storm the Beach | Beach | An MG turret, soldiers and a sniper by 2 bunkers on the hill | 48 |
| 14 | 🌋 The Big One | Volcano | Vikings, a giant, a robot, a tank, a T-Rex and archers | 76 |

**⭐ History stars:** each History battle has three: ⭐ Finish it (someone wins), ⭐ Change history (the side that lost long ago wins) and ⭐ Hero (your side wins while you play in first person). The cards show the ones you have.

**🌊 Wave Defense:** hold the fort against wave after wave! Pick 🌊 Wave Defense in 📜 → 🎯 Ready-made. You get a fort (sandbags round a tower and a bunker, with a few defenders) and its 🚩 Fort Keep, a stone tower with a flag and a health bar, and 🪙 points to spend in the glowing area: fighters, vehicles like the MG turret and cannon, walls, sandbags, towers, mines and boom barrels (walls and pools can't go on the keep). Press ▶ Fight! (or ▶ Start wave 1) and the blue attackers march in from the far side. The waves get stronger: stick figures and soldiers, then vikings and knights, cavalry and raptors, dinosaurs, then tanks and air raids, with a HUGE boss every 5th wave (a giant, a T-Rex, a dragon…). Attackers with none of your fighters close by march on the keep and bash it (their booms hurt it too; yours don't). When the keep falls, you lose: a sad "aww" and no confetti. Your army can leave the fort (fly a plane, ride round the side) as long as the keep stands. Every attacker you knock out is worth half its price in 🪙 (at least 1; a boss at least 10), and holding the fort earns a bonus. In the 20-second break between waves your fighters get some health back, the keep is mended a little, the panel shows 👀 what's coming next, and anything bought during the break can still be erased for its points back. Press ▶ Next wave (or Enter) if you can't wait, even while paused. The attackers can't be erased, changed, grabbed or played. The panel at the top right shows the wave, the keep's health, how many attackers are left and your ⭐ best wave. Pick a defender and press 🎮 Play as me! to fight alongside your army, in first person too. ⏮ Play it again starts from wave 1 with the fort you had.

**🏆 Scoreboard:** when a battle ends, a card under the winner banner shows how long it took, how many fighters each team brought and still has, the knock-outs each team scored (knocking out a teammate doesn't count; finishing off an enemy lying down does) and those by booms, lava and falls, and the top 3 fighters 🥇🥈🥉, even ones that were knocked out. Friends playing together see it too. The fighter with the most knock-outs is also named ⭐ MVP.

**Tools** (the bar at the bottom):
- **➕ Place (1):** put things on the battlefield.
- **🔍 Select (2):** click a fighter to see its health and change its team or mood. You can also 🚀 launch it, 💚 heal it or 🗑️ remove it. Shift-click to add more, or drag a box round lots of them: the Inspector then changes them all at once (team, mood, launch, heal, remove). Puzzle and Wave Defense armies are left alone.
- **✋ Grab (3):** pick up any fighter or barrel and fling it.
- **🧽 Eraser (4):** remove things.
- **↶ Undo / ↷ Redo** (Ctrl+Z / Ctrl+Y, or the buttons at the end of the tool dock) take back placing, erasing, ✋ moving and team or mood changes. With 🪙 points, undoing a buy gives back exactly what it cost, like erasing it, and bringing it back costs it again. Clearing, a new map, ⏮ Reset or loading starts afresh. In a shared battle only the host can undo.

Pop-ups dim the battlefield; click outside or press Esc to close them.

**Keys:**

| Key | What it does |
|---|---|
| Space | Fight / pause |
| G | Slow motion |
| Tab | Hide or show the Toy Box. While playing: jump into the next teammate |
| N | While playing: jump into the next teammate |
| Right-click | While playing: your fighter's power (shield, scope, charge, kick…) |
| P | Play as the selected fighter or vehicle (Esc stops) |
| Enter | 🌊 Wave Defense: ▶ Next wave |
| V | First person / overhead view while playing |
| F | Follow the selected fighter with the camera |
| Q / E | Turn the camera |
| R | Turn the building you're placing |
| B | Set off all the C4 |
| WASD, arrows, or right-drag | Move the camera |
| Mouse wheel or pinch | Zoom |
| Delete | Remove the selected fighter |
| Shift-click | Select more fighters |
| Ctrl+Z / Ctrl+Y | Undo / Redo |
| H | Help |

**🧹 Clear** removes knocked-out fighters and rubble, all fighters, or everything. Clearing all fighters or everything, and 🗺️ a new map, ask first when there's an army on the field. **🏠** goes back to the title screen.

**👥 Play together (3D):** friends on the same Wi-Fi can play the same battle, each on their own computer.
- One person presses **👥 → 🏠 Host**. The others open 3D Battle, press **👥** and click the host's battle in the list (or type the host's address).
- Everyone sees the same battle. Friends can place things from the Toy Box, erase, press Fight!, Pause and ⏮ Reset, and play their own fighter or vehicle, in first person too. Names float over the fighters people are playing.
- Friends see the battle goal too: the Kings' crowns and health, the glowing hill and its scores, the wave, the countdown and the 🪙 points. In Wave Defense they can buy defenders in the fort (from the host's points) and press ▶ Next wave. They see the 🧩 puzzle's goal, glowing area and ⭐ card, and earn stars, 📒 knock-out stickers and the 🤝 Better Together sticker.
- Only the host can change the map, rules, saves, History and Surprise battles, or ✋ grab things. 🐢 Slow motion (G) is the host's, for everyone. The host can untick **"Friends can place, erase, blow things up and ⏮ reset"** in the 👥 panel (friends see 🔒).
- If the games are different versions, both screens say "Your friend has a different version: update both games."
- The host's computer runs the real battle and sends a snapshot about 20 times a second. Each snapshot only carries what changed since the last one your friend got, and a friend who has just joined or lost a few gets the whole battle again. Effects and knock-outs can't get lost, and jumps and quick clicks are counted, so a dropped packet can't lose one. Friends' computers show copies that glide to where the host says, and their keys and mouse go back to the host.

## The Wigglies

Each Wiggly is a soft jelly body that springs back into shape. Pull one too hard and it **pops into two**. Drop a Wiggly onto one of the same kind to **combine** them into a bigger one. Select one and press **Play** (or **C**) to control it.

| Wiggly | Special move (F) |
|---|---|
| 🔵 Bloop | Super Bounce: a huge jump |
| 🟢 Gummy | Sticky Mode: sticks to whatever it touches |
| 🟡 Zappy | Zap!: powers machines and jiggles friends |
| 🟠 Blaze | Flame Puff: lights fireworks and booms, melts ice |
| 🩵 Frosty | Frost Breath: freezes things where they are, even in mid-air |
| 🩷 Puffy | Puff Up: grows big and floats away |
| ⚪ Boulder | Ground Pound: slams down and knocks everything back |
| 🟣 Twinkle | Twinkle Warp: teleports in a flash |

**Wigglies vs fighters:** ⚡ Zappy's zap stuns people, animals and dinosaurs for a moment and jumps from one to the next (wet fighters and ones in metal armor get it worse). A zap reaching a pond runs through the whole pond, and along touching metal into anyone on it. 🔥 Blaze sets them on fire (a wet one just steams) and melts frozen ones out. 🩵 Frosty (and the ❄️ Freeze Bomb) freezes them into ice blocks, even a charging bull or a soldier in mid-jump; the ice pops after a few seconds, or a big hit (or a driving 🚚 monster truck) smashes it into chunks sooner. ⚪ Boulder's Ground Pound launches squads standing nearby. 🔵 Bloop is a living trampoline for fighters who land on it: BOING! 🟣 Twinkle's warp pops nearby fighters high into the air. 🟢 Gummy in Sticky Mode sticks to a T-Rex or bull that bumps into it and slows it right down until it shakes Gummy off. A big or fast Wiggly bowls people over; small slow ones roll past.

## Toys (Toy Box)

- **⚽ Balls:** beach ball, super bouncy ball, soccer ball, bowling ball, marble, steel ball, apple, and a snowball that gets bigger as it rolls downhill.
- **🧱 Blocks:** wood block, long plank, brick, letter block, glass pane, ice cube, pillow, ramp, metal beam.
- **⚙️ Machines:**
  - Power sources: battery, switch, big button, blinky timer.
  - Machines they power: lamp, bell, fan, magnet, motor wheel, rocket booster, propeller, conveyor belt, ball cannon, bubble maker.
  - Moving parts: 📏 Piston (pushes out when powered), 🔓 Decoupler (lets go of what's glued to it), 📦 Toy Dispenser (drop a toy in the top, and power makes another one), 🎪 Circus Cannon (climb in, or feed it toys, then power it: BOOM!), 🌀 Portals (step into the blue one and pop out of the orange one), 🤸 Wide Trampoline (a big bounce), 🕳️ Gravity Vortex (a swirly hole that pulls things in) and 🔬 Grow/Shrink Gate (anything that goes through gets bigger, or smaller).
  - Spring pad (no power needed).
  - **⚙️ Machine settings:** pick a Ball Cannon, Blinky Timer, Motor Wheel, Fan, Conveyor Belt or Rocket Booster and little buttons pop up under it. Make the cannon fire ⚽ bouncy balls, 🎳 bowling balls, 💣 grenades, 🎆 fireworks or 🫧 bubbles. Make the timer ⚡ fast, ⏱️ normal or 🐢 slow, and the others 🐢 gentle, ⚡ normal or 🔥 turbo. ↔ Reverse makes them go the other way (a fan sucks things in!).
- **🎛️ Gadgets:** build your own machines!
  - Sensors that send power down their wires: 🔴 Laser Tripwire (when someone crosses the beam), 👁️ Motion Sensor (when someone moves in front of it; it can watch for just one team) and 🎯 Bullseye (hit it with a ball, an arrow or a flying friend: DING!).
  - Logic boxes: ⏱️ Delay Box (waits 1 or 2 seconds, then passes the power on), 🔄 Inverter (on becomes off, off becomes on) and 🔀 Toggle Switch (each bit of power flips it on, then off, then on...).
  - 📡 Wireless Remote: press it (or power it) and every 📻 Receiver of the same color (red, blue or green) sends power. No wires needed!
- **🏆 Games:**
  - ⚽ **Soccer Goal:** put one at each end and a scoreboard pops up in the sky. Kick, push or drive any ball into the other team's goal for a GOAL! with a horn and a cheer. Balls coming in from behind just bounce off the net. Pick each goal's team color with the little buttons. "↩️ Ball to middle" sends the ball back for the next kick-off (or switch to "⚽ Ball stays").
  - 🏀 **Basketball Hoop** (and a 🏀 Basketball): drop a ball through the rim from above. Swish! Get a few in a row and you're 🔥 on fire. Throwing it up from underneath doesn't count!
  - 🏁 **Race Flags:** crossing the green flag starts the clock, and the checkered flag stops it. Race go-karts, Wigglies, fighters or balls, and try to beat the 🏆 best time. Switch the green flag to 📏 **Launch Meter** to see how far something flew and how fast it went. Try a catapult or a cannon!
  - 🎳 **Bowling Pins:** ten pins in a row. Roll a bowling ball and see how many fall: STRIKE! ⭐ or SPARE! ✨. They set themselves back up (or press "🎳 Set up pins").
  - The scores show on little signs right in the playground. They're saved with your playground, ↶ Undo works on them, and friends on Wi-Fi see them too.
- **🎆 Booms:** confetti popper, firework, paint bomb, bubble bomb, glue bomb, freeze bomb, boom barrel, mega boom.
- **🚗 Rides:** go-kart, monster truck, balloon, hot air balloon, hover saucer (with a tractor beam), sail boat, and the 🪑 Ride Seat (see below).
- **🛠️ Builds** (ready-made contraptions): see-saw (on an A-frame), catapult (a big motor wheel flings the ball), spinny wheel, rocket cart (flip its switch: it drives and the rockets fire), domino run, light show, 🎪 Circus Show (hop in the cannon and press the remote: BOOM, onto the trampoline!), and the 🔌 Battle Trap Builds: Minefield, Disarm Gate, UFO Abductor and 🥊 Punch Trap (step on the plate and a big boxing glove goes POW!). In the Builds tab the 🔌 Battle Traps have their own heading and a 🔌 badge, and your own 🛠️ My Builds are at the top (see 📦 Builds of your own).
- **Toys vs fighters:** the 🛸 saucer's tractor beam lifts fighters and dinos (big ones slowly). Fans and ✨ Big Wind blow fighters back (chickens tumble away, a T-Rex barely budges) and can blow them off platforms. The Bubble Maker floats people and small animals away in bubbles, and a Bubble Bomb catches everyone nearby, even a T-Rex; when the bubble pops they tumble down and get back up. Magnets drag fighters in metal armor over and yank metal weapons (swords, axes, hammers, guns, the bazooka) out of their hands; bows, spears, clubs and laser swords stay put. A Glue Bomb gums up everyone's feet. Heavy, fast things knock fighters over: bowling and steel balls, thrown blocks, catapult shots, bodies thrown by blasts, and a go-kart or monster truck that's driving. It mostly knocks them down and only hurts a bit. 💧 Water and 🌧️ Rain Shower make fighters wet: fire goes out (napalm too), but zaps hurt more. Click a fighter to see 🧊 frozen, 🫧 in a bubble, ⚡ zapped, 🍬 sticky, 💧 wet or 🔥 on fire next to its health.
- **🔌 Battle traps:** wire a battery, switch, Big Button, Blinky Timer or a 🎛️ sensor to a boom (C4, dynamite, landmine, barrels, grenade, cluster bomb, napalm, acid bomb, nuke, firework, the bubble/paint/glue/freeze bombs, mega boom, confetti popper) and power sets it off. A Big Button is a pressure plate, even nailed down, and nailed landmines, spring pads and conveyors still work. A nailed or wired hover saucer beams when it gets power. A Zappy zap sets booms off too. The ❓ Help has a 🔌 Traps and combos page.

The Toy Box also has the fighter tabs (People, Animals, Dinos), Weapons, Armor, Hazards and Platforms, described above, and 🕘 Recent (what you put down last). The tabs are pictures (hover for the name), with 🫧 Wigglies first. Type in **🔍 Find...** to find anything by name in every tab (3D Battle's Toy Box has it too). Team colors have a letter (R, B, G, Y, 🐾 Wild). The card you're placing glows gold.

**⚡ Play Ideas:** click **⚡** next to 🔍 Find for 18 ready-made battles and toy scenes (Army Clash, Dino Attack, Trap Alley, Nuke Party, Zoo Day...). Pick one and it's set up right in the world you're in (a few need a bigger world). The battles wait for you to press ⚔️, and ↶ Undo brings your playground back.

### 🪑 Ride seats

- The **🪑 Ride Seat** (in Rides): glue it onto anything (a plank, a rocket, a bunch of balloons!) and it becomes a ride. Go-karts, monster trucks, boats, saucers and balloons already have a seat.
- Drop a Wiggly or a fighter next to an empty seat and *click*, they buckle in. Riders hold on through bumps and flips (cartoon seat belts!). A really big crash throws them out. Whoa!
- 🎮 Play the ride (or its rider) to drive it: **A/D** drive, and **W** (or Space) hops, boosts, flies up or lights the burner (**S** goes down).
- Press **H** to honk. Every ride has its own sound: BEEP BEEP, HOOONK, BLEEP BLOOP...
- Press **F** to fire anything wired or glued to your ride, like a cannon on your go-kart.
- Press **⏏️ Hop off** (or B on a gamepad) to climb out.
- Fighters drive toward their enemies all by themselves. Wigglies just sit back and enjoy the ride.
- Saves, undo and 📦 builds keep everyone in their seats.

## Tools

| Key | Tool | What it does |
|---|---|---|
| 1 | ✋ Grab | Drag and throw. Double-click a toy to use it. Hold Shift to move a whole Wiggly, or to carry a fighter standing up. |
| 2 | 🧴 Glue | Drag from one thing to another to stick them together |
| 3 | 📍 Hinge | Joined, but free to spin (great for wheels and see-saws) |
| 4 | 🪢 Rope | Tie things together |
| 5 | 🌀 Spring | A bouncy connection |
| 6 | 🔌 Wire | Battery, switch, button, timer or 🎛️ sensor → machines. Power flows through wires, and an off switch blocks it. |
| 7 | 🎨 Paint | Pick a color, then click things |
| 8 | 🔍 Resize | Click to grow, Shift-click or right-click to shrink |
| 9 | 📌 Nail | Nail a toy in place, or a fighter's hand or foot to what's behind it. Click again to pull the nail out. |
| 0 | 🧽 Eraser | Click or drag over things (and platforms). ✂️ Swipe it across a rope, spring or wire to snip just that one, even up in the air. |
| P | 🏗️ Platform | Drag a rectangle to build a platform (see Platforms) |
| M | 🪄 Magic Wand | Hold the mouse to swirl things into a whirlpool. Right-click (or hold Shift) to blast them all away. People get swept off their feet, but nobody gets hurt. |

- ✨ Whatever is under the mouse glows. With the Eraser it glows red. With the Wire tool, batteries and switches glow gold and things you can power glow green.
- 🪢 Dragging something shows a wobbly band: the harder you pull, the more it stretches. When a Wiggly is about to pop in two, the band goes dotted and starts to throb.
- ↻ ⤡ Pick a toy and drag its blue knob to turn it (hold Shift to snap) or its yellow knob to make it bigger or smaller. ↶ Undo takes it back.

**More keys:**
- **Tab:** Toy Box
- **Space:** pause
- **G:** slow motion
- **C:** play as the selected Wiggly or fighter (C or Esc stops)
- **F:** use the selected toy, or attack while playing as a fighter
- **Q / E:** rotate
- **R:** flip (playing a fighter that's knocked out: 💖 Revive)
- **N:** nail (on a fighter: pull out its nails)
- **Delete:** remove
- **Ctrl/Cmd+Z:** undo
- **Ctrl/Cmd+C, Ctrl/Cmd+V:** copy and paste
- **H:** help (driving a ride: honk)

Move the camera with **WASD**, by dragging empty space, or by right-dragging. Scroll or pinch to zoom.

**Undo** (Ctrl/Cmd+Z) also takes back painting, resizing, flipping a switch, magic, and team and personality changes; doing the same small thing again and again is one step. Saves and Undo keep frozen, bubbled, zapped, sticky, wet and burning fighters, and platforms' cracks.

**💾 (top bar):** 6 slots, each with a picture of your playground, its name (✏️ to rename) and when you saved it. Saving over a slot asks "Sure?" first. The save from older versions moves into slot 1.

### 📦 Builds of your own

- **📦 Pick lots at once:** hold Shift and drag a box round things on empty ground. Everything inside (and everything joined to it) gets a ring.
- **Move them together:** drag any one of the picked things and the whole lot follows, glue, hinges and all. 🗑 Delete (or the Delete key) takes them all away, and one ↶ Undo brings them all back.
- **📋 Copy and paste:** press 📋 Copy (or Ctrl+C), then Ctrl+V. A see-through copy follows the mouse; click to put it down. Glue, ropes, wires and paint come too.
- **📦 Save Build:** pick a contraption (click one of its parts, or box a group) and press 📦 Save Build. It's kept as "My Build 1", "My Build 2"... with a little picture.
- **🛠️ My Builds:** your saved builds are at the top of 🧸 Toy Box → 🛠️ Builds, and 🔍 Find finds them by name. ✏️ gives one a new name, and 🗑 asks first before throwing it away.
- **True-size ghosts:** putting down any build (yours, a ready-made one, a trap or a ride) shows a see-through ghost at its real size, standing on the ground right where it will land. Fighters in it wear the team color you picked.
- **👥 With friends:** your builds work over Wi-Fi too. The host checks a friend's build first, so a broken one can't spoil the game.

## Worlds and magic

**Worlds:** every world has its own 🎪 **world toys** built in. Click them, or drop things on them, and see what they do! The **🎪 World toys** switch (in the 🌍 Worlds drawer, or on the title screen) turns them all off.
- 🌼 **Sunny Meadow:** drop things on the windmill's sails for a ride up high, and shake the apple trees for apples.
- 🧸 **Toy Room:** a giant floor piano plays a note for everything that lands on it, and a jack-in-the-box goes POP!
- 🍭 **Candy Canyon** (bouncy ground): get gumballs from the gumball machine and spin the peppermint pinwheels.
- ❄️ **Frosty Peaks** (slippery slopes): ride the ski lift up the mountain, then click the snow pile for snowballs that get BIGGER as they roll.
- 🏝️ **Splash Lagoon** (sea and pier): BOING off the diving board, and watch out when the friendly whale spouts!
- 🌙 **Moon Garden** (low gravity, at night): float up out of the craters and hop on drifting asteroids.
- ☁️ **Cloud Kingdom** (floating islands): ride the wind, slide down the rainbow and bounce off the poof clouds.
- 🏰 **Battle Valley** (two forts and two armies; press ⚔️ to start): pull a lever to raise the drawbridge, knock down the battlements and fire the catapults (the same for both armies).
- 🧪 **Acid Factory** (catwalks, acid vats, conveyor, barrels): a magnet crane, a crusher and a crate chute.
- 🌋 **Volcano** (lava lake, and an erupting volcano that throws meteors): ride the hot air up, and hop across the obsidian stepping stones.
- 🦕 **Dino Valley** (ferns and dinosaurs): tap the eggs (or keep them warm) to hatch baby dinos, but stay out of the tar!
- 📐 **Blank Canvas:** distance flags, and a speed sign that shows how fast things zoom past.

**📋 Play Checklist:** every world has 3 things to try (like "Bounce something on the Spring Pad" or "Make the Brachiosaurus grumpy"). They tick themselves when you do them, and all 3 earn that world's star sticker. The card sits on the left; click it to fold it up.

**✨ Magic:** Party Time, Ball Rain, Big Wind, Rain Shower, Snow Day, Wobble Quake, Float Away, Rainbow Paint, Airstrike, Artillery, Meteor Shower and Heal Everyone.

**Gravity:** Normal, Moon, Zero-G, Upside Down and Heavy.

**🌙 Day/night:** night fades in gently, with fireflies and moonlit clouds. At night, lamps, saucers and fireworks glow, and lava, fires, fighters on fire, Zappy, Blaze, Twinkle and laser swords light up the dark. Day or night, trees bend in the wind and splashes make ripples.

**📒 Stickers:** 43 to collect. There are goals such as popping a Wiggly in two, winning a big battle, setting off a nuke, or putting a T-Rex in the playground; a star for each world's 📋 Play Checklist; 🏰 Fort Hero for 🌊 Trap Defense; and 🧩 Puzzle Builder and 🌟 Star Tinkerer for 🧩 Contraption Challenges. 3D Battle has its own: 🏆 Victory!, ✈️ Ace Pilot (3 knock-outs while flying), 🧨 Tank Buster, 📜 History Buff (finish 3 different History battles), 👀 First-Person Hero (win while playing in first person) and 🧩 Puzzle Master (solve every Army Puzzle). It also gives General, 🦸 Hero (5 knock-outs while you play a person, on foot or on horseback), Big Bada Boom, Boom Boom Boom and 🤝 Better Together. Stickers that count something show how far you've got (3 / 10). Two new stickers at once take turns.

## Play together

Everyone needs Wiggle Works on their own computer (Mac or Windows), on the **same Wi-Fi**. (This is for the 2D playground. For ⚔️ 3D Battle, use its own **👥** button: see the 3D Battle section.)

1. One person clicks **👥 Play Together → Host**. You can do this from the title screen or during a game, and you keep your current playground.
2. Friends click **👥 Play Together** and pick the host's playground from the list. They can also type the address the host's panel shows.
3. Everyone shares one playground. You'll see each other's cursors and names, what they're dragging, and who's playing as which Wiggly or fighter. Fighters, platforms and pits all show up for everyone, and friends can 💖 Revive fighters too. Say hi with emotes.
4. Friends see the 📊 tug-of-war bar, the knock-outs and the 🏆 winner card. Playing a fighter, they get their own play bar, target and dotted lines, and they can drive rides too. If the host lets friends change things, they can press ⏮ Rematch or pick a ⚡ Play Idea. (🧩 Challenges and 🌊 Trap Defense work together too: see their sections.)

The host can untick **"Friends can change the world, clear everything and undo"** so nobody wipes the playground by accident. If your games are different versions, it says "Your friend has a different version: update both games."

The first time you host, your computer may ask whether to allow incoming network connections. Click **Allow**.

## For grown-ups and developers

### Run the tests

```bash
tools/run_tests.sh               # every suite, 29 of them (about 30-40 minutes)
tools/run_tests.sh b3more net    # just these
```

A suite fails if it exits with an error, runs out of time, never prints its summary, or prints a SCRIPT ERROR, a parse error, a USER ERROR (`push_error`) or an engine ERROR. Harmless engine messages, like Godot's notes about leaks at exit and ENet's note about big packets, are let through. The logs go to `.test-logs/`:
- **core** covers the worlds, Wiggly jelly physics, split and merge, power, booms, freezing, undo, saves, and every toy, Wiggly special, magic spell and gravity setting. It also checks world pieces surviving Clear, glue and hinges holding, dragging while paused, lava not floating things, and animated toys moving. It also checks that the world's lists of fighters, toys and Wigglies stay right as things come and go (undo, loading a save, a friend's copy), and that loading a save whose numbers clash with what's already there leaves no stray pieces. It also checks blinking toys, nailed-down machines, every ready-made build whole and working, undo for small changes, ropes and straining Wigglies, and the 6 💾 save slots (written safely, and a save cut off half-way is still found).
- **toyfight** covers toys and Wiggly powers against fighters: zaps (chains, wet and metal), fire, water and rain, ice (thawing, smashing), ground pound, Gummy and glue, big Wigglies, the saucer beam, fans, bubbles, magnets (weapons yanked loose), wired traps and pressure plates, heavy things bowling armies over, how a friend's screen shows it, and a 100-fighter speed check. It also checks wet fighters in fire, the monster truck smashing ice, toys hitting knocked-down fighters, the wired saucer, combos, the pterodactyl and Brachiosaurus, laser swords batting shots back, sword swooshes, screen jolts, hitstop and night lights.
- **fight** covers every fighter spawning and standing, giving weapons and armor, a red-vs-blue battle finding a winner, blasts throwing people (who then get back up), lava, platforms, personalities (defend, peaceful, coward), saving and loading, and the nuke. It also checks Revive healing one fighter, armor not stacking, paused swings, gunners reloading, no spinning ragdoll limbs, held weapons, two shooters with a wall between them not just standing there, and 📣 CHARGE! ending a stand-off. It also checks knocked-out fighters coming to rest in a heap (still, X eyes showing, never hanging in mid-air) while blasts, dragging, gravity, fans, Revive and erasing the ground under them still move them. It also checks the ground's collision being cut into upright slices, a limb or dropped weapon the physics throws thousands of pixels in one step being put back, a torn-off arm going back on, things shoved deep into the ground popping back out on top (also on a seam), and a big battle where nobody gets flung out of the world. And it checks the 📣 CHARGE! fixes, guards, snipers on towers, frozen, wet or burning fighters being saved, platforms breaking, and fighters standing still not being drawn over and over.
- **battle2d** covers 2D fights as a game: ⏮ Rematch (the playground exactly as it was, twice in a row, and a tidy undo list), the tug-of-war bar, the KO feed (trap KOs too), the 🏆 winner card's numbers, every ⚡ Play Idea in every kind of world, every world's 📋 Play Checklist (all 36 things, done for real) and its stickers, and the bar, feed and card on a friend's screen.
- **playas** covers playing a 2D fighter: the play bar (health, armor, weapon, ⏹ Stop and 💖 Revive, at every 🔍 button size), the aiming help (the reticle, the throw arc landing where a real arrow or grenade does in any gravity, Upside Down too, the reach arc and hit ticks), the camera's look-ahead, a gamepad, tough spots (resized, frozen, carried, knocked out), no work at all when nobody is playing, and a friend getting all of it on their own screen.
- **limbs** covers fighters' limbs (the awake ragdoll): grabbed by a limb they dangle and kick (a Knight digs in and tugs back first) and get back up, ⇧ Shift-drag carrying someone whole, links and 📌 nails on one limb (standing, falling, getting up, saved, loaded and on a friend's screen), balloons floating someone off by a foot, fighters tied to themselves, ⏸ posing, 🤸 Flop / 🧍 Stand and ✂️ on the fighter bar, getting up on the ceiling in Upside-Down gravity, only so many awake ragdolls at once, and 40 fighters yanked about, tied together and dropped in a heap without anything flying apart. It also checks the 🧩 limb tricks: stretching and popping off (and 🧩 Pop-off limbs off), hopping on one leg, a Medic and a War Hammer, a real grip on a weapon (CLANG, YOINK), helmets and shields coming off and going on someone else (a T-Rex), hits on the head, the weapon arm and the legs, band-aids and heart plasters, catching a ledge or a rope, the 🚀 jetpack, 🪂 parachute and 🟢 bouncy boots, a friend's screen, and limbs yanked off 20 fighters, swords clashing and helmets flying without anything flying apart.
- **beasts** covers beasts' jaws, necks, trunks, tails, legs and wings: a Brachiosaurus's three-piece neck (a rope from its head, sliding down it, riding in its saddle), 🐕 fetch, 🦖 chomp, shake and toss (a go-kart too), 🐘 the trunk and the water jet putting out a fire, 🦕 the tail whip, grabbing and nailing legs and wings, a friend's screen, saving while a dog carries a ball, standing beasts staying one cheap body, and 10 Brachiosauruses yanked by the head and 10 stegosauruses whipping in a pile without anything flying apart.
- **tools** covers the 2D tools: the machine setting pills (and the settings at work), ✂️ snipping with the Eraser, the 🪄 Magic Wand, the platform brushes (🛝 🍬 🧊 ⬆️), hover rims, the drag tether, the ↻ / ⤡ handles, and all of it with a friend over Wi-Fi.
- **builds** covers 📦 Shift-drag box picking, moving and deleting a picked group (one ↶ Undo), 📋 copy and paste (links and all), 🛠️ My Builds (saving and loading a linked car and a trap, names, ✏️ renaming, 🗑 with a "sure?", 🔍 finding one, the Toy Box cards), the true-size ghosts, no slowdown, and putting a build down from a friend's screen (bad ones turned away, ↶ Undo).
- **machines** covers the 🎛️ contraption kit: the sensors, logic boxes, Wireless Remote and Receivers, and the moving parts (Piston and the 🥊 Punch Trap, Decoupler, Toy Dispenser, Circus Cannon, Portals, Wide Trampoline, Gravity Vortex, Grow/Shrink Gate), wired chains, the old power toys driving the new ones, the limits on how many, pills, undo, ⧉ copies, saves, a friend's screen and the pictures.
- **minigames** covers the 🏆 Games tab: ⚽ Soccer Goals and their scoreboard, the 🏀 Basketball Hoop, 🏁 Race Flags and the 📏 Launch Meter, and 🎳 Bowling Pins. It checks scoring (and not scoring from behind or below), the pills, saves, undo, a 📦 build, a friend's screen, the pictures and cheers, and a game left alone hardly looking around.
- **rides** covers 🪑 Ride Seats: a Wiggly and a fighter buckling in and staying in through bumps and a flip, ⏏️ Hop off, a big crash and a knock-out letting them out, driving every ride (A/D, W), honking, firing a wired cannon, a fighter driving at its enemy, saving, loading and undo, a 📦 build keeping its seat (and rider), empty seats costing nothing, and a friend driving. (In **rides** and **playas**, the friend part is skipped if another copy of the game has the network port.)
- **charm** covers how fighters look and feel: blinking (each on its own beat), eyes following their target, a boom or your mouse, cheering after a win (weapons stay in hand), shivering in ice and on snowy nights, sweat and squints, squash and stretch (the real jump unchanged), speed trails, 🎩 Style hats, scarves and capes (a hat popping a helmet off, undo, saves, copies, 📦 builds, a dog in a top hat), a friend's screen, and nothing being redrawn when it doesn't need to be.
- **worlds** covers every 2D world's 🎪 World toys doing their thing (the floor piano plays, the whale spouts, the ski lift carries, eggs hatch...), the 🎪 switch, saves, undo and old saves, a friend's screen, Battle Valley staying mirror-fair, and the living touches (night fading in, plants bending in the wind, ripples).
- **challenges** covers 🧩 Contraption Challenges: every challenge solved by its scripted solution (tray parts put down with the same commands a player's clicks send) and not by doing nothing, the puzzle's own 🔒 things, the tray's counts, ⭐ stars, saved progress, unlocking and the stickers, the panel, the cards and the title screen's picker, and a friend helping with the same tray. `CH=hoop,lava godot --headless --path . -- --test=challenges` solves just those.
- **defense** covers 🌊 Trap Defense: the waves (bigger and tougher, a boss every 5th, marching and flying in from the right), the 🛒 shop and 🪙 coins (bounties, the wave bonus), ⬆️ upgrades, every shop item, the 🏰 flag getting hurt and falling (🔄 Try again), coin tricks that don't work (selling back, erasing and buying again, hands on the enemies, free stuff), runs starting fresh, a scripted defense holding several waves five times over, wave 15 running smoothly, the title screen's pop-up, the best wave and the 🏰 sticker, and a friend's screen.
- **battle** (3D Battle) covers spawning every fighter on every map, fights, explosions, getting up, chain reactions, mines and buildings, lava and acid, every mood, the nuke, every scenario, the HUD, and a 150-fighter speed check. It also checks no jumping in mid-air, melee reach (no healing hits, nothing far overhead), hazard and burn damage following the rules, shots flying past teammates, projectiles following the Gravity rule, and the effects pool. It also checks the fighters' map that speeds up big battles: every fighter still picks the same enemy, keeps away from the same neighbours and heals the same friend as when it looked at every fighter (archers on towers too), helicopters and planes pick their enemy with one look at everyone, and clearing everyone away empties the map. It also checks the 🧠 fighters' tactics and 🔥 burning wood.
- **b3menu** covers the 📜 pop-up's 🎯 Ready-made tab (every battle sets up on its map and waits for Fight!; nuke and C4 go off after Fight!), the 🏆 scoreboard (numbers, top 3, keeping up after the win, a friend's copy, made-up lines ignored, who gets the knock-outs), the 3D stickers (🦸 Hero on horseback too, and how far you've got), and the title screen's Sticker Book fitting and scrolling. It also checks the 3D HUD: pop-ups and the dimmed battlefield behind them, keys, help, 🔧 Settings, team letters, the Toy Box search, "Are you sure?" questions, the tool dock, and everything fitting at 1280×720.
- **b3powers** covers the right-click powers (which fighter gets which, what each does, cooldowns, friends' powers, block or swing, the gorilla in first person, powers in mid-air, the scope view ending when you're knocked down), the cooldown pill and ring, the reload bar, and ⇥ Tab jumping to the next teammate (skipping ones lying down or crashing).
- **b3puzzle** covers 🧩 Army Puzzles and the 🪙 points: prices, your side only, refunds, ⏮ Reset, clearing, the glowing area, the tab and its locks, setting up, keeping the blue army as it is, booms costing points, every puzzle won by a test army with its stars saved, trying again, leaving a puzzle, History stars, fair Surprise armies and saving the stars. It also checks pools priced by their size, crates and booms paid for and given back (also after ⏮ Reset), the puzzle army being hands off (Inspector, Play as, Grab, Eraser) and your own playing fair, buildings staying on your side, the big booms being off, the blue army put back at Fight!, normal rules in puzzles, a quick Fight! on Tower Archers, a won puzzle staying won, and saves keeping the History battle and flying heights. `PUZZLE_SEEDS=10 godot --headless --path . -- --test=b3puzzle` instead fights every puzzle's test army 10 times and fails any that wins fewer than 9 (about 15 minutes).
- **b3modes** covers the 🏁 battle goals (Kings crowned, guarded and falling, the hill scoring only while one team holds it alone, fighters heading for it, the winner banner, scoreboard and ⏮ Reset) and 🌊 Wave Defense (the fort and points, buying in the fort, waves coming and getting stronger, points for knock-outs, the break and ▶ Next wave, losing, the best wave being saved with the other progress, playing in first person, the panel's place on the screen). It also checks the 🚩 keep (its health, attackers going for it, booms, falling, no confetti or stickers for losing), bounties, the next-wave preview, patching up, refunds in the break and after ⏮, ▶ Next wave while paused, attackers being hands-off, Kings' health, small armies, stand-offs, teams running away, Kings next to houses, no free hill points after a win, the hill avoiding lava and buildings, and vehicles going for the hill.
- **b3more** covers the 3D Battle extras: every Battle Rule (gravity, MEGA explosions, toughness, knockback, friendly fire, reinforcements, night, sunset, rain and snow), playing as a fighter (walking, jumping, shooting, stopping, getting knocked out), first person (the eye camera, mouse look, walking and shooting where you look, V back to overhead, jumping into a teammate when knocked out, and back overhead when nobody is left), screen shake, the follow camera, save slots, ⏮ Reset, and Surprise Battles reaching a winner with an MVP. It also checks the History tab's team picker, placement previews after playing, the first-person hit marker and body, saves keeping heights and History strength, Surprise Battle spacing, the top bar fitting, and your own shots landing in Moon gravity. It also checks the 👑 crown and hit markers in first person, the mouse let go on the winner screen, 🔍 box-select and Shift-click, Shift-drag blocks lined up with the camera, placement previews for up to 144, and ↶ undo / ↷ redo (with 🪙 points too, and only for the host).
- **b3net** runs a 3D host and a friend on this computer (the friend in its own 3D world) and checks joining, seeing every fighter, building and pool in the same place, a friend placing a fighter, walking a soldier and driving a tank with their own keys, knock-outs, broken walls, effects, erasing, pausing and leaving. It also checks a friend's raised shield and Tab, the 🏁 battle goal and 🌊 Wave Defense on a friend's screen (crowns, the hill and its scores, the wave and countdown, the 🪙 points, a friend buying in the fort), trees knocked down before joining, vehicles facing the same way, airstrike planes, the nuke's flash, junk packets and effect names being ignored, and spam limits. It also checks Tab into a teammate that's taken, jumps and taps getting through a lost packet, the power meter, Hero stickers for friends, slow motion, the host's lock (and its checkbox), big blocks of fighters, the scoreboard, snapshots of just the changes, the version message, 🧩 puzzles, and a burning tower and a parachute on a friend's screen.
- **vehicles** covers the race car, helicopter and fighter plane (spawning, the computer driving and fighting, being driven and flown in both views, staying inside the map, being shot down) and the network copies of every vehicle. It also checks planes shot down at the map edge, guns firing past teammates, bombs and the bomb marker in normal and Moon gravity, crews bailing out, crushing, recoil and dust (on a friend's screen too), mines under treads, and tanks not shelling walls.
- **history** sets up every History battle (two sides, nobody falling or inside the ground, nothing moving before Fight!) and plays some out to a winner.
- **maps** loads every map, checks the ground right out to the edges, that fighters placed far out stand on it, the volcano's pools and the beach's water. It also checks that knocked-over rocks keep their color, ground detail fading out in first person, farmland crops switching to simpler shapes when zoomed far out (and back up close), and the fighters' and vehicles' merged models (shared by every team and skin, greying when knocked out, the 👑 crown, wrecks and changing team). It also checks every model piece's shape made exactly as Godot makes it, knocked-out animals, dinosaurs and riders greying all over with no hit flash left on (a King's crown stays gold), no shadow-only copies of the models, fighters posed every 2nd or 3rd frame when zoomed far out, first-person ground detail made a little at a time, splash rings when wading, and the smooth-edges setting and leaving 3D Battle.
- **modes** goes from the title menu into 3D Battle and back, then into the 2D game. It checks that the physics settings the 3D mode changes are put back (also when a new 3D battle starts while the old one is still closing) and that a 2D battle still plays out on Battle Valley, whose ground is the same on both sides. It checks the title screen, the shared ⚙️ Settings (saved safely, and the 🌊 best wave moving over from its old file) and the 2D HUD (the Toy Box tabs, search and team letters, the 🔌 Battle Traps heading in Builds, stickers taking turns, help and the save slots). It also checks the sound: Master's limiter, the separate sound and music volumes, the voices (a storm of gunfire never cuts off a nuke, the victory or 🥺 defeat tune, a roar or a sticker), the gaps between bumps, shots and booms (a far-away one never holds up one next to you), panning left and right, hearing from your eyes in first person, no pitch wobble on clicks and jingles, the music changing for the title, the 2D sandbox, setting up and fighting a 3D battle and 🌊 Wave Defense's waves and breaks (crossfading, and stopping with 🎵 Music all the way down), every music loop playing across its seam with no click, and saving sticker progress.
- **net** runs a host and a friend on this computer and checks joining, mirroring (including fighters and platforms), friend commands, the host's lock and snapshot size. It also checks for leftover copies on a friend's screen, fighter health and weapons syncing, junk packets and spam limits. It also checks knocked-out fighters on a friend's screen and Revive, snapshots of just the changes (and catching up after lost ones), Domino Runs counting each toy, the version message and the game list.
- **update** covers the updater without the internet: comparing versions, picking the right download, checking a download is whole (size and SHA-256, or the line in `SHA256SUMS.txt` when GitHub gives no fingerprint), swapping the game file and putting it back if that fails, cleaning up old copies, only opening this game's own GitHub pages, the update pop-ups and the update switch in ⚙️ Settings.

Every suite extends `tests/test_base.gd` (TestBase): `check()` and `finish()` (the summary line `run_tests.sh` looks for), `frames()`, `wait_for()`, and for 3D Battle `start_battle()`/`drop_battle()`, `sim()`, `at()`, `rule()` and `ko()`. A 3D suite sets its battle speed with `const SPEED`; a 2D suite sets `frames_are_steps`. A helper that works differently in one suite stays in that suite.

`godot --headless --path . -- --test=update_live` asks GitHub for the newest release and downloads its Windows `.exe` the way **Update now** does. It needs the internet, so it isn't part of the suite.

`godot --headless --path . -- --test=perf` times an 80-fighter battle (`--b3=map [--fp]` times a 3D one). It isn't part of the suite.

`godot --headless --path . -- --test=netbench [--prof]` measures how many bytes a second the host sends a friend, in a 3D battle of 150 fighters and a 2D one of 120 (`--only=3d` or `--only=2d` picks one; `--prof` times each step of a snapshot and says what's in one). It isn't part of the suite.

`godot --path . --resolution 1280x720 -- --test=uishots --out=DIR [--only=title,help3d]` takes screenshots of the menus, Toy Boxes and pop-ups. It isn't part of the suite.

Three more speed checks for huge battles. None of them is part of the suite:
- `godot --headless --path . --fixed-fps 60 -- --test=b3bench` times a 375-unit 3D battle: four armies of 90, tanks, jeeps, a helicopter, a plane, archers on a tower and a bridge, mines and barrels. It prints the average, 99th-percentile and worst physics step every 5 seconds, split into scripts, physics and `_process`. `--bench=big` times the 150-fighter Huge Battle instead; `--secs=`, `--size=` and `--map=` change it. On a busy computer the milliseconds jump about. On a Mac, put `/usr/bin/time -l` in front and compare "instructions retired", which hardly changes between runs.
- `godot --path . -- --test=b3render` (needs a window) measures how much 3D Battle draws: draw calls, objects, triangles, nodes, materials, and frame and render times. It covers the Huge Battle, 400 fighters, the Tank Line, the Air Show, farmland, rain, snow and first person. `--scene=big,fp` picks scenes; `--out=FILE.json` saves the numbers. `godot --path . --fixed-fps 60 -- --test=b3render --shots=DIR [--only=ko,wreck]` takes seeded screenshots that come out the same every run, for comparing two versions pixel by pixel; `koflash` (animals, dinosaurs, a rider and a King hit just before going down) and `wade` (fighters splashing through the beach's shallows) are among them.
- `godot --headless --path . --fixed-fps 120 -- --test=bench2d` times a big, busy 2D scene: 160 fighters in Battle Valley with toys, Wigglies, fans, magnets, a saucer, cars, wired machines, ropes, a water tub, rain, wind, powers and bombs. It prints the physics step (scripts and engine) and each frame's `_process` and drawing. Every run plays out the same battle, and the **fingerprint** it prints changes only if the game behaves differently. It also says how many things left the world, and how many were thrown miles out in a single step (that should be 0). `--calm` is just the battle; `--ko` starts with everyone knocked out in heaps (the report says how many lie still); `--toys` puts the world's 🎪 World toys in (they're left out otherwise, so the numbers stay comparable with runs from before there were any); `--prof` splits the world's step; `--fighters=N`, `--secs=S`, `--seed=N`, `--world=ID` and `--shot=file.png` (without `--headless`) change it.

### Build for other computers

```bash
tools/export_all.sh
```

This writes the Mac `.zip` and Windows `.exe` into `build/`. It needs Godot 4.7.2's export templates.

### Put out a new version

```bash
tools/release.sh 1.0.1 "New dinosaurs and fewer bugs"
```

This sets the version number, runs the tests, builds both apps, commits the new version number, tags `v1.0.1`, pushes to GitHub and makes a GitHub Release with `WiggleWorks-Windows.exe`, `WiggleWorks-Mac.zip` and `SHA256SUMS.txt`. Every Windows copy offers the update the next time it starts. Add `--skip-tests` to skip the test run. The test run doesn't include the slow `PUZZLE_SEEDS=10` puzzle check (see **b3puzzle** above), so run that yourself before a release.

Before it changes anything, it checks that `gh` (the GitHub command-line tool) is logged in and that everything else is already committed (so commit your changes first), that the new version number is bigger than the current one, that GitHub doesn't already have it, and that this copy isn't behind GitHub (`git pull` first). It works with the Mac's `sed` and Linux's.

### Regenerate the sounds and icon

```bash
python3 tools/gen_audio.py    # all the sound effects + the music loops (or name some: gen_audio.py honk calm_loop; "music" = every loop)
python3 tools/gen_icon.py     # needs Pillow
```

Sounds and music are synthesized by the script, with no downloads or outside sound files. There are four music loops: the title tune, a calm one for the 2D sandbox, a getting-ready march for setting up a 3D battle (and between 🌊 waves) and a bouncy battle tune (also for the waves of the 2D 🌊 Trap Defense). The music crossfades from one to the next. Each loop file has a short copy of its end before it and of its start after it, and its loop points written in the file, so Godot plays it round with no click.

### Screenshots

```bash
godot --path . -- --world=meadow --scenario=showcase --shot=shot.png
```

2D scenarios `vs_powers`, `vs_machines` and `vs_traps` (with `--world=canvas`) show Wigglies and toys against fighters, and `trap_builds`, `combos`, `glow`, `juice`, `ropes`, `breaking` and `dino_tricks` (also with `--world=canvas`) show the Battle Trap Builds, combos, night lights, swooshes, ropes, breaking platforms and dinosaur tricks.

For 3D Battle:

```bash
godot --path . -- --battle3d --scenario=skirmish --shot=shot.png --shot-delay=10
```

Extra options: `--rules=time:night,weather:rain`, `--surprise=5` (a seeded Surprise Battle), `--history=ID` (a History battle; add `!` to start the fight, or use `lineup` to see all 14 soldiers), `--play` (play as a red fighter) or `--play=heli` (the first unit of that kind), `--fp` (first person), `--open=rules|saves|help|history|ready|puzzles`, `--open=puzzle:ID` (set one up) or `--open=puzzle:ID:win` (set it up and win it), `--map=beach`, and `--host3d` / `--join3d=IP` (share or join a battle).

3D scenarios: `skirmish`, `dinos`, `nuke`, `hazards`, `structures`, `animals`, `chaos`, `big` (150 fighters), `c4`, `vehicles`, `monsters`, `airshow` (6 planes and 4 helicopters over 60 fighters), `roadtrip` (cars and ramps), `hangar` (every vehicle up close), `waves` (🌊 Wave Defense; `waves:7` starts at wave 7, `waves:0` waits for Fight!). Add `--rules=goal:king` or `goal:hill` for the other battle goals. These don't fight: `lineup` and `closeup` (every model standing still), and `showcase`, `garage` and `firebreath` (close-ups). Use a delay of at least 8 seconds: the first few seconds go to compiling shaders.

`--open=toybox|worlds|magic|help|stickers|together|settings` opens a panel first. Use `--open=toybox:Dinos` to open a Toy Box tab. Battle scenarios: `battle`, `army`, `dinos`, `zoo`, `people` and `nukeit`.

Every screenshot (`--shot`, b3render, uishots and bench2d) turns the game's HDR picture into colors at full precision, so it matches the game with no banding.

### Layout

| Folder | What's in it |
|---|---|
| `autoload/` | `Catalog` (every Wiggly, toy, gadget, game, world, spell and sticker, and what 2D and 3D Battle share: the teams' order and names, the personalities, fighter names), `Settings` (name, color, sound, 🧩 Pop-off limbs, 🎪 World toys, stickers, 2D progress: 📋 checklist ticks, 🧩 challenge stars and 🌊 Trap Defense's best waves, and 3D progress: puzzle and History stars and the 🌊 best wave; saved through a `.tmp` file so a crash can't break it), `Sfx` (sound effects, voices and the music for each mode), `Updater` (🔄 updates from GitHub Releases) |
| `game/` | `world.gd` (the playground: its state, spawning, the lists of things, impacts and the physics step), `world_terrain.gd` (platforms and pools), `world_links.gd` (glue, hinges, ropes, springs, wires and power), `world_powers.gd` (Wiggly powers), `world_magic.gd` (magic spells), `world_commands.gd` (every command, and grabbing), `world_save.gd` (saving, loading and undo), `fighter.gd` (people and beasts: standing body, ragdoll, weapons, damage, and everything that runs every step), `fighter_ai.gd` (who to go after, aiming and attacking), `fighter_status.gd` (ice, bubbles, zaps, goo, shoves, bounces and warps), `fighter_ragdoll.gd` (building the ragdoll and lying still), `combat.gd` (bullets, blasts, hazards, who won), `wiggly.gd` (soft-body jelly), `toy.gd`, `toy_logic.gd` (what each toy does), `link.gd` (glue, hinge, rope, spring, wire), `builders.gd`, `worlds.gd`, `ground.gd`, `game.gd` (input and tools), `saves.gd` (six save slots, saved safely), `world_battle.gd` (2D fights: ⏮ Rematch, the KO feed and the 🏆 winner card's numbers), `world_tools.gd` (✂️ snipping and the 🪄 Magic Wand), `tool_kit.gd` (how the tools feel: hover rims, the drag tether, the ↻ / ⤡ handles), `fighter_rig.gd` (the awake ragdoll: dangling, digging in, posing, getting up), `fighter_tricks.gd` (🧩 limb tricks and 🎒 things to wear), `beast_parts.gd` and `beast_ai.gd` (beasts' necks, tails, jaws and trunks, and what they do with them), `play_aim.gd` (the sums for 🎮 aiming and the play bar), `toy_kit.gd` (🎛️ gadgets and the moving parts), `minigames.gd` (🏆 Games), `seats.gd` (🪑 Ride Seats and driving), `blueprints.gd` (📦 builds as data, and 🛠️ My Builds) and `build_tools.gd` (box picking, copy and paste, ghosts), `setpieces.gd`, `set_piece.gd` and `setpiece_kinds.gd` (🎪 World toys), `scenarios.gd` (⚡ Play Ideas and the screenshot scenes), `checklist.gd` (📋 Play Checklists), `challenges.gd` (🧩 Contraption Challenges), `defense.gd` (🌊 Trap Defense) |
| `view/` | `art.gd` (toy and Wiggly drawing), `fighter_art.gd` (people, animals, dinosaurs), `beast_art.gd` (animals and dinosaurs: legs, tails, jaws, trunks, the saddle), `trick_art.gd` (limb tricks and things to wear), `kit_art.gd` (🎛️ gadgets), `mini_art.gd` (🏆 Games and their cheers), `ride_art.gd` (🪑 seats and honks), `setpiece_art.gd` (🎪 World toys), `build_ghost.gd` (see-through build ghosts and My Builds pictures), `highlight.gd` (glowing rims, the tether, the handles), `aim_overlay.gd` (🎮 the aiming help), `effects.gd` (particles, pops, lights, shake), `night_lights.gd` (what glows at night), backdrop, water/lava/acid, links, camera, previews |
| `ui/` | HUD, toy-box cards, title menu, `settings_panel.gd` (the ⚙️ Settings pop-up), `sticker_book.gd` (📒 the Sticker Book), `saves_panel.gd` (💾 the save slots), `battle2d_hud.gd` (the tug-of-war bar, KO feed, 🏆 winner card, 📋 checklist card and ⚡ Play Ideas), `play_bar.gd` (🎮 the play bar), `builds_ui.gd` and `build_card.gd` (📦 builds in the HUD and 🛠️ My Builds cards), `challenges_ui.gd` (🧩 the challenge panel and picker), `defense_hud.gd` (🌊 the Trap Defense panel, 🛒 shop and picker), Play Together panel, UI kit |
| `battle3d/` | 3D Battle: `battle3d.gd` (the mode: spawning, clearing, victory and the 🏆 scoreboard, ⏮ Reset; it passes calls on to its helpers), `b3_grid.gd` (the fighters' map for "who's near here?"), `b3_combat.gd` (💣 booms, explosions, the nuke, shots hitting things, buildings breaking, things sinking in lava), `b3_budget.gd` (🪙 budget battles' rules: what may go where, paying, points back, hands off), `b3_unit.gd` (fighter AI and combat), `b3_rig.gd` (3D models and animation; each joint's plain pieces are merged into one shared mesh), `b3_ragdoll.gd`, `b3_proj.gd` (arrows, rockets, bombs), `b3_struct.gd` (breakable buildings), `b3_hazard.gd`, `b3_fx.gd`, `b3_fire.gd` (🔥 burning wood and trees), `b3_chute.gd` (🪂 parachutes), `b3_world.gd` (terrain, sky, trees), `b3_cam.gd`, `b3_tools.gd`, `b3_undo.gd` (↶ Undo and ↷ Redo), `b3_ui.gd` (the HUD: top bar, Toy Box, tool dock, banner, toasts), `b3_ui_modals.gd` (the pop-ups and the 🏆 scoreboard card), `b3_ui_inspector.gd` (the Inspector), `b3_scenarios.gd`, `b3_defs.gd` (all the data), `b3_rules.gd` (Battle Rules), `b3_player.gd` and `b3_ctl.gd` (playing a fighter or vehicle), `b3_fpview.gd` (the weapon in your hands in first person), `b3_vehicle.gd` / `b3_vrig.gd` (vehicles), `b3_aircraft.gd` (helicopter and plane), `b3_history.gd` (History battles), `b3_puzzles.gd` (🧩 Army Puzzles and the glowing build area), `b3_modes.gd` (🏁 battle goals and 🌊 Wave Defense), `b3_mode_hud.gd` (their panel), `b3_net.gd` (playing together), `b3_saves.gd`, `b3_surprise.gd`, `b3_weather.gd` |
| `net/` | Host, client, LAN discovery, snapshots (`net_delta.gd`: small snapshots of just the changes, for 2D and 3D) |
| `tests/` | Headless test suites; `test_base.gd` (TestBase) has what they share |
| `tools/` | `run_tests.sh`, `export_all.sh`, `release.sh` (new version on GitHub), and the sound and icon generators |
| (top) | `main.gd` (starts the title screen and games, and the developer flags), `default_bus_layout.tres` (the SFX and Music sound buses, and Master's limiter) |
