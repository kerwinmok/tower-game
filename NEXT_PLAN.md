# Next plan: ultimates, gear, stat tree, speed

Written on 24 December 2026. This comes **before Phase 5** of [PLAN.md](PLAN.md). It answers the last request in [REQUESTS.md](REQUESTS.md). **Steps A and B are built; C and D are not.** Since then the user made the open city the main game: see "The open city" in [HANDOFF.md](HANDOFF.md). Players are on R15 bodies now, so where this plan says R6, the poses still are and the bodies are not. The code notes were written before any of it, from reading the source.

| Step | What you get | Needs from you |
|---|---|---|
| **A. Ultimates** | Anime camera shots, and a character who really moves | Play it, say what feels wrong |
| **B. Gear and katana** | Our own 3D models instead of blocks | Install Blender, import files |
| **C. Stat tree** | 55 nodes to choose from instead of +1 buttons | Nothing |
| **D. Speed** | Fixes for the wasteful code listed below | Nothing |

Do them in this order. A comes first because it needs no downloads. Pause after A and after B so the user can play.

## Decided

- **Our own gear models may be uploaded to the user's Roblox account** (24 December 2026). This covers the models made in step B only. Publishing the game, spending Robux and uploading anything else still need a yes first.
- The Lantern samurai set is made first, as the test of the whole process, unless the user picks another.

## Setup at home

1. Follow the setup in [HANDOFF.md](HANDOFF.md) (Git, Studio, Rojo 7.8.1).
2. To change the gear models, get Blender 5.3.1 from blender.org.
3. Open the repo folder and say: **"Read HANDOFF.md and NEXT_PLAN.md, then do step C."**

---

# Step A. Ultimates that look like anime

**Built on 24 December 2026.** Waiting for the user to play it and say what feels wrong. HANDOFF.md says how it works and what was tested. One item is left for Phase 5: the full spin on the katana's third hit, because there is no katana combo yet.

## Why they are boring now

- `client/Ultimate.luau` has no camera shots. It switches to third person, then only shakes, kicks and zooms.
- In `R6Poses.ThousandCuts` the legs hold one stance while the arm flips between two sides 12 times. That is the arm waving.
- `WorldEnder` is five poses on one spot. The body never leaves the ground.
- Both last under 3 seconds, so there is no build-up, no pause and no aftermath.

## The fix has three parts

### 1. `client/Cinema.luau`: a camera director

- A shot is data: `{ from, to, start, finish, fovStart, fovEnd, ease, roll, lookAt, cut }`. Positions are relative to the caster's facing at the start, or to the target area.
- Put it inside `CameraFx.apply`, straight after `clean = camera.CFrame`: use the shot's CFrame instead of `clean` for the picture, then add shake as now. `CameraFx.restore` already puts `clean` back before Roblox's camera runs, so aim and the return to normal keep working. **Do not** set `CameraType` to Scriptable.
- FOV: while a shot plays, its FOV replaces the base one. The clamp of 40 to 118 has to go down to about 20 for close-ups.
- Ray from the subject to the camera against `Workspace.Map`; pull the camera in if a wall is between them.
- Ease the weight back to 0 over 0.35 s at the end.
- Stop from `ActionState`'s `onStop`, so death, respawn, skipping and errors always hand the camera back.
- `View.steer` turns the body with the mouse every frame in third person. It must do nothing while a shot plays.
- Add black bars top and bottom, and hide the HUD during shots.
- **Skip:** hold the ultimate key to go back to the normal camera. Damage and timing do not change.

### 2. `client/Actor.luau`: a stunt double

Moving the real body through walls or into the air can fight the physics and the server's movement check. So:

- Clone the character locally (set `Archivable` first), anchor its root, remove scripts, and run it with `R6Animator.new(clone)`.
- Hide the real body with `LocalTransparencyModifier`, set every frame, and switch off its particles. Cache the part list once.
- The double can fly, vanish and reappear. The real body never moves.
- The clone copies the katana parts too. Delete those and give it its own `Sword`, or its trail will not work.
- Everyone nearby sees the double. Only the caster gets the camera.
- **Cutscenes off, in first person:** no double, normal arms only.
- Always destroy it in `onStop`. For other players' ultimates, also destroy it on a timer and when they leave.

### 3. Better poses

- Every big move gets four beats: **wind-up, held pause, very fast strike, long follow-through.** The pause is what makes it look like anime.
- Let a pose choose its easing: `snap`, `hold` or `settle`. Now everything blends at one even speed.
- Use the whole body: deep crouches, crossed legs, torso turns past 90 degrees, full spins (`spin` already exists for Evade Step).
- Add `travel` to an action, which moves the whole double along a path.
- Freeze the double and its effects for 0.1 to 0.2 s on impact.
- Extend `Glow.ghost` to take a position and pose, so shadow clones can appear anywhere. The pool holds 8; raise it to about 14.

## Shot list: Thousand Cuts (2.9 s now, 4.5 s after)

| Time | Character | Camera and screen |
|---|---|---|
| 0.0 to 0.5 | Drops into a deep sheathed-sword crouch, hand on the hilt | Very low, close to the hilt, slow push in, FOV 35 |
| 0.5 to 0.9 | Completely still. Wind stops, colour drains | Cut to the eyes, FOV 22. One glint |
| 0.9 | Vanishes, leaving one afterimage | Hard cut to high above the area |
| 1.0 to 2.8 | 16 cuts. A glowing shadow clone flashes at a new spot in a new pose for each one | Fast orbit, with 3 hard cuts to clones close up. Slash lines stay in the air |
| 2.9 | Reappears where they started, **back to the target** | Low, in front of them, target behind |
| 3.0 to 3.5 | Slides the sword home slowly | Close-up on the hilt. No music |
| 3.6 | *Click.* | Impact frame, then everything behind bursts at once |
| 3.6 to 4.5 | Stands still, cape blowing | Wide shot, slow pull back, smooth return |

`Config.ThousandCuts`: StartAt 1.0, Cuts 16, Interval 0.11, BurstAt 3.6, Duration 4.5. `SheatheAt` is not used anywhere; use it for the sheathing or delete it.

## Shot list: World Ender (2.7 s now, 4.6 s after)

| Time | Character | Camera and screen |
|---|---|---|
| 0.0 to 0.8 | Kneels, sword planted, light streams in, ground cracks | Ground level, looking up, slow roll |
| 0.8 to 1.3 | Leaps straight up (up to 22 studs, less under a ceiling) | Tilts up to follow from below |
| 1.3 to 2.2 | Hangs in the air, sword raised, blade grows into the sky | Circles behind and pulls back to show the full blade and the city |
| 2.2 to 2.6 | Frozen at the top | Close-up on the face, FOV 25. Silence |
| 2.6 | Full body spin into the swing, dives with it | Whips round to the side, FOV jumps to 100 |
| 2.75 | Lands in a deep lunge | Impact frame, sky splits |
| 2.8 to 3.4 | Holds the lunge. Nothing falls yet | Far in front, looking back at them and the skyline |
| 3.4 to 4.6 | Rises slowly, back to camera | Tops slide off behind them. Return |

`Config.WorldEnder`: SwingAt 2.6, ImpactAt 2.75, ReleaseAt 3.4, Duration 4.6.

**Timing is shared.** The server reads these same numbers in `server/Ultimates.luau` for damage, cuts and immunity, and `Combat.luau` for how long the player is busy. Change them only in `Config`. `WorldFx.thousandCuts` and `worldEnder` also follow them; make the giant blade follow the double's hand instead of `root.Position`. World Ender's growth numbers (0.45, 0.95) and the pose times are written by hand, so change those too.

## Small touches for normal attacks

- **Katana:** a full spin on the third hit, once Phase 5 adds the combo (it is one slash today). **Uppercut:** both feet leave the ground.
- **Heavy punch at full charge:** 0.15 s side-on camera nudge, using Cinema at low weight.
- **Boss knock-out:** one 1.2 s slow camera orbit.
- **Slam:** camera drops below the player at the top, then dives with them.

## Safety and done

- At most one full flash every 1.5 s (`ImpactFrames` already does this), and respect Reduced Motion.
- Test each ultimate: cutscenes on and off, first and third person, back against a wall, under a tower ceiling, dying or resetting halfway, menu key halfway, refused by the server.
- Take a screenshot of every shot and look at it before showing the user.

---

# Step B. Gear 100x cooler

**Built.** The models are all our own, so none of the free packs below were needed. Studio's importer saves mesh ids, so `shared/GearMeshes.luau` holds those instead of an `.rbxm` file. See "What step B added" in [HANDOFF.md](HANDOFF.md).

## Why it looks blocky

`server/Outfit.luau` builds each item from 2 to 10 plain blocks. Blocks alone won't get to the look we want, so we make real models.

## Free assets

| Source | Use | License |
|---|---|---|
| **KayKit Adventurers** (github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0) | Helmets, capes, armor shapes, swords, daggers, crossbows, quiver | CC0, checked in the pack's own license file |
| **KayKit Skeletons** (KayKit-Character-Pack-Skeletons-1.0) | Hood, cloak, skull and helmet. Also good for the Phase 7 enemies | CC0, checked |
| **Quaternius** (Medieval Weapons, Fantasy Props MegaKit) | More weapons and props | Listed as CC0; check each page before use |

- CC0 means we may change and use them freely, with no credit needed. **Check the license of every file before it goes in,** and list it in `assets/SOURCES.md`.
- **Never use** models from other games or anime, or random Toolbox models. Take the *feeling* of anime, not anyone's designs.
- KayKit is cute and chunky. Use it for proportions and base shapes, then make our own sharper versions.
- I found no samurai set that I could confirm as CC0, so Lantern is modelled from scratch.

## How we make them

1. `assets/blender/*.py` builds each piece with a script, so anything can be changed and rebuilt: `blender --background --python assets/blender/lantern.py`.
2. Each piece is modelled around an R6 limb (arm and leg 1x2x1, torso 2x2x1). **First test one cube** to get the scale and direction right.
3. Bevel edges, taper shapes, add real curves. Aim for 300 to 1,500 triangles a piece. Roblox's limit is 20,000 for each mesh.
4. Split each piece into at most three meshes: **main** (set colour), **trim** (metal), **glow** (Neon). Then colours still come from `Gear.SETS`, with no textures.
5. Render each piece from the front, side and back, and look at it before importing.
6. The user imports with Studio's **File > Import**. Save the results as `assets/GearMeshes.rbxm` and map it in `default.project.json`, so it stays in the repo.
7. `Outfit.luau` clones the meshes and welds them on, as `Attach.luau` does for parts. No collisions, no queries, massless.

A script can't set a MeshPart's mesh later, so the imported pieces must be kept as templates to clone. Building meshes in code (`EditableMesh`) was considered and rejected: it is off by default in published games and has a tight memory limit on players' devices.

## The three sets

Names stay tied to the floors. Set numbers do not change, so saves keep working.

| Slot | Alley: **street reaper** (purple) | Lantern: **demon shogun** (red, gold) | Railbreaker: **runaway mech** (steel, teal) |
|---|---|---|---|
| **Hat** | Deep pointed hood, face in shadow, two glowing eyes, half demon mask | Samurai helmet, huge gold crescent horns, snarling mask, flared neck guard | Angular helm, V-shaped visor that glows, swept-back fins |
| **Body** | Torn long coat, crossed straps, scarf with two long tails | Layered plates, big shoulder guards, rope belt, short cape | Chest plate with a spinning turbine core, shoulder exhausts |
| **Gloves** | Wrapped hands with three curved claws | Plated bracers with a flame guard over the fist | Oversized gauntlets with pistons that punch forward on hits |
| **Legs** | Strapped boots, daggers on the thigh, blade heels | Split skirt armor, shin plates, gold toes | Heavy greaves, heel boosters that fire on dashes |

**Wearing all four pieces** adds a set effect you can see: Alley leaves smoke, Lantern has embers, Railbreaker has small electric arcs. Looks only, no stats.

## Rarity should show

| Rarity | Look |
|---|---|
| Common | Worn, dull, no glow |
| Uncommon | Clean metal trim |
| Rare | Glowing lines |
| Epic | Glow pulses, a few particles |
| Legendary | One extra model: floating horn halo, burning cape edge, orbiting shards, or heel wings |

## Moving parts: `client/GearFx.luau`

- Capes, scarves and coat tails: 4 to 6 linked pieces that swing with speed, turning and dashes. One update for all bodies, skipped beyond 90 studs and on Low.
- Turbine, pistons and boosters react to hits and dashes.

## Katana

`client/Sword.luau` is four straight blocks. New model: curved blade with a wave-shaped edge line, wrapped handle, detailed guard, and a **sheath on the hip**, which the Thousand Cuts scene needs. The shop ranks can change its look: plain steel, glowing edge, black blade with an aura when evolved.

## Show it off

- **First-person arms:** `View.luau` shows gloves as one plain cuff. Use the real glove model, slimmed to the arm.
- **Gear menu:** a 3D preview of your character that you can turn, and small 3D icons in place of words like "Gloves". Make icons only for visible cells.
- **Drops:** a coloured beam of light by rarity, and a short reveal for Legendary.

## Fallback, only if importing fails

Wedges, cylinders and stretched balls instead of plain blocks, 15 to 25 parts a piece. Better than now, clearly worse than models, and slower.

---

# Step C. Stat tree

Replaces the +1 and +5 buttons on the Stats page. The five stats and the formula in `Stats.compute` stay.

- **2 Stars a level.** 38 at level 20. The whole tree costs 85, so you own a little under half and builds really differ.
- Free reset in the city, as now.
- 55 nodes: a wheel with five branches, joined by five bridges.

```
          a1 - a2 - [Perk A]
s1 - s2 <                    > m - {{Keystone}}
          b1 - b2 - [Perk B]
```

| Node | Cost | Gives |
|---|---|---|
| Small (7 in each branch) | 1 | +3 in that branch's stat |
| Perk (2 in each branch) | 2 | A clear bonus |
| Keystone (1 in each branch) | 4 | Changes how you play |
| Bridge (5, between branches) | 2 | Mixes two stats. Needs `b2` of one branch and `a2` of the next |

`m` needs either perk, so there are two ways to each keystone. The cheapest route to a keystone costs 11 Stars, so level 7.

| Branch | Perk A | Perk B | Keystone | Bridge to the next |
|---|---|---|---|---|
| **Vitality** | Thick Skin: +12 defense | Big Heart: +10% health | **Undying:** survive a deadly hit once every 2 min | **Juggernaut:** +6 defense, +6% fist damage |
| **Strength** | Wrecker: +15% building damage | Iron Fists: +10% fist damage | **Executioner:** +40% damage below 30% health, but -5% speed | **Whirlwind:** +5% fist and katana damage |
| **Agility** | Light Feet: -12% dash cost | Quick Draw: +10% katana damage | **Slipstream:** dodging gives the dash's energy back | **Hunter:** +3% crit chance, +2% speed |
| **Focus** | Keen Eye: +5% crit chance | Deep Cuts: +25% crit damage | **Glass Blade:** +60% crit damage, but -15% health | **Clear Mind:** -4% cooldowns, +10% crit damage |
| **Spirit** | Overflow: +25 energy | Storm Charge: +15% ultimate charge | **Soul Harvest:** knock-outs give 10 energy | **Second Skin:** +15 energy, +4% health |

Numbers are a first guess. Tune them with the pace simulation in Phase 9.

## How to build it

- New `shared/Tree.luau`: nodes with position, cost, links and bonuses, plus `canBuy`, `spent`, and `resolve(nodes)`, which returns stat points and bonuses.
- Bonuses use the names in `Gear.SUBS` and `MAIN`, so they can be added to `Gear.sum` and passed to `Stats.compute`. Negative bonuses work already. Existing caps still apply.
- Four keystones match the legendary effects. `Progression.special(player, slot)` is the one place that decides these: return true for the node as well. They don't stack with the legendary item. Test that Undying and Second Wind share one timer.
- Executioner's name is used twice then (gloves and keystone), which is fine because it is the same effect.
- **Save:** add `tree = {}` to the template in `Profile.luau`. Old `points` are ignored, and those players get all their Stars to spend.
- **Places that use points today:** `Progression` (compute, become, spendPoints, resetPoints, `SHARED`), `Requests.spend`, `Data`, `Hud` (points left), `StatsPage`, `GearPage.powerChange`, `Profile`. Give the test players in `TestStages` a sensible tree.
- The server checks level, cost, links and ownership. The client only asks.
- **Page:** the area is about 720 x 568, so the tree scrolls and zooms, starting centred. Lines light up as they are bought. The side panel shows the change **before** buying ("Fist damage 118% > 128%"). Works with mouse, touch and gamepad.
- **Tests:** can't overspend, can't skip links, unknown ids refused, reset only in the city, old save loads, every node reachable, tree cost is 85.

---

# Step D. Speed

**Measure first** with the MicroProfiler: 25 enemies, a collapse and an ultimate. Write the numbers down, change one thing, measure again. These were found by reading the code, so how much each one saves is unknown.

| Found | Where | Fix | Order |
|---|---|---|---|
| A fading enemy lists all its parts again **every frame** | `Bodies.setFade` | List once, then reuse | 1 |
| Instant Transmission does the same while hiding you | `Dash.hide` | Same | 1 |
| Every animated body makes dozens of small tables a frame, which causes clean-up pauses | `R6Animator:movement`, `applyAction` | Reuse one set of tables for each body | 2 |
| Springs run in 1/120 s steps for every body | `R6Animator:step` | One larger step for far bodies | 3 |
| Gear made of many separate parts | `Outfit` | Step B: up to 3 meshes a piece, shared by everyone | with B |
| Fading rubble starts one tween per part | `WorldFx.fade` | One `Frames.run` for the group | 3 |
| Wall cracks are created and deleted each time | `WorldFx.crack` | Use a `Pool`, like the other effects | 3 |
| Rubble stays physical for up to 25 s | `Collapse` | Anchor pieces that have been still for 2 s. Release them if hit, or if what holds them up goes | 4, risky |
| Effects that don't matter use the reliable channel | `Broadcast` | Send dust, sparks and hurt numbers through an `UnreliableRemoteEvent`. Check its size limit first | 4 |
| Far buildings are drawn in full | `BuildingStyles`, `City` | Simple far version. Only if measuring shows it matters | 5 |

Also look for the unexplained 0.2 s freeze near the start of play. First guess to test: effect pools and sounds being created on first use. If so, warm them up while loading.

**Goal, as before:** 60 fps on High with no frame over 33 ms, and memory back to normal after 10 minutes.

---

# More ideas, not planned yet

Ask the user before building any of these.

- **Awakening:** at full ultimate charge, hold a key for 10 s of aura, faster hits and a new hair or eye glow, instead of using the ultimate.
- **Style rank** on screen (D up to SSS) from combos and dodges. The server already tracks style in `Style.luau`.
- **Perfect dodge:** half a second of slow-looking enemies and a free counter hit.
- **Finishers:** a short camera move on a stunned boss.
- **Skill mutations:** at mastery 10, choose one of two evolved forms.
- **Gear appearance slot:** wear one item's look with another's stats.
- **Boss entrances:** 3 s intro shot with a name card, skippable. Uses Cinema.
- **Photo mode:** free camera with the HUD hidden.
- **Daily city contract:** "drop 5 buildings in 3 minutes".

# After this

Continue with Phase 5 (weapons) in `PLAN.md`. Phase 6 is then mostly done: only Skybreaker and Sunfall are left, and both use Cinema and Actor.
