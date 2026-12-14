# AsymmetricStalker — Game Design & Technical Plan

Asymmetric 1vN (2vN at large lobbies) hide-and-seek / stalker rounds for Roblox.
Server-authoritative, mobile-first, 60 FPS target. Rojo + Knit + ProfileStore.

**Locked architecture decisions**

- Knit for service/controller lifecycle, with a thin typed `Net` facade on top of remotes.
- **Zero RemoteFunctions.** All request/response uses RemoteEvents with a `nonce` plus server-side dedupe.
- Server owns truth, client owns feel. Clients send intents; the server validates, applies, and replicates.
- Non-goals for v1: trading, custom replication, paid stat advantages, procedural maps, cross-server matchmaking.

---

## 1. Core Gameplay Loop & Tension Mechanics

### 1.1 Round timeline

| # | Phase | 6 players | 12 players | Server behavior |
|---|---|---|---|---|
| 1 | `Intermission` | 25s | 25s | Shop/quests open, map vote in last 12s, volunteer-hunter toggle |
| 2 | `LoadingMap` | 4s | 4s | Clone map, preload assets, seat spawns, zone stage 1 |
| 3 | `RoleReveal` | 5s | 5s | Input locked, role + class cards |
| 4 | `PrepPhase` | 30s | 30s | Hiders free, hunter caged; hunter cam flyover for last 8s |
| 5 | `HuntPhase` | 180s | 200s | `180 + 5 × max(0, N − 8)`, escalation at 60/45/30/15s |
| 6 | `RoundOver` | 9s | 9s | Results, payout breakdown, MVP |

Total: 4:13 (6p) → 4:33 (12p). Public multiplayer min start: 4 players. Tuned band 6–12.
Second hunter at N ≥ 10, top two weighted picks independently.

**Solo mode:** when exactly one human is present and `SoloModeEnabled` is enabled, start a normal map round with the human as Hider and one server-owned AI Stalker. Detection is probabilistic and server-side, based on line of sight, distance, and sprint/crouch movement. The AI pathfinds to its last detected location; the client receives proximity tiers only. Solo rounds preserve the actual player count and do not affect multiplayer pity or role statistics.

**Solo mode:** when exactly one human is present and `SoloModeEnabled` is enabled, start a normal map round with the human as Hider and one server-owned AI Stalker. The solo AI only acquires the player after a server-side visibility/detection roll; chance increases with proximity and sprinting and falls while crouching. The AI uses server pathfinding to the last seen position, never streams target coordinates to a client. Solo rounds do not inflate player counts, hunter pity, or role statistics.

### 1.2 Hider kit

| Stat | Value |
|---|---|
| Walk / Sprint / Crouch | 16 / 24 / 7.5 studs/s |
| Morphed shuffle | 6 studs/s (breaks on sprint/jump) |
| Stamina | 100; sprint −14/s; jump −10; regen +9/s after 1.0s; exhausted 2.5s at 0 |
| Health | 100; claw 55 → 2 hits; 0.8s i-frames |
| On hit | Adrenaline: +3 speed for 2.5s, desaturate, 1.4s damage indicator |

**Noise emission** (server-authored, so muting a client changes nothing for others):

| Action | Radius |
|---|---|
| Sprint | 55 studs |
| Walk | 28 |
| Crouch | 9 |
| Jump / land | 20 |
| Gadget use | 15 self / 35 throwable |
| Morphed idle rustle | 25, every 12–18s by class |
| Stun / trap trigger | map-wide stinger |

**Hider classes**

| Class | Passive | Active |
|---|---|---|
| Mimic | Morph whitelisted props ≤ 1.6× body bounds | Morph, 18s CD (free in prep) |
| Sprinter | 130 stamina, silent landings | Burst +5 speed / 2s, 20s CD |
| Tinkerer | 2 gadget charges, 40% faster placement | Instant decoy deploy, 30s CD |
| Wraith (M2 stretch) | Footstep radius −40% | 2.5s invisibility while stationary, 25s CD |

**Gadgets** (1 slot default; 2nd via mastery L15 or the pass)

- Decoy: 20s footstep loop, throws 25 studs, 35s CD. +15 coins if the hunter attacks it.
- Flashbang: 1.6s stun + 1.2s whiteout on LOS, 2/round max, 45s CD.
- Smoke: 6s LOS block sphere, 30s CD, max 2 active.
- Snare: tripwire, 1.2s root, 1/round, loud on trigger.

**Proximity feedback:** server sends each hider a **tier only** (0–3) at 4 Hz, never hunter
coordinates. Tiers: >60 / 60–40 / 40–22 / <22 studs. Drives heartbeat BPM 60→130, music
crossfade, vignette, and tier-3 camera shake. This is the biggest anti-wallhack decision.

### 1.3 Hunter / Stalker kit

| Stat | Value |
|---|---|
| Base / chase speed | 17 / 19.5 (hider sprint 24 — chases won on corners and abilities) |
| Lunge | 0.45s dash at 32, 9s CD, 30 rage, 55 dmg + 30% slow for 1.5s |
| Claw | 55 dmg, 7 studs, 100° cone, 0.18s windup, 0.6s CD |
| Rage | 100 pool, +10/s, +15 per elimination |

| Class | Passive | Ability 1 | Ability 2 |
|---|---|---|---|
| Warden | Traps arm 30% faster | Sweep: 30-stud cone reveal 1.2s, 16s CD | Snare ×3, root 1.2s + ping |
| Stalker | Sees 4s sprint footprints | Bloodscent: last 3 noise breadcrumbs, 3s, 18s CD | Lunge |
| Puppeteer | — | Hound: AI decoy patrols to freshest noise 12s, 30s CD | Echo: fake rustle on nearby prop, 15s CD |

**Counterplay against unfair hiding spots**

1. Prop Check: 1.5s channel on a prop within 6 studs; fails if the hider moved.
2. Rustle: morphed hiders emit a 25-stud noise every 12–18s.
3. Reachability audit: only `Hideable`-tagged props inside navmesh/zone volumes are valid.
4. Auto-Expose: 10s stationary in an untagged/unreachable region → 5s glow → forced relocate.
5. Last-stand info: when 1 hider remains, hunter pings every 6s for 12s.

### 1.4 Late-round escalation

| Remaining | Event | Effect |
|---|---|---|
| 60s | The Hunt Tightens | Hunter +1.5 speed, hider stamina regen −20% |
| 45s | Zone Stage 2 | Outer barriers; outside = Exposed (glow + ping every 5s) |
| 30s | Sudden Death | Hunter radar blip every 12s (1.5s); hiders +2 Final Sprint |
| 15s | Zone Stage 3 | Hunter +2 speed, final ring, last-stand music |
| 0s | Survive | Remaining hiders escape → hider win; hunter paid per elimination |

Zones are pre-authored static stages toggled by the server. No per-frame shrink math, no physics.

---

## 2. Monetization & Retention Economy

### 2.1 Coins and Shards

| Source | Coins |
|---|---|
| Participation | 10 |
| Survival | 1 / 6s (cap 30) |
| Escape | 80 |
| Stun | 12 |
| Decoy bait | 15 |
| Elimination (hunter) | 30 |
| Full sweep | 120 |
| First win of day | 100 |
| Lobby multiplier | ×0.85 (6p) → ×1.15 (12p) |

Median hider round ≈ 150–190 coins. Crate = 300 coins → about one crate per 2 rounds.
Sinks: crates, skins, trails, emotes, morph skins, gadget skins, nameplates, radio stations.
Duplicates → Shards (10/20/40/80/160). Shard shop: Epic 600, Legendary 1500.
**No Robux → Coins at launch.**

### 2.2 Game passes (permanent, no combat stats)

| Pass | Price | Content | Guardrail |
|---|---|---|---|
| VIP | 499 R$ | +25% coins, tag, +1 daily quest, 2 emotes | No XP/stat effects |
| Hunter Bias | 349 R$ | +0.35 weight per missed round (cap +1.5) | Never overrides pity floor |
| Extra Gadget Slot | 299 R$ | 2nd gadget slot | Also unlockable at L15 |
| Radio + Emote Pack | 249 R$ | Lobby radio, 6 emotes | Cosmetic |

### 2.3 Developer products

| Product | Price | Rules |
|---|---|---|
| Be Next Hunter | 99 R$ | ×3 weight next assignment, one active, loses to pity floor |
| Server 2× Coins (30 min) | 1,299 R$ | Everyone in server; 1 per server per 2h |
| 3 Keys | 99 R$ | Opens crates without coins |
| 10 Keys | 279 R$ | Bundle |

### 2.4 Retention

- Daily: 3 quests (60–120 coins each), +1 key at 3/3, 1 reroll. Weekly: 5 quests → 500 coins + crate.
- Escape streak: 3/5/10 → 1.15/1.3/1.5 coin multiplier, resets on elimination.
- Stalker mastery: 20 levels per class, XP from playing that class, unlocks at 5/10/15/20.
- Battle Pass: 50 tiers / 8 weeks, free + premium, cosmetics and coin drops only.
- Visible hunter pity meter ("Hunter chance: 62%").
- 7-day login calendar, day 7 = crate.

**Compliance:** paid random items show odds before purchase. No paid item grants a gameplay
stat edge. MPS `ProcessReceipt` is idempotent by `PurchaseId`.

---

## 3. Rojo Project Structure & Data Architecture

### 3.1 `src/` tree

```
src/
├─ ReplicatedStorage/
│  ├─ Packages/                  Wally: Knit, ProfileStore, Trove, Signal, Promise
│  └─ Shared/
│     ├─ Config/                 GameConfig, RoundConfig, RoleConfig, HiderConfig,
│     │                          StalkerConfig, GadgetConfig, EconomyConfig,
│     │                          MonetizationConfig, QuestConfig, MasteryConfig,
│     │                          CosmeticCatalog
│     ├─ Net/                    Definitions, NetServer, NetClient
│     ├─ Util/                   StateMachine, Scheduler, WeightedRandom,
│     │                          SpatialHash, RateLimiter, TableUtil, Logger
│     ├─ Types/                  PlayerData, Round, Net
│     └─ Assets/                 MapDefs, TagNames
├─ ServerScriptService/
│  ├─ Bootstrap.server.luau
│  └─ Server/
│     ├─ Services/               Round, Map, Vote, Role, PlayerData, Economy,
│     │                          Inventory, Shop, Monetization, Quest, Mastery,
│     │                          Combat, Gadget, Morph, Noise, Zone,
│     │                          AntiCheat, Lifecycle
│     └─ Systems/                HitValidator, NoiseBus, SpectatorManager, LobbyTagger
├─ StarterPlayer/
│  ├─ StarterPlayerScripts/      Bootstrap + Controllers + UI
│  └─ StarterCharacterScripts/   FootstepEmitter, AnimationOverrides
└─ ServerStorage/
   └─ Maps/                      Map_BlackpineLodge, Map_CoralMotel, Map_Substation7
```

Wally installs to `/Packages` at the repo root; `default.project.json` maps it into
`ReplicatedStorage.Packages` once packages are added in Milestone 1.

### 3.2 ProfileStore schema (v1)

```lua
export type PlayerData = {
    DataVersion: number,
    Currencies: { Coins: number, Shards: number },
    Inventory: {
        Skins: { [string]: true }, MorphSkins: { [string]: true },
        Trails: { [string]: true }, Emotes: { [string]: true },
        Nameplates: { [string]: true }, GadgetSkins: { [string]: true },
        Gadgets: { [string]: true },
        Crates: { [string]: number }, Keys: { [string]: number },
    },
    Equipped: {
        HiderSkin: string, HunterSkin: string, Trail: string?,
        Emote: string?, Nameplate: string?, MorphSkin: string?,
        HiderClass: string, StalkerClass: string,
        Gadgets: { string }, RadioStation: string?,
    },
    Progression: {
        AccountLevel: number, AccountXP: number,
        SeasonXP: number, SeasonTier: number, SeasonPremium: boolean,
    },
    Mastery: { [classId: string]: { Level: number, XP: number } },
    Stats: {
        RoundsPlayed: number, Escapes: number, EliminationsAsHunter: number,
        HunterRounds: number, HunterSweeps: number, Stuns: number,
        DecoyBaits: number, TotalSurvivalSeconds: number,
        CurrentStreak: number, BestStreak: number,
    },
    Pity: {
        HunterWeight: number, MissedHunterRounds: number,
        LastHunterRoundIndex: number, LastHunterPartnerId: number?,
        VolunteerBoostActive: boolean,
    },
    Quests: {
        DailyDate: string,
        Daily: { [questId: string]: { Progress: number, Claimed: boolean, Rerolled: boolean } },
        WeeklyDate: string,
        Weekly: { [questId: string]: { Progress: number, Claimed: boolean } },
    },
    Monetization: {
        OwnedPasses: { [passId: string]: true },
        GrantedProductIds: { [string]: true },
        TotalSpentRobux: number, LastServerWideEvent: number,
    },
    Settings: {
        MusicVolume: number, SfxVolume: number, ReducedGore: boolean,
        CameraShake: number, ColorblindMode: string, MobileButtonScale: number,
        SprintMode: string, ShowFps: boolean,
    },
    Flags: { TutorialComplete: boolean, LastSeenAt: number, CreatedAt: number },
}
```

Persist currency, inventory, equipped, progression, mastery, stats, pity, quests, passes,
settings. Never persist session stats, current vote, character refs, cooldowns, or derived data.

Save discipline: session lock on join; explicit save on purchase, equip, round end, leave;
autosave otherwise; `BindToClose` flush (25s budget); sanitize on load (drop unknown catalog
IDs, clamp currency); keep payload under 50 KB; migrations bump `DataVersion`.

### 3.3 Network boundary

**S→C**

| Event | Payload | Rate |
|---|---|---|
| `Round/State` | state, endsAt, roundId, mapId, aliveCount | on change |
| `Round/VoteUpdate` | tally | 2 Hz in vote |
| `Round/Results` | outcome, rows, mvp | once |
| `Role/Assigned` | role, classId | once |
| `Hunt/Proximity` | tier 0–3, hiders only | 4 Hz |
| `Hunt/Noise` | pos, radius, kind (spatial cull) | per event |
| `Combat/Hit` | attackerId, victimId, damage, pos | per event |
| `Gadget/State` | gadgetId, cooldownEndsAt, charges | on change |
| `Gadget/Placed` | kind, pos, ownerId, life | per event |
| `Morph/Result` | ok, propId, reason? | per request |
| `Profile/Sync` | delta | 2 Hz batched |
| `Economy/Payout` | coins, xp, breakdown | round end |
| `Shop/Result` | nonce, ok, itemId | per request |
| `Notify` | kind, text | ≤3/min |
| `AntiCheat/Correction` | cframe | on violation |

**C→S**

| Event | Payload | Validation |
|---|---|---|
| `Round/Vote` | mapId | enum, 1/player/round, lobby only, 2/s |
| `Round/VolunteerHunter` | boolean | lobby only, 1/s |
| `Combat/Attack` | none | hunter only, alive, not stunned, 0.6s CD, hunt only |
| `Gadget/Use` | gadgetId, target, nonce | ownership, charges, CD, range ≤ 30, LOS, 2/s |
| `Morph/Request` | prop | tagged, in workspace, ≤ 14 studs, LOS, unclaimed, size bounds, 1/s |
| `Morph/Exit` | none | 1/s |
| `Emote/Play` | emoteId | owned, 3s CD |
| `Shop/Buy` | itemId, qty, nonce | server price, qty 1–10, nonce dedupe |
| `Crate/Open` | crateId, qty, nonce | owned crate/key, qty ≤ 10, dedupe |
| `Quest/Claim` | questId | completion server-side |
| `Settings/Update` | partial | key whitelist, value clamp |
| `Radio/Set` | stationId | owned enum |

Enforcement: token-bucket rate limits, strict `typeof`, string length ≤ 32, table depth ≤ 2
and ≤ 10 keys, clamped numbers, enum whitelists, nonce LRU (128/player, 60s TTL), `Player`
always from the connection, handlers wrapped in `pcall` with structured logging.

**Hit detection:** client sends intent only. Server builds a 7×6×7 box at
`root.CFrame * CFrame.new(0, 0, -3.5)`, `GetPartBoundsInBox` filtered to hiders, 50° cone,
LOS raycast excluding foliage, then `Humanoid:TakeDamage`. Morphed targets use prop bounds
+ 1.0 stud padding. Client plays animation immediately (0.18s windup masks RTT) and shows a
hit marker on `Combat/Hit`. 15° server-side forgiveness cone for mobile aiming.

**Morph:** server validates, welds a cloned whitelisted prop, sets the morph flag, replicates.
Client previews instantly and reverts on `Morph/Result {ok=false}`.

**Anti-cheat invariants:** server-set `WalkSpeed`/`JumpPower` re-asserted every 1s; movement
audit (3s window, displacement > maxSpeed·dt + 6 → snap + strike); no client damage path;
purchases resolved against config; ProfileStore session lock stops duping; spectators and
mid-round joiners are reward-ineligible.

---

## 4. Round State Machine & Edge Cases

```
WaitingForPlayers ──(N>=4)──▶ Intermission ──▶ LoadingMap ──▶ RoleReveal ──▶ PrepPhase ──▶ HuntPhase ──▶ RoundOver ──┐
       ▲                            │                                                                              │
       └────────────────────────────┴──────────────────────────────────────────────────────────────────────────────┘
                          (fatal error / empty server ──▶ Cleanup ──▶ WaitingForPlayers)
```

| State | Owner | Duration | Enter | Next | Failure |
|---|---|---|---|---|---|
| `WaitingForPlayers` | RoundService | ∞ | Lobby, shop open | `Intermission` at N≥4 | — |
| `Intermission` | RoundService + VoteService | 25s | Reset flags, vote at t−12s | `LoadingMap` | Tie → least-played map |
| `LoadingMap` | MapService | 4s | Clone, preload, spawns, zone 1 | `RoleReveal` | Retry once, then re-vote |
| `RoleReveal` | RoleService | 5s | Weighted+pity roll, class apply, input lock | `PrepPhase` | No hunter → `RoundOver` abandoned |
| `PrepPhase` | RoundService | 30s | Hunter caged, hiders free | `HuntPhase` | Hunter DC → reassign before transition |
| `HuntPhase` | Combat + Zone | 180–200s | Escalation armed, proximity loop | `RoundOver` | All hiders gone → immediate |
| `RoundOver` | EconomyService | 9s | Payout, stats, results, MVP | `Intermission` / `WaitingForPlayers` | Payout retry queue |
| `Cleanup` | MapService | — | Destroy clone, clear tags, unbind | `WaitingForPlayers` | Always runs (Trove) |

**Pity math:** weight = `1 + 0.55 × MissedHunterRounds` (+ pass boost, +2.5 if volunteered).
Hard floor at `MissedHunterRounds ≥ 5` unless hunter within last 2 rounds or declined twice.
On pick: reset to 1/0; everyone else `min(6, +1)`. Two-hunter lobbies pick sequentially and
exclude the previous pair for 2 rounds.

### Edge cases

| Scenario | Detection | Resolution | Payout |
|---|---|---|---|
| Hunter DC in prep | `PlayerRemoving` + role | Reassign highest-pity hider, swap class, 10s grace | Normal |
| Hunter DC mid-hunt | same | 20s grace, reassign living hider, carry state | Normal |
| No eligible hider | all AFK/spectator | End: "Hunter Abandoned" | Hiders 50%, hunter 0 |
| All hiders gone | alive == 0 | Immediate `RoundOver` | Hunter sweep |
| Hider DC | `PlayerRemoving` | Treated as eliminated, profile saved | None |
| AFK lobby | no input 2 rounds | Excluded from weights, no rewards | None |
| AFK round | no input 90s | Auto-eliminate at hunt end | Participation |
| Join mid-round | `PlayerAdded` in hunt | Spectator only, next round | None |
| Out of bounds | zone containment + raycast | >2s Exposed, >6s teleport + log | None |
| Speed/teleport | movement audit | Snap, 3 strikes, kick on 4th | None |
| Map load failure | pcall + timeout | Retry, else re-vote | None |
| Shutdown mid-round | `BindToClose` | Flush, no payouts | None |
| Duplicate receipt | nonce + `PurchaseId` | Grant once | — |
| Profile load failure | nil profile | Kick with retry message | — |
| Vote tie | tally | Least-played map wins, random tiebreak | — |
| Second hunter DC | role table | Remaining hunter solo | Normal |

All transitions go through `StateMachine:Transition()` with a guard table and emit
`round_state_changed` with roundId, state, elapsed.

---

## 5. Phased Development Roadmap

### M1 — Core Loop Vertical Slice (2–3 weeks)

Rojo/Wally/CI scaffold, config modules, Knit bootstrap, Net facade with validation and rate
limiting, ProfileStore v1 + session locking + BindToClose, full round state machine on one map,
pity role assignment, server-authoritative claw combat, basic movement, minimal HUD, results,
OOB kill volumes, spectator on death.

**DoD**
- 10 consecutive 6+ player rounds, zero unhandled errors, state log matches §4.
- Pity unit test: 60 simulated rounds within ±10%; no 0 or 3+ hunts in a 5-round window.
- No client-side `TakeDamage`/`WalkSpeed` writes; all attacks validated server-side.
- 20 leave/rejoin cycles with zero data loss; BindToClose flush verified.
- Server frame ≤ 2.5 ms @ 12 players; no remote above 4 Hz except `Hunt/Proximity`.
- Mobile touch controls playable one-handed; 55+ FPS on mid-tier Android.
- 1,000 malformed payloads → 0 errors, 0 grants.

### M2 — Depth & Fairness (3–4 weeks)

4 hider classes, 3 stalker classes, gadgets, morph, noise bus + heartbeat, escalation and
zones, map vote + 2 maps, 2-hunter mode, spectator polish, anti-cheat v2, settings,
accessibility, analytics, test suite.

**DoD**
- Every ability has server cooldown/ownership/LOS tests; bypass fuzz passes.
- 3 maps load <4s, pass bounds/reachability audit, zero untagged hideable props.
- 100-round sim: median 3.2–3.8 min, <5% zero-elimination full-timer rounds.
- Mobile 60 FPS with FX; memory flat over 30 min.
- Telemetry funnel join → first round → third round.

### M3 — Economy & Meta (3 weeks)

Ledger, inventory/equip, catalog + shop, crates with odds + shards, daily/weekly quests,
mastery, streaks, passes, dev products via MPS, profile migration v2, feature flags, A/B hooks.

**DoD**
- 1,000-transaction ledger audit: conserved, no negatives, no dupes; race test passes.
- MPS receipts grant exactly once across retries; odds disclosure in confirm UI.
- UTC resets correct across 3 timezones.
- 30-day sim: crate every 2–3 rounds; faucet/sink within ±10%.
- No purchasable item alters speed, damage, cooldown, or stamina.

### M4 — Live Ops & Launch (3 weeks + ongoing)

Battle pass, weekly leaderboards, onboarding, localization, live tuning + flags, moderation,
admin commands, soft launch telemetry, hardening, compliance, launch and rollback runbooks.

**DoD**
- 72h soft launch: crash-free >99%, D1 ≥25%, D7 ≥10%.
- Zero P0 data-loss incidents; rollback tested in staging.
- New map or skin ships in <1 day via config only.
- Permissioned admin grant/refund/ban with audit log.
- Paid-random-item, chat filter, and age-rating sign-off.

---

## 6. Parameters

| Parameter | Default |
|---|---|
| Server size / min start | 12 / 4 (tuned 6–12) |
| Second hunter | N ≥ 10 |
| Prep / hunt | 30s / 180–200s |
| Elimination | 2 claw hits, no revive |
| Morph | Mimic class only |
| Extra Gadget Slot pass | Yes, also unlockable at L15 |
| Robux → Coins | No |
| Launch maps | 3 |
| Battle pass | 8 weeks / 50 tiers |
