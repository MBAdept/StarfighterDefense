# Starfighter Defense

German version: [LIESMICH.md](LIESMICH.md). Since 0.14.8 the game itself is available in German and English (Options → Language).

Remake homage to "Star Raiders II" (1986), built with **Godot 4.7** (Forward+), **Blender 5.2** (bpy, procedural models, Cycles explosions) and sounds and compositions synthesized in Python.
All graphics, sounds and pieces of music are self-made. No original content or brand names are used.

## Getting started

| System | File | Notes |
|---|---|---|
| Windows 10/11 (64 bit) | `StarfighterDefense.exe` | Double-click. If SmartScreen appears: "More info → Run anyway" (unsigned). |
| Linux (x86_64) | `StarfighterDefense.x86_64` | Make it executable: `chmod +x StarfighterDefense.x86_64`, then start it. |
| macOS (Apple Silicon / Intel) | `Starfighter Defense.app` | Double-click. Installation and system requirements: [MACOS.md](MACOS.md). |

You need a graphics card with Vulkan, DirectX 12 or OpenGL 3.3. Godot automatically falls back to OpenGL if Vulkan is missing.

**Steam Deck**: You can add the Linux version as a non-Steam game in desktop mode. You control it as you would with a gamepad. For the name in the high score list, the game has its own on-screen keyboard (since 0.14.4): A types the selected key, B deletes, Start submits; tapping on the touchscreen works too.

## Objective

Defend the Helion system. Enemy squadrons come from the enemy system **Vorrhal** (galaxy at the top left of the map). They slowly fly toward planets or space stations, land and bomb cities.
You **win** as soon as **all cities in the enemy system** have been bombed. Depending on the difficulty level, that is 36–44 cities on 5 planets (Advanced: over 80), and it takes several attacks.
From **Normal** upward, a **second enemy system**, **Ixmora** (galaxy at the bottom right), attacks in the course of the game (Hard and Expert since 0.14.0, Normal and Advanced since 0.15.0 only after Vorrhal has been completely destroyed). Then you only win once all cities there have been bombed as well.
From **Normal** upward there is also a **shop** (since 0.15.0): with credits earned from your points you buy upgrades and bombs, see "Shop".
You **lose** if your energy drops to 0 or all your own cities are destroyed.
Every game ends with a **debriefing**: on victory, on game over and when you quit early. There are also local high score lists, one per difficulty level.

1. **Orbit start**: Above the home planet Halcyon, fend off 9 (or 12) fighters in waves of three. After that, the map is unlocked.
2. **System map (Space)**: Select a target (planet, station, squadron) and jump. A jump costs energy, the farther, the more (2.5–12%). Planets and stations stand still (since 0.14.5, as in the original). Their positions are randomized at the start of each game.
3. **Space combat**: First the fighters (laser), then the destroyers one after another (ion cannon). They sit just outside your field of view, so look to the left or right. If the squadron has a flagship, it only appears after the last destroyer (since 0.14.5).
4. **Planet combat**: The destroyers hover over cities and bomb them. The city being bombed blinks on the scanner. Once all destroyers are destroyed, the planet is saved.
5. **Space station**: Dock, refuel (10%/s in 5% steps), **reload bombs** (not from Normal upward: bombs are then only sold at the shop) and **repair system damage**. If the station is under attack, destroy the fighters first. Stations **can be occupied, but not destroyed** (since 0.14.2): If the integrity of a station under attack drops to 0%, it is **occupied**. The fighters stay there, and refueling, bombs and repairs are no longer available there. If you destroy the fighters, the station is liberated and fully operational again.
6. **Shop station Gamma** (from Normal upward, since 0.15.0): docking opens the shop. See "Shop".
7. **Star** (Helion, Vorrhal or Ixmora, center of the map): Refill your energy almost instantly, but get away again quickly. See "Stars and system damage".
8. **Enemy system**: See the next section.

## The enemy system (tactical part)

- **Jumping there**: Select the galaxy at the top left of the map. The jump there and the jump back cost **20% energy each** and take **three times as long** (red hyperspace).
- **Reception committee**: On your first jump in, **12 fighters in 4 waves** are waiting. They fire twice as often and with double shots. There are no destroyers or flagships among them. As long as the committee is fighting, the only jump possible on the map is the jump back.
  - There is **only one reception committee**: Fighters you shoot down do not come back. If you jump back early, you will only meet the rest next time.
  - Once all 12 are destroyed, the jump point stays clear for good. With `reception_once=false`, the committee comes back on every jump.
- **Enemy map**: The star Vorrhal and 5 planets. The home world Xhal is on the inside and has 12 cities. The 4 outer planets (Kethra, Uzhul, Drauth, Myrrax) have 6–8 cities each. On Advanced, it is 20 and 15–17 respectively. At the bottom right is the **return jump point** to Helion, shown with our star as its symbol. Jumps within the enemy system cost 2.5–12% depending on distance, as usual.
- **Squadron production**: New squadrons visibly launch from the outer planets ("START!" ring). They fly to the jump point and jump into the Helion system, provided fewer than 6 are under way there (up to 0.12.0: 4); otherwise they wait. These squadrons have destroyers and possibly a flagship. You can select and **intercept** them.
- **Production**: Every destroyed city on an outer planet noticeably slows down production. What counts is the share of destroyed outer cities: with 28 outer cities, that is +15% interval per city. With more cities, each single one has a weaker effect; with fewer, a stronger one. Without cities on the outer planets, **no new squadrons** come at all. The home world does not build squadrons.
- **Attacking enemy planets**: The cities are defended by fighters. Outer planets have 9–12, the home world 18. They come in waves in close succession (3 fighters, 4 on Hard, 5 on Expert) and **do not regenerate**. On planets they fly at 75 m/s, faster than your ship (60 m/s), and attack from the front, even when you are at full throttle (since 0.14.5).
  - The defenders put your ship under such heavy fire that there is no time for bombing: 2.5 times the fire rate with double shots, on the home world even 3 times.
  - So first fend off the defenders with the laser, then bomb.
  - Even after the defenders have been wiped out, **reinforcements occasionally** arrive: 1–3 fighters (up to 4 on Hard, up to 5 on Expert), roughly every 14–26 s, as long as the planet still has cities. So you cannot bomb straight through without interruption.
- **Flak towers** (since 0.14.5, from Normal upward): Every enemy planet, including the home worlds, has flak towers: 1 on Normal and Advanced, 2 on Hard, 3 on Expert. Their gun head sits at your flight altitude. Each flak tower fires **one shot every 90 seconds**, like a green destroyer. Several flak towers fire staggered, so on Expert roughly one fires every 30 seconds. They only fire if you are closer than 450 m. If you are farther away when a shot is due, the shot is skipped and the rhythm stays the same. Before the shot, the head lights up for 3 seconds. If you fly out of range during that time, the shot fizzles out. Dodging the projectile and shooting it down with the laser work as with destroyers.
  - **Only the ion cannon** destroys a flak tower, and one hit is enough (**1000 points**). Lasers bounce off, bombs have no effect. If you have a flak tower in your sights, automatic weapon selection switches to the ion cannon. A flak tower is only locked once it is within ion cannon range (760 m), and fighters near the crosshair take priority. Without automatic weapon selection, the ion cannon is the third step of Q/Tab (laser → bombs → ion cannon).
  - Destroyed flak towers stay destroyed. The scanner shows flak towers as orange triangles and destroyed ones as a gray cross. If a planet has no cities left, its flak falls silent.
- **Bombs**: You have **10 bombs**, which is enough for about one outer planet per attack (on Advanced, for a good half of one). On enemy planets you switch between laser and bombs with **Q / Tab** (gamepad X). In bomb mode, your view tilts slightly downward. An **impact marker** on the ground shows where a bomb dropped right now would hit. The bomb falls ballistically and flies farther the faster you fly (about 55–140 m ahead).
  - When the marker turns green, a city is inside the hit circle: FIRE.
  - **1 hit destroys a city** and earns **5000 points**. A missed bomb is lost.
  - "BOMB EN ROUTE" means a bomb is already falling on this city.
  - You only get bombs when docking at **your own stations** (like energy). So you have to jump back. From Normal upward (since 0.15.0), bombs are only sold at the **shop** for credits, and you start without bombs.

Tips:
- **Destroyers**: blue = 2 hits, green = 3, red = 4. Each hit removes one shield layer. Only the visible shield bubble can be hit.
  - Destroyers sway strongly back and forth (red ones the most). Not every shot lands, so keep at it. The sudden evasive maneuvers before ion balls have been gone since 0.12.0 (`destroyer_dodge_chance`).
- **Flagship**: Only the pink square is vulnerable, and only shortly before the flagship fires, when the square glows white-pink (for 3 seconds, since 0.14.4). The ion ball needs time to fly, so fire slightly early! From Normal upward, the HUD no longer helps you with this, only the glow of the square does. Since 0.14.5, the flagship only appears once all destroyers are destroyed: 5 seconds pause, 10 seconds charging, 3-second hit window, then the shot. It can only flee after this shot (10 seconds later). So you are guaranteed one hit window.
- **Dodging**: If you steer hard at the moment of impact (on planets: fly fast), you halve the enemy's chance to hit. Lasers can also shoot down incoming projectiles.
- **Tactics**: Smaller squadrons fly slower. Slowing down a damaged squadron can be smarter than wiping it out completely. If only one destroyer is left (without fighters), the squadron continues at **one-third speed** (since 0.14.5, before that: it stopped at times).

## The second enemy system Ixmora (from Normal upward; Hard and Expert since 0.14.0, Normal and Advanced since 0.15.0)

- **When it attacks**:
  - **Normal and Advanced** (since 0.15.0): only once Vorrhal has been **completely destroyed**, including its home world. There, Ixmora is tamer than on Hard: 1 flak tower per planet, **no city defense**, squadrons at normal speed. The outer planets have 6–8 cities each on Normal and 8–10 on Advanced (home world 12 on both).
  - **Hard**: as soon as Vorrhal **can no longer build squadrons**, i.e. once all cities on Vorrhal's outer planets are destroyed.
  - **Expert**: additionally, the first time that **at most one enemy squadron** is under way in the Helion system **for 60 seconds** (0.14.0: no squadron at all). Whichever happens first applies. Once Helion is that clear, the map counts down the time until the attack.
- **Announcement**: Radio message "ALERT: A second enemy system is attacking", a short alarm and a banner in the cockpit. If the map is open or you are in the middle of a hyperspace jump, the banner and alarm come as soon as you are back in the cockpit. If your comms are damaged, the message may be garbled or missing. The map still shows the new jump point.
- **Location**: Galaxy at the **bottom right** of the system map, opposite Vorrhal. Reachable **only via Helion**: There is no direct jump between Vorrhal and Ixmora. As with Vorrhal, the jump there and the jump back cost 20% each and take three times as long (violet hyperspace).
- **Ixmora**: blue star, **4 planets**: home world **Thurxa** with 12 cities, plus **Ilvesh** (glacier world), **Gorrakh** (magma world) and **Seyth** (glow world) with 8–10 cities each, 36–42 in total (0.14.0: around 68). The operations area has the normal size. The return jump point to Helion is at the **top left** there.
- **Speed**: On Hard and Expert, squadrons fly **10% faster in Helion**. In the enemy systems, on their way to the jump point, they fly much faster than on the levels below (since 0.14.7). On Hard, a normal squadron takes 4–12 minutes in Vorrhal and 3–10 minutes in Ixmora; on Expert, 3–10 and 2.5–7 minutes respectively (`enemy_transit_speed_factor` Hard 1.5 / Expert 1.8, `second_transit_speed_factor` Hard 1.8 / Expert 2.5).
- **No reception committee.** Defenders, reinforcements, bombs and production work as in Vorrhal. You can also quick refuel at the star Ixmora.
- **City defense** (since 0.14.7): Every intact city in Ixmora has a defense node, a glowing ball above the city. It fires like a fighter in the enemy system: 1.6 energy per hit, one shot every 3.6–6.5 seconds, 45% hit chance, halved if you dodge. But it fires in every direction as soon as you are closer than **200 m**. If several cities are close together, several of them fire. The defense cannot be destroyed separately; it only falls silent once the city has been bombed (`second_city_defense`, `city_defense_range`).
- **Limit in Helion**: Since 0.14.5, the limit of **6 squadrons in the Helion system** applies **only to squadrons from Vorrhal**. Squadrons from Ixmora always jump and do not count toward it. There is no upper limit for them; only their production slows them down (at most 3 under way in Ixmora at the same time). The map shows e.g. "4 / 6 +2": 4 from Vorrhal, plus 2 from Ixmora. Squadrons from Ixmora appear in Helion at the bottom right.
- **Own ships** (since 0.14.5): Ixmora flies its own models: crescent-shaped fighters, destroyers with a crescent bow and a flagship framed by an upright crescent. Destroyer color (shield strength) and the pink square stay as usual. The Ixmora fighters fire a deeper, bass-heavy laser.
- **Q/Tab on the map** cycles through Helion, Vorrhal and Ixmora (view only). You can only jump within your own system.
- The debriefing shows when Ixmora attacked and how many of its cities were bombed.

## Shop (from Normal upward, since 0.15.0)

- **Credits**: For every 1000 points you get 100 credits. The points themselves stay unchanged and count for the high score list. Credits and upgrades only apply to the current game. The map shows your balance at the top right.
- **Shop station Gamma**: a third station in Helion, shown on the map as an amber diamond labeled "SHOP". You can **only shop** there, no refueling and no repairs. Like Alpha and Beta it can be attacked and occupied. The shop is then closed until you liberate it.
- **Shopping**: Docking opens the shop. Click a card with the mouse, or select it with the arrow keys or D-pad and buy with Enter or A. Esc or B closes the shop (FIRE opens it again); "DEPART · MAP" or Space opens the system map. On Normal, Advanced and Hard, **time stands still** while the shop is open. On **Expert it keeps running**, and the station can be attacked while you shop.
- **Start without bombs** and with a slow laser: 0.35 s between two shots instead of 0.13 s. Stations Alpha and Beta no longer load bombs.

| Item | Effect | Credits |
|---|---|---|
| Laser rate I | Fire interval 0.35 → 0.22 s | 1,000 |
| Laser rate II (after I) | Fire interval 0.22 → 0.13 s | 2,500 |
| Engine efficiency I | Jumps cost 25% less energy, including into the enemy system and back | 2,000 |
| Engine efficiency II (after I) | Jumps cost 40% less energy | 4,000 |
| Cargo hold I | +2 bomb slots (12) | 5,000 |
| Cargo hold II (after I) | +3 more bomb slots (15) | 10,000 |
| Energy reload | +1% energy every 10 s, anywhere (strategy time, not above 100%) | 30,000 |
| Bomb | one bomb | 100 |
| Fill up bombs | as many bombs as slots and credits allow | 100 per bomb |

- Higher levels are locked until the previous level has been bought. A bomb hit on an enemy city brings 5000 points, i.e. 500 credits.
- Child's Play and Beginner have no shop: the laser always fires every 0.13 s, and bombs are loaded at the stations as before.
- Game values: `shop_enabled`, `shop_credits_per_point`, `shop_laser_intervals`, `shop_laser_prices`, `shop_motor_factors`, `shop_motor_prices`, `shop_cargo_extra`, `shop_cargo_prices`, `shop_reload_price`, `shop_reload_interval`, `shop_reload_amount`, `shop_bomb_price`, `shop_start_bombs`, `shop_pauses_time`.

## Difficulty levels (since 0.13.0)

You choose the level under **Options → Difficulty**. The title screen shows the selected level. The levels differ mainly in the amount of work until victory, and therefore in how long a game lasts. Each level has its **own high score list**. Use ◀ ▶ or Left/Right to switch between the lists.

| Level | Squadrons at start | Cities per enemy planet | Special features |
|---|---|---|---|
| Child's Play | 2 | 6–8, home world 12 | less enemy damage (75%), squadrons slower and less frequent (up to 0.12.0 "Easy"); no shop |
| Beginner | 2 | 6–8, home world 12 | like "Normal" up to 0.12.0; fighter waves without numbers (since 0.14.5); no shop |
| Normal | 3 | Vorrhal 6–8, home world 12; Ixmora 6–8, home world 12 | less combat info (since 0.14.4, see below), no wave announcements, 1 flak tower per enemy planet (since 0.14.5); shop (since 0.15.0); Ixmora only attacks once Vorrhal has been completely destroyed (since 0.15.0) |
| Advanced | 4 | Vorrhal 15–17, home world 20; Ixmora 8–10, home world 12 | cities spread farther across the surface: radius of the operations area 45% larger; less combat info; 1 flak tower per enemy planet; shop; Ixmora only attacks once Vorrhal has been completely destroyed (since 0.15.0) |
| Hard (since 0.14.0) | 4 | Vorrhal 15–17, home world 20; Ixmora 8–10, home world 12 | like Advanced, squadrons 10% faster in Helion, much faster in the enemy systems (Vorrhal ×1.5, Ixmora ×1.8), fighter waves of up to 4, 2 flak towers per enemy planet, city defense in Ixmora. When Vorrhal can no longer build squadrons, Ixmora attacks; shop |
| Expert (since 0.14.0) | 4 | like Hard | like Hard, enemy systems even faster (Vorrhal ×1.8, Ixmora ×2.5), fighter waves of up to 5, 3 flak towers per enemy planet; Ixmora already attacks the first time that at most one squadron is under way in Helion for 60 s; shop, time keeps running while you shop |

- On **all levels**, up to **6 squadrons** from Vorrhal can be under way in the Helion system at the same time (up to 0.12.0: 4). On Hard/Expert, the ones from Ixmora come on top of that, without an upper limit (since 0.14.5).
- **Wave announcements** (since 0.14.5): On Child's Play, "WAVE n / m" as before; on Beginner only "FIGHTERS INCOMING" with the number; from Normal upward no announcement at all (the warning signal stays). Switch: `fighter_wave_info`.
- **Less combat info from Normal upward** (since 0.14.4, so also on Advanced, Hard and Expert): In combat, the HUD no longer shows how many fighters, destroyers or flagships the enemy unit has. The STATUS field only reports "CONTACT ENEMY", and the banners give no numbers. The target marker and the edge arrows no longer show the destroyer color; you see the color on the ship itself. The shield boxes are gone, and the shield bubble no longer gets weaker with each hit. For the flagship, there is no charge bar, no "VULNERABLE!" and no "SQUARE GLOWING!" or "TOO EARLY!" messages, only the glow of the square itself. The **overview map** still shows the strength of a squadron. Switch: `combat_intel`.
- The production brake depends on the **share** of destroyed cities on the outer enemy planets. With 28 outer cities, it works as before (+15% interval per city); with more cities, each single one has a correspondingly weaker effect, with fewer a stronger one.
- The level applies to the whole game and can only be changed in the main menu. During a game it is locked in the options, because the points count toward the high score list of the level the game started with.
- The former level "Difficult" (130% enemy damage) has been dropped. If you had it saved, you now play "Normal".
- From **Normal** upward, you only win once the cities of **both** enemy systems have been bombed: 66–80 in total on Normal, around 120 on Advanced, Hard and Expert.
- The previous high score list (one for all) is now under **Beginner**, which was the previous default "Normal".
- A `balance.cfg` takes precedence over the levels if it sets a value **different from the default**. If it sets e.g. `initial_squadrons=5`, that applies on every level. An unchanged copy of `balance_template.cfg`, on the other hand, does not switch off the levels.

## Stars and system damage (since 0.12.0)

**Star – quick refuel**
- In the middle of each system map there is a star: **Helion**, **Vorrhal** or (Hard/Expert) **Ixmora**. You can jump to it like any other target.
- At the star, your energy fills up **almost instantly**: 25% per second, from 0 to 100% in 4 seconds.
- It **repairs nothing** and does **not reload bombs**. Only stations do that.
- At the same time, the **heat** rises. After **10 seconds**, the ship burns up (game over). From 60% heat on, there are warning tones and red indicators, on the map too.
- The heat **keeps rising even with the map open**. So select a target and jump immediately.
- Once you jump away, the heat is over.
- In the enemy system, the star Vorrhal saves you the expensive jump back, as long as you still have bombs on board.

**System damage**
- Below **30% energy**, every further hit can damage an onboard system. If a hit drops your energy below 30% and no onboard system is damaged yet, the notice "ENERGY BELOW 30%" appears.
- Per hit: 10% **bomb bay**, 10% **visual system**, 10% **comms**, 70% nothing happens.
- There is **at most one damage at a time**. Further hits do not cause a second one.
- **Repairs only happen at a station**, immediately on docking. The star does not repair.
- Active damage is shown in red at the top left of the HUD. In the cockpit, the matching warning lamp also stays lit in red: BOMBS, SENSORS or DATA LINK. A notice appears on the map, and the stations show "Repaired on docking".

| Damage | Effect |
|---|---|
| Bomb bay | Bombs jam and cannot be dropped. Laser and ion cannon work normally. |
| Visual system | Only the outside view is disturbed; cockpit and HUD stay clear. The world behind the windows sways slightly. About every 2.5–5 seconds there is an interference burst of 0.3 seconds, either fine snow or soft green stripes. |
| Comms | About a third of the messages from outside (ticker, DATA LINK, map log) are missing completely. The rest arrive garbled. The station alarm also stays silent if its message gets lost. Onboard warnings, your own successes and the map itself stay correct. |

**Photosensitivity**: The visual interference is deliberately designed to be photosafe:
- It does not flash, and the average brightness is preserved.
- Fading in and out is soft.
- There is at most one burst every 2.5 seconds, far below the limit of 3 flashes per second.
- There are no hard or regular stripe patterns.
- The swaying is slow (below 1.2 Hz) and follows the "Screen shake" option. At 0, nothing sways.

At the same time, older effects were toned down too (measured according to WCAG 2.3.1):
- Hit color flashes and the red hit edge come at most twice per second and are no longer saturated red. A heavy hit shortly after a light one is shown a moment later instead of being lost.
- The interference stripes on heavy hits now only change three times per second (previously 24 times).
- The projector no longer flickers, but briefly and softly dims.
- On hits, the cockpit light now only glows salmon instead of glaring red, at most twice per second, and fades out softly. Under continuous fire, it therefore still pulses, but calmly (below 2 Hz).
- **Hyperspace jump**: After longer play time, the star streaks could jump from frame to frame, like a strobe. Now they move at a limited speed and with less contrast. When jumping between systems, the tunnel is salmon instead of saturated red.
- **Loss of the ship** (energy empty or burned up at the star): Instead of many glaring explosions right in front of the cockpit, there is one explosion. It is followed by a calm fade-out with soft swaying and dimming, and a few more distant explosions without a light flash.
- **Destroyed enemy city**: The follow-up explosions no longer flash, and the extra screen color flash is gone.
- **Explosions in general**: At most three glaring explosions per second. Any further ones are drawn without core flash, light pulse and shock wave.
- The flagship's vulnerable square pulses calmly at 1.5 Hz (previously 4.8 Hz); the text "VULNERABLE!" blinks at 2 Hz.

Turn off or adjust via `balance.cfg`: `damage_enabled`, `damage_energy_threshold`, `damage_chance_bombs/screen/comms`, `damage_comms_lost`, `damage_comms_garble`, `damage_screen_*`, `star_refuel_enabled`, `star_refuel_rate`, `star_heat_time`.

## Cockpit view (head-up display)

Since 0.11.0, you sit in a real 3D cockpit. As in a fighter jet, the displays glow on an angled combiner glass in front of you instead of lying flat over the image.

- **On the glass**:
  - Sight (laser brackets or ion crosshair)
  - on the left the **energy scale** with readout, on the right the **weapon scale** (laser, ion cannon charge or bombs)
  - at the top points, time/stage and a **heading tape**, plus a subtle pitch ladder
  - at the bottom left the **STATUS**, at the bottom right weapon and mode
  - the large messages
- **Helmet display (across the whole field of view, exactly on the targets)**:
  - Target brackets with distance and shield boxes (shield boxes and destroyer color only up to Beginner)
  - Flagship square, bomb trajectory and impact text, points
  - Arrows to enemies out of sight
  - Left column: location, status subtitle and control hints
  - Right column: system map messages
- **Console**:
  - three screens: NAV on the left, in the middle the **planet scanner** or docking/refueling or weapon status, DATA LINK on the right
  - Warning lamps, e.g. HIT, ENERGY, INCOMING, TARGET, DOCKING, SENSORS. SENSORS lights up green on planets (scanner active). BOMBS, SENSORS or DATA LINK lit permanently in red indicate system damage.
  - At the bottom left, the row **LASER · ION · BOMBS** shows the selected weapon (since 0.14.6): LASER cyan, ION green (ready) or amber (recharging), BOMBS amber. If BOMBS blinks red, you are out of bombs.
- **Movement**: When you turn, the cockpit springs back slightly; on hits, it shakes and the light glows red. The target symbols always stay aligned with the world.
- **Settings**:
  - **Options → "Cockpit with head-up display"** switches back to the previous flat display, even in the middle of combat.
  - The inertia can be set via `cockpit_lag` in `balance.cfg` (0 = rigid).

## Controls

| Action | Keyboard | Gamepad |
|---|---|---|
| Steer (space: left/right/up/down) | Arrow keys / WASD | Left stick / D-pad |
| Steer (planet: turn, forward, back) | Arrow keys / WASD | Left stick / D-pad |
| Fire | Ctrl, Enter, F, J, left mouse button | A, right trigger |
| System map (also close with Esc or B) | Space, M | Y, Back |
| Switch weapon (with manual weapon selection; on enemy planets always: laser / bombs, without automatic weapon selection also ion cannon while a flak tower is still standing) | Q, Tab | X, RB |
| Map: select target / jump | Arrows, mouse / Enter, click | Stick / A |
| Map: view other system (observation only) | Q, Tab | X |
| Pause | Esc, P | Start |
| Menus: select / confirm / back | Arrows / Enter / Esc | D-pad or stick / A / B |
| Fullscreen | F11; macOS also Ctrl+Cmd+F | – |

## Test functions (for milestone acceptance)

| Key | Function |
|---|---|
| F1 | Show/hide help for the test keys |
| F2 | Energy +50% and refill bombs |
| F3 | New squadron immediately |
| F4 | Skip orbit combat or reception committee |
| F5 | Destroy all enemies in the current combat |
| F6 | Let a squadron land on a planet and jump straight there (test planet combat) |
| F7 | Strategy time ×4 (squadrons move faster) |
| F8 | Straight into the enemy system (reception committee) |
| F9 | Trigger game over (test high score) |
| F10 | Energy −20% (test warning tone and refueling) |
| F12 | Screenshot (in the user folder) |

Turn off via `debug_keys_enabled=false` in `balance.cfg` (see below).

Test scenarios via the command line (`StarfighterDefense -- --test=…`):

| Scenario | Content |
|---|---|
| `enemy` | Jump into the enemy system with reception committee (`--system=2`: Ixmora, without reception committee) |
| `enemy_planet` | Enemy planet, `--planet=0…4` (0 = home world), `--nodefenders` without defenders, `--system=2` for Ixmora (`--planet=0…3`) |
| `victory` | Only one single enemy city left, on `--planet=N`, default home world (test victory); `--system=2` for Ixmora |
| `enemy_map` | Enemy map with launching squadrons; `--system=2` for Ixmora, `--waiting=N` additionally N squadrons waiting at the jump point |
| `enemy_intercept` | Intercept a squadron in the enemy system; `--system=2` for Ixmora |
| `map` | System map; `--awaken` makes Ixmora attack, `--view=1\|2` shows Vorrhal or Ixmora, `--select=enemy\|enemy2` selects the jump point to Vorrhal or Ixmora |
| `evaluation` | Debriefing screen, `--end=victory\|abort\|gameover` |
| `star` | At the star, `--system=1` for Vorrhal, `--system=2` for Ixmora, `--energy=N` starting energy |
| `highscores` | High score tables per difficulty level |
| `options` | Options from the main menu, `--scroll=PX` scrolls down (e.g. to the difficulty) |
| `shop` | Docked at the shop station (from Normal upward, e.g. `--difficulty=2`); `--credits=N` starting balance, `--upgrades=laser1,motor1,…` already bought |

Language for tests: `--lang=de` or `--lang=en` (0.14.8, not saved). `--i18n_dump` prints all texts that are still German in the English version when the game quits (`I18N_MISSING …`).

Difficulty level for tests: `--difficulty=0…5` (Child's Play, Beginner, Normal, Advanced, Hard, Expert). It is not saved and also works with `--autoplay`. `--system=2` also sets up Ixmora on lower levels if needed.

Additional test aids (0.12.0, in all test scenarios `--test=…`; a plain `--autoplay` without a scenario starts a new game and resets them):
- `--energy=N`: starting energy, e.g. below 30% so that hits can cause system damage.
- `--damage=bombs|screen|comms`: system damage right from the start.
- `--burst=S` (only with `--damage=screen`, in combat scenes): forces an interference burst after S seconds.
- `--burst_kind=0|1` (with `--burst`): type of bursts, 0 = snow, 1 = green stripes.
- `--burst_hold` (with `--burst`): holds the burst at full strength permanently from the start of the scene, for still images.
- `--comms_demo` (with `--damage=comms`): generates some messages from outside that get lost or arrive garbled.
- `--awaken_at=S` (0.14.0): Ixmora attacks after S seconds, e.g. for pictures of the banner and alarm in a running scene.

With `-- --autoplay --raid`, the automatic test driver (autopilot) also attacks the enemy system. Options:
- `--human`: human-like test driver
- `--raid_target=auto|home|outer`: choice of attack targets
- `--raid_safe`: "Defense first". It only attacks if no landing is due in Helion for a while, and jumps back immediately as soon as a landing draws near.
- `--raid_intercept`: It intercepts launching squadrons while they are still in the enemy system.
- `--raid_patience=S` (with `--raid_safe`, 0.14.0): After S seconds of strategy time without an attack, it attacks anyway and stays until the bombs are used up. Then only landed squadrons and station attacks still hold it back, like a human who does not just keep defending forever.
- On Hard/Expert, it first picks the enemy system that is still building squadrons and whose production is easiest to stop.
- `--fpscap=N` (0.14.0): Limit the frame rate as in the game (otherwise the test runs go as fast as possible). Only works without `--fixed-fps`; the game then runs in real time.

## Debriefing

At the end of each game (victory, game over or quitting via *Pause → Quit game*), the game shows:
- fighters destroyed, destroyers shot down, flagships destroyed and enemy cities bombed, each with the points earned,
- your own lost cities and the play time,
- bonuses, squadrons destroyed, bomb hits, jumps, star visits, system damage (and how much of it was repaired) and the stage reached,
- on Hard/Expert, when the second enemy system attacked and how many of its cities were bombed.

Each debriefing is also appended as a line to **`auswertungen.csv`** in the user folder (semicolon-separated, for Excel/LibreOffice). This lets you compare the scores of different tactics. If new columns are added (e.g. star visits in 0.12.0), the game writes a new header line before the next line.

## Adjusting game values (without re-exporting)

All balancing values are kept in one place in `scripts/autoload/config.gd`, each marked **[ORIGINAL]**, **[VERMUTET]** (assumed) or **[FREI]** (free design choice).
To change them without re-exporting, put a file **`balance.cfg`** next to the executable:

```ini
[balance]
fighter_damage=2.0
bombard_time=14.0
single_destroyer_stops=false
orbit_fighter_count=12
bombs_max=12
enemy_defender_fire_rate_factor=2.0
enemy_production_slowdown=0.25
victory_all_enemy_cities=false
```

At startup, the game writes a template with all values to `balance_template.cfg` in the user folder:
- Windows: `%APPDATA%\StarfighterDefense\`
- Linux: `~/.local/share/StarfighterDefense/`
- macOS: `~/Library/Application Support/StarfighterDefense/` (a `balance.cfg` can also be placed next to the `.app`)

`highscores.json` and `settings.cfg` are stored there too.

Some options can also be toggled directly in the game (Options): language (since 0.14.8: Automatic, Deutsch, English; "Automatic" picks German on a German system, otherwise English), automatic weapon selection, 9/12 fighters in orbit, the rule "a squadron with only one destroyer flies at one-third speed" (up to 0.14.4: "stops at times"), scanner orientation, edge arrows, retro filter and the cockpit view. The difficulty can only be changed in the main menu.

## Changes in version 0.15.0 – Let's go shopping

- **Shop from Normal upward**: For every 1000 points you get 100 credits; the points stay. You shop at the new **shop station Gamma** in Helion (shopping only, can be occupied like the other stations): laser rate I/II, engine efficiency I/II, cargo hold I/II, energy reload and bombs. Higher levels only after the lower one. The shop has hand-drawn icons and works with mouse, keyboard and gamepad. On Normal to Hard, time stands still while you shop; on Expert it keeps running. Details: section "Shop".
- **From Normal upward without bombs and with a slow laser (0.35 s)**: Bombs are only sold at the shop; the stations no longer load any. The shop improves the laser to 0.22 s and 0.13 s.
- **Child's Play and Beginner** stay without a shop: laser 0.13 s, bombs at the stations.
- **Ixmora on Normal and Advanced**: Once Vorrhal has been completely destroyed, the second enemy system attacks there too, tamer than on Hard (1 flak tower, no city defense, normal speed; 6–8 cities per planet on Normal, 8–10 on Advanced, home world 12 on both). You only win after both systems.
- **Debriefing**: shows credits earned and spent, the number of upgrades and the bombs bought.
- **Test driver** (`--autoplay`): shops (bombs first, then laser, engine, cargo hold, the reload last) and never goes to the shop station to refuel. New test scenario `--test=shop`.

## Changes in version 0.14.9 – Gameplay as in 0.14.7, English version stays

- **Back to the gameplay of 0.14.7**: The gameplay changes of 0.14.8 have been removed again, i.e. the laser overload (continuous fire at any energy level again), refueling and reloading while the map is open, and the home advantage of the squadrons in Ixmora on Expert (again at most 3 at the same time). Game values, difficulty levels, displays and test driver are the same as in 0.14.7. The switches `laser_overload`, `laser_bar_time` etc. no longer exist; a `balance.cfg` containing them still works, those entries are ignored.
- **The English version stays**: Options → Language (Automatic, Deutsch, English), plus this manual as README_EN.md. Everything as described for 0.14.8.

## Changes in version 0.14.8 – Laser overload, home advantage, English version (gameplay part reverted in 0.14.9)

- **Laser overload from Normal upward**: Below 70% energy there is no more continuous fire. Every laser shot costs one of 8 bars, which recharge at different speeds depending on the energy stage (below 70/60/40/30%), e.g. 0.4/0.8/1.0/1.2 s per bar on Normal and 0.9/1.2/1.5/2.0 s on Expert. The worst stage you reach stays until you next dock at a station; refueling at a star does not reset it. An empty laser only clicks, with no on-screen message. The ion cannon and bombs are unchanged. Table and display: see difficulty levels.
- **Reloading and refueling continue while the map is open**: If you open the map while docked, energy and bombs keep refilling, the laser bars recharge and the ion cannon keeps charging. Previously all of this stopped while the map was open.
- **Home advantage in Ixmora on Expert**: Intercepted squadrons fight in Ixmora like planet defenders (fire rate ×2.5, double shot), and up to 5 instead of 3 squadrons can be under way there at the same time.
- **English version**: All texts in the game are now also available in English, including HUD, cockpit, map, radio messages, debriefing and menus. Set the language under **Options → Language**. "Automatic" (default) follows the system language. The change takes effect immediately, even in the middle of a game; only radio messages already received stay in the old language. The city names in Helion are translated too (Nordhafen → Northport etc.); all other proper names stay the same. This manual is also available in English as **README_EN.md**.
- **Test driver** (`--autoplay`): On planets it no longer chases fighters during their flyover. With an empty laser it otherwise spun in circles forever while the fighters hung motionless in front of the ship. `--ep_diag` prints a diagnostic line every 10 seconds during enemy planet combat.

## Changes in version 0.14.7 – Rebalancing again

- **Faster squadrons in the enemy systems on Hard and Expert**: On their way to the jump point, they fly ×1.5 in Vorrhal and ×1.8 in Ixmora on Hard, and ×1.8 and ×2.5 respectively on Expert. A normal squadron thus takes 4–12 minutes (Vorrhal) or 3–10 minutes (Ixmora) on Hard, and 3–10 or 2.5–7 minutes on Expert. Previously it was 6–18 and 7–22 minutes, and the Ixmora squadrons could easily be cleared out there before they reached the jump point. The Ixmora factor (`second_transit_speed_factor`) now applies on its own; previously it was additionally multiplied by the Vorrhal factor. The levels up to Advanced and the speed in Helion remain unchanged.
- **City defense in Ixmora**: Every intact city has a defense node (glowing ball above the city). It fires like a fighter in the enemy system (1.6 energy per hit, every 3.6–6.5 s, 45% hit chance), but in every direction as soon as you are closer than 200 m. It falls silent as soon as the city has been bombed. The arrival message on Ixmora planets points this out.

## Changes in version 0.14.6 – Cockpit display

- **Weapon lamps in the cockpit**: The lower row of lamps on the left now shows **LASER · ION · BOMBS**, and the selected weapon is always lit. Previously there were only ION and LASER there, and ION showed whether the ion cannon was charged. So when bombs were selected, ION stayed lit. ION now only lights up when the ion cannon is selected: green = ready, amber = recharging. BOMBS lights up amber when bombs are selected, blinks red when there are none left, and, as before, reports a jammed bomb bay with steady red. To make room, the TARGET lamp now sits at the top right, where BOMBS used to be.

## Changes in version 0.14.5 – New balancing

- **Squadrons much slower**: A normal squadron (6–7 fighters, 2 destroyers) takes about **15 minutes** on average from the jump point to Halcyon, a small one (3 fighters, 1 destroyer) about **20 minutes** (previously 6–12). On Hard and Expert, it is 10% less. In the enemy systems, they fly to the jump point 80% slower, in Vorrhal about 6–18 minutes depending on the planet (`squadron_speed_min` 0.58, `squadron_speed_max` 1.56, `enemy_transit_speed_factor` 1.0).
- **Planets and stations stand still** (as in the original). Their positions are randomized at the start of each game. At the new speed, the squadrons would otherwise hardly have caught up with the orbiting planets; even before, small squadrons often chased outer planets endlessly (`orbit_motion`).
- **Only one destroyer left**: The squadron no longer stops at times, but continues at **one-third speed** (`single_destroyer_slow`, Options). The map shows "slow".
- **No more wave numbers**: Child's Play as before. On Beginner, the banner only shows "FIGHTERS INCOMING" with the number; from Normal upward, there is no announcement at all for fighter waves, defenders and reinforcements. The warning signal stays (`fighter_wave_info`).
- **Flagship only after the destroyers**: It appears 2 seconds after the last destroyer (after "SQUADRON DESTROYED"), waits 5 seconds, charges for 10 seconds and is vulnerable for 3 seconds, then it fires. **It can only flee after this first shot** (10 seconds later). Previously it came together with the destroyers and fled 10 seconds after the last one, often without a hit window (`flagship_spawn_delay`, `flagship_first_cooldown`).
- **Ixmora without squadron limit** (Hard/Expert): The limit of 6 squadrons in Helion now only counts Vorrhal. Squadrons from Ixmora always jump in; only their production slows them down. The map shows e.g. "4 / 6 +2" (`second_system_unlimited`).
- **Fighters on planets faster than your own ship**: 75 m/s instead of 46 m/s (your own ship: 60 m/s). They take your flight path into account and stay ahead of your bow, even at full throttle: in testing, they were in front of the ship and in the cone of fire 96% of the time (`planet_fighter_speed`). So on enemy planets, you can no longer simply leave them behind.
- **Flak towers on all enemy planets** (including the home worlds): Normal and Advanced 1, Hard 2, Expert 3. Tall towers whose gun head sits at flight altitude. Each one fires one shot every 90 seconds like a green destroyer, several of them staggered, and only if you are closer than 450 m. Before the shot, the head lights up for 3 seconds. Only the **ion cannon** destroys them (one hit, **1000 points**); lasers bounce off, bombs have no effect. Once destroyed, they stay destroyed. The scanner (orange triangles), STATUS field and debriefing show them. Automatic weapon selection picks the ion cannon as soon as a flak tower is in your sights; without it, the ion cannon is the third step of Q/Tab. The towers are fixed, and the ship glides past them (`flak_count`, `flak_interval`, `flak_range` …).
- **More fighters per wave**: Hard up to 4, Expert up to 5, in all battles, including reception committee, planet defenders and reinforcements (`fighters_per_wave`, `enemy_reinforce_max`).
- **Own ships for Ixmora**: crescent-shaped fighters (a blade with forward-pointing horns, capsule at the rear center), destroyers with a crescent bow and dorsal fin, and a flagship that, seen from the front, is framed by an upright crescent moon. All original designs from `tools/blender/model_ixmora.py`. The destroyers' shield colors and the flagship's pink square remain. Glow color cold blue-violet.
- **Bass-heavy laser for Ixmora fighters**: deep sweep with a sub thump (spectral centroid ~280 Hz instead of ~1500 Hz), with enough mids for small speakers like those of the Steam Deck (`enemy_shot_fighter_ix.wav`). The Vorrhal fighters sound as before.
- The test driver (`--autoplay`) leaves flak towers standing. The measurements therefore show the worst case.

## Changes in version 0.14.4 – Various revisions

- **Start at the jump point**: On all levels, the first squadrons now start near the jump point of the enemy system (4–13% of their way, `initial_squadron_progress`, `initial_squadron_progress_step`). Previously they started at 25–85% of their way. On the levels with 3–4 starting squadrons, the last ones were therefore already almost at a planet. The earliest arrival is now at about 3½–7 minutes.
- **Less combat info from Normal upward**: In combat, the HUD no longer shows the number of fighters, destroyers or flagships, no destroyer color on the target marker and edge arrows, no remaining hits (shield boxes, weakening shield bubble) and no hint about the right moment for the flagship (charge bar, "VULNERABLE!", "SQUARE GLOWING!", "TOO EARLY!", its own tone during the hit window). The overview map still shows the strength. Child's Play and Beginner stay as before (`combat_intel`).
- **Flagship hit window 50% longer** on all levels: 3 instead of 2 seconds (`flagship_vulnerable_time`). In return, the square charges 1 second shorter; the firing rhythm (27 s) and the first shot stay the same.
- **Planet surfaces with landscape**: Instead of a flat plane with a ring of mountains, every operations area lies in a valley basin. On the outside, hills and mountains rise, depending on the planet rugged, with snow or with lava. Within the area there are gentle undulations in the ground (up to a good 2 m), and on water worlds there are lakes in hollows. Each city sits on a level square, and the squares are connected by roads. On Halcyon and Thessa there are fields around the cities, on Aurelia irrigation circles. On the enemy worlds, glowing veins connect the cities, with root patterns all around. Both go dark when the city falls. Bombs hit the terrain, and the impact marker follows it. On the city squares the ground is exactly level, so hits on cities work exactly as before. Flight altitude and enemies remain unchanged. Cities no longer stand in water.
- **Name entry with on-screen keyboard**: Below the name field of the high score list there is a dedicated keyboard (A–Z, Ä Ö Ü, digits, hyphen, space, DELETE, SUBMIT). With the gamepad, A types the selected key, B deletes a character (the preset name entirely), Start or SUBMIT submits (in the name field itself, A does too). Touchscreen and mouse work as well. If you last played with the gamepad, you start on the keyboard; otherwise in the name field. The preset name appears dimmed or highlighted, and the first character you type replaces it. Previously, the name could not be changed on the Steam Deck.

## Changes in version 0.14.3 – Menus with gamepad and Steam Deck

- **Fixed: Nothing could be selected in the menus with the gamepad.** D-pad and stick did move the highlight, but no button triggered anything. Now **A** confirms in all menus (title, options, selection lists, controls, high scores, pause, debriefing). **B** goes back like Esc: It closes options, controls, high scores, selection lists, the pause and the map.
- **Pause**: While options or controls opened from the pause are open, the pause buttons are hidden. Previously, D-pad, stick or arrow keys led to the hidden buttons, and confirming twice on "QUIT GAME" ended the game without you noticing. Afterwards, the focus is back on the button you came from.
- **Options**: The list scrolls along while you navigate. On the last entry, it scrolls all the way down so that the description and the note on the difficulty are visible. The selected slider glows brighter and has a larger knob. Switched-on toggles no longer look like the selected element, and the highlighted entry in selection lists matches the design.
- **High score name**: A submits the preset name (previously only Enter did). The name field shows a bright frame when it is selected and also accepts input when you go back into the field with the D-pad (previously, typed characters were lost then). A hint below it mentions Enter/A and, for the Steam Deck, STEAM + X (on-screen keyboard).
- The controls overview lists the menu buttons.
- Tested with simulated pad input through all menus and the map, and at the Deck resolution 1280×800.

## Changes in version 0.14.2 – Stations can be occupied instead of destroyed

- **Stations are no longer destroyed** but **occupied**: At 0% integrity, the attacker's fighters hold the station. Refueling, bombs and repairs are blocked there until you destroy the fighters. After that, the station is liberated (100%) and immediately usable again. The occupying squadron stays at the station and does not attack cities.
- Map: "OCCUPIED" at the station, a hint on how to liberate it in the info window, and "Holding station … occupied" at the squadron. In the cockpit: "STATION OCCUPIED!" or "STATION LIBERATED".
- If you want stations that can be destroyed: `station_can_be_destroyed=true` in `balance.cfg` (then the rebuild from 0.14.1 applies again). Caution: A `balance.cfg` that was created as a complete copy of an older `balance_template.cfg` still contains `station_can_be_destroyed=true`. Delete this line, otherwise the stations remain destroyable.
- **Fixed**: The rebuild from 0.14.1 never actually happened in the game. The countdown ran out, but with real frame times the counter ended up just below 0, and the station stayed destroyed. Since 0.14.2, this only concerns `station_can_be_destroyed=true`.
- After a liberation or a successful defense, the location line in the HUD shows "Repair & energy" again. Previously, "UNDER ATTACK!" or "OCCUPIED!" stayed there until refueling ended. Also: The station info window showed "100 %%", and for a single fighter it now says "1 fighter holds …".
- New test aids: `--test=map --occupy --select=station` (station Alpha occupied and selected), `--test=station_attack --occupied`.

## Changes in version 0.14.1 – Hard and Expert toned down

- **Ixmora smaller**: 8–10 cities per outer planet, home world 12 (previously 15–17 and 20), normal operations area (`second_city_count_min/max`, `second_home_city_count`, `second_planet_area_factor`).
- **Less pressure**: The +10% squadron speed of Hard/Expert now only applies in Helion (`squadron_speed_factor`). In Ixmora, squadrons fly 20% slower to the jump point (`second_transit_speed_factor=0.8`), in Vorrhal at normal speed.
- **No deadlock without stations** (since 0.14.2 only with `station_can_be_destroyed=true`, because stations are now occupied instead of destroyed): If both stations are destroyed, the one destroyed first is rebuilt after 3 minutes (`station_rebuild_time`, 0 = never; only effective from 0.14.2 on, see there). Previously there were never any bombs again: The game could no longer be won and, once no more production came, ran on endlessly. In the measurements for 0.14.0/0.14.1, both stations fell in 5 games on Hard/Expert; 3 of these ran without a result until they were aborted after 150 minutes.
- **Expert trigger relaxed**: Ixmora attacks the first time that at most one squadron is under way in Helion for 60 seconds (previously: no squadron at all; `second_system_empty_time`, `second_system_empty_max`) – or, as before, when Vorrhal's production stops. The map notice shows the countdown even when one squadron is left. Three variants were measured: "30 s without a squadron" never triggered, "30 s with at most one" triggered once after just 6 minutes (game lost), "60 s with at most one" occasionally in the middle of the game.

## Changes in version 0.14.0 – Second enemy system, Hard and Expert levels

- **New levels Hard and Expert**: like Advanced, squadrons 10% faster, plus the second enemy system **Ixmora**. For details, see "The second enemy system Ixmora".
- **Ixmora**: blue star, 4 planets with their own surfaces (glacier world, magma world, glow world, home world Thurxa), its own sky and map background, no reception committee, only reachable via Helion.
- **Shared limit** of 6 squadrons in Helion for both enemy systems. Whoever has been waiting at the jump point longest jumps first.
- **Victory** on Hard/Expert only once the cities of both enemy systems have been bombed.
- **Map**: Q/Tab cycles through all three systems. Second jump point at the bottom right, countdown to the attack on Expert.
- Separate high score lists for Hard and Expert. The debriefing and `auswertungen.csv` contain the time of Ixmora's attack and its bombed cities.
- New test aids: `--system=2`, `--view=1|2`, `--awaken`, `--waiting=N` (see "Test functions").

## Changes in version 0.13.0 – Difficulty levels

- **New levels**: Child's Play, Beginner, Normal and Advanced. For details, see "Difficulty levels".
- **Up to 6 squadrons** at the same time in the Helion system (up to 0.12.0: 4).
- **Separate high score list per level**, switchable with ◀ ▶. The debriefing shows the list of the level played.
- The production brake depends on the share of destroyed cities.
- Advanced: 15–17 cities per enemy planet (home world 20) on a larger operations area. Scanner and playfield boundary adapt to it.
- The title screen shows the selected level. The debriefing and `auswertungen.csv` give the level by name.

## Changes in version 0.12.0 – Stars, system damage, more fighters

- **More fighters, calmer destroyers**:
  - Every squadron has **twice as many fighters** (`squadron_fighter_factor=2.0`).
  - In return, squadrons in the Helion system fly **20% slower** (`squadron_speed_home_factor=0.8`).
  - The destroyers' sudden evasive maneuvers before ion balls are switched off. The swaying back and forth remains.
- **Stars Helion and Vorrhal**: quick refuel in seconds, but after 10 s the ship burns up. No repairs, no bombs. For details, see "Stars and system damage".
- **System damage** below 30% energy: bomb bay, visual system or comms, 10% each per hit, at most one at a time. Repairs only at stations.
- **Photosafety**:
  - The new visual interference works without flashes.
  - Hit flashes come at most twice per second and are no longer saturated red.
  - Interference stripes and projector no longer flicker rapidly.
  - Hyperspace jump, loss of the ship, destroyed enemy cities and the flagship square are calmer.
  - Glaring explosions are limited to at most three per second.
  - For details, see "Stars and system damage".
- The SCANNER warning lamp is now called SENSORS: green on planets as before, red when the visual system is damaged.
- The heat warning at the star also appears on the map and when you look at the other system, with a warning tone.
- New sounds: system damage, repair, static.
- The debriefing and `auswertungen.csv` additionally show star visits, system damage and repairs.

## Changes in version 0.11.0 – Cockpit with head-up display

- **New cockpit view** (default). The displays no longer look like an overlay: combiner glass with glowing symbols, 3D cockpit with console, three screens and warning lamps, canopy frame, springy follow-through when turning. For details, see "Cockpit view" above.
- Developed from three prototypes (VR holo cockpit, fighter jet HUD, helmet visor), which were compared by two reviewers. The fighter jet variant was adopted and extended with ideas from the others:
  - compact console, arrows inside the canopy
  - contrast outlines for a bright sky and explosions
  - screens at native resolution (sharp at 720p and 4K)
  - power-on sweep at the start of a scene
- The previous flat display is still available: turn off **Options → "Cockpit with head-up display"**.
- Test aids: `--classic` (classic HUD), `--bombmode` (bomb mode over enemy planets), `--toggle_hud=N` (switch the view after N s).

## Changes in version 0.10.2 (after the second playtest)

- **Reception committee only once**: The 12 fighters at the enemy system's jump point exist only once. The ones you shoot down do not come back. If you jump back early, you will only meet the rest next time. After that, the jump point is clear (`reception_once`).
- **Destroyer message without color**: The popup now only says "DESTROYER" and the direction ("<< LEFT" / "RIGHT >>").
- **Destroyers much harder to hit** (the most serious point):
  - The hit zone is now the visible shield bubble instead of a generous sphere (`destroyer_hitbox_scale=0.9`, `ion_hit_tolerance` 2.5 → 1.0).
  - They are farther away (88 → 110 m) and sway back and forth farther and faster.
  - **They dodge incoming ion balls**, after just 0.04–0.12 s: blue with 62%, green with 56%, red with 32% probability (`destroyer_dodge_chance`).
  - Measured with the human-like test driver: The ion cannon now only hits about every second time (previously almost always). A destroyer lasts about twice as long.
- **Fighters harder to hit**: smaller hit zone (3.6 → 2.9 m, laser tolerance 1.4 → 0.6 m). They circle around the crosshair faster and wider.
- **Battles last longer**: A squadron takes about 70 s on average instead of 45 s.
- **Less damage per battle**:
  - Fighter hits cost 1.3% instead of 1.8%.
  - Destroyer hits cost 5.5 / 6.5 / 7.5% instead of 9 / 11 / 13%. Destroyers fire somewhat less often (every 11 / 10 / 9 s).
  - The flagship costs 20% instead of 35% and pauses longer after its shot.
  - Measured: Despite longer battles, a squadron costs about 19 instead of 29 percentage points of energy on average.
  - The reduction applies to battles against squadrons. The fighters in the enemy system (reception committee, defenders, reinforcements) cost 1.6% per hit (`enemy_fighter_damage`). Because they are now harder to hit and live longer, this keeps bombing under fire as dangerous as in 0.10.1.
- **Cheaper jumps**: 2.5–12% instead of 3–15%, depending on distance. The jump into the enemy system and back stays at 20%.
- **Honest target lock**: The green crosshair, the pulsing target bracket and the lock tone now only appear when a shot in the direction you are looking can actually hit right now.
  - For destroyers, this means: within the shield bubble and within ion ball range (760 m). The target bracket sits on the shield bubble.
  - For fighters, the laser range (420 m) applies.
  - For the flagship, the lock corresponds to the hit radius of the pink square. Shots that pass through the square no longer bounce off the edge of the hull in front of it. Previously this depended on the frame rate: at 240 Hz, a large share of the shots bounced off.
- **Dodging only when there is real danger**: Destroyers only dodge balls that would hit them or narrowly miss them (including leading shots), and always away from the shot. So they never jump into a missed shot anymore (`destroyer_dodge_threat`). As measured, the hit rate of the ion cannon stays practically the same (41% instead of 42%).
- **Fair destroyers on planets**: Since you cannot aim up or down there, only the horizontal position counts now. Previously, the hit width depended on the destroyer's rocking. With a width of 0.7 (`destroyer_planet_hit_scale`), planet battles stay just as hard on average: measured 62% ion hits instead of 63%, 26 s instead of 27 s per battle.
- **Visible reinforcements**: When reinforcements arrive on enemy planets, the combat music starts and the STATUS field shows "REINFORCEMENTS n".
- **Frame rate at most 240 fps** (`max_fps`): This spares the graphics card when VSync is off. It also prevents a rare crash in the Godot engine's audio mixing thread, which only occurs at extremely high frame rates. In the accelerated test runs, it hit about 1 in 100 games.
- Test key F4 during the reception committee: The committee now really counts as done afterwards.
- **Reinforcements on enemy planets**: Once the defenders are destroyed, 1–3 fighters occasionally follow (roughly every 14–26 s) as long as the planet still has cities. A planet can no longer be "bombed through" in one go (`enemy_reinforce_*`).
- All values are in `config.gd`, each with the old value as a comment ("up to 0.10.1: …"). You can revert them via `balance.cfg`, see `balance_beispiel.cfg`.

## Changes in version 0.10.1

- **Victory only once all cities in the enemy system are destroyed**, no longer just those of the home world (`victory_all_enemy_cities`).
- **Defenders fire heavily**: 2.5 times the fire rate with double shots, home world 3 times. The waves follow after 1 s instead of 3.7 s. There is hardly any time to bomb between the waves.
- **10 bombs** instead of 15: One load is enough for one outer planet (6–8 cities), but no longer for the home world Xhal (12 cities), let alone the whole system (36–44 cities).
- All three rules are in `config.gd` and can be changed via `balance.cfg` (see `balance_beispiel.cfg`).

## Changes in version 0.10.0 – Enemy system

- **Enemy system Vorrhal** is playable: jump via the galaxy at the top left, 20% energy each way, triple jump duration, red hyperspace.
- **Reception committee** on every jump in: 12 aggressive fighters in 4 waves.
- **Enemy map** with 5 planets (36–44 cities in total), launching squadrons, production display and return jump point. On the map, **Q/Tab** switches between the two systems (view only).
- **Bombs**: 15 of them, ballistic drop with impact marker and trajectory, 1 hit per city, 5000 points. Reloading only at your own stations.
- **Defenders** of the enemy planets without regeneration: 9–12, on the home world 18.
- The enemy's **production** comes from the outer planets. Every destroyed city slows it down; without cities there, it stops completely. Squadrons in the enemy system can be intercepted.
- **Victory** as soon as all cities of the home world are destroyed, with a victory sequence and victory music.
- **Debriefing** on victory, game over and quitting. In addition, `auswertungen.csv` is written. Victories are marked in the high score list.
- New models (alien cities and ruins, bomb), planet textures, sky and map background of the enemy system, new sounds (bombs, long jump, city destruction, weapon switch) and music (victory, mission briefing).
- All new values are in `config.gd` (sections "Feindsystem" and "Bomben", i.e. enemy system and bombs).

## Changes in version 0.9.1 (after the first playtest)

- **Alarm signal** ends after at most 5 seconds (`alarm_duration`), and multiple alarms no longer stack. Before, due to a bug, the alarm kept running endlessly.
- **Energy warning tone**: when dropping below 25% or 10%, a short burst of 3 tones, after that only a reminder every 15 s instead of continuous beeping.
- **Fighters fire back**: first shot already on approach (0.7–1.9 s after appearing), then regularly while circling. The shots are easier to see and hear. A single hit still costs only a little energy. With `fighter_burst_shots=2`, this becomes a double shot (much harder).
- **More challenging early game**: Stage 1–2 with 5–8 fighters and more green destroyers. The second starting squadron has the composition of stage 2. Destroyers fire earlier than before.
- **Bugs fixed**:
  - Under certain circumstances, a flagship never withdrew. Now it disappears after its squadron has been defeated, without firing another shot. A vulnerable window that is currently open remains as a last chance.
  - Your own ion ball unintentionally intercepted destroyer torpedoes. Now only the laser can intercept.
  - The flagship's charging tone was missing after opening the map.
  - System messages played the projectile warning tone.
  - The music stayed in combat mode after victory.
- All new values are in `config.gd` and can be changed via `balance.cfg`, e.g. `alarm_duration`, `fighter_burst_shots`, `fighter_first_fire_min`, `initial_squadron_levels`, `destroyer_first_fire_min`.
- Further improvements:
  - The music continues seamlessly after a look at the map.
  - The pause menu also stops continuous sounds.
  - Pausing during a jump is blocked.

## Status / open points

- **Military rank and victory bonus** will follow after your tests. `bonus_victory` in `config.gd` is planned for this, currently 0.
- **Measurement 0.15.0** ("human" test driver attacking the enemy systems, 10 games, three of them in English; it buys bombs first, then laser, engine and cargo hold): Child's Play and Beginner (no shop) won after 11 and 10 minutes without losing a city, as before. Normal won twice after 28 and 29 minutes (2 and 12 of 74–79 cities lost); Ixmora attacked after 15 and 19 minutes (Normal used to end after about 12 minutes). Advanced (with Ixmora) won twice after 55 and 39 minutes (37 of 74 and 6 of 81 lost); Ixmora attacked after 37 and 25 minutes (without Ixmora: 29 minutes, 4 lost). Hard won once after 56 minutes (55 of 79 lost) and lost once after 58 minutes (all cities, with 114 of 123 enemy cities bombed). Expert won twice, narrowly, after 59 and 52 minutes (72 of 79 and 62 of 75 lost). The laser was fully upgraded after 6–11 minutes, engine and cargo hold after 21–31 minutes; the test driver never bought the energy reload (30,000 credits) because it kept spending its credits on bombs. Bombs: 96–100% hits. No crash, no script errors.
- **Check 0.14.9** (gameplay as in 0.14.7, "human" test driver attacking the enemy systems, 4 games, two of them in English): All won. Normal after 12 minutes (8 of 75 cities lost), Hard after 35 minutes (42 of 72), Expert after 40 and 38 minutes (31 of 78 and 47 of 67). This is in the range of the 0.14.7 measurement. Bombs: 99–100% hits. No crash, no script errors. In the English games not a single text was left in German.
- **Measurement 0.14.8** ("human" test driver attacking the enemy systems, as in 0.14.7; 7 games): Normal won after 12 minutes without losing a city, Advanced after 23 minutes (14 of 76 cities lost), so the same as before. Hard won after 50 and 47 minutes, but with 71 of 74 and 59 of 76 cities lost (0.14.7: 31 and 60). Expert won twice after 52 and 44 minutes (61 of 74 and 74 of 79 lost) and lost once: after 47 minutes the last own city fell, with 100 of 123 enemy cities bombed. The laser overload mainly affects attacks on enemy planets, where you usually arrive with less than 70% energy. The first own city fell after 6–12 minutes. Bombs: 98–100% hits. No crash, no script errors. The lost Expert game ran in English and showed not a single text left in German.
- **Measurement 0.14.7** (Hard and Expert, 2 games each, test driver without hunting flak towers and without intercepting in the enemy systems): All won, Hard after 46–48 minutes (31 and 60 cities lost), Expert after 44–45 minutes (44 and 64 lost). The first own city fell after 12–15 minutes on Hard and after about 10 minutes on Expert. Because of the faster transit, the squadrons arrive in Helion earlier and in greater numbers. Bombs: 97–99% hits. No crash.
- **Measurement 0.14.5** (test driver that leaves the flak towers standing, i.e. the worst case): All games won. Normal after 11 minutes without losing a city, Advanced after 23 minutes (19 cities lost, previously 46), Hard after 37–40 minutes (30–35 lost, previously 50), Expert after 35 and 51 minutes (30 and 44 lost, previously 76). The first own city fell after 8 minutes at the earliest (previously 5). Bombs: 95–100% hits. Three of 16 accelerated runs crashed due to the known engine bug in the audio mixing thread, all while the machine was overloaded with other tests. Without the extra load, the repeat runs went through.
- **Measurement 0.14.4** (8 games with the test driver, all levels): All won. Child's Play after 13, Beginner after 15, Normal after 10 and 11 (cautious 24), Advanced after 26, Hard after 49, Expert after 56 minutes. The first own city fell after 4:44 minutes at the earliest (Expert), on Normal after 9:22 or not at all. Bombs on the new terrain: 98–100% hits. The flagship charges for 10 s, is vulnerable for 3 s and pauses for 14 s (rhythm of 27 s as before).
- **Measurement 0.14.2** (check after the switch to occupiable stations, 6 games): All won. Hard with attack after 40 and 46 minutes (28 and 56 of ~80 cities lost), Expert with attack after 53 (68 lost), Expert impatient after 103 (43 lost), Advanced with attack after 27, Beginner after 13 minutes. In 2 games, a total of 3 stations were occupied. The test driver liberated each of them after 35 seconds to 2½ minutes. No station was destroyed.
- **Measurement 0.14.1** (Hard and Expert after toning them down; Expert with the trigger "60 s, at most one squadron"), otherwise as for 0.14.0. Play time until victory in minutes:

  | Level | Attack | cautious | impatient |
  |---|---|---|---|
  | Hard | 40 and 52 (41 and 60 of ~80 cities lost); 1 game lost (after 38 minutes) | 72 and 102 (3 and 4 lost) | 80 and 111 (46 and 64 lost) |
  | Expert | 39 and 43 (26 and 15 lost) | 106 (0 lost); 1 game still open after 150 minutes | 93, 93 and 94 (48–69 lost) |

  - Compared with 0.14.0, the cautious test driver now wins on Hard (previously 2 of 3 games got stuck), and the impatient one wins all games (previously 1 of 3).
  - On Expert, Ixmora once attacked after just 30 minutes via the new trigger, otherwise after 23–102 minutes via Vorrhal's production stop.
  - Before the fix, another Hard game ran into the station deadlock (both stations destroyed, 116 of 121 enemy cities bombed). Since 0.14.2, this can no longer happen: Stations are only occupied, and with `station_can_be_destroyed=true` the repaired rebuild takes effect.
- **Measurement 0.14.0** (Hard and Expert) with the human-like test driver, aborted after 150 minutes of play time. "Attack" = all-out attack (`--raid`), "cautious" = defense first (`--raid_safe`), "impatient" = defense first, but after 8 minutes without an attack it attacks anyway (`--raid_safe --raid_patience=480`). Play time until victory in minutes:

  | Level | Attack | cautious | impatient |
  |---|---|---|---|
  | Hard | 42 and 50 (27 and 83 of ~80 cities lost) | 91 (13 lost); 2 games still open after 150 minutes | 123 (64 lost); 2 games lost (after 44 and 94 minutes) |
  | Expert | 48 and 57 (47 and 75 lost) | 122 and 126 (0 and 6 lost); 1 game still open after 150 minutes | 94 and 104 (48 and 52 lost); 1 game lost (after 75 minutes) |
  | Advanced (comparison) | 27 (27 lost) | – | 56 and 76 (12 and 26 lost) |

  - In all games, Ixmora attacked as soon as Vorrhal stopped building squadrons, mostly after 22–72 minutes. Expert's 60-second trigger never came into play in the measurements: Vorrhal keeps producing, and the test driver never keeps Helion empty for that long.
  - On Hard and Expert, Helion is almost always full (6 squadrons). If you only defend, you hardly ever get to attack. If you attack, you lose many of your own cities. This makes both levels much harder and longer than Advanced.
  - Three of 23 accelerated test runs crashed due to the known engine bug in the audio mixing thread (same signature as in 0.10.2). It only occurs at over 1000 fps, and correspondingly more often in the long, combat-heavy games on Hard/Expert. The runs were repeated. In the game, `max_fps` (240) limits the risk.
  - Tuning knobs (as of 0.14.1): Ixmora's cities `second_city_count_min/max`, `second_home_city_count`; speed in Helion `squadron_speed_factor`, in Ixmora `second_transit_speed_factor`; Expert trigger `second_system_empty_time`, `second_system_empty_max`.
- **Measurement 0.13.0** per difficulty level with the human-like test driver. "Cautious" = defense first (`--raid_safe`), "Attack" = all-out attack (`--raid`). Play time in minutes:

  | Level | cautious | cities lost | Attack | cities lost |
  |---|---|---|---|---|
  | Child's Play | 15–17 (3 of 3 won) | 0 | 11–13 | 2–4 |
  | Beginner | 15–22 (3 of 3) | 0 | 12–14 | 4 |
  | Normal | 25–27 (3 of 3) | 0 | 14–16 | 0–3 |
  | Advanced | 52–63 (2 of 3, one game still open after 100 minutes) | 0 | 32–36 | 25–30 |

  - On Advanced, there are almost always up to 6 squadrons in the Helion system. The cautious test driver only attacks when no landing is imminent. That is why it takes a long time before it gets to attack, and the game lasts very long. In the open game, 70 of 83 enemy cities were destroyed after 100 minutes and production had stopped.
  - If you attack and sacrifice individual cities for it, you end up at about 35 minutes.
- **Measurement 0.12.0** with the human-like test driver, all new features active (double fighters, speed 0.8, stars, system damage):
  - "Defense first" (`--raid_safe`): **12 of 12 games won**, all without losing a single own city. Duration 14–24 minutes, 21 on average. Each game had 0–3 system damages (1.5 on average), all of them repaired at stations. In addition, there were 3–6 star visits.
  - All-out attack (`--raid`): 8 of 8 games won, in 13–20 minutes. 0–27 own cities were lost in the process.
  - Compared with 0.10.2 (24 minutes on average), the games are shorter, but this is hardly due to the stars. A comparison run without stars and system damage also took around 21 minutes. Vorrhal does save some jumps back to refuel (5–6 instead of 6–7 attacks), but that changes the game length by one or two minutes at most.
  - Squadron speed 1.0 instead of 0.8 hardly changed anything in the comparison run: 19.5 minutes, no city lost.
- **Victory without losing cities is possible** (measurement 0.10.2): With the "defense first" strategy (`--raid_safe`), the human-like test driver won 9 of 10 games, 7 of them without losing a single own city (otherwise 1 and 3). It needed 15–35 minutes, 24 on average. Once it ran out of energy early: A flagship hit it three times, and it fled too late. The perfect test driver needed 8–11 minutes.
  - With all-out attack (`--raid`), the human-like test driver won 5 of 6 games in 12–17 minutes, but lost 5–16 own cities in the process. Once it ran out of energy after 9.5 minutes.
  - The total play time is thus about at the level of 0.10.1 or slightly above: The battles last longer, but the repeated reception committees are gone.
- **Balance** (since 0.10.1): To win, all enemy cities have to fall, with 10 bombs per run and heavily firing defenders. An all-out attack right at the start is therefore no longer enough. Fine-tuning via `enemy_defender_fire_rate_factor`, `enemy_defender_burst_shots`, `enemy_defender_wave_delay` and `bombs_max`.

## Project structure (source code)

```
project.godot                 Godot project
scripts/autoload/config.gd    CENTRAL GAME VALUES
scripts/autoload/game_state.gd  Strategic simulation (planets, squadrons, cities, energy, points)
scripts/main.gd               States, map, jumps, pause, test keys
scripts/combat/               Space/planet combat, fighters, destroyers, flagship, projectiles
scripts/combat/flak.gd        Flak towers on enemy planets (0.14.5)
scripts/map/map_screen.gd     System map
scripts/hud/cockpit_hud.gd    Cockpit view: head-up display on the combiner glass, helmet display
scripts/hud/cockpit_rig.gd    3D cockpit (console, canopy, combiner glass, warning lamps, spring follow-through)
scripts/hud/cockpit_mfd.gd    Console screens (NAV, scanner/docking/weapons, data link)
scripts/hud/classic_hud.gd    classic flat display (options)
scripts/fx/view_fx.gd         Visual interference (system damage), only on the window surfaces
shaders/                      Sky, planets, ground, shields, explosions, hyperspace, post-processing
assets/                       Models (glb), textures, audio, fonts (OFL)
tools/                        Generators: Blender models, textures, sound synthesis/composition
tools/textures/gen_alien2_planets.py, gen_sky_enemy2.py, gen_map_bg_enemy2.py   Ixmora (0.14.0): planets, sky, map
tools/blender/model_ixmora.py Ixmora ships (0.14.5): crescent fighters, destroyers, flagship
```

Fonts: Orbitron, Rajdhani, Share Tech Mono (SIL Open Font License, see `assets/fonts/`).
Orchestral sounds partly from FluidR3_GM (MIT license).
