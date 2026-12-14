# Decisions (ADRs)

Short records of choices that are expensive to reverse.

## ADR-001 — Knit for lifecycle
**Status:** accepted
**Decision:** Use Knit services/controllers for start/stop lifecycle and dependency order,
plus a typed `Net` facade for remotes.
**Why:** Battle-tested pattern, fast onboarding, clean teardown.
**Cost:** Knit is maintenance-mode. The facade keeps gameplay code independent enough to swap.

## ADR-002 — No RemoteFunctions
**Status:** accepted
**Decision:** All request/response uses RemoteEvents with a nonce.
**Why:** Blocking invokes are a mobile latency and exploit footgun; nonces give
at-most-once semantics without yields.

## ADR-003 — ProfileStore for persistence
**Status:** accepted
**Decision:** One profile per player, session-locked, schema v1 in `docs/GDD.md` §3.2.
**Why:** Session locking prevents duping on rejoin; mature reconciliation.

## ADR-004 — Server-authoritative combat with client feel
**Status:** accepted
**Decision:** Client sends an attack intent; server builds the hitbox from the server root.
Client plays animation immediately and shows a hit marker on confirmation.
**Why:** No client damage path, while the 0.18s windup hides RTT.

## ADR-005 — Static zone stages instead of a shrinking mesh
**Status:** accepted
**Decision:** Each map ships 3 authored zone stages toggled by the server.
**Why:** Zero per-frame cost, no physics, deterministic map design, mobile-friendly.

## ADR-006 — Proximity tier instead of hunter position
**Status:** accepted
**Decision:** Hiders receive a 0–3 proximity tier at 4 Hz, never coordinates.
**Why:** Removes the wallhack surface while keeping tension audio meaningful.

## ADR-007 — Config-driven numbers
**Status:** accepted
**Decision:** All tuning values live in `Shared/Config`; code reads, never hardcodes.
**Why:** Live tuning and A/B tests without code changes.

## ADR-008 — No Robux → Coins at launch
**Status:** accepted
**Decision:** Coins are earn-only; Robux buys cosmetics, crates/keys, and convenience.
**Why:** Protects faucet/sink balance and reduces paid-random-item compliance surface.

## ADR-009 — Mimic-only morphing
**Status:** accepted
**Decision:** Prop morphing is the Mimic class ability, not universal.
**Why:** Universal morphing creates Prop Hunt-style stalemates; class-based keeps Hunter
counterplay meaningful.

## ADR-010 — Sanitize profiles on load, allowlist every ID
**Status:** accepted
**Decision:** Every loaded profile is reconciled, migrated, then rebuilt field by field against
`ProfileConfig` bounds and `CosmeticCatalog` allowlists before the server uses it.
**Why:** Corrupt or old saves cannot inject unknown items, NaN currency, or extra keys; removing
an item from the catalog removes it from saves on the next load.
**Cost:** Every new persistent field must be added to the schema, sanitizer, and specs in one change.

## ADR-011 — ProfileStore.Mock in Studio
**Status:** accepted
**Decision:** `PlayerDataService` swaps to `ProfileStore.Mock` when `RunService:IsStudio()` and
`ProfileConfig.UseMockInStudio` is true.
**Why:** Studio often lacks DataStore access; mock sessions still exercise the full load/save path
and survive leave/rejoin inside one playtest session.
**Cost:** Studio data is not the live profile; integration checks that need persistence run in a
published test place.

## ADR-012 — Single scheduler and pure round director
**Status:** accepted
**Decision:** Gameplay systems register prioritized work with one shared `Scheduler`; round flow is
a pure `RoundDirector` with an injected clock and `StateMachine`, while `RoundService` only adapts
Knit lifecycle and networking.
**Why:** A single Heartbeat loop keeps the 60 FPS target predictable, and a pure director makes
phase timing and the 10-round/empty-server paths deterministic and testable.

## ADR-013 — Twelve-map launch floor
**Status:** accepted
**Decision:** The released game will have at least 12 maps, and each `MapDef` must declare
`MaxPlayers = 12` and pass 12-player reachability/OOB/teleport checks.
**Why:** Twelve-player support is a server and gameplay invariant, not a placeholder capacity target.
Maps can ship in milestone slices, but the launch roster must not fall below 12 maps.

## ADR-014 — Pure role allocator
**Status:** accepted
**Decision:** Weighted role selection and pity rules live in a pure `RoleAllocator` plus `RoleConfig`.
`RoleService` owns volunteer state and assignment events; `PlayerDataService` owns pity/profile writes.
**Why:** 60-round fairness tests can run without Roblox services, while live assignment remains
server-authoritative and profile mutations stay inside the data boundary.

## ADR-015 — Solo mode is an explicit AI-backed round
**Status:** accepted
**Decision:** A one-human server starts a separate solo loop with that human assigned Hider and one
server-owned AI Stalker. Detection is probabilistic, calculated server-side from distance, LOS, and
movement noise; the AI pathfinds only to a position it has detected. Solo rounds do not count as
multiplayer roster members and do not alter hunter pity.
**Why:** A single player can play a complete round without weakening public matchmaking fairness or
replicating hidden hunter coordinates. AI movement and detection are independent of client authority.
