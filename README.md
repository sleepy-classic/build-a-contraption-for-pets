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

`Places_CreatePlaceVersionApiKey` (Open Cloud: POST /universes/v1/{universeId}/places/{placeId}/versions?versionType=Published) with an API key that has universe.place:read/write and universe read. Upload the built `build/BuildAContraptionForPets.rbxl` to the existing universe and place.

## Not in v1

Trading, seasons, PvP, paid random pets. No pet, capsule or crate is sold for Robux; Robux buys permanent passes, cosmetics, coins and timed boosts only.
