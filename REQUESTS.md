# What was asked for

The requests this game is built from, in the user's own words. [PLAN.md](PLAN.md) is the approved answer to the overhaul request, [NEXT_PLAN.md](NEXT_PLAN.md) answers the latest one, and [HANDOFF.md](HANDOFF.md) says where the work stands.

## Earlier requests

- "make a Firstp erson game creative destruction game with accurate ish physics. so i want you to make 2 abilities, animation and cool player run with effects, then another ability that slashes (it will cut buildings in half) and have impact frames. you decide on the range but the ability should just cut a building in half and it will fall. buildins dont need to be that tall cuz simulating physics will be taxing."
- "use r6 character animations and just make it look fluid. i want to make this game like a system where you start off a noob able to brreak buildings with fist (like a wall after a couple punches) then u work ur way up to salshing buildings and stuff like that."
- "street gangs and monsters. i like that. so its like a dungeon game where its a lobby and city and u are have to climb this tower of god with crazy mobs and its huge such that we can fit a map inside the tower."
- "3 hours or more. cutting buildings in half with lmb is a feat of strength let them grind for it. add weapons like a bow when u draw it back basiallt makes a firey nuke, maybe variations of fists, quick fists to attack, large heavy ones, then like go on"
- "also add like ultimate abilities with animations, minimum 45 sec for the ultimates liike a world ending slash or like a ult that has a bunch of slashes in an area"
- Choices made when asked: katana; first person with V to switch; a tower boss, then rebirth.

## The overhaul request

I want to do a major polish, optimization, and systems overhaul of my Roblox game.

### Scope & Guardrails
- **Do not create new levels.** Focus purely on polishing **Levels 1–3** (or whatever levels already exist in the project).
- Keep progression, stats, and combat server-authoritative where appropriate (anti-exploit sanity checks on currency, damage, cooldowns, energy, and teleports) while keeping movement, camera, VFX, and animations responsive on the client.

### 1. Visuals, Shaders & R6 Rig Enforcement
- **Force R6:** Enforce **R6** characters for all players (in rig configuration and on character spawn) so all animations, hitboxes, and equipment align cleanly.
- **Lighting & "Shaders" Polish:** The game currently has flat lighting with no post-processing. Upgrade `Lighting` settings (appropriate lighting technology, shadows, ambient/specular balance, sky/atmosphere) and add tasteful post-processing (`Atmosphere`, `BloomEffect`, `ColorCorrectionEffect`, `SunRaysEffect`, subtle combat lighting/VFX glow) without hurting performance or readability.

### 2. Movement & Blitz Run Overhaul
- **Better Base Run (Unlocked by Default):** Players should **not** have to unlock a running animation. Give everyone a polished, fluid default R6 running animation from the start.
- **Upgradeable Blitz Run:** Instead of gating basic running, let players upgrade their run into **Blitz Run** through the currency/mastery system.
- **Fix Directional Blitz Run:** Fix Blitz Run animations and speed lines ("fast lines") when moving **side-to-side (strafing)** and **backwards**—ensure character lean/animation blending and wind/speed-line VFX match the actual movement direction cleanly instead of breaking or pointing the wrong way.

### 3. Ultimate Animations & Cinematics
- Overhaul ultimate animations to feel cinematic and high-impact:
  - Add **dynamic scripted camera angles** (dramatic framing, zoom/orbit, FOV shift, camera shake on hit, smooth return to player camera).
  - Add **screen impact effects** (brief screen flashes, impact frames, vignette/speed-line overlays, or dramatic activation visuals).
  - Must respect the Settings toggle to disable cutscenes (gracefully falling back to an in-place effect without hijacking the camera).

### 4. Settings Menu
- Add a clean, saved Settings menu that supports:
  - **Toggle Cutscenes** (disable/enable ult camera cutscenes and heavy screen flashes).
  - **Custom Keybinds** (rebindable controls for skills, dash, weapons, ult, sprint/blitz, with conflict handling, reset-to-defaults, and live HUD label updates).
  - **Visuals / Performance / QoL Toggles** (e.g., shaders/post-processing quality or Low-FX mode, camera shake, SFX/music volume).

### 5. Progression: Currency, Skill Shop & Mastery System
- Replace pure level-based skill unlocks with a **Currency + Mastery** system:
  - **Currency:** Earned from enemies, clears, and combat performance in Levels 1–3; spent to purchase new skills, weapons, dashes, and upgrades.
  - **Skill Upgrades & Mastery:** Skills can be leveled up and maxed out (via mastery XP from usage and/or currency). Upgrading improves performance, and hitting mastery milestones or maxing out a skill unlocks evolved variants or higher-tier abilities (e.g., upgrading base Run into Blitz Run, upgrading base Dash into advanced dashes).

### 6. Health, Energy, Stat System & Equipment
- **Health & Energy System:** Add a proper Health system and Energy/Resource system (governing dashes, skills, and abilities) with clean HUD bars and regeneration rules.
- **Stat System:** Build a structured stat system that scales combat, survivability, mobility, and resource management.
- **Equipment (4 Slots):** Add equippable gear for **Hat**, **Body**, **Gloves**, and **Legs**. Items should provide stats (either distinct fixed item stats or randomized rolls/rarities) with an inventory/equip UI and live stat recalculation.

### 7. Dashing Overhaul & Learnable Dashes
- **Redo Dash Animations + Directional Variants:** The current dash animation looks bad—rebuild it with crisp R6 motion, trails/afterimages, and distinct animations for **forward**, **left**, **right**, and **backward** dashes.
- **Learnable / Upgradeable Dash Lineup:** Create multiple dashes unlocked/upgraded through currency & mastery, balanced around **energy cost**, **distance**, and **cooldown**:
  - **Normal Dash:** Starter dash—cheapest energy cost, shortest distance, shortest cooldown.
  - **Mid-Tier Dashes / Upgrades:** Stepping-stone dash options in between (e.g., quick recovery / evasive dash, or mid-range burst dash).
  - **Long Dash:** Significantly farther distance, longer cooldown, higher energy cost.
  - **Instant Transmission:** Teleport/blink dash with vanish/reappear VFX/SFX, high energy cost, longer cooldown, and raycast collision checks so players cannot clip into walls or out of the map.

### 8. Weapons & Weapon Skills
Add and polish three distinct weapon styles (with M1 combos, R6 animations, VFX/SFX, and purchasable/masterable skills):
1. **Fist:** Fast close-quarters combos and heavy finishers.
2. **Katana:** Clean slash arcs, weapon trails, and crisp melee skills.
3. **Bow:**
   - Custom, responsive **crosshair** (with draw/charge state and hitmarker feedback).
   - Snappy shooting mechanic with **very fast / near-instant projectile speed** (or hitscan—minimal travel delay).
   - Dedicated bow skills including **Rapid Fire** (fast arrow barrage) and a **Giant Arrow** (high-impact charged mega-arrow).

### 9. Enemy Overhaul (Levels 1–3 Only)
- Upgrade enemies so they aren't just plain, goofy gang NPCs:
  - Either introduce scarier enemy archetypes or heavily redesign the gang enemies so they look genuinely **menacing and polished** (stronger R6 silhouettes, outfits/accessories, intimidating idle/combat poses, subtle auras/lighting accents).
  - Add **size variety** (smaller agile enemies, standard fighters, towering heavy bruisers/mini-bosses with scaled rigs and hitboxes).
  - Add **distinct enemy skills and AI behaviors** (different weapons, dashes, ranged attacks, heavy telegraphed slams) with clear visual/audio telegraphs.

### 10. Tower Failure Loop: Punishment & Recall System
- Design a complete loop for **dying, retreating, and hitting a power wall while climbing the tower**:
  - **Recall / Retreat System:** Give players a way to recall/extract back to a safe floor/hub (or replay earlier floors) so if they are too weak for the next floor, they aren't trapped—they can farm currency, train mastery, buy skills, equip gear, and climb back stronger.
  - **Death / Failure Punishment:** Add meaningful stakes on defeat (e.g., losing a portion of unbanked run currency, dropping floor progress / resetting the current climb, or a risk-reward extract mechanic) without soft-locking players or making early progression miserable.

### 11. Performance Optimization & Bug Audit
- **Game Optimization (No Lag):**
  - Profile and eliminate lag sources across both client and server: clean up/pool VFX and particles, avoid expensive per-frame `RunService` loops or excessive `Instance.new` calls, disconnect unused event connections on respawn/death/despawn, optimize enemy AI/pathfinding tick rates, set proper network ownership / collision groups, and ensure shaders/lighting stay smooth (with a Low-FX option in Settings).
- **Bug Audit & Fixes:**
  - Audit existing scripts and combat/progression state machines for bugs, race conditions, memory leaks, and edge cases (e.g., dying mid-ult or mid-dash, stuck camera/walkspeed after cutscenes, double-firing remotes, broken hitboxes, DataStore save/load failures, character reset issues) and fix them as part of the overhaul.

## The latest request (24 December 2026)

- "continue to brainstorm optimizations for the game, ideas, i want a stat tree and stuff its ok if its on the public repo just continue. Actually i want you to find free assets and make your own copy of them. the current assest we hae are too simple boring and blocky. I w ant t some cool gear, please 100x cooler than what we have. And brainstorm a way to fix the animations, the ult animatinos and stuff are retty boring for the character, they just wave thier arm around. I told u iwanted like a different camera angle and stuff like thatlike a cool anime"
- "continue brainstorming then create a plan for when io get home and ill clone repo and let u implement it on my local computer!"
