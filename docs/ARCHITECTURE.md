# Architecture

## Dependency direction

```
Bootstrap → Services/Controllers → Systems → Shared (Config, Net, Util, Types)
```

Shared code never requires server or client code. Systems never require services. Services
may require systems. Controllers never require server modules.

## Authority matrix

| Concern | Client | Server |
|---|---|---|
| Movement input | sends | owns `WalkSpeed`, `JumpPower`, applies stamina |
| Attack | intent only | hitbox, cone, LOS, damage, i-frames |
| Morph | request + local preview | validation, weld, morph state, hitbox padding |
| Gadgets | intent + target | ownership, charges, cooldown, LOS, placement |
| Round clock | display only | authoritative `endsAt` |
| Roles | display | weighted pity roll |
| Votes | intent | tally, tiebreak |
| Currency, inventory, passes | display | ledger, ProfileStore |
| Cooldowns | display | server timestamps |

## Remote conventions

- One `Definitions` table is the single source of truth for every remote: name, direction,
  payload shape, rate limit, and validator key.
- Every C→S payload is validated before any effect: type, enum, range, ownership, cooldown,
  rate limit, nonce.
- Responses use the request `nonce`; the client matches async results without yielding.
- No RemoteFunctions anywhere.
- Spatial culling is done server-side for noise and hit events.

## Data flow

1. `PlayerAdded` → `PlayerDataService` loads and sanitizes the profile → `Profile/Sync`.
2. Purchases/quests/equips mutate the profile through `EconomyService`/`InventoryService`
   only; direct profile writes elsewhere are a review blocker.
3. Round end → `EconomyService` computes payout → one profile save per player.
4. `BindToClose` flushes every loaded profile within 25s.

## Error handling

- Every remote handler runs under `pcall` and logs `(player, remote, error)`.
- Round transitions are wrapped; a failed transition goes to `Cleanup`, never a stuck state.
- Payout failures enqueue a retry and never block the state machine.
- Profile load failure kicks with a retry message; never spawn with default data.

## Performance budgets

| Metric | Budget |
|---|---|
| Server frame @ 12 players | ≤ 2.5 ms |
| Client frame @ 12 players | ≤ 8 ms |
| Remote rate | ≤ 4 Hz except proximity (4 Hz) and noise events |
| Profile payload | < 50 KB |
| Map load | < 4s |
| Mobile | 55+ FPS mid-tier, 60 target |

Rules: one Heartbeat scheduler, no per-system `RenderStepped` loops, object-pool FX, server
audio cues, `StreamingEnabled`, low-poly maps.

## Testing

- Unit (Lune): pure modules — StateMachine, WeightedRandom, RateLimiter, pity, ledger,
  economy formulas, payload validators.
- Integration (Lune): round flow with a fake player table and a fake clock.
- Soak (Studio): 10-round manual/automated run per milestone with server stats captured.
