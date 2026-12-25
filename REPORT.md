# Build a Contraption for Pets — build report

## Status

The v1 game source is written and committed to this repository: 39 files, about 6,800 lines of Luau, a Rojo project, and headless unit tests for the shared math. It has **not** been run in Roblox Studio yet and is **not** published: Roblox Studio cannot run on this phone and the Studio relay plugin has not been connected from a computer yet.

Checks actually run (in a cloud Linux sandbox on this source):

- `selene src` — 0 errors, 0 warnings.
- `luau-lsp analyze --sourcemap ...` with Roblox type definitions — 0 errors.
- `rojo build default.project.json` — builds `BuildAContraptionForPets.rbxl` (75 KB).
- `luau build/tests.lua` — 35 PASS / 0 FAIL on shared logic (odds, luck, pity, costs, cps, gears, pets table, mutations, formatting, quests).

Not verified: Play mode, UI layout on a phone, anything that needs the 3D scene or DataStores.

## Milestones

| Milestone | State |
|---|---|
| M1 base and launch | Island, launcher, zigzag rail, 8 pads, catcher, pen, pedestals, sky board built procedurally in `src/server/World.luau`; LAUNCH button, cooldown, 20-pet Cardboard Coaster tier, coins per second tick, DataStore save/load with session lock. |
| M2 rarity and upgrades | 7 rarities, weighted server rolls, Luck formula, 40-launch pity, Odds panel with animated bars, launcher Luck/Speed/Value upgrades (1–30), 5 visual stages (crown ring shows from stage 1). |
| M3 parts | 10 parts with idle loops and trigger animations (`PartFactory`, `WorldFx`, `LaunchFx`), 8 pads, place/upgrade/sell/move, part levels 1–10, +25% full-rail synergy. |
| M4 pets | 100 pets (5 tiers × 20, every tier has all 7 rarities), pen wander/hop, 40 visible cap, pen capacity upgrade and full-pen sale, duplicates +10%/stack up to 20, Pet Index 100 cards, 3 show pedestals with the rarest pets, 4% mutations with transform + aura. |
| M5 shop | 10 passes (49–3,999 R$), 8 developer products, ProcessReceipt (idempotent, saves before granting), pass refresh and live effects, coin packs, code box (LAUNCH, FIRST50K, CHAIN). IDs are 0 until filled in. |
| M6 grow | 5 launcher tiers, Overclock with preview and reset, leaderboards (5 boards at 2 Hz), Mythic/Secret server announcements, base visiting via Sky Board, likes. |
| M7 live layer | 5-step tutorial, 7-day daily reward, 3 daily quests from a pool of 8 plus all-3 bonus, playtime gifts (5–60 min), Lucky Ball charge/arm (5x launch), friend/group/Premium bonuses, Sky Events every 8 minutes for 60 s with sky changes. |
| M8 polish and publish | HUD, panels, toasts, banners, settings, Reduce Motion/Low Effects flags, sounds wired to placeholder IDs. Publishing not done. |

## Choices where the spec was open

- 10 parts: the doc names 8, so Slingshot and Pendulum were added.
- Launcher level for Overclock = average of Luck/Speed/Value levels; ready at 10.
- Pen capacity is a coin upgrade (40 + 10/level, max 130); duplicates cap at 20 extras then sell.
- Sell prices for a full pen scale by rarity and mutation.
- "Launcher level" for the crown visuals uses the same average level, not the individual upgrade.
- `SettingsRequest` was added as a 16th remote so settings persist; the spec's remotes are unchanged.
- Likes are base likes (one per visitor per base per day); Roblox does not expose game-like status to scripts.
- Pedestals show the 3 rarest pets automatically (no separate pedestal placement UI).
- Overclock cinematic is a toast and sound; the fold-up animation is not built.
- Audio IDs, pass IDs, product IDs and group ID ship as 0 (placeholders) because they need the owner's Creator Dashboard.
- No pet, capsule or box is sold for Robux; passes, skins, coins and timed boosts only.

## Acceptance tests (spec section 24)

| # | Test | Result |
|---|---|---|
| 1 | Tutorial under 90 s | Not run in Studio; 5-step flow implemented with skip after step 2. |
| 2 | Client shows the server roll | By design: server picks pet/rarity/mutation and the client plays exactly that payload. Not run live. |
| 3 | Luck 10 > Luck 1 over 1,000 launches | Unit-tested (20,000-roll simulation: Luck 10 yields far more Epic+). |
| 4 | Pity after 40 launches | Unit-tested: forced rolls never return below Epic; counter logic reviewed. |
| 5 | Every part fires in pad order, empty pads crossed | Implemented (ball hops each pad, triggers part, empty pad uses rail hop). Not run live. |
| 6 | All 8 pads → +25% and link line | Bonus unit-tested (1.16 × 1.25). Golden link line visual not drawn; pad glow changes only. |
| 7 | Every pass changes the game at once | Pass effects read from state on every roll/tick; refresh on purchase. Not run live. |
| 8 | Rejoin restores everything | Saved fields cover coins, gears, pets, index, launcher, parts, tiers, flags, stats, settings. Not run live. |
| 9 | Mythic/Secret server announcement | `Game.announce` broadcast, 20 s rate limit, banner and sound hook in HUD. Not run live. |
| 10 | Sky event changes sky and boost | Server Lighting + sky props + EventSync; boost applied in `Game.env`. Not run live. |
| 11 | Overclock gives exactly the shown Gears | Same `Formula.overclockGears` used for preview and grant. Unit-tested. |
| 12 | Mutations, duplicates, full-pen sale coins | Unit-tested for cps, dup and mutation math; full-pen path reviewed. |
| 13 | UI ≤ 25% and no overlap on 9:19.5 | Layout built with offsets sized for a 375 px phone, but no screenshot check was possible. |
| 14 | 30 FPS with 8 parts, 40 pets, 5 players | Not measured; no physics, capped models, light remote effects for other bases. |
| 15 | No paid random pets, exact odds, no emoji | Unit-tested (no pass sells pets); odds use the same weights as rolls; UI uses drawn vector glyphs only. |

## Skills used

`rules`, `skills` (index), `roblox-luau` — the only Roblox skill available in this app; the other names in the brief (roblox-ui, roblox-datastores, etc.) are not installed here.

## Needed from the owner

1. Game Pass IDs and Developer Product IDs in `src/shared/Config/Shop.luau`.
2. Group ID in `src/shared/Config/Live.luau` and audio IDs in `src/shared/Config/Audio.luau`.
3. The experience's Universe ID and Place ID plus an Open Cloud API key with place read/write to publish.
4. A computer with Roblox Studio (or the Studio relay plugin connected) to sync/build, play-test on a phone screen size, and publish.
