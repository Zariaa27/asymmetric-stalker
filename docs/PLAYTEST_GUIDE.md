# Playtest Guide

## Current test candidate

- Current source commit: `d440a3b` (local verified build).
- Generated local place: `build/staging.rbxlx` (rebuild from source before testing if it is missing).
- Roblox staging place: [Place 98377939933229](https://www.roblox.com/games/98377939933229/), last confirmed published at revision `5`.
- The current source commit has **not** reached staging yet: Roblox Open Cloud is repeatedly returning `PlaceOngoingTeamCreateSession` during upload. Use the local place for changes newer than staging revision 5. To unblock staging, close any Studio session/Team Create session on that place, then publish again (or use Studio's **File → Save to Roblox**).

## Start a solo playtest in Studio

1. Open this repository in Roblox Studio, or open `build/staging.rbxlx` with **File → Open from File**.
2. Select **Test → Play** (or press **F5**). Use **Play**, not **Run**, so a local player and client controllers are created.
3. One human player is enough. You spawn on the lobby floor and, after the 25s intermission, the selected map loads and you are placed on a safe spawn. Solo mode starts a normal round with you as the Hider and a server-owned AI Stalker.
4. Follow the round-state HUD. The AI checks visibility probabilistically, searches the last detected position, pathfinds, and damages you at close range. Move and use the map to test whether detection, pursuit, and damage feel fair.
5. Stop the play session to end the test. Studio uses `ProfileStore.Mock`; test currency, inventory, and settings are temporary and do not persist between sessions.

The local playtest is a gameplay blockout, not a finished content pass. Use Roblox's default movement controls (WASD/mouse/space on desktop, the standard touch controls on mobile). There are currently no custom sprint/crouch key bindings, so those movement states cannot be evaluated in this build. The HUD and round-results UI are intentionally minimal.

## Start a multiplayer Studio playtest

1. Open the place in Studio and select the **Test** tab.
2. Set **Players** to `4`, then start a local server. Four players meet the public-round minimum. At `10` or more players, the game selects two Hunters.
3. Use separate clients to test lobby voting, role assignment, the round loop, combat, and leaving/rejoining. A 2- or 3-player local server will remain in the lobby; exactly one player uses solo mode instead.
4. Studio profiles are mocked. Do not treat local economy or purchase results as persistent/live data.

## Staging playtest

You can also try the currently published staging place at [place 98377939933229](https://www.roblox.com/games/98377939933229/). It is at revision `5`; the latest local receipt-retry change is not present there. If Roblox does not allow access, or the place is not joinable for your account, use the local Studio file.

## Known testing limits

- Game-pass and developer-product IDs are still `0`. Purchases are intentionally unavailable; do not spend Robux in testing.
- The 12 maps are generated blockout maps. Review navigation, visibility, spawn positions, and any obvious collision or pathfinding problems.
- No real-device performance or multiplayer soak has been recorded. Studio smoke and automated tests are not substitutes for those checks.
- The shop/meta UI, localization, moderation tooling, telemetry, and other M3/M4 runtime features are incomplete; report defects in implemented flows, but expect unfinished panels/features.

## Feedback to send

Please include as much of this as possible:

```text
Test type: Studio solo / Studio multiplayer / staging
Build: local commit d440a3b / staging revision 5
Device and input: desktop keyboard+mouse / phone+touch / other
Map and round phase:
Steps to reproduce:
Expected:
Actual:
Output-window errors or screenshots:
```

A short clip or screenshot is especially useful for map layout, AI pathing, mobile layout, and timing issues. Do not include account credentials or API keys in screenshots/logs.
