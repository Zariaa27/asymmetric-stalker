# Roadmap

Four milestones. Each slice below is one agent session. A slice is done only when its
acceptance checks and the verification gate in `AGENTS.md` pass.

## M1 — Core Loop Vertical Slice

| Slice | Scope | Acceptance |
|---|---|---|
| M1-01 | Toolchain, repo scaffold, docs, CI, smoke test | `rojo build`, StyLua, Selene, Lune all pass on a clean clone |
| M1-02 | `Shared/Config`, `Net` facade, `RateLimiter`, nonce dedupe | Malformed-payload fuzz: 1,000 payloads, 0 errors, 0 grants; unit tests for limits |
| M1-03 | Knit bootstrap, `PlayerDataService` (ProfileStore v1), sanitizer, migrations, `BindToClose` | 20 leave/rejoin cycles with no loss; schema round-trips; unknown IDs dropped |
| M1-04 | `StateMachine`, `Scheduler`, `RoundService` full cycle on one map | 10 rounds complete, zero unhandled errors, state log matches GDD §4; 12-player cap smoke passes |
| M1-05 | `RoleService` weight + pity (incl. 2-hunter formula), volunteer flag | 60-round sim within ±10%; no 0 or 3+ hunts in a 5-round window; complete |
| M1-06 | `MapService` placeholder map, spawn rings, OOB volumes, teleport recovery | OOB >6s teleports to nearest safe spawn; no player stuck outside geometry; 12-map catalog complete |
| M1-07 | `CombatService` + `HitValidator` (server hitbox, cone, LOS, i-frames), death, spectate | No client damage path; 1,000 attack intents validated; morphed-target padding test; complete |
| M1-08 | HUD (role, timer, alive count), results card, payout stub, mobile controls, soak test | 10-round soak at 6+ players; 55+ FPS mid-tier Android; one-handed play possible; complete |

**M1 done:** all slices above, tag `m1-done`, `docs/PROGRESS.md` current.

## M2 — Depth & Fairness

| Slice | Scope |
|---|---|
| M2-01 | Hider classes (Mimic, Sprinter, Tinkerer) + class select |
| M2-02 | Stalker classes (Warden, Stalker, Puppeteer) + abilities |
| M2-03 | Gadget system: decoy, flashbang, smoke, snare |
| M2-04 | Morph system + prop whitelist + prop check |
| M2-05 | NoiseBus + proximity tiers + heartbeat/audio |
| M2-06 | Escalation + 3 zone stages |
| M2-07 | Map vote + 2 additional maps | 12-map launch roster reached incrementally; every map supports exactly 12 players, then pass reachability audit |
| M2-08 | 2-hunter mode + spectator polish |
| M2-09 | Anti-cheat v2, settings, accessibility, analytics |

**M2 done:** 100-round sim median 3.2–3.8 min; <5% zero-elimination full-timer rounds;
at least 12 authored maps pass reachability and 12-player capacity checks; 60 FPS with FX on mobile;
every ability has abuse tests.

## M3 — Economy & Meta

Ledger + inventory + equip + catalog + shop; crates with disclosed odds and shards; daily and
weekly quests; mastery; streaks; game passes; dev products via MPS; profile migration v2;
feature flags; A/B hooks.

**M3 done:** 1,000-transaction audit conserved; receipts grant once; odds shown before
purchase; UTC resets correct; no purchasable stat advantage; 30-day economy sim stable.

## M4 — Live Ops & Launch

Battle pass; weekly leaderboards; onboarding; localization; live tuning and flags; moderation;
admin commands; soft-launch telemetry; performance/crash hardening; compliance; launch and
rollback runbooks.

**M4 done:** 72h soft launch crash-free >99%, D1 ≥25%, D7 ≥10%; zero P0 data loss; new map or
skin ships in <1 day via config; signed-off compliance checklist.
