# Full Release Execution Plan

## Baseline

- Server size: 12 players
- Minimum public start: 4 players
- Solo mode: one human Hider versus one server-side AI Stalker
- Second hunter: 10+ players
- Elimination: 2 claw hits
- Morph: Mimic-only
- Extra Gadget Slot: pass + account level 15 unlock
- Robux-to-coins: disabled
- Launch: at least 12 maps
- Mobile-first: 55+ FPS minimum, 60 FPS target

## Milestone M2 — Depth & Fairness

### M2-01 Hider classes
- [ ] Mimic, Sprinter, Tinkerer class selection
- [ ] Server-applied stamina/speed
- [ ] Sprinter burst, Tinkerer charges
- [ ] 100-round class simulation

### M2-02 Stalker classes
- [ ] Warden sweep/snare
- [ ] Stalker footprints/lunge/bloodscent
- [ ] Puppeteer hound/echo
- [ ] Server cooldown/ownership/LOS tests

### M2-03 Gadgets
- [ ] Decoy, flashbang, smoke, snare
- [ ] Charges, cooldown, range, LOS, ownership
- [ ] Spatial placement and cleanup
- [ ] Ability bypass fuzz

### M2-04 Morph
- [ ] Morph prop whitelist
- [ ] Server weld and replicated state
- [ ] 14-stud/LOS/size/claim validation
- [ ] Prop-check counterplay

### M2-05 Noise and proximity
- [ ] 4 Hz proximity tier loop
- [ ] Tier 0-3 rules
- [ ] Spatially culled noise events
- [ ] Heartbeat/music/camera hooks

### M2-06 Zones and escalation
- [ ] 3 static zone stages
- [ ] Escape zone transitions
- [ ] Hunt escalation timers
- [ ] Outdoor OOB and containment

### M2-07 Map voting and roster
- [ ] Every map tagged as 12-player ready
- [ ] Least-played tie and rotation weights
- [ ] 12-map reachability audit
- [ ] Load retry and re-vote fallback

### M2-08 Two hunters and spectator polish
- [ ] Second hunter at 10+
- [ ] Disconnection reassignment
- [ ] Spectator follow/camera controls
- [ ] Mid-round join spectator only

### M2-09 Anti-cheat, settings, analytics
- [ ] Movement audit and snapping
- [ ] Speed/teleport strike and kick rules
- [ ] Colorblind/reduced gore/settings UI
- [ ] Versioned gameplay analytics

## Milestone M3 — Economy & Meta

- [ ] Economy ledger: Coins and Shards conserved
- [ ] Participation/survival/escape/stun/decoy/elimination/sweep payouts
- [ ] Lobby multiplier and escape streak
- [ ] Server 2× coins modifier
- [ ] Daily and weekly quest reset UTC
- [ ] Quest reroll and claim validation
- [ ] Mastery XP and 20-level tracks
- [ ] Battle pass 50 tiers / 8 weeks
- [ ] Login 7-day calendar
- [ ] Inventory, equip, and catalog
- [ ] Crates, odds disclosure, duplicate-to-Shards
- [ ] Shard targeted shop
- [ ] VIP, Hunter Bias, gadget slot, radio/emote passes
- [ ] Be Next Hunter, keys, and 2× server products
- [ ] MPS ProcessReceipt idempotency
- [ ] Profile migration v2
- [ ] Live tuning feature flags
- [ ] Private supporter lobbies
- [ ] 1,000-transaction audit
- [ ] 30-day economy simulation

## Milestone M4 — Live Ops & Launch

- [ ] Full onboarding/tutorial
- [ ] Battle pass and weekly leaderboard UI
- [ ] Localization scaffold
- [ ] Moderation/report hooks
- [ ] Permissioned admin/refund/ban audit
- [ ] Analytics funnel and crash/performance telemetry
- [ ] 72-hour staged soft launch
- [ ] D1/D7 retention baseline
- [ ] Paid-random compliance review
- [ ] Age/chat/privacy review
- [ ] 12-player 30-minute soak
- [ ] Mid-tier Android 55+ FPS
- [ ] Memory-flat 30-minute session
- [ ] Backup/rollback runbook
- [ ] Published experience and max-player settings — blocked only by Creator Hub universe/place IDs

## External credentials needed

No credentials are needed for code and local tests. Publication and live monetization require:

- Roblox account group permissions for place publishing
- Universe ID / place IDs
- Marketplace pass and product IDs — required for live monetization
- DataStore/MPS access in the published experience — required for live profiles and receipts
- Roblox group configuration for private supporter access
- Optional analytics project credentials

## Acceptance gates

- M2: 100-round simulation and every ability abuse test pass
- M2: 12 maps load under 4 seconds and pass reachability
- M2: mobile 60 FPS with FX on the baseline device
- M3: no negative balances or duplicate receipts
- M3: odds disclosure exists before purchase
- M3: economy remains within ±10% over 30 simulated days
- M4: 72h launch performance targets and zero P0 data loss
