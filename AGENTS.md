# AGENTS.md — AsymmetricStalker

Roblox asymmetric 1vN hide-and-seek / stalker rounds. Server-authoritative, mobile-first, 60 FPS target.

Read `docs/GDD.md` before gameplay work and `docs/ARCHITECTURE.md` before touching remotes, data, or authority. Current milestone and acceptance criteria live in `docs/ROADMAP.md`.

## Stack

- Rojo 7.7 + Rokit (pinned in `rokit.toml`)
- Knit services/controllers, ProfileStore persistence
- Strict Luau (`--!strict` on every module), Wally packages
- Selene + StyLua, Lune tests, GitHub Actions

## Commands

| Task | Command |
| --- | --- |
| Install pinned tools | `rokit install` |
| Restore packages | `wally install` |
| Build place | `rojo build default.project.json -o build/game.rbxlx` |
| Sourcemap for Luau LSP | `rojo sourcemap default.project.json -o sourcemap.json` |
| Format (write) | `stylua src tests` |
| Format (check) | `stylua --check src tests` |
| Lint | `selene src tests` |
| Tests | `lune run tests/run` |
| Live sync to Studio | `rojo serve` (run in your own terminal, never in an agent session) |

## Non-negotiable invariants

1. **No RemoteFunctions.** All request/response uses RemoteEvents with a `nonce` and server-side dedupe.
2. **Clients send intents, never state.** No client call may set damage, currency, cooldowns, roles, morph targets, or votes directly.
3. **Server owns the simulation.** `Humanoid.WalkSpeed`, `JumpPower`, health, hitboxes, gadget charges, morphs, and the round clock are server-set.
4. **Every remote is validated.** Type checks, enum whitelists, length clamps, ownership checks, per-player rate limit, and nonce dedupe before any effect.
5. **Config-driven numbers.** Gameplay values live in `src/ReplicatedStorage/Shared/Config/`, not scattered magic numbers.
6. **No `wait`, `spawn`, or `delay`.** Use `task.wait`, `task.spawn`, `task.delay`.
7. **No per-frame loops per system.** Register work with the shared `Scheduler`; one Heartbeat tick.
8. **Cleanup with Trove.** Every connection, instance, and thread has an owner that cleans it up.
9. **Profile schema changes require a migration and a `DataVersion` bump** in the same commit.
10. **Never edit `build/` or `place/`.** They are generated/local only.

## Repo layout

```
src/ReplicatedStorage/Shared/   config, net definitions, util, types
src/ServerScriptService/        Bootstrap + Server/Services + Server/Systems
src/StarterPlayer/              Bootstrap + controllers + UI
src/ServerStorage/Maps/         map models and MapDef modules
tests/                          Lune unit + integration specs
docs/                           GDD, roadmap, architecture, decisions, progress
```

Do not modify `src/ServerStorage/Maps/*.rbxm` unless the task explicitly is map work.

## Definition of done

1. `rojo build default.project.json -o build/verify.rbxlx` succeeds.
2. `stylua --check src tests` passes.
3. `selene src tests` passes.
4. `lune run tests/run` passes (new logic has a spec).
5. `docs/PROGRESS.md` updated with what changed and what is next.
6. Conventional commit (`feat:`, `fix:`, `chore:`, `test:`, `docs:`).

## Git workflow

- `main` stays green. One branch per milestone (`m1-core-loop`, `m2-depth`, ...).
- Tag milestone completion: `git tag m1-done`.
- Never force-push. Never rewrite published history.
- Commit after each passing verification gate, not once per session.

## Working with the agent

- Scope each session to one roadmap slice. State the acceptance checks up front.
- The agent must list files to be touched before editing.
- Run the verification gate before claiming completion.
- Use the `reviewer` subagent (`/review`) before milestone sign-off.
- If a task needs a design decision not covered here, stop and ask rather than inventing a convention.
