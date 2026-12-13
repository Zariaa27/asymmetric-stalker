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

## Next

Milestone 1, slice M1-02: `Shared/Config`, `Net` facade, `RateLimiter`, nonce dedupe + tests.
Dependencies (Knit, ProfileStore, Trove, Signal, Promise) are added at M1-03.
