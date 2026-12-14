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
- [x] Studio opened, Rojo plugin verified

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
- [x] Studio smoke: 20 ProfileStore.Mock leave/rejoin cycles with no loss

### Notes

- ProfileStore runs against `ProfileStore.Mock` in Studio (`ProfileConfig.UseMockInStudio`) so playtests do not need API access. Published servers use the live store.
- Load order: `StartSessionAsync` → `Reconcile` → migrate → sanitize → replace `profile.Data` → sync. Nothing else mutates profiles directly; economy/inventory services will own writes in M3.
- `RateLimiter`/`NonceCache` methods now use explicit `self` types so strict analysis can check call sites.

## 2026-12-13 — M1-04 Round lifecycle

- [x] Pure `StateMachine`, guarded transitions, and transition logs
- [x] Shared single-Heartbeat `Scheduler` with cancellable, prioritized tasks
- [x] Pure `RoundDirector` with config-driven durations and 10-round fake-clock coverage
- [x] Thin `RoundService` adapter broadcasts server snapshots through `Round/State`
- [x] 61-entry, 10-round transition simulation; 12-player hunt duration is 200s
- [x] Server/Studio cap set to 12; placeholder `MapDef.MaxPlayers` set to 12
- [x] Headless Studio smoke passed: ProfileStore.Mock 20-cycle persistence plus 10 round cycles

### Launch map requirement

The project content target is at least 12 maps, and every map must support the 12-player server cap.
The placeholder map satisfies the capacity contract now; real geometry and spawn/OOB work remain M1-06,
with additional authored maps landing after M2-07 rather than reducing the launch target.

## 2026-12-13 — M1-05 Roles and pity

- [x] Config-driven weighted role allocator
- [x] Volunteer boost, pity, recent-pair exclusion, and two-hunter formula
- [x] Thin `RoleService` with validated volunteer remote handling
- [x] Server-owned pity/profile updates through `PlayerDataService`
- [x] Live `RoundService` role assignment hook at `RoleReveal`
- [x] 60-round fairness and anti-clumping unit simulation
- [x] Studio smoke includes the 12-player two-hunter check

## 2026-12-13 — M1-06 Maps, OOB, and recovery

- [x] 12-map horror catalog: Manor, Asylum, Catacombs, Camp, Observatory, Carnival, Chapel, Station, Forest, Motel, Laboratory, and Mines
- [x] Every map declares 12-player capacity and 3 zone stages
- [x] Server-owned `MapService`, atomic map cloning, spawn ring, and Trove cleanup
- [x] Shared-scheduler OOB sweep every 2 seconds with 6-second grace
- [x] Nearest safe-sample recovery using server-owned `PivotTo`
- [x] Low-part generated geometry adapter and mobile/streaming budgets
- [x] Map catalog unit coverage for spawns, bounds, themes, and 12-player invariants
- [x] Studio smoke validates all 12 map definitions
- [x] Player-ready pass: 96×96 connected blockouts, hideable covers, landmarks, 3 zone stages, and map atmosphere
- [x] Readiness audit: floor, landmark, 12 spawns, 3 zones, 12-player cap, and 700-part budget

## 2026-12-13 — M1-07 Combat boundary

- [x] Config-driven claw damage, range, cone, windup, cooldown, i-frame, and morph padding
- [x] Pure `HitValidator` for range, 100-degree cone, LOS, and morph padding
- [x] Server-authoritative claw intent handling during HuntPhase
- [x] Server health, i-frame, elimination, and spectator entry
- [x] 1,000 random attack-intent fuzz validation
- [x] Studio smoke validates combat config and front-claw hit context

## 2026-12-13 — M1-08 HUD, mobile controls, and closeout

- [x] Mobile-first round HUD: state, timer, role, alive count, and claw button
- [x] Results card and round-result remote payload
- [x] Economy payout stub for participation, escape, elimination, sweep, and MVP
- [x] 10-round Studio soak assertion reaches round 10
- [x] Strict Luau, lint, 88 unit tests, and Studio smoke pass

## Solo playability extension

- [x] One-human servers can enter the normal round state machine without changing roster counts
- [x] Human is Hider; server builds a Stalker NPC and uses pathfinding to detected/last-seen positions
- [x] Detection chance scales with distance and sprinting, and is reduced by crouching
- [x] Solo proximity sends tiers only; hunter coordinates remain server-side
- [x] Studio smoke builds and validates the NPC rig; 155 unit tests pass

## M1 complete

All M1 slices through M1-08 are complete. The milestone is ready for tag `m1-done`; M2 begins with hider/stalker class depth.

## 2026-12-13 — Slice 2A runtime and UI

- [x] Server-authoritative map vote service and tie/least-played fallback
- [x] Lobby vote UI with 12 map buttons and vote tally updates
- [x] Server-computed hunter pity meter and lobby/UI sync
- [x] Validated ability intent remote
- [x] Server ability cooldown and class/role gate service
- [x] Hider/stalker runtime hooks for burst, morph, decoy, sweep, bloodscent, lunge, hound, and echo
- [x] Unit coverage for vote, pity, abilities, hider/stalker classes, gadgets, morph, and private lobbies
- [x] 110 unit tests passing; strict analysis, lint, build, verification, and Studio smoke pass

## 2026-12-13 — M2-05 Noise and proximity

- [x] Shared-scheduler NoiseService with 4 Hz proximity updates
- [x] Tier 0–3 distance rules and spatially culled noise events
- [x] Footstep emitter and tier-only client tension controller
- [x] 114 unit tests passing; Studio smoke and verification pass

## 2026-12-13 — M2-06 Zones and escalation

- [x] Pure three-stage zone threshold rules
- [x] Stage1/2/3 radii and hunt escalation flags
- [x] Server ZoneService registered on the shared scheduler
- [x] 117 unit tests passing; Studio smoke and verification pass

## 2026-12-13 — M2-07 Map vote and 12-map roster

- [x] Server vote tally integrated with round loading
- [x] Least-played tie fallback and random tied fallback
- [x] 12-map allowlist and player-ready Studio audit
- [x] 118 unit tests passing; verification gate pass

## 2026-12-13 — M2-08 Two hunters and spectators

- [x] Two-hunter activation at 10+ players
- [x] Highest-pity living-hider replacement rules
- [x] Prep 10-second and hunt 20-second reassignment grace constants
- [x] Deterministic spectator follow target and cycle rules
- [x] Mid-round join enters spectator state with no reward eligibility
- [x] 122 unit tests passing; Studio smoke and verification pass

## 2026-12-13 — M2-09 Anti-cheat, settings, and analytics

- [x] Three-second movement audit with snap and 3-strike/4th-kick enforcement
- [x] Versioned round-state and join-funnel analytics events
- [x] Server-owned settings mutation for accessibility and controls
- [x] Mobile settings UI for reduced gore and colorblind modes
- [x] 126 unit tests passing; Studio smoke and verification pass

## 2026-12-13 — M3 Economy ledger foundation

- [x] GDD payout sources implemented: participation, survival, escape, stun, decoy bait, eliminations, sweep, first win, and MVP
- [x] Lobby-size and escape-streak multipliers
- [x] VIP and server 2× payout modifiers
- [x] Server-ledger Coin/Shards add, spend, clamp, duplicate conversion, and 1,000-transaction conservation tests
- [x] 131 unit tests passing; Studio smoke and verification pass

## 2026-12-13 — M3 Inventory, quests, mastery, crates, and receipts

- [x] Inventory/equip rules, quest UTC/claim rules, mastery and battle-pass progression rules
- [x] Crate odds and duplicate-shard conversion
- [x] Server EconomyService, InventoryService, QuestService, MasteryService, and receipt-safe MonetizationService
- [x] Product IDs remain zero until supplied from Roblox Creator Hub
- [x] 139 unit tests passing; strict analysis, verification, and Studio smoke pass
- [x] Atomic quest claim checks completion and prevents duplicate reward grants
- [x] One UTC daily reroll, validated by PlayerDataService
- [x] Crates award catalog items or duplicate Shards and save atomically
- [x] Shop buys use server catalog prices and atomic profile purchase mutation

## 2026-12-13 — M4 Live ops foundations

- [x] Live-ops targets and feature flags
- [x] Localization scaffold for 5 locales
- [x] Moderation report validation and permissioned admin audit rules
- [x] Weekly leaderboard sort rules
- [x] Paid-random/live-performance/release gates in launch rules
- [x] 143 unit tests passing; strict analysis, verification, and Studio smoke pass

## 2026-12-13 — M3/M4 Meta UI runtime

- [x] Mobile Shop, Quest, Battle Pass, and Onboarding panels
- [x] Report/leaderboard remotes and server handlers
- [x] Server-only leaderboard score updates
- [x] 146 unit tests passing; strict analysis, verification, and Studio smoke pass

## 2026-12-13 — M3/M4 Meta runtime UI

- [x] Server shop purchase handler with server-owned prices and quantities
- [x] Onboarding tutorial completion profile mutation
- [x] Mobile Shop, Quest, Battle Pass, and Onboarding panels
- [x] Report and leaderboard remotes/runtime handlers
- [x] 149 unit tests passing; strict analysis, verification, and Studio smoke pass
- [x] Shop buys now use atomic server-price/profile mutations
- [x] Quest claims check completion and save rewards atomically; reroll limited to one daily
- [x] Crates consume inventory and award catalog items or duplicate Shards atomically
- [x] Receipt idempotency is persisted before PurchaseGranted; pass ownership rechecked on join
- [x] Duplicate receipts are acknowledged before server-wide cooldown checks; 2× receipt application is serialized
- [x] 157 unit tests, strict Luau analysis, verification, and Studio smoke pass

## 2026-12-14 — Runtime boot verification and playability fix

- [x] Studio smoke now boots `NetServer` plus all 26 Knit services and fails on any `LogService` error
- [x] Fixed 11 server signals created with `Knit.CreateSignal()`, which returns a `Client`-table marker rather than a usable signal
- [x] `RoundService` now reaches its scheduler registration, so `Round/State` broadcasts and rounds advance
- [x] Quest, role, map, combat, economy, and profile signals now `Signal.new()`; quest handlers register
- [x] `NetServer.On` returns an owned cleanup function; `RoleService` no longer passes `nil` to its Trove
- [x] Runtime smoke loads and unloads a real map and verifies hunter/safe spawns
- [x] Added a lobby floor and `SpawnLocation`; the intermission no longer drops players into the void
- [x] Studio smoke asserts the lobby model, floor, and spawn exist in the built place
- [x] Negative control confirmed the boot gate fails on spawned errors, then was removed
- [x] 157 unit tests, strict Luau analysis, verification, and the expanded Studio smoke pass
- [x] Staging recreated on universe `10787420710` / place `95468650652970` and published at revision `3`

## 2026-12-14 — Presentation pass: lighting, horror maps, cozy lobby, rounded HUD

- [x] Added a per-map `Lighting` profile to every `MapCatalog` entry (clock time, brightness, ambient, fog, density, bloom)
- [x] New `MapEnvironment` applies the active map profile, atmosphere, colour grade, and bloom, then clears only map-tagged effects
- [x] New `MapDecor` gives each of the 12 maps a themed prop set (fireplaces, pews, cryo pods, carnival tents, mine carts, etc.) plus lanterns, bulbs, signs, trees, and one theme light per map
- [x] `MapGeometry` now builds ceilings with a central skylight, corner alcoves, and calls `MapDecor.Build`; every map still passes the ≤700-part audit
- [x] New `LobbyBuilder` rebuilds the lobby as a cozy lodge: timber floor, fireplace with particle flames, couches, rug, bookshelves, plants, string lights, sconces, and a sign
- [x] Lobby-only instances (lounge, spawn pad) are parked in `ServerStorage` during a round so they cannot overlap the arena floor or z-fight with it
- [x] New `LobbyEnvironment` restores warm dusk lighting on server start and after every map unload
- [x] Global `Lighting` defaults and lobby floor materials updated in `default.project.json` (Future lighting, warm practical baseline)
- [x] New `UiKit` shared style: rounded cards, UI strokes, gradients, pills, icon badges, and a colour palette
- [x] Reworked round HUD with rounded status cards, a right-side action rail (claw + flashlight), and a styled results card
- [x] Map voting moved to a rounded right-side panel with a scrollable two-column grid of 46 px colour-coded map cards and icons
- [x] Meta nav moved to a left icon rail; settings gained a right-side gear button and styled panel
- [x] New `TensionController` start-up with red edge vignette driven by `Hunt/Proximity`
- [x] New local `FlashlightController`: camera-following spotlight, **F** / LIGHT button, hunt-phase only, no new remotes or authority
- [x] Unit tests cover lighting profile ranges, roster variety, and decor-builder coverage for all 12 maps (160 tests)
- [x] Studio smoke covers lobby build/lighting, map decor/ceiling/lights, lobby parking during a round, lighting restore on unload, and every new UI panel plus the flashlight rig
- [x] Strict Luau analysis, verification, and Studio smoke pass
- [x] Rebuilt `build/staging.rbxlx` and published the presentation pass: revision `7`, `isPublished: true`

## Staging publication

- [x] Previous universe `10787337555` / place `98377939933229` was retired after repeated `PlaceOngoingTeamCreateSession` upload failures
- [x] Staging recreated as universe `10787420710` "AsymetricStalker" / place `95468650652970`
- [x] Place `95468650652970` published via Open Cloud: revision `7`, `isPublished: true` (presentation pass from commits `f843913`, `ad619ea`, `4cfd07d` and the UI clearance fix)
- [x] Published the mode/UI/hiding pass as revision `8`, `isPublished: true` (commit `2272abe`)
- [x] `scripts/publish-staging.mjs` retargeted to `95468650652970`; rebuild `build/staging.rbxlx` before each publish (the publisher uploads the existing file)
- [ ] Creator Hub visibility/server cap confirmation; production build, real-device multiplayer soak, compliance approval, and 72-hour metrics remain external/manual gates

## 2026-12-14 — Mode choice, responsive UI, and physical hiding props

- [x] Server-owned Solo/Multiplayer selection with nonce-validated `Round/ChooseMode`; the round director stays in `WaitingForPlayers` until the roster qualifies and every player has chosen
- [x] Solo requires one human explicitly selecting Solo; multiplayer requires four or more and every connected player selecting Multiplayer; a new arrival invalidates solo and cannot enter an active round
- [x] Added four themed, physical, openable hiding containers to each map (wardrobes, lockers, reliquaries, supply crates, equipment cases, prop trunks, confessionals, booths, blinds, closets, freezers, and ore bins)
- [x] Server-owned ProximityPrompt interactions open/close doors, hide/leave living Hiders, restore movement on exit/death/map unload, and block hunter attacks on hidden targets
- [x] Map decor now has collision-aware solid set dressing and solid zone barricades; hiding props and maps remain within the 700-part audit
- [x] Shared `UiKit` caps text sizes and resizes against the viewport; mode, settings, vote, meta, HUD, and hide panels now scale responsively
- [x] Wired panel close/cancel controls, mode-choice feedback, hide/leave touch control, and server notification toasts
- [x] Added ModeRules/HideSpotRules unit specs and Studio checks for mode-gated startup, prompts, physical doors, and responsive selection UI
- [x] Verification passed: Rojo build, StyLua, Selene, 166 Lune tests, and headless Studio smoke

### Next

- [x] Rebuilt and published this verified source to staging revision `8`; Creator Hub must still make the experience Public and confirm the server cap is 12
- [ ] Playtest Solo with a human, multiplayer with 4+ clients, mode-switch/join-in-progress edge cases, and all hide spot interactions on desktop and a real mobile device
- [ ] Recheck collision/pathfinding quality and 60 FPS on real devices; automated Studio smoke does not replace a multiplayer/device soak

## 2026-12-14 — Environment Batch 1: collision/lighting audits + Lobby safehouse

- [x] Replaced deprecated `Lighting.Technology` with `LightingStyle.Realistic` and `PrioritizeLightingQuality`; added profile-driven Atmosphere, ColorCorrection, Bloom, and subtle mobile-safe DepthOfField
- [x] Expanded the audit for part cap, embedded scripts, collision exemptions, structural collision, collision groups, MeshPart collision fidelity/proxy flags, exact duplicate geometry, tagged spawns/hideables/covers/landmark/zones, OOB bounds, and per-map lighting
- [x] Added 12 `MapSpawn` attachments per map; covers are tagged `HideableProp`/`MorphProp`/`CoverSpot`; central landmarks and all three zone stages are tagged; maps now carry OOB min/max attributes
- [x] All generated map props are solid by default, with only explicit foliage/particle/morph-trigger exemptions; skylight glass seals the central roof opening while remaining collidable
- [x] Rebuilt the Lobby as a steel-and-timber safehouse with an entry shell and sealed roof, collidable glass windows, information boards, private-lobby terminal, warm hearth/cold control lighting, and a collision-safe exploration route
- [x] All 12 maps and the Lobby pass: 0 unauthorized scripts, 0 unapproved non-collidable parts, 0 structural collision misses, 0 collision-group mismatches, 0 invalid MeshPart collision shapes, and 0 exact duplicate geometries
- [x] Reverification passed: Rojo build, StyLua, Selene, 169 Lune tests, Luau LSP with Roblox definitions, and the headless Studio map audit

| Location | BaseParts | Audit |
|---|---:|---|
| Lobby | 166 | Pass |
| Blackwood Manor | 156 | Pass |
| Abandoned Asylum | 127 | Pass |
| Flooded Catacombs | 122 | Pass |
| Fogwood Camp | 138 | Pass |
| Silent Observatory | 127 | Pass |
| Drowned Carnival | 134 | Pass |
| Ashen Chapel | 159 | Pass |
| The Underground Station | 123 | Pass |
| Red Forest | 148 | Pass |
| Dead Motel | 117 | Pass |
| Snowbound Laboratory | 119 | Pass |
| The Hollow Mines | 126 | Pass |

- [x] Batch 2 complete: Blackwood Manor, Abandoned Asylum, Flooded Catacombs, and Fogwood Camp theme pass (exact counts and fixes below)

### Batch 2 generated part counts and fixes

| Map | BaseParts | Theme-specific changes | Audit |
|---|---:|---|---|
| Blackwood Manor | 201 | Wainscot/cornice frames, family portrait plaques, dining table/ledger/candle, warm candlelit atmospheric grade | Pass |
| Abandoned Asylum | 175 | Steel wall trim, four collidable medication lockers with doors/handles, cool desaturated medical grade | Pass |
| Flooded Catacombs | 166 | Stone wall framing, four connected support lintels, rubble piles, submerged blue atmospheric grade | Pass |
| Fogwood Camp | 190 | Timber wall trim, tent posts/ridge beams, three collidable supply crates, deeper woodland haze grade | Pass |

- [x] Each of the four maps retained 12 tagged spawns, 8 tagged hide/cover props, 3 tagged zone stages, central landmark and bounds; all four kept 0 unapproved noncollidable parts, 0 exact duplicate geometry, and ≤1 shadowed hero light
- [x] Verification passed after Batch 2: Rojo build, StyLua, Selene, 169 Lune tests, Luau LSP, and Studio map audit

- [x] Batch 3 complete: Silent Observatory, Drowned Carnival, Ashen Chapel, and The Underground Station theme pass (exact counts and fixes below)

### Batch 3 generated part counts and fixes

| Map | BaseParts | Theme-specific changes | Audit |
|---|---:|---|---|
| Silent Observatory | 139 | Paired survey consoles with instrument displays and controls, star-chart details, cool violet astronomical lighting grade | Pass |
| Drowned Carnival | 159 | Static Ferris wheel landmark with rim, spokes, supports and gondolas; drowned midway pink/teal lighting grade | Pass |
| Ashen Chapel | 182 | Mullioned stained-glass windows, stone buttresses, carved altar reredos and confessional booth, soot-warm sanctuary grade | Pass |
| The Underground Station | 134 | Overhead platform girders, ticket cabinets/screens, illuminated route board, sickly green transit grade | Pass |

- [x] Each of the four maps retained 12 tagged spawns, 8 tagged hide/cover props, 3 tagged zone stages, central landmark and bounds; all four kept 0 unapproved noncollidable parts, 0 exact duplicate geometry, 0 collision-group mismatches, and ≤1 shadowed hero light
- [x] Studio audit reported 0 unauthorized scripts, 0 structural collision misses, 0 invalid mesh collision setups, and valid roof/bounds/lighting on all four maps
- [x] Verification passed after Batch 3: Rojo build, StyLua, Selene, 169 Lune tests, Luau LSP, and Studio map audit

### Next

- [x] Batch 4 complete: Red Forest, Dead Motel, Snowbound Laboratory, and The Hollow Mines theme pass

### Batch 4 generated part counts and fixes

| Map | BaseParts | Theme-specific changes | Audit |
|---|---:|---|---|
| Red Forest | 156 | Forest gate lintel, rune markers, six-tree perimeter and shrine/crystal landmark | Pass |
| Dead Motel | 124 | Reception awning, motel wall/doors, pool court, ice machine and vacancy bulbs | Pass |
| Snowbound Laboratory | 126 | Cryo bays, laboratory service rail, sample shelves and warning aisle | Pass |
| The Hollow Mines | 135 | Timber mine portal, ore pallets, cart, rails, rock field and lantern landmark | Pass |

- [x] Batch 4 maps passed collision, scripts, shell, OOB, lighting, spawn, zone, hideable, cover and signature-landmark smoke checks
- [x] Lobby/character reset slice passed: combat health/alive state and hiding state reset at round boundaries
- [x] Solo stalker lifecycle slice passed: NPC is absent outside HuntPhase and created only for an active solo map

### Lobby and responsive UI correction pass

- [x] Lobby shell audit now verifies a collidable floor, back wall, side walls, roof, and title plaque facing into the lounge
- [x] Loveseat orientation corrected toward the central seating circle; title plaque moved clear of the fireplace chimney
- [x] Server lighting no longer attempts the non-scriptable `LightingStyle`; Realistic remains place-level configuration and quality is prioritized in runtime lighting
- [x] HUD status cards are grouped into a stable scaled stack; timer, mode, vote, settings, meta, notification, hide, and results panels use fixed production-sized bases with safe viewport scaling
- [x] Meta rail changed to an explicit centered menu toggle and separated onboarding from automatic modal stacking
- [x] Studio and unit smoke pass map and lobby wall/roof/collision checks, and the Rojo verification place opens and boots successfully

### Live beta verification

- [x] A nonce-aware live Solo request entered `Intermission`, progressed through the round timeline, reached `HuntPhase`, and spawned `Workspace.SoloStalker`
- [x] The live mode UI changed to `MODE · AFTER ROUND` after Solo HuntPhase
- [x] `ModeService:KnitStart` and `Round/ChooseMode` startup/remote registration were verified in Studio smoke and Play mode console output
- [x] Strict Luau analysis passed; 172 unit/build tests passed; all 12 maps and Lobby smoke passed
- [x] iPhone 17 Pro portrait viewport verified at `401×778`; Galaxy A06, iPad, and Xbox landscape viewports were verified
- [ ] Real external multiplayer Roblox Player soak with 4–12 simultaneous users remains a manual beta step
- [ ] 10 real-time multiplayer rounds on live servers remain a manual beta step
