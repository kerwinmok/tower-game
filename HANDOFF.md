# The Spire: handoff notes

Written on 24 December 2026, at the end of Phase 4. The approved plan is in [PLAN.md](PLAN.md): read it before starting any phase. It holds the audit, stats, prices, death rules, dash and ultimate details, enemy list and testing rules. [REQUESTS.md](REQUESTS.md) has the original instructions word for word.

**Next step: [NEXT_PLAN.md](NEXT_PLAN.md), step A.** It covers anime-style ultimates, new gear models, a stat tree and speed fixes, and comes before Phase 5. Phases 5 and 6 follow, then a pause so the user can play.

## What this is

A Roblox game: first person (V switches to third), R6 characters, a city you can smash and a tower called the Spire with three floors. You fight gangs, break each floor's Seal, and beat its boss.

- `src/` is the real source: 94 scripts. Rojo puts them into Studio.
- `Destruction.rbxl` is the place. It holds the same scripts plus the settings Rojo can't sync (see "Things that live only in the place file").
- `default.project.json` maps `src/` to the place.

## Where the work stands

| Phase | State |
|---|---|
| 1. Foundation: bug fixes, one checked path for abilities, effect pools, saving | Done |
| 2. Stats, energy, ultimate charge, HUD | Done |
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

### Left for later phases on purpose
- Bow mastery, the bow and all bow items (Phase 5). Add "Bow" to `Mastery.ORDER` and `Catalog.ORDER`, and a `bow` extra stat to `Gear`.
- Flurry Rush, Crescent Wave, Iaido Rush, a real katana combo (Phase 5). The katana's left click is still one slash.
- Slam and both ultimates work with any weapon in hand. Phase 5 ties skills to weapons (E, R and T).
- Shards and gear are safe at once. Carrying and banking them is Phase 8.
- The gate doesn't show Power yet, and cleared floors don't grow with the player (Phase 8).

## Known problems and things not checked

- One client frame of about 0.2 s was seen once in Phase 3, as the user took over the mouse and keyboard. Cause unknown.
- Rojo prints `Could not swap instances Lighting`. It is harmless.
- The music was chosen by name only. Nobody has listened to it for fit.
- Not tested: phones, controllers, several real players, saving on a published game.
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

**Keys:** left click attack (hold for heavy), Q dash, Z change dash, Shift Blitz Run, E Meteor Slam, R Thousand Cuts, T World Ender, 1 and 2 weapons, V view, M menu, F doorways.

**Test players (Studio only):** `[` and `]` switch between five ready-made players, from "New player" to "Everything". They live in `src/shared/TestStages.luau`. Progress resets on Stop until the game is published.

### Things that live only in the place file
- `Lighting.LightingStyle = Realistic` and `PrioritizeLightingQuality = true`. Scripts can't set these.
- Changes to Lighting in `default.project.json` don't sync into an open place. Make them in both.
- `TextChatService.ChatVersion` is still the old chat (see "What the user still has to do").

## How to test

- **Rules** (`Catalog`, `Gear`, `Mastery`, `Economy`, `Stats`, `ProfileStore`) are plain modules. Clone `Shared` in Edit mode, `require` the clone and check it. A plain `require` returns an old cached copy.
- **Systems** must be driven through real keys or the remotes. `require` from the Studio tool loads a separate copy that shares nothing with the running game.
- **Remotes:** `Act` for abilities (`id, name, ...`), `Ask` for everything else (`buy`, `wear`, `takeOff`, `salvage`, `reroll`, `spend`, `dash`, `travel`), `Data` for private progress, `Fx` for effects. In Studio, `Ask` also takes `testStage` (1 to 5), `testFloor` (1 to 3) and `testGear` (how many random items).
- **Mouse clicks** sent by the Studio tool don't count the 58-pixel top bar: subtract 58 from a screenshot's y.
- The user sometimes plays during a test. Check for recent input before stopping it or sending keys.
- After each phase: no console errors, 60 fps with 25 enemies and an ultimate, no frame over 33 ms.

## Where things are

| Need | File in `src/` |
|---|---|
| Prices, ranks, evolved forms | `shared/Catalog.luau` |
| Shard and XP income, style bonus | `shared/Economy.luau` |
| Mastery speed | `shared/Mastery.luau` |
| Items, odds, stats, specials | `shared/Gear.luau`; looks in `server/Outfit.luau` |
| Level curve and power | `shared/Levels.luau` |
| Stats | `shared/Stats.luau` |
| Every ability's cost and cooldown | `shared/Skills.luau`, `shared/Dashes.luau` |
| Server checks for abilities | `server/Abilities.luau`, then what they do in `server/Combat.luau` |
| What is saved | the template in `server/Profile.luau` |
| Floors | `shared/Floors.luau`, `server/Tower.luau`, `server/Goals.luau` |
| Menus | `client/pages/`, `client/Menu.luau`, `client/Ui.luau` |

## Decisions the user has made

- Polish Floors 1 to 3 and the city only. **No new floors.**
- R6 characters only. First person by default, V switches.
- Start weak with fists and work up. Cutting whole buildings with left click is a feat that takes 3 hours or more.
- Ultimates never recharge in under 45 seconds.
- Enemies are street gangs and later monsters. They get knocked out, not sliced.
- One Energy bar plus an ultimate charge. Gear has a fixed main stat plus random extras. The death and Recall rules in PLAN.md are approved.
- The server decides currency, damage, energy, cooldowns and teleports. Movement, camera and effects stay on the client.
- A bow whose full draw becomes a fiery nuke (Sunfall, Phase 6).
- Pause after Phases 6 and 9 so the user can play.
- Don't publish, spend Robux, upload assets or change Studio permissions. The user now wants custom gear models, which must be uploaded: ask first (see NEXT_PLAN.md).
- The repo may stay public.
- Leave the separate obby project (`roblox-obby`) alone.
- The user is new to Studio: give short, click-by-click steps. Keep replies short and lead with the result.
- **Git:** commit as `kerwinmok`, in small commits with short, lowercase, past-tense messages and no credits or trailers. Work on `dev` and merge into `main` with `--no-ff` at milestones.

## What the user still has to do

1. **New chat:** with the game stopped, click TextChatService in the Explorer and set ChatVersion to TextChatService.
2. **R6 avatars:** set the game's avatar type to R6. This needs the game to be published first.
3. **Saving:** publish the game privately and allow Studio to use saving, if progress should survive Stop.
