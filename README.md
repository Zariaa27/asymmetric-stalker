# AsymmetricStalker

Asymmetric 1vN hide-and-seek / stalker rounds for Roblox. Server-authoritative, mobile-first.

**Status:** playable local/staging candidate for hands-on testing; monetization setup and release gates are not complete.

## Quick start

```powershell
rokit install        # pinned toolchain from rokit.toml
wally install        # restore package dependencies
rojo build default.project.json -o build/game.rbxlx
rojo serve           # live sync into Studio
```

Open `build/game.rbxlx` in Studio, or use the Rojo plugin with `rojo serve`. For a guided solo or multiplayer playtest, see [`docs/PLAYTEST_GUIDE.md`](docs/PLAYTEST_GUIDE.md).

## Verify

```powershell
node scripts/verify.mjs
node scripts/studio-smoke.mjs  # fresh local place + logged-in Studio, 20 data cycles + 10 rounds
```

The server cap is 12 players, and the launch map target is at least 12 maps. Every map must
declare `MaxPlayers = 12` and pass 12-player reachability/spawn checks.

Or run the steps individually:

```powershell
rojo build default.project.json -o build/verify.rbxlx
stylua --check src tests
selene src tests
lune run tests/run
```

## Docs

| File | Contents |
|---|---|
| `docs/GDD.md` | Game design + technical plan (timeline, kits, economy, data, remotes) |
| `docs/ROADMAP.md` | Milestones and per-slice acceptance criteria |
| `docs/ARCHITECTURE.md` | Authority, remote conventions, data flow, budgets |
| `docs/DECISIONS.md` | ADRs |
| `docs/PROGRESS.md` | Living build log |
| `docs/PLAYTEST_GUIDE.md` | Local Studio and staging playtest steps, known limitations, feedback template |
| `AGENTS.md` | Rules every agent session follows |

## Layout

```
src/ReplicatedStorage/Shared/   config, net, util, types
src/ServerScriptService/        bootstrap + services + systems
src/StarterPlayer/              bootstrap + controllers + UI
src/ServerStorage/Maps/         map models and MapDef modules
tests/                          Lune specs
```
