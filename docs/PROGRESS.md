# Progress

## 2026-12-13 — Environment setup

- [x] Git, Rokit, GitHub CLI, Roblox Studio installed via winget
- [x] `rokit.toml` pinned: Rojo 7.7.1, Wally 0.3.2, Lune 0.11.2, Selene 0.33.0, StyLua 2.7.0, luau-lsp 1.71.0
- [x] Repo initialized at `C:\Users\User\dev\asymmetric-stalker` (branch `main`, LFS for `*.rbxm`)
- [x] Rojo project scaffold, strict Luau config, StyLua/Selene config
- [x] `opencode.jsonc` permissions, reviewer subagent, `/verify`, `/milestone`, `/new-service`, `/review`
- [x] GDD, roadmap, architecture, decisions, AGENTS.md
- [x] Smoke test: build + format check + lint + Lune tests
- [x] VS Code extensions: Rojo, Luau LSP, StyLua, Selene
- [x] Roblox Studio installed; Rojo plugin copied to `%LOCALAPPDATA%\Roblox\Plugins\Rojo.rbxm`
- [x] Private GitHub repo: https://github.com/Zariaa27/asymmetric-stalker
- [x] First commit pushed (`main` tracks `origin/main`)
- [ ] Studio opened, Rojo plugin verified

## 2026-12-13 — M1-02 Net boundary + pure utilities

- [x] `GameConfig` moved to `Shared/Config/`; added `NetConfig`
- [x] `RateLimiter` token bucket with injectable clock, cleanup, per-key isolation
- [x] `NonceCache` bounded TTL cache with oldest-first eviction
- [x] `Validators` pure payload validators (strings, ranges, enums, shapes, nonces, vectors)
- [x] `Definitions` registry: 15 S2C + 12 C2S remotes with rate limits, nonce flags, validators
- [x] `NetServer` / `NetClient` facade: no RemoteFunctions; validate → rate limit → nonce → handler
- [x] 23 Lune tests passing, including a 1,000-payload validator fuzz
- [x] Verification gate green: build, StyLua, Selene, Lune

## 2026-12-13 — M1-03 Player data, persistence, and sanitizer

- [x] Wally dependencies pinned: Knit 1.7.0, ProfileStore 1.0.3, Trove 1.8.0, Signal 2.0.3, Promise 4.0.0
- [x] `default.project.json` mounts `Packages` and `ServerPackages`; CI restores both
- [x] `PlayerData` schema v1: fresh template, ordered migration chain, `DataVersion` gate
- [x] `ProfileSanitizer`: pure rebuild with catalog allowlists, clamps, enum fallback, idempotent
- [x] `CosmeticCatalog` + `ProfileConfig` allowlists and bounds (empty until content ships)
- [x] `PlayerDataService`: session lock, Studio mock, sanitize on load, `Profile/Sync`, release, `BindToClose` flush
- [x] Knit server/client bootstrap; `NetServer` starts before services; client starts `NetClient`
- [x] 41 Lune tests; `luau-lsp analyze` clean against Roblox global types
- [ ] Studio playtest: 20 leave/rejoin cycles with no loss (manual; pending)

### Notes

- ProfileStore runs against `ProfileStore.Mock` in Studio (`ProfileConfig.UseMockInStudio`) so playtests do not need API access. Published servers use the live store.
- Load order: `StartSessionAsync` → `Reconcile` → migrate → sanitize → replace `profile.Data` → sync. Nothing else mutates profiles directly; economy/inventory services will own writes in M3.
- `RateLimiter`/`NonceCache` methods now use explicit `self` types so strict analysis can check call sites.

## Next

M1-04: `StateMachine`, `Scheduler`, `RoundService` full cycle on one map.
Acceptance: 10 rounds complete, zero unhandled errors, state log matches GDD §4.
The Studio leave/rejoin check for M1-03 stays open until the user runs it.
