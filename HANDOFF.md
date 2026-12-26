# The Spire: handoff notes

Written on 24 December 2026, at the end of Phase 4, and last updated on 25 December after the open city was built. The approved plan is in [PLAN.md](PLAN.md): read it before starting any phase. It holds the audit, stats, prices, death rules, dash and ultimate details, enemy list and testing rules. [REQUESTS.md](REQUESTS.md) has the original instructions word for word.

**Next step: [NEXT_PLAN.md](NEXT_PLAN.md).** It covers anime-style ultimates, new gear models, a stat tree and speed fixes, and comes before Phase 5. Steps A (the ultimates) and B (the gear) are built, and so are the elements, the combat flow, the rings and the sci-fi knights rework the user asked for after them. **Read "The sci-fi knights rework" and "The open city" below first: they replaced much of what the older sections describe.** The user plays them and says what feels wrong; then step C, the stat tree. Phases 5 and 6 follow, then a pause so the user can play.

## What this is

A Roblox game: first person (V switches to third), R6 characters, and a big city you can smash. You level up out there against gangs, bosses and other players. The Spire, a tower with four floors, is the bonus: fight through a floor, break its Seal, and beat its boss.

- `src/` is the real source: 207 scripts. Rojo puts them into Studio.
- `Destruction.rbxl` is the place. It holds the same scripts plus the settings Rojo can't sync (see "Things that live only in the place file").
- `default.project.json` maps `src/` to the place.

## Where the work stands

| Phase | State |
|---|---|
| 1. Foundation: bug fixes, one checked path for abilities, effect pools, saving | Done |
| 2. Stats, energy, ultimates, HUD | Done. Ultimates have a plain cooldown since 25 December |
| 3. Default run, directional Blitz Run, five dashes, lighting, Settings, keybinds | Done |
| 4. Shards, shop, mastery, ranks, gear, inventory | **Done.** Checks still open are listed below |
| 5. Weapons: Fist, Katana and Bow with their skills | Not started |
| 6. Ultimates: cinematic cameras, Skybreaker and Sunfall. **Pause for the user** | Not started |
| 7. Enemies: new looks, sizes, attacks, AI, three bosses | Not started |
| 8. Tower loop: carry and bank, lives, Recall, death screen, "too weak" help | Not started |
| 9. Balance and final pass. **Pause for the user** | Not started |

### What Phase 4 added
- **Shards** come from enemies, walls, falling buildings, floor clears and floor goals. Combos, unhurt knock-outs and dodges add up to 30%.
- **Mastery** has three tracks for now: Movement, Fist, Katana (levels 1 to 10). It grows from hits that land.
- **The shop** (menu, M) replaced level unlocks. Mastery opens an item, Shards buy it, ranks 2 to 5 improve it, and rank 6 evolves it at mastery 10.
- **Severing Slash** has three steps: walls, buildings of up to 2 floors, any building.
- **Gear:** 4 slots, 3 floor sets, 5 rarities, random extra stats, re-rolls, salvage, visible on the body.
- **Floor goals:** one random bonus goal each time a floor is built.
- The level cap went from 50 to 20.

### The sci-fi knights rework
On 25 December 2026 the user asked for eight things in one long message: knight armor, one weapon and one element at a time, a bow, a ring pool, new fire, a first-person viewmodel, new floors and enemies, and a new UI. The look is "futuristic sci-fi knights" (inspired by Destiny 2 and Halo), a matte obsidian UI, and **no purple neon**. The message mentioned HUD and settings mockups, but only its text arrived, so the UI follows the written spec.

**Loadout.** `shared/Loadout.luau` is the one table of weapons, elements and their pairs, and says how to add more. `server/Loadouts.luau` is the only thing that changes either. `client/Arsenal.luau` tells the HUD, the viewmodel and the armor trim about a swap. An ultimate that needs the katana lends it for that move and then gives the old weapon back.

**Bow** ("Longwatch", key 4). Hold left click to draw, E Volley, R Skyfall (the rain), T Last Horizon. Q stays the dash; the message had suggested Q for the rain. Light is an instant piercing beam, Fire bursts, ignores armor and leaves burning ground, Rock cracks shields and staggers. Numbers are in `shared/Quiver.luau` and `Weapons.Bow`.

**Rings.** Three on each hand (`shared/RingPool.luau`). Throws take turns between the hands, each ring has to fly back first, and every ring has a time by which it is back whatever happens. Six pips around the crosshair show them. How they fly home changed later, see "Stances, cooldowns and Rock". Charging only moves the upper body, so the legs keep walking.

**Fire.** `client/FireFx.luau` draws it in layers from one shared particle budget. `server/BurnZones.luau` looks after burning ground: six zones for each player at most, of which two can hurt the same enemy at once, with a crisp ring at the exact damage radius.

**First person.** `client/ViewModel.luau` is a separate set of gauntlets on the camera, with bob, sway, recoil and a tuck near walls. Keep it small (see "Arms").

**Floors.** Still three, renamed **Hangar Bay, The Foundry and Reactor Core**. They were rebuilt later the same day, see "The floors". The Spire's gate opens the menu's Tower Hub page.

**Enemies.** `shared/MobTypes.luau` has their numbers, `server/MobArmor.luau` their looks: Squire (Infantry), Reaver (Assassin), Sentinel (Marksman, on catwalks), Bulwark (Shield), Vanguard (Armored). Red light is an enemy's eyes, amber light is a weak point. Bosses: Orn, the Dock Warden; Varric, the Forgemaster; The Iron Regent.

**UI.** The HUD is in `client/hud/`, one module for each part, and the menu has three sections: Tower Hub, Armory and Settings (Gameplay, Controls, Camera & Viewmodel, Graphics & VFX, Audio). `shared/SettingsInfo.luau` lists every setting.

**Armor.** The user chose 1B Ghost (set Alley), 2B Crimson Vanguard (Lantern) and 3C Iron Warden (Railbreaker). `alley.py`, `lantern.py` and `railbreaker.py` now build these, with `plating.py`: 55 meshes, about 21,000 triangles a set.
- Only thin seams, the visor and the chest core light up, in the colours of the owner's element (`ArmorStyles.trim`).
- Rarity: Common and Uncommon trim is dim, Rare adds a cape, Legendary a crest.
- `shared/Limbs.luau` finds the part each piece sits on, so the sets fit R6 and R15. Players are R6.
- **Uploaded on 25 December 2026** to the user's account, with their yes, and in the game. `GearMeshes.luau` holds the new ids. The step B meshes are still on the account but no longer used.

Tested in Studio with no console errors: entering Floor 1 from the Tower Hub; fights on all three floors; Floor 2 to the end; the fight with Orn at level 9, and part of the one with the Iron Regent at level 13; every weapon with every element; the menu and rebinding; the phone layout on a simulated iPhone; the three new sets worn and in the gear menu, first with the stand-in described below and then as uploaded, on the real body, dropped and put on through the game's own system. The capes swing, and at a run they stay behind the legs. About 60 fps. The worst frame was 34 ms, and eight full Legendary sets on screen stayed under 19 ms.

When Studio loses or regains focus, frames of 30 to 90 ms are normal: other windows share the graphics chip. Check that before blaming the game for a dip.

Not tested: Varric at a fair level, how others see any of it, controllers, the tablet layout, an R15 body, the new sounds by ear, and the Fire, Evade, Burst and Long dashes through walls.

### Stances, cooldowns and Rock
Later on 25 December the user asked for six fixes: cooldowns instead of a charge for the ultimates, a stronger Rock, rings that never fire by accident, a faster and lighter ring return, a longsword stance for the rings, and a World Cut stance for the katana.

- **Ultimates** cost nothing and wait for a fixed time (`isUltimate` and `cooldown` in `shared/Skills.luau`: 45 to 90 s). Hits no longer fill anything. Every cooldown clears on a new life, except the ultimates of a player who gave up with the reset button. Changing weapon or element clears nothing: each one keeps counting, so swapping is no way around a cooldown.
- **Stances** are a `Form` on the character, kept by `server/Forms.luau` and listed under `forms` in `shared/Loadout.luau`. A form can change the skills, the reticle, the model and the name on the badge. It ends with a new weapon or a new life.
- **Rings, left click:** pressing starts the charge and nothing leaves the hand until the button does. Under 0.15 s (`tap` in `shared/Weapons.luau`) it is a normal throw, over that the charged shot. `client/Striker.luau` decides.
- **Rings on their way home** are not drawn. `client/RingRig.luau` hides the ring, sends one white beam to the wrist and shows the ring again with a flash. Nothing about it is replicated: the server only keeps the times in `shared/RingPool.luau`.
- **Longsword** (E, form `Blade`): `client/Blade.luau`, `client/Longsword.luau`, `Weapons.RingBlade`. Four cuts on click, a lunge when held, 1.4 s between switches. Rings still in the air are called into the sword.
- **World Cut** (E, form `World`): `client/Slash.luau`, `server/Katana.luau`, the shared line of a hit in `server/Line.luau`. 30 energy and 5 s for each one. When it is not ready the click is a normal cut, with a line of text under the reticle that says why.
- **Rock:** 42% more damage, shields and armor break twice as fast (`cracks`), heavy hits throw off even steady enemies (`staggers`) and coat the player in stone for 2.5 s (`plate`, `Progression.plate`). The blast is now **Fault Line**, a row of spikes along the ground. `client/RockFx.luau` draws all of it from pools: spikes (`spike` in `shared/Shapes.luau`), cracks, pieces and plates.

Tested in Studio with no console errors: taps and holds with the rings give exactly one attack each; switching with three rings in the air; pressing E again at once does nothing; World Cut ready, on cooldown and without energy; both stances ending on a new weapon and a new life; ultimates ready again after a knock-out, but not after the reset button; the sword with all three elements; Fault Line breaking a Bulwark's shield; fists and bow. About 60 fps, 99% of frames under 23 ms; one frame of 130 ms in one run and one of 36 ms in another, neither repeated.

Not tested: how others see the stances and Rock, controllers, phones, the new sounds by ear, and a boss.

### The Bastion

The user asked for a spawn lobby with shops for weapons and upgrades and a place to forge and enchant, then for floors that differ more and have more to use in them. **The lobby is built. The floors are next.**

The Bastion is a walled yard between the city and the Spire. Everyone starts there and comes back there from a floor. Enemies don't chase into it, nobody takes damage in it, and nothing in it breaks.

- **Armory** (left): each weapon turns on its own stand with its price. A stand opens the shop on that weapon, and Voss opens the loadout.
- **Training yard** (far left): Hale opens the skills. Three dummies take the level of whoever hits them, heal after 4 seconds and never go down. They give no XP, Shards or mastery. The board on the wall shows your own damage per second.
- **Forge** (right): *Temper* raises an item to at most +10, 5% on its main stats each time. *Fuse* melts three items of one rarity into one of the next.
- **Enchant** (far right): twelve enchants, three for each slot, with three ranks. An item holds one, and a second click confirms replacing it.
- **Element shrine**, a **supply cache** every 15 minutes, **jump pads** onto the wall and from there out over the city, and a **table with the Spire on it** that sends you to a floor like the gate does.

The menu shows the Forge and Enchant pages anywhere, but the buttons only work at the station. The server checks that, the price and the level the player meant to buy (`server/Smithy.luau`), so two quick clicks never pay twice.

Tested in Studio with no errors of its own: every shop by walking up and pressing F; tempering, fusing and enchanting; asking for them from far away, with wrong values and with the same item three times (all refused); the cache; both kinds of pads; the dummies and an ultimate in the yard; the table, the gate's page and the door back; an enemy that chased a player to the entrance and turned around there; Briar and Siphon in a real fight. A walk through all of it held 60 fps, and its slowest frame was 32 ms. It has about 1,000 parts.

Not tested: how others see it, phones, controllers, and the sounds by ear.

### The new look
Later still on 25 December the user asked for a better first-person hand, textures and roughness on the map, better lighting with haze, bloom and sun rays, a new fire, looser R6 animations ("arms and legs can detach"), and ultimates filmed like a reel they sent: the camera work and the movement of the body, not its effects.

- **First-person arms** are plain blocks of even width with a solid fist: no fingers, and not skinny. The user rejected the thin ones. Still about 5% of the screen.
- **Surfaces:** `server/Weathering.luau` wears down the map as it is built, with built-in materials only: slabs of another material, stains, cracks and puddles, and a slightly different shade for each block. All of it is trim that blocks nothing.
- **Light:** `client/Mood.luau` holds the haze, bloom, sun rays and colours of each area, `client/Air.luau` the specks and thin mist around the camera and the clouds over the city.
- **Fire:** see "The chosen effects" below. Flames shrink close to the camera, so they never hide the view.
- **Loose limbs:** in `shared/R6Animator.luau` the limbs hang on springs and drift off their joints on fast moves (`LOOSE`, `REACH`, `scatter`). A pose with `exact = true` stays put; the bow needs that.
- **Ultimates:** every shot list is new, with wide lenses, camera whips and a slight handheld shake. `client/Smear.luau` wipes the screen with paint strokes just before a cut (a shot with `smear`), and `ImpactFrames.stamp` turns one frame into two tones. In Thousand Cuts the sword now falls from the sky into the hand, the camera flies through the cuts, and the player faces the target at the end. Both wipes are skipped with Reduced Motion or with flashes off.
- `View.luau` hides the body at once when a shot ends in first person. The default camera scripts faded it slowly, so the screen filled with the inside of the helmet.

Tested in Studio with no console errors from the game: all four ultimates in the city or on a floor, the first two in both places; a fight with fire on Floor 3; running, jumping and punching from the side; the rings and the longsword in first person. 60 fps in the Bastion, on the way into the city and on all three floors. Both katana ultimates back to back in the city: 59.7 fps, with one frame of 83 ms and one of 36 ms. The same on Floor 3: nothing over 37 ms.

Not tested: how others see any of it, phones, controllers, and Reduced Motion with the new shots.

### The chosen effects

The user picked one numbered idea from each sheet in `drafts/effects_*.jpg` (only on this PC): **fire 2, light 4, rock 2**. All attacks, hits, dashes, arrows, rings and the shrines in the lobby are drawn that way.

- **Fire 2, a flat cartoon flame:** `client/Tongues.luau` draws solid red, orange and pale yellow with hard edges, tips that hook over like claws, and loose slivers (`Tongues.fleck`). No smoke except on burning ground. The strips are turned to the camera by hand (`Tongues.facing`), because `FaceCamera` cuts their ends off at an angle.
- **Light 4, a spear with rings:** `client/LightFx.luau` has a barbed white-gold spear, thin halo rings around its path and fine speed lines.
- **Rock 2, a boulder with a tail of dust:** `RockFx.boulder` flies, `RockFx.heave` pushes stones up out of the ground. Fault Line is now a boulder that tears along the ground at 115 studs a second (it was 170).
- **Colours:** `Elements.luau` now keeps what an element glows in (`glow`, `neon`, `pale`) apart from its armor trim (`trim`, `second`) and its colour on screen (`color`). Light attacks are gold, while its trim and icons stay ice blue.
- **Close to the eyes** flames, stones and sparks get smaller, and hits that land together flash once.
- **What was slow:** burning ground redrew its mark in every frame, and arrows that landed together lit one spot up to 15 times. Marks are now redrawn 12 times a second, and `Glow.flash` skips a light that overlaps a new one. The worst frame of Fire's volley went from 56 ms to 19 ms.
- **The board in the training yard** counts burn damage now.
- **Measured on floors 2 and 3** with all elements, fists and bow: 60 fps, worst frame 39 ms.
- **Not tested:** other players' view, phones, controllers and how it sounds.

### The floors
The user wanted better maps, more to use, and floors that are not all the same. Each now has its own shape and its own machines. The old layouts are gone.

| Floor | Layout | What there is to use |
|---|---|---|
| 1. Hangar Bay | A row of halls, open at the front with the city below. The Seal opens the way to the launch pad | A crane that drops its container, a test engine that burns a whole lane, wind that drags enemies out of the bay, fuel drums, pads up to the catwalks |
| 2. The Foundry | Nine islands in a lake of molten metal. Bridges come out as sections open | Presses over the belts, spouts and a crucible that pour metal, pads between islands. Falling in hurts and throws you back to solid ground |
| 3. Reactor Core | A climb around the core: the ground, a ring, six platforms, the crown | Lifts of light, a pulse to jump over, pylons that burst |

- **Sections.** A floor has three, each with its own name, spots for enemies and share of the kills. Beating enough opens the next one (`openSection` in `server/Tower.luau`), then come the Seal, the boss and the golden door. Only enemies of the open section count. A mark on the screen shows the way, also when it is behind the player (`Way` on the floor's folder, drawn by `client/hud/Sector.luau`).
- **Layouts** are in `server/Spire/`, one module for each floor, built from `server/FloorKit.luau`.
- **Machines** are parts with a tag. `server/Devices.luau` decides who gets hurt, `client/GadgetFx.luau` draws them and carries the player on pads, lifts and wind, and `shared/Gadgets.luau` has the numbers. Both sides read the same clock, so nothing is sent for a press or a pulse. To add one, give it an entry in all three.
- **Enemies** appear 38 to 110 studs away. Idle ones that were left far behind are taken away, so there is always someone to fight. Marksmen take posts on walkways, a third of the enemies at most.
- **Falling off:** enemies go out over the edge or into the lava and count as beaten by whoever sent them there. Bosses are brought back.
- **Test stages** in Studio now open the floors they are named after.

Tested in Studio with a script that walked and fought: every floor from the first enemy to a beaten boss, with the sections opened by kills. Also every pad on Floors 1 and 2, the lifts, crane, engine, wind, crucible and presses, falling into the lava, cutting a building high up on Floor 3, leaving a floor and its removal. About 60 fps on all three, worst frame 86 ms. As a level 5 player a section of Floor 1 takes 20 to 30 seconds, and its boss was down to 57% after half a minute.

Not tested: the spouts of the casting line by hand (they use the crucible's code), the bosses of Floors 2 and 3 at a fair level, dying (the script healed the player), more than one player, phones, controllers, and the machine sounds by ear.

### Floors on their own servers
The user wanted floors off the main server, so that it stays light. A floor is now a reserved server of the same place, with only that floor on it.

- `server/World.luau` decides at the start what this server is: the city (floor 0) or one floor. `server/Travel.luau` takes players between them, `client/TravelScreen.luau` is the loading screen and `first/Arrive.client.luau` keeps it up while the next server opens.
- **Together:** players who enter the same floor within 150 seconds of each other share a run, up to six.
- **Progress** is saved and let go of before anyone leaves (`Profile.handOver`), so the next server can take it at once. If that save fails they stay. Studio does not save, so there it goes along in the teleport data. Ultimate cooldowns go along too, so changing floors is no shortcut.
- **When a teleport fails:** three tries, then the player stays with a message. In Studio the floor is built in the same server instead, as before.
- Someone who arrives on a floor they have not unlocked is sent home.
- The hangar looks down on `server/Spire/Skyline.luau`, a cheap stand-in for the city.
- **Testing it:** the next server opens the last **saved** copy of the place, not what is open in Studio. Save before testing a teleport.

Tested in Studio's test mode: the lobby to each floor and back through the doors, the floor list, a boss and the door behind it, losing, a locked floor, and a teleport broken on purpose. Level, Shards, weapon, element and a running cooldown came along. The next server is playable after about 2 seconds. Fights ran at 58 to 60 fps. After many teleports in one Studio session it gets slower; starting the test again fixes that.

Not tested: the published game (teleports for real players and the real save handover need it), and two players in one run.

### The camera and the first dash
- **The stuck camera** came from a testing tool that left the camera on Fixed. `client/CameraFx.luau` now puts it back whenever that happens.
- **Heavy attacks take the camera along** (`client/Carry.luau`): it follows the turn and lean of the body, further in third person. `HEAVY` says how much for each move. The heavy punch and lunge also really move the player (`Recoil.lunge`).
- **Everyone starts with a plain dash** (`Step` in `shared/Dashes.luau`): about 7 studs in a third of a second for 8 energy, and it breaks nothing. The dashes of the elements cost 700 Shards at mastery 2 and are no longer free.

### The open city
The user wants the world outside to be the main game, in the spirit of "start weak, grind, end up one-shotting people", with the Spire as a bonus. A forest was planned first; the user changed that to a city of larger buildings and kept the forest for Floor 4.

- **The Sprawl** (`shared/Sprawl.luau`, `server/Sprawl/`) lies behind the old city: about 660 by 1,100 studs in four districts, Lowtown (enemies level 1 to 4), the Ironworks (5 to 9), the Scar (10 to 14) and the Heights (15 to 18).
- **Different every time:** the whole layout comes from one number, the attribute `CitySeed`, which each server picks when it starts. The gate, the avenue, the order of the districts and the court at the far end stay. Floor 4 is laid out anew in the same way.
- **Enemies** (`server/Sprawl/Packs.luau`) exist only while somebody is near, and a beaten pack is back after 40 seconds, a boss after 4 minutes, but never within 34 studs of a player. There is a flying drone, and a boss for most districts.
- **The six rings** are no longer sold. The Ringwarden (level 18) keeps them in the court past the Heights.
- **Beacons:** walking up to one lights it for good. From then on the map travels there, and you stand up there after going down.
- **The map** is the first page of the menu (**M**, World). Clicking it sets a mark that leads you.
- **Fighting players** (`server/Rivals.luau`, **P**) takes two: both must have it on. Never in the Bastion or on a floor. The loser keeps everything. It can't be switched off in the middle of a fight.
- **One element:** everyone is born with one and can't choose. Rolls (`Element` page) are a rare drop from bosses. **X** still changes it, in Studio only.
- **Floor 4, the Overgrowth** (`server/Spire/Forest.luau`, `server/Grove.luau`, `client/Timber.luau`, `shared/TreeKit.luau`): about 330 trees, and any of them can be cut down. The boss is Harrow, the Treebreaker, level 17.

**R6 bodies.** Players are plain R6, like the enemies. `Characters.luau` also swaps the avatar's own limbs and head for the classic square ones (`SQUARE`); hair, face, clothes and hats stay. For part of 25 December they had an R15 body with square limbs, for the higher payout on spending by adults. The user did not like it and had it reverted. That payout needs elbows and knees that bend, and it also rules out joining as R15 and controlling a separate R6 character, so the game earns the normal rate. The rules: [payouts](https://create.roblox.com/docs/production/monetization/18-plus-devex-rate). The R15 body can be found in the history, in `4f57315` to `73178cb`.

**Speed.** Streaming is on (radius 256 to 448, in `default.project.json`), so a screen only holds what is near it, and `client/FarCity.luau` draws plain copies of everything further away. **Anything on the map may be missing on a screen**: client code has to cope with parts that are not there yet. Thin trim on buildings casts no shadow and blocks nothing (`THIN` in `server/Buildings.luau`); that took the Heights from 43 to 60 fps while towers fall. The dashes lost their stray effects.

On 25 December the user asked for "100x more optimized", or proof that it can't be done. What changed:

- **Shadows:** enemy armor (`server/MobArmor.luau`, shields excepted) and the main gear meshes (`shared/GearModel.luau`) cast none; the bodies under them do. Slices of buildings only cast one from 200 cubic studs up.
- **Cutting buildings** (`server/Cutter.luau`): thin posts and strips become shorter blocks instead of being cut as solids (`shorten`). Shadow draws after one katana cut went from about 840 to about 170.
- **Quality** (`client/Quality.luau`): the new default, **Auto**, steps down when frames stay slow and tries again after 30 seconds. Moving clouds were the most expensive single thing (0.6 to 2.1 ms of graphics time), so only High has them. The attribute `QualityStep` on Workspace shows the step.
- **Off screen** (`client/Sight.luau`): displays, floating pieces and flames that can't be seen don't move.
- **Effects** (`client/Pool.luau`): all pieces are made while loading, not in the middle of a fight.

Old and new shadows and clouds, taking turns on the same spot at fixed quality (Studio, integrated graphics, limit raised to 240):

| Place | Old fps | New fps |
|---|---|---|
| Lobby | 82 | 93 |
| Old city | 70 | 83 |
| Gate | 88 | 90 |
| Lowtown | 66 | 81 |
| The Ironworks | 78 | 87 |
| The Scar | 64 | 77 |
| The Heights | 82 | 88 |

**The limit:** with the map, enemies, effects and HUD all removed, the same laptop reached 140 to 200 fps, against 96 for the full game on that spot. So about 2x is all that is left there. 100 times 60 fps would be 6,000; Roblox stops at 240. Fps readings on this laptop differ by up to 2x between runs, so compare by taking turns in one session, or by draw calls. The forest is planted at random, so its numbers can't be compared between runs.

Tested in Studio with no console errors from the game: fights in all four districts at 60 fps, the lobby at 60, Floors 1 to 4 at 58 to 60; Floor 4 to the end and back to the lobby; the Ringwarden and his rings; beacons and the map; a roll; and two players in one test (the switch both ways, each weapon, going down, and how each looks to the other). The rings' ultimate dipped to 47 fps in two of four runs beside falling buildings, and the bow's once to 56; the cause may only be a busy laptop.

Not tested: a published game, phones, controllers, more than two players, the bosses of Floors 2 to 4 at a fair level, and how long the way from level 1 to 20 takes now. The enemy levels and rewards out there are a first guess.

Not built: arenas, and better weapons from bosses (the user said not yet).

### What step A added
- `client/Cinema.luau` is the camera director. Shots are data. It never takes over the real camera, so aiming, dying and skipping fall back to normal. Quiet sequences are small nudges without black bars.
- If a wall makes a shot come from another side, the subject stays in the picture (`keepIn`). A shot that looks past its subject, like the bow's last one, names it with `subject`. Rubble and enemies between the camera and the subject are hidden until the next shot.
- The mouse does not turn the player's own view during a cutscene (`steady` in `client/CameraFx.luau`), so they come back looking the way they did.
- `client/Actor.luau` is the stunt double that acts out an ultimate while the real body stands still, hidden.
- `client/Ultimate.luau` holds the shot lists and the choreography. Times come from `Config`, which the server shares.
- Poses can choose an easing (`snap`, `settle`, `hold`, `rush`), leave the ground (`loose`) and move the whole double (`travel`).
- Holding the ultimate's key again skips to the normal camera. With cutscenes off, first person shows only the arms.
- Small touches: the slam camera (third person), a side-on nudge on heavy punches, an uppercut that leaves the ground, and a slow turn around a beaten boss.

Tested in Studio with no console errors: both ultimates in first and third person; cutscenes off (World Ender in first person, Thousand Cuts in third); a wall behind, a low roof, dying halfway, the menu key halfway, a refusal by the server, hold to skip, and Thousand Cuts with Reduced Motion forced on. Both ultimates ran at 60 fps on Floors 1 and 3, worst frame 31 ms.

Not tested: how a second player sees an ultimate, and the boss shot in a real boss fight (it was triggered by hand on a normal enemy).

### What step B added
- **Models:** made by the Python scripts in `assets/blender/`: three armor sets, since replaced (see the rework above), and a katana with a sheath.
- `shared/GearModel.luau` loads every mesh once on the server and keeps templates in `ReplicatedStorage.GearModels`. Bodies, first-person arms, menus and drops copy those. `shared/GearMeshes.luau` holds the ids and is made by a script: don't edit it by hand.
- `server/Outfit.luau` puts it all in a folder `Gear` on the body and hides the avatar's own hats, hair and 3D clothes under it.
- `client/GearFx.luau` moves everything: cloth, turbine, pistons, boosters, and the smoke, embers or arcs of a full set. Legs push cloth back so it never cuts through them (`behindLegs`). Off beyond 90 studs and on Low.
- The katana's look follows its shop rank: plain, glowing edge from rank 3, black with an aura when evolved.
- `client/Showcase.luau` draws the 3D pictures in the gear menu. Your body there turns when dragged, and tries on the item you click.
- `client/Drops.luau` shows a found item in a beam of light. Legendary ones get a banner. During an ultimate it waits for the end.
- **Arms:** the user said the first-person arms took too much of the screen. They went from about 10.5% to 3.6% bare, and at most 5% with gloves. Keep them small.

Tested in Studio with no console errors: all three sets from the front and back, the cape while running and stopping, taking gear off and on, a knock-out and coming back, both ultimates in full Legendary gear, the gear menu by real clicks (choose, drag, scroll, wear), drops, Low graphics, and a fight on Floor 1. 60 fps throughout, worst frame 34 ms.

Not tested: how others see your gear, a drop from a real enemy (they came from a test command that uses the same code), the gear menu on a phone, and the meshes in a published game.

### What the elements added
The user asked for elements to imbue attacks with, one you are born with, a move and a dash for each that you can upgrade, nicer attack animations and crisper sound.
- `shared/Elements.luau` has every number. **Light** is faster and weaker, with more critical hits. **Fire** reaches further and burns. **Rock** is slower and hits much harder, with defense, and breaks shields, armor and walls.
- **Born with one:** picked at random for a new save, 8% stronger for that player, shown in a banner. The other two are awakened with Shards.
- **Moves (C):** Light Barrage, Fireball, and Stone Edge, which coats the blade or fists in stone. **Dashes (Q):** Flash Step, Flame Dash (leaves a burning trail) and Boulder Charge (rams enemies and walls). Each has ranks and an evolved form in `Catalog`.
- X changes element, and the menu has an Element page. The mastery track "Element" grows with every hit.
- Server: `Elemental.luau` (moves and dashes), `Blast.luau`, burning in `Mobs.luau`. Client: `Element.luau`, `ElementFx.luau`, `StoneCoat.luau`.
- Players move themselves, so the server sees the end of a dash late. `arrival` in `Elemental.luau` waits for it; without that, trails had no length.
- **Animations:** every strike in `R6Poses.luau` was redone with a wind-up, a snap and a follow-through. The katana now has four swings in a row, and each element its own last punch.
- **Sound:** `client/Sfx.luau` builds each sound from layers and starts every recording where it gets loud. Many used to begin 0.1 to 1 second late.

Tested in Studio: all three with fists, the katana, moves and dashes; buying, imbuing, and the X and Z keys; burning, kills, wall breaking, and both ultimates. No errors from the game. 60 fps; one frame of 42 ms in one run and one of 35 ms in another, none over 25 ms during World Ender. The sound mix never reached its limit.

Not tested: how others see the elements, the Element page and buttons on a phone, and a boss. Nobody has listened to the new sounds yet: they were picked by name and by measuring them.

### What the combat flow added
The user asked for fighting that feels intuitive, like Jujutsu Kaisen: hit about three times and use an ability, animation cancels, and a light blast to weave between normal attacks that stuns and adds damage.
- **Early presses** are kept in order (`client/Combo.luau`): three quick clicks and an ability give three punches and then the ability. A hit always lands before an ability takes over, and the rest of its animation is cut short. A dash calls off a punch that has not landed.
- **Chain:** up to three basic hits in a row make the next ability 10% stronger each (`Weapons.Chain`). `server/Chain.luau` decides; the diamonds under the crosshair show it. An ability also cuts short the wait for the next punch or cut.
- **Blasts** on the right mouse button (`weave` in `shared/Elements.luau`, `client/Weave.luau`, `Elemental.luau`): Light Blast stuns, Flare sets off the burn that is left, Fault Line launches everyone along a line. They come with the element, and its rank shortens the cooldown.
- **Stuns** are in `Mobs.luau`. A boss is stunned for half as long, and then not again for 6 seconds.
- **Katana:** four cuts in a row, by clicking or holding, for the same damage per second as the one slow slash before. Whole buildings are still cut at most every 1.5 seconds (`cutEvery`).
- Measured with Light and fists, before critical hits: about 250 damage per second with punches alone, 300 with the blast woven in.
- `Glow.ring` lies flat, and at eye height it is a bright bar across a first-person view. Use `Glow.halo` for rings in the air.
- **Controller:** the blast took R1, so the ultimate moved to R3, and changing the view has no button.

Not tested: controllers, the extra button on a phone, how others see the blasts, and the new sounds by ear.

### What the rings added
The user asked for a legendary weapon in the spirit of the ten rings: six of them, three on each arm, with as many moves as possible. They are our own: **Six Vows**, 12,000 Shards, after Slam. After playing the first version the user said they must feel POWERFUL: farther, faster, through buildings, recoil, slower to fire, and never weaker than the katana.
- **Moves:** a throw on click, a held shot with all six on one arm, the longsword stance (E), Iron Orbit (R), Sixfold Fall (T), and a kick off the rings with a second jump in mid-air. **3** takes them in hand.
- **Shots pierce.** `shoot` in `server/Rings.luau` follows a line through enemies and walls, at 420 studs a second, until a wall is too strong or `walls` runs out. `client/Walls.luau` guesses the same line so the screen can show it at once; the two share `Weapons.Through`.
- **Toppling:** `Structure.topple` throws a whole building over. It blows out the ground floor first: with that left standing, the rest stays put however hard it is pushed. To test it, measure the highest point over the plot (or look), not the building's model, which only holds what is still attached. A move does it to buildings of up to `topples` floors: 4 for the held shot, more when evolved. In the city buildings have 2 to 4 floors.
- **Recoil:** `recoil` (studs a second, backwards) and `kick` (degrees) in `Weapons.Rings`, `WEIGHTS` in `client/Rings.luau`, and the third pose of each strike in `R6Poses.luau`.
- **Damage per second,** in plain punches before critical hits: ring throws about 5.2, held shot 6.7, longsword 5.9, katana 3.4 plus about 1.6 from World Cut, fists 3.4. The rings must stay ahead of the katana.
- The rings are built in Studio's own shapes (`client/RingRig.luau`), so nothing was uploaded. Each kind of flight is one function there.
- `client/Striker.luau` is the combo and charge code that the fists and the rings share; `server/Steps.luau` is its check on the server.

### Dashes break walls
Every dash but the blink and the plain first one goes through walls it is strong enough for (`breaks` in `shared/Dashes.luau`, `breakThrough` in `server/Combat.luau`). The player's own screen opens the wall a moment early (`Walls.open`), or they would stop dead against it. Rock is the strongest.

### Armour drafts
The user chose from two rounds of nine drafts, `drafts.py` (knights) and `tactical_drafts.py` (futuristic). `draft.py` makes the pictures. The sheets are in `drafts/`, which is not in Git. 3D models are built in Blender.

### Changing a model
1. Blender 5.3.1 is in `%USERPROFILE%\.tools\blender\`. It is a portable copy, so nothing is installed.
2. Look at a piece: in `assets/blender`, run `blender --background --factory-startup --python preview.py -- alley out.png front back` (or `lantern`, `railbreaker`, `katana`).
3. To see it in the game before uploading anything, use `tryout.py` with `Tryout.luau`, which explains how. Take it out again before saving the place.
   Export: `blender --background --factory-startup --python export.py -- ../build` followed by the sets that changed. Only those need importing; `table.py` keeps the lines of the others.
4. In Studio: **File > Import**, choose `assets/build/Gear.glb`, keep the settings (creator Me, only as a model, pivot at the scene origin), press **Import**. That button only takes a real click. This uploads the meshes to the user's account, so it needs a yes first.
5. Run `assets/blender/list_import.luau` in Studio and save its text as `assets/build/imported.txt`.
6. `python assets/blender/table.py assets/build/imported.txt assets/build/Gear.json src/shared/GearMeshes.luau`, then delete the imported `Scene` from the Workspace.

Studio shows a file's vertex colours without converting them, so `export.py` writes them differently from the previews. Without that, everything comes out far too dark.

### Left for later phases on purpose
- Flurry Rush, Crescent Wave, Iaido Rush, a real katana combo (Phase 5). The katana's left click now has four swings, but no special third hit.
- Slam and both ultimates work with any weapon in hand. Phase 5 ties skills to weapons (E, R and T).
- Shards and gear are safe at once. Carrying and banking them is Phase 8.
- The gate doesn't show Power yet, and cleared floors don't grow with the player (Phase 8).

## Known problems and things not checked

- One client frame of about 0.2 s was seen once in Phase 3, as the user took over the mouse and keyboard. Cause unknown.
- Rojo prints `Could not swap instances Lighting`. It is harmless.
- The music was chosen by name only. Nobody has listened to it for fit.
- On touch screens the buttons are hidden during an ultimate, so it can't be skipped there.
- Not tested: real phones (only simulated ones), controllers, more than two players, saving on a published game.
- Pace comes from a simulation, not real play. For an average player: first purchase at about 4 minutes, Blitz Run at 25, Floor 3 cleared at 90, cutting any building at about 3.5 hours, everything maxed at about 9 hours (the plan aimed for 5 to 6). Tune it in Phase 9.

### What was tested in Phase 4
All of this ran in Studio with no console errors:
- 305 checks of prices, ranks, mastery, gear rolls and re-rolls, and 5 of saving (a save from before Phase 4 gains the new fields; a full bag is about 4 KB).
- By real clicks: buying, ranking up, switching dash, taking gear off, re-rolling, salvaging. Sent straight to the server: unowned items, wrong ranks, too few Shards, salvaging worn gear and junk values were all refused.
- A test bot cleared all three floors at fitting levels. It slides through walls, so it says nothing about finding your way.
- Severing Slash: a 3-floor building is only cut at the last step, and a 2-floor one at step 2.
- Evolved Dash, Slam and World Ender, floor goals, gear drops, the Second Wind armor.
- Floor 3 with both ultimates and a slam: worst frame 31 ms on screen, 20 ms on the server.

- Building cuts: 53 aimed slashes at walls in view gave 51 cuts, and all 51 tops came down. The 2 misses hit low stumps, where no cut fits.
- An earlier run aimed 72 slashes at building centres without checking for a clear view: 53 cut, 48 tops came down, 5 looked as if they hadn't moved. The 5 did not show up again in the aimed run.
- A full bag stops at 60 and turns further drops into Shards.
- All four legendary effects: Second Wind, Soul Harvest, Executioner, Slipstream.

### Phase 4 checks still open
- Phantom Step (the evolved Evade Step), which should give its energy back after a dodge. It shares its code with Slipstream, which works.
- The menus on a phone-sized screen. Text will be small there.

## Setting up another PC

0. **Get the project:** `git clone -b dev https://github.com/kerwinmok/tower-game.git`
1. **Roblox Studio**, signed in. The work so far used Studio 0.751.0.7511598.
2. **Rojo 7.8.1.** Install that version (for example `cargo install rojo --version 7.8.1`), then run `rojo plugin install` to add its Studio plugin. The command and the plugin should be the same version.
3. **The Studio MCP connection**, so the coding assistant can run tests in Studio. `.mcp.json` in this folder starts `%LOCALAPPDATA%\Roblox\mcp.bat`, which comes with Studio. If that file is missing, update Studio, then look for the MCP server switch in the settings of Studio's Assistant. Start the assistant in this folder so that `.mcp.json` is found.

No other packages are needed.

## Running it

1. Open `Destruction.rbxl` in Studio.
2. In this folder, run `rojo serve`. It uses port 34872.
3. In Studio, open the Rojo plugin and press **Connect**. Edits in `src/` now go straight into Studio.
4. Press **Play**. A running test keeps the old scripts, so stop and start it after an edit.
   On 24 December the 94 scripts in the place and in `src/` were compared and matched exactly.
5. Save with Ctrl+S while the test is stopped. Don't rebuild the place with `rojo build` over `Destruction.rbxl`: that would drop the settings below.

**Keys:** left click attack (hold for heavy, or to keep cutting), right click element blast, Q dash, Z change dash, Shift Blitz Run, E, R and T the weapon's skills, C element move, X change element, 1 to 4 weapons (fists, katana, rings, bow), V view, M menu, F doorways. All can be changed in Settings.

**Test players (Studio only):** `[` and `]` switch between five ready-made players, from "New player" to "Everything", which has every stat, skill and beacon at its best, and all three sets at Legendary +10 with every enchant between them. They live in `src/shared/TestStages.luau`. Progress resets on Stop until the game is published.

### Things that live only in the place file
- `Lighting.LightingStyle = Realistic` and `PrioritizeLightingQuality = true`. Scripts can't set these.
- Changes to Lighting in `default.project.json` don't sync into an open place. Make them in both.
- `TextChatService.ChatVersion` is still the old chat (see "What the user still has to do").

## How to test

- **Rules** (`Catalog`, `Gear`, `Mastery`, `Economy`, `Stats`, `ProfileStore`) are plain modules. Clone `Shared` in Edit mode, `require` the clone and check it. A plain `require` returns an old cached copy.
- **Systems** must be driven through real keys or the remotes. `require` from the Studio tool loads a separate copy that shares nothing with the running game.
- **Remotes:** `Act` for abilities (`id, name, ...`), `Ask` for everything else (`buy`, `wear`, `takeOff`, `salvage`, `reroll`, `spend`, `dash`, `travel`), `Data` for private progress, `Fx` for effects. In Studio, `Ask` also takes `testStage` (1 to 5), `testFloor` (1 to 3), `testElement` (Light, Fire or Rock), `testGear` (how many random items) `testDrop` (set 1 to 3, rarity 1 to 5: drops one in front of you) and `testBoss` (skips the waves and lets one hit open the Seal).
- **Mouse clicks** sent by the Studio tool don't count the 58-pixel top bar: subtract 58 from a screenshot's y.
- The user sometimes plays during a test. Check for recent input before stopping it or sending keys.
- After each phase: no console errors, 60 fps with 25 enemies and an ultimate, no frame over 33 ms.

## Where things are

| Need | File in `src/` |
|---|---|
| Prices, ranks, evolved forms | `shared/Catalog.luau` |
| Shard and XP income, style bonus | `shared/Economy.luau` |
| Mastery speed | `shared/Mastery.luau` |
| Items, odds, stats, specials | `shared/Gear.luau` |
| Gear models | `assets/blender/`, `shared/GearModel.luau`, `server/Outfit.luau`, `client/GearFx.luau` |
| Elements | `shared/Elements.luau`, `server/Elemental.luau`, `client/ElementFx.luau` |
| Weapons and elements together | `shared/Loadout.luau`, `server/Loadouts.luau`, `client/Arsenal.luau` |
| Bow | `shared/Quiver.luau`, `server/Bow.luau`, `server/Arrows.luau`, `client/Bow.luau`, `client/BowRig.luau` |
| Fire | `client/FireFx.luau`, `client/Tongues.luau`, `server/BurnZones.luau` |
| Haze, sun rays, dust in the air | `client/Mood.luau`, `client/Air.luau` |
| Worn surfaces on the map | `server/Weathering.luau` |
| Rock | `client/RockFx.luau`, `client/StoneCoat.luau` |
| Stances | `shared/Loadout.luau`, `server/Forms.luau`, `client/Blade.luau`, `client/Longsword.luau`, `client/Slash.luau` |
| First-person arms | `client/ViewModel.luau` |
| Enemies | `shared/MobTypes.luau`, `server/Mobs.luau`, `server/MobArmor.luau` |
| Lobby | `shared/Bastion.luau` (where everything is), `server/Bastion/`, `client/Lobby.luau`, `client/Exhibits.luau` |
| Forging and enchants | `shared/Forging.luau`, `shared/Enchants.luau`, `server/Smithy.luau`, `client/pages/ForgePage.luau`, `client/pages/EnchantPage.luau` |
| Rings | `shared/Weapons.luau`, `server/Rings.luau`, `client/Rings.luau`, `client/RingRig.luau` |
| Walls that things go through | `server/Structure.luau`, `client/Walls.luau` |
| Sounds | `client/Sfx.luau` |
| Level curve and power | `shared/Levels.luau` |
| Stats | `shared/Stats.luau` |
| Every ability's cost and cooldown | `shared/Skills.luau`, `shared/Dashes.luau` |
| Server checks for abilities | `server/Abilities.luau`, then what they do in `server/Combat.luau` |
| What is saved | the template in `server/Profile.luau` |
| Floors | `shared/Floors.luau`, `server/Spire/` (layouts), `server/FloorKit.luau`, `server/Tower.luau`, `server/Goals.luau` |
| The open city | `shared/Sprawl.luau`, `server/Sprawl/`, `client/FarCity.luau`, `client/Zone.luau`, `client/pages/MapPage.luau` |
| Fighting other players | `server/Rivals.luau`, `client/hud/Duel.luau` |
| Bodies and how they move | `server/Characters.luau`, `shared/R6Animator.luau`, `shared/R6Poses.luau` |
| Trees | `shared/TreeKit.luau`, `server/Grove.luau`, `client/Timber.luau` |
| Servers and travel | `server/World.luau`, `server/Travel.luau`, `client/TravelScreen.luau`, `first/Arrive.client.luau` |
| Machines on the floors | `shared/Gadgets.luau`, `server/Devices.luau`, `client/GadgetFx.luau`, `client/Throw.luau` |
| Menus | `client/pages/`, `client/Menu.luau`, `client/Ui.luau` |
| HUD | `client/Hud.luau`, `client/hud/`; icons in `client/Icons.luau` |

## Decisions the user has made

- The open city is the main game and the Spire the bonus. Floor 4 is the forest (both changed by the user on 25 December; before that it was "no new floors").
- Cities and Floor 4 are laid out at random, different every time.
- Players are R6 (the user tried R15 bodies on 25 December and had them reverted). First person by default, V switches.
- One element, rolled, and never chosen. Losing to another player costs nothing, and fighting players can be switched off.
- Start weak with fists and work up. Cutting whole buildings with left click is a feat that takes 3 hours or more. The legendary rings may topple small ones.
- Ultimates never recharge in under 45 seconds.
- Enemies are street gangs and later monsters. They get knocked out, not sliced.
- One Energy bar. Ultimates have a fixed cooldown and no charge (changed by the user on 25 December). Gear has a fixed main stat plus random extras. The death and Recall rules in PLAN.md are approved.
- The server decides currency, damage, energy, cooldowns and teleports. Movement, camera and effects stay on the client.
- A bow whose full draw becomes a fiery nuke (Sunfall, Phase 6).
- Pause after Phases 6 and 9 so the user can play.
- Don't publish, spend Robux, upload assets or change Studio permissions. One exception: our own gear models from step B of NEXT_PLAN.md may be uploaded to the user's account. Newer models need a yes of their own; the three knight sets got theirs on 25 December.
- The repo may stay public.
- Leave the separate obby project (`roblox-obby`) alone.
- The user is new to Studio: give short, click-by-click steps. Keep replies short and lead with the result.
- **Git:** commit as `kerwinmok`, in small commits with short, lowercase, past-tense messages and no credits or trailers. Work on `dev` and merge into `main` with `--no-ff` at milestones.

## What the user still has to do

1. **New chat:** with the game stopped, click TextChatService in the Explorer and set ChatVersion to TextChatService.
2. **Saving:** publish the game privately and allow Studio to use saving, if progress should survive Stop. Floors on their own servers also only work for real players once it is published.
