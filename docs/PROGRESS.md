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

## Next

M1-03: Knit bootstrap, `PlayerDataService` (ProfileStore v1), sanitizer, `BindToClose`.
Add Wally dependencies at the start of that slice.
