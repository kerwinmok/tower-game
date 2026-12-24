# The Spire: polish, systems and performance overhaul

## Context

The city and Floors 1–3 work, but the game looks flat, runs on level gates alone, saves nothing, and has no stakes when you die. This overhaul makes those floors feel finished: better look and movement, a shop with mastery, gear, three weapon styles, scarier enemies, and a tower loop with real risk.

- **"Levels 1–3" means the tower's Floors 1–3 plus the city.** No new floors. Floors 4–10, monsters and rebirth from the old plan are on hold.
- Project: this folder (44 scripts, about 7,000 lines, all read for this plan). The obby stays untouched.
- **All prices and stats below are starting numbers.** They get tuned by simulation in Phase 9.

---

# Your 7 design questions

## 1. Audit: bugs and lag

I found these by reading the code. Only the items marked *measured* come from playtests. Each bug gets a test that shows it before I fix it.

**Gameplay bugs**

| Problem | Where | Fix |
|---|---|---|
| Nothing is saved. There is no DataStore code at all | whole project | New `Profile` module (Phase 1) |
| World Ender used in the lobby cuts buildings and hurts enemies on Floor 1 while someone is playing there. The height check allows 60 studs and the gap is only 55 | `Ultimates.byDistance`, `Mobs.near` | Only hit targets in the player's own area |
| If the server refuses an ultimate, your screen still locks you for 2.9 s and burns the 45–90 s cooldown | `client/Ultimate.use` | Server replies "refused"; the client refunds and unlocks |
| Hits can be silently dropped while running fast with lag, because aim must start within 7 studs of where the server thinks you are | `Combat.checkAim` | Allowance grows with speed and ping |
| Punches and enemy attacks go through walls | `Combat.punch`, `Mobs.land` | Line-of-sight check |
| Floor 1 and 2 bosses are scaled up, but keep the hitbox of the smaller enemy | `Tower.spawnBoss` | Hitbox reads the real size |
| Red warning lines are 5 studs wide, but rush attacks hit about 12 studs wide | `WorldFx.warn`, `Mobs.land` | Warning drawn from the same shape the server uses |
| Sideways Blitz Run does the splits with arms pinned back; speed lines always point forward | `R6Animator:movement`, `Run.shuffleLines` | See Movement |
| All dashes play one forward dive | `client/Dodge` | See Dashes |
| Dying while charging a punch or mid-ultimate leaves the charge or the freeze on your next body | `Fists`, `Run.lockedUntil`, `View.showBody` | One `ActionState` that always resets on death and respawn |
| A building can rebuild on top of someone who walks in halfway | `Main.rebuild` | Re-check each storey before it appears |
| One hit on an enemy earns full rewards | `Mobs.knockOut` | Minimum share of damage |

**Things that can break a whole server**

| Problem | Fix |
|---|---|
| The enemy, tower, city and rebuild loops have no error protection. One error stops them for everyone until the server restarts | Each step protected and logged; the loop carries on |
| If Roblox fails to load an avatar once, that player never gets a body. The same failure on an enemy stops spawning | Retries, then a plain R6 body |
| If building a floor fails, everyone entering it waits forever | Time limit, clean-up, message to the player |
| If a body is removed instead of killed, nothing brings the player back | Watchdog respawn |
| Run and weapon messages have no rate limit, and movement speed is never checked | Shared rate limiter and movement checks |

**Lag**

*Measured:* 60 fps on this PC with 25 enemies, worst normal frame 20–33 ms, and one 295 ms freeze in the Gang Lord fight whose cause I don't know yet. Phones and weaker PCs are untested, and they will feel the items below first.

| Cost | Fix |
|---|---|
| Every punch that lands creates and destroys about 37 objects (its ring alone is 28 parts). A slam makes over 100 | Pooled effects; rings become 4 curved beams |
| Sounds stay in memory for 10 s each | 24 reusable sound players with a limit per sound |
| The HUD rewrites every label each frame and casts new aim rays; speed lines reshuffle even when you stand still | Update on change; crosshair 30 times a second; lines off when idle |
| All 28 server effect messages go to every player on every floor | Send only to players in that area |
| Every enemy thinks 12 times a second and animates fully at any distance; stuck enemies can request unlimited paths | Slower thinking and animation when far or off-screen; 4 path requests a second in total |
| Enemy bodies are cloned and destroyed each time | Pool of reusable bodies |
| Finding unsupported blocks compares every block with every other | Grid lookup |

I'll find the 295 ms freeze with Roblox's MicroProfiler in Phase 1, before changing anything else.

## 2. Stats

**Level cap 20** for Floors 1–3. Each level gives **3 points**, up to 30 in one stat, with free resets in the lobby. Levels no longer unlock skills.

| Stat | Each point gives |
|---|---|
| **Vitality** | +10 max health |
| **Strength** | +2% Fist damage, +1.2% Katana damage, +1.5% damage to buildings |
| **Agility** | +0.4% move speed, +1.2% Katana damage, +0.8% Bow damage |
| **Focus** | +1.4% Bow damage, +0.4% crit chance |
| **Spirit** | +3 max energy, +0.15 energy per second, +1% ultimate charge |

**From gear and mastery only:** Defense, crit damage (starts at 150%), cooldown reduction.
**Caps:** move speed +20%, crit chance 50%, cooldown reduction 30%.

```
damage = level power × move × (1 + stat bonus + gear bonus) × skill rank × crit × 100 / (100 + defense)
```

Level power is the existing `Levels.power`, so walls, Seals and enemy health stay balanced. One shared `Stats` module does the sums: the server uses it for real hits, menus use it for display. Everything adds up to one **Power** number shown at the gate.

## 3. Energy

**Recommendation: one Energy bar, plus an Ultimate charge shown on the ultimate button.**

| Option | For | Against |
|---|---|---|
| One bar for everything | Simplest | Saving for an ultimate means never dashing |
| Stamina bar + Energy bar | Skills never block dodging | Two bars to watch; dashing has no trade-off with skills |
| **One Energy bar + Ultimate charge** | Dash-or-attack is a real choice, and ultimates are earned by fighting | One extra thing to learn |

- **Energy:** 100 at the start, returns at 14 a second after 0.6 s without spending. Landing basic hits gives a little back. **Basic attacks and the default run are always free.**
- **Costs:** dashes 12–50, skills 20–45, Blitz Run 9 a second.
- **Ultimate charge:** fills by dealing and taking damage, about 60 s of fighting. The 45 s minimum cooldown you asked for still applies.
- **Health:** returns at 2% a second after 6 s out of combat (now 6% after 4 s, which makes damage meaningless). Enemies sometimes drop healing orbs, and clearing a floor heals you fully.

## 4. Equipment

**Recommendation: hybrid.** Each slot has a fixed main stat, so an item is never useless. Rarity adds random extra stats, so drops stay exciting.

| Slot | Main stat |
|---|---|
| **Hat** | Energy |
| **Body** | Health and Defense |
| **Gloves** | Damage |
| **Legs** | Move speed and dash cost |

| Rarity | Extra stats | Rough chance |
|---|---|---|
| Common | 0 | 60% |
| Uncommon | 1 | 25% |
| Rare | 2 | 11% |
| Epic | 3 | 3.5% |
| Legendary | 3 plus a special effect | 0.5%, bosses only |

- Each floor has its own themed set, visible on your R6 body. Bosses always drop gear, with a guaranteed Rare every 5 boss kills.
- **No dead drops:** salvage items for currency, or pay to re-roll one extra stat.
- The server makes every item and roll. The bag holds 60.
- Nothing is sold for Robux. If that ever changes, Roblox requires the odds to be shown.

## 5. Dying, retreating and "too weak"

Currency is called **Shards**. Shards and gear found in the tower are **carried** until you **bank** them.

| What happens | Carried Shards | Carried gear | The climb |
|---|---|---|---|
| **Clear a floor, go home** | 100% banked | Kept | Ends safely |
| **Clear a floor, climb on** | Stay at risk, +15% Shard bonus per floor | Stays at risk | Continues |
| **Recall** (hold G for 5 s, broken by damage) | 100% banked | Kept | Ends safely |
| **Die, lives left** | Lose half | Keep your best piece, lose the rest | Restart the floor; a boss heals fully if nobody is left fighting it |
| **Die on your last life** | Lose half, bank the rest | Keep your best piece | Back to the lobby, bonus lost |

- **3 lives per climb.** After any death you choose **Try again** or **Go home**.
- **Never lost:** banked Shards, equipped gear, levels, mastery, skills, unlocked floors.
- **New players are protected:** deaths cost nothing until you first clear Floor 1.
- **Leaving the game** mid-fight counts as a death. Leaving safely, or a server shutdown, banks everything.

**If you're too weak**
1. The gate shows your Power next to each floor's, in green, orange or red.
2. After two deaths on a floor, a panel lists what would help most: unspent points, an upgrade you can afford, or a floor to farm.
3. You can re-enter any unlocked floor. Enemies on floors you've cleared grow with you up to a limit, so farming stays worthwhile but you do outgrow them.
4. The city always gives a small, safe income that banks instantly, so nobody can get stuck.

## 6. Currency, mastery and pace

```
fight → Shards + mastery → buy or rank up → higher Power → next floor → better Shards and gear
```

- **Shards** buy skills, weapons, dashes and ranks 1–5. Up to 30% extra for long combos, unhurt kills and dodging at the last moment.
- **Mastery** has four tracks: **Fist, Katana, Bow, Movement** (levels 1–10). It grows from hits that land, not from swinging at air, and gives less against enemies far below you.
- **Mastery opens a skill, Shards buy it.** Max rank plus mastery 10 unlocks its evolved form.

| Track | Purchases (Shards / mastery needed) |
|---|---|
| **Run** | Run (free) → Swift Run (150) → **Blitz Run** (600 / 3) → speed ranks |
| **Dash** | Normal (free), Evade Step (300), Burst (900 / 3), Long (2,000 / 5), Instant Transmission (6,000 / 8) |
| **Fist** | Flurry Rush (250 / 2), Meteor Slam (900 / 4), ultimate Skybreaker (5,000 / 10) |
| **Katana** | Katana (800), Crescent Wave (700 / 2), Iaido Rush (1,200 / 4), Thousand Cuts (3,000 / 7), World Ender (10,000 / 10) |
| **Severing Slash** | Held left click: cuts single walls at mastery 3, one-floor buildings at 6, **whole buildings** at 10 for 8,000 |
| **Bow** | Bow (1,500, after Floor 1), Rapid Fire (1,000 / 3), Giant Arrow (2,200 / 5), ultimate Sunfall (7,000 / 10) |

| Target pace | |
|---|---|
| First purchase | about 3 minutes |
| Something new | every 5–8 minutes |
| First Floor 3 clear | about 75 minutes |
| Cutting a whole building with left click | about 3 hours, the feat you asked for |
| Everything maxed | 5–6 hours |

**Against grind:** three weapons share the same Shards, repeat clears still pay 40% of the first-time reward, and each floor offers one small rotating goal, such as "break 20 walls".

## 7. Phases

Each phase ends playable, with no console errors. At each **pause** you play it before I go on.

| Phase | What gets done |
|---|---|
| **1. Foundation** | Freeze hunt, bug fixes, `ActionState`, one checked path for all abilities, effect pools, saving |
| **2. Stats and energy** | Stats, Health and Energy bars, Ultimate charge, new HUD |
| **3. Feel and look** | Default run, directional Blitz, dash system, lighting, Settings and keybinds. **Pause** |
| **4. Progression** | Shards, shop, mastery, ranks, gear and inventory |
| **5. Weapons** | Fist, Katana and Bow with their skills |
| **6. Ultimates** | Cinematic system and all four ultimates. **Pause** |
| **7. Enemies** | New looks, sizes, attacks and AI, plus three bosses |
| **8. Tower loop** | Carry and bank, lives, Recall, death screen, "too weak" help |
| **9. Balance and final pass** | Pace simulation, performance on Low settings, full test. **Pause** |

---

# The rest of your list

**R6.** Every body is already built as R6 at each spawn. I'll add a check that rebuilds any body that isn't, and you set the game's avatar type to R6 (scripts can't change that setting).

**Lighting.** It looks flat because reflections and sky light are both set to 0, there is no sky object, and lighting is on the Soft style.
- Realistic lighting style, sky, tuned shadows, Bloom, ColorCorrection, SunRays outdoors, and a colour mood per floor. Short light flashes on big hits.
- **High / Medium / Low** quality. Low turns off extra effects and shadows and cuts particles.

**Movement.** Default speed goes from 16 to 22 with a new fluid run. For Blitz Run:
- **Animation:** hips turn towards the direction you move while the chest keeps facing your aim. Backwards gets its own backpedal.
- **Speed lines, wind, dust and camera lean** follow your real direction on screen: streaming sideways when strafing, inward when moving back.

**Dashes.** Forward, back, left and right each get their own R6 animation, with a trail and afterimages.

| Dash | Energy | Distance | Cooldown | Special |
|---|---|---|---|---|
| **Normal** | 12 | 14 studs | 0.8 s | Cheapest and quickest |
| **Evade Step** | 16 | 17 | 1.0 s | Longest dodge window, cancels attack recovery |
| **Burst** | 24 | 28 | 1.8 s | Knocks small enemies aside |
| **Long** | 36 | 50 | 3.5 s | Crosses a street |
| **Instant Transmission** | 50 | up to 65 | 7 s | Vanish and reappear |

Instant Transmission sweeps a body-sized shape along the path and checks there is room at the end. The server repeats the check and stops it at walls, Seals and floor edges.

**Ultimates.** Shot lists for the caster only; other players see the effect in the world.

| Ultimate | Camera |
|---|---|
| **Thousand Cuts** | Close-up on the sheathed blade → orbit while cuts hang in the air → behind your back as the blade slides home → wide shot as everything bursts |
| **World Ender** | Low angle looking up → crane up with the growing blade → whip round on the swing → wide shot of the skyline sliding apart |
| **Skybreaker** (Fist) | Follow the leap → freeze at the top → dive with you → wide shot of the crater |
| **Sunfall** (Bow) | Over the drawn bow → chase the arrow → cut wide for the fireball |

- Includes FOV shifts, shake on impact, impact frames, vignette and a smooth return.
- The camera stays out of walls and is **always** handed back after the end, skip, death, respawn or an error.
- **Cutscenes off:** same damage and timing, but your camera never moves and there are no heavy flashes.
- At most one full-screen flash every 1.5 s, and Roblox's Reduced Motion setting is respected.

**Settings.** Saved with your progress.
- **Toggles and sliders:** cutscenes, flashes, quality, camera shake, SFX, music, hold or toggle run.
- **Keybinds:** all actions on keyboard and gamepad. A clash offers to swap keys, one button resets everything, and HUD labels update at once. Menus block combat keys.
- **Music:** there is none yet, so I'll pick free Creator Store tracks for the city, floors and bosses.

**Weapons.** Skills on E and R, ultimate on T.

| Weapon | Left click | Hold | E / R |
|---|---|---|---|
| **Fist** | 4-hit combo | Heavy wall-breaker | Flurry Rush / Meteor Slam |
| **Katana** | 3-hit combo with trails | Severing Slash | Crescent Wave / Iaido Rush |
| **Bow** | Quick shot | Charged shot | Rapid Fire / Giant Arrow |

**Bow shots hit instantly,** with a fast visible arrow. The crosshair tightens as you draw, flashes at full charge, and shows hit, crit and kill markers. The server checks draw time, line of sight and target position. Sunfall is the fiery nuke you asked for earlier.

**Enemies.** Still R6 and knocked out rather than sliced, but darker: hoods, skull masks, glowing eyes, long coats, real weapons and hunched stances.

| Enemy | Size | From | Behaviour |
|---|---|---|---|
| **Skulker** | 0.8 | Floor 1 | Twin blades, circles behind you, dash attack |
| **Cutthroat** | 1.0 | Floor 1 | Knife combos, sidesteps |
| **Crossbowman** | 1.0 | Floor 2 | Keeps its distance, aimed shot with a warning line |
| **Butcher** | 1.45 | Floor 2 | Cleaver, heavy ground slam |
| **Enforcer** | 1.5 | Floor 3 | Shield broken by heavy hits or the katana, charge |
| **Shade** | 1.0 | Floor 3 | Fades out, reappears behind you after a sound cue |
| **3 bosses** | 1.7–2.1 | each floor | Two phases, own weapon and own moves |

Every attack has a pose, a sound and an exact ground marker. At most 3 enemies attack one player at once.

---

# Architecture

| Area | Files in `src/` |
|---|---|
| **New shared data** | `Stats`, `Skills`, `Dashes`, `Gear`, `Mastery`, `Economy` |
| **New server** | `Profile`, `Abilities`, `Vitals` (health, energy, charge), `Guard` (rate and movement checks), `Hits`, `Wallet`, `Inventory`, `Climb`, `Broadcast`, `MobBrain`, `MobPool` |
| **New client** | `ActionState`, `Abilities`, `Dash`, `Bow`, `Cinematics`, `Pool`, `Quality`, `Settings`, `Keybinds`, `Music`, `menus/*`, `hud/*` |
| **Changed** | `Combat` (becomes thin), `Characters`, `Progression`, `Mobs`, `MobBodies`, `Tower`, `Ultimates`, `Run`, `View`, `WorldFx`, `Sfx`, `Mood`, `Input`, `Levels`, `Weapons`, `MobTypes`, `R6Animator`, `R6Poses` |
| **Replaced** | `Dodge`, `Hud`, `Nameplates` |
| **Reused as is** | `Cutter`, `Slicer`, `Collapse`, `CutPlane`, `BuildingStyles`, `Toughness`, `CameraFx`, `ImpactFrames`, `Sword` (only small hooks) |

**Every ability takes one path:** key press → client plays it at once → server checks alive, owned, equipped, energy, cooldown, aim → does the damage, or replies "refused" and the client undoes it.

**Who decides what**

| Server | Client |
|---|---|
| Shards, XP, gear rolls, purchases, damage, energy, cooldowns, floor access, blink destination | Movement, camera, animation, effects, menus |

**Movement checks.** The server compares each player's movement with their allowed speed, dashes and knockback, and moves them back if it's impossible. Roblox's newer Server Authority mode is stronger against speed hacks, but it would mean rewriting all movement and building physics around it, and you asked for client-side movement. I recommend leaving it for a later project.

**Saving**
- One record per player (`User_<id>`), locked to one server at a time, with retries, autosave every 3 minutes, and saves on leaving and shutdown.
- **If loading fails,** you can still play, a message says progress won't save, and your old save is never overwritten.
- No saved progress exists today, so there is nothing to convert.

---

# Testing

Run in Studio after every phase:

- **Unit tests** for stats, prices, mastery, gear rolls, banking and saving, using a stand-in data store. Includes failed loads, two servers at once and leaving mid-save.
- **Bugs:** every audit item is tested before and after. Dying, resetting and leaving are tried mid-dash, mid-charge, mid-slam, mid-ultimate and mid-Recall.
- **Animation:** screenshots of the run and all five dashes in four directions, in both views, and of every ultimate with cutscenes on and off.
- **Cheating:** fake prices, unowned skills, too-fast attacks, blinks through walls, speed and teleport hacks must all be refused.
- **Tower:** every row of the death and Recall table, plus a full climb at the level a real player would have.
- **Performance:** 25 enemies, collapsing buildings and an ultimate together. Goal: 60 fps on High on this PC with no frame over 33 ms. Memory and object counts must return to normal after 10 minutes of fighting.
- **Cutting:** the 72-cut test again.

**I can't test here:** real phones, several real players, and saving on a published game. I can use Studio's device and network simulators for part of this.

# What I'll need from you

None of this blocks Phase 1. I'll give click-by-click steps when each is due.
1. **Set the avatar type to R6** in the game's avatar settings (Phase 3).
2. **Switch chat to the new version.** The place still uses Roblox's old chat, and scripts can't change that (Phase 3).
3. **Publish the game privately and allow Studio to use saving,** if you want progress to survive pressing Stop (any time after Phase 1).

**Not included:** new floors, Robux items, uploading assets, publishing, or a git repository.
