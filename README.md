# Build a Contraption for Pets

A Roblox game built with Rojo, Luau and server-authoritative logic: players build a chain-reaction machine on 8 pads between a Launcher and a Catcher, press LAUNCH and roll pets.

## Layout

```
default.project.json      Rojo project (src/shared -> ReplicatedStorage.Shared, src/server -> ServerScriptService.Server, src/client -> StarterPlayerScripts.Client)
src/shared/Config/        all tunable numbers (Rarities, Mutations, Pets, Parts, Launchers, Shop, Live, World, Audio, Theme)
src/shared/Formula.luau   pure math shared by server and client (luck, costs, odds, cps, gears)
src/shared/PetFactory.luau, PartFactory.luau   procedural 3D models built from parts
src/server/               Data, Game, Launch, Contraption, Shop, Live, Social, World, Remotes, Main
src/client/               Client, Ui, Hud, Panels, LaunchFx, WorldFx, Tutorial, Main
tests/                    headless Luau unit tests for the shared math
```

## Build

```
rojo build default.project.json --output build/BuildAContraptionForPets.rbxl
```

Open the place in Roblox Studio (or `rojo serve` + the Rojo Studio plugin) and press Play.

## Tests

```
python3 tests/gen_tests.py
luau build/tests.lua
```

## Before going live

1. Creator Dashboard -> your experience -> Game Passes: create the passes listed in `src/shared/Config/Shop.luau` and paste each id into `gamePassId` (0 means not on sale yet).
2. Developer Products: create the products in the same file and paste each id into `productId`.
3. `src/shared/Config/Live.luau`: set `groupId` to your Roblox group id for the +10% group bonus.
4. `src/shared/Config/Audio.luau`: paste your uploaded audio ids (0 = silent).

## Publishing

Pushing to `main` runs CI (`.github/workflows/ci.yml`): selene lint, shellcheck, the headless unit tests, then a Rojo build whose `.rbxl` is attached to the run as the `BuildAContraptionForPets.rbxl` artifact.

To publish a version to Roblox from GitHub, add these repository secrets (Settings -> Secrets and variables -> Actions) and run the **Publish** workflow (Actions -> Publish -> Run workflow):

| Secret | What it is |
| --- | --- |
| `ROBLOX_API_KEY` | A key made under your user account at create.roblox.com/dashboard/credentials: API `universe`, operation `publish` (`universe:publish`), on the experience. For a save without publishing, `universe-places` / `write` instead. |
| `ROBLOX_PLACE_ID` | Creator Dashboard -> Creations -> your place; the number in `.../places/<placeId>/configure`. |
| `ROBLOX_UNIVERSE_ID` (optional) | Creator Dashboard -> Creations -> your experience; the number in `.../experiences/<universeId>`. Tried only as a fallback on the Places v1 endpoint. |

The workflow runs `scripts/publish.sh`, which uploads the built place with the Open Cloud Assets API (`PATCH /assets/v1/assets/{placeId}`, falling back to `POST /universes/v1/{universeId}/places/{placeId}/versions`). The same script works locally:

```
ROBLOX_API_KEY=... ROBLOX_PLACE_ID=... bash scripts/publish.sh
```

Add `SAVE_ONLY=1` to save a version without publishing it.

## Not in v1

Trading, seasons, PvP, paid random pets. No pet, capsule or crate is sold for Robux; Robux buys permanent passes, cosmetics, coins and timed boosts only.
