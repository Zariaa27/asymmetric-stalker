# Playtest Guide

## Current test candidate

- Current source: local verified mode/UI/hiding pass (not yet published; see `docs/PROGRESS.md`).
- Latest published staging revision: `7` (the previous presentation pass; it does not yet include this source slice).
- Generated local place: `build/verify.rbxlx` or `build/staging.rbxlx` (rebuild from source before testing).
- Roblox staging place: [Place 95468650652970](https://www.roblox.com/games/95468650652970/), universe `10787420710`.
- This source adds an explicit Solo/Multiplayer choice, responsive UI, server-owned hiding containers, and physical map props.

## Start a solo playtest in Studio

1. Open this repository in Roblox Studio, or open a freshly built `build/verify.rbxlx` with **File → Open from File**.
2. Select **Test → Play** (or press **F5**). Use **Play**, not **Run**, so a local player and client controllers are created.
3. You should spawn in the lobby with the mode chooser open. Choose **Solo** to start a one-human round against the server-owned AI Stalker; the standard 25-second intermission still runs first. No solo round starts until you choose it.
4. After the map loads, approach a themed container and use its ProximityPrompt to **Open** the door, then **Hide in** the wardrobe/locker/freezer/etc. A touch-friendly **Leave Hiding Spot** button appears while hidden; leaving opens the door. Use the door prompt to close it again.
5. Follow the round-state HUD. The AI checks visibility probabilistically, searches the last detected position, pathfinds, and damages you at close range. Move and use the map to test whether detection, pursuit, hiding, and damage feel fair.
6. During the hunt, turn the flashlight on with **F** or the round **LIGHT** button on the right side rail. Lighting is intentionally dim: each map has its own night profile, practical lamps, and fog, so report any spot that is unreadably dark or washed out.
7. Stop the play session to end the test. Studio uses `ProfileStore.Mock`; test currency, inventory, and settings are temporary and do not persist between sessions.

The local build is a playable horror blockout, not a finished content pass. Use Roblox's default movement controls (WASD/mouse/space on desktop, standard touch controls on mobile). Hiding containers use the default **E** ProximityPrompt on keyboard/gamepad; mobile players can use the on-screen prompt and leave button. There are currently no custom sprint/crouch key bindings, so those movement states cannot be evaluated in this build. Controls sit on screen edges: map voting on the right, shop/quests/pass/board/report icons down the left rail, settings behind the right-side gear, and combat/flashlight on the right action rail.

## Start a multiplayer Studio playtest

1. Open the place in Studio and select the **Test** tab.
2. Set **Players** to `4` or more, then start a local server. Public multiplayer rounds need at least four players.
3. Each player must choose **Multiplayer** in the lobby chooser. No round starts until every connected player has selected it; 2–3 players stay in the lobby, and Solo is only selectable when alone.
4. Check join-in-progress behavior: a player joining invalidates a lone player's Solo choice; a new player must choose Multiplayer before the next round starts. A player joining during a round waits for the next lobby choice.
5. Use separate clients to test lobby voting, role assignment, the round loop, combat, opening/closing containers, hiding/leaving, and leaving/rejoining. At `10` or more players, the game selects two Hunters.
6. Studio profiles are mocked. Do not treat local economy or purchase results as persistent/live data.

## Staging playtest

You can also try the published staging place at [place 95468650652970](https://www.roblox.com/games/95468650652970/) (universe `10787420710`). The latest published revision is `7` and predates this mode/UI/hiding pass; use the local build to test the new behavior until a staging revision is published. If Roblox does not allow access, or the place is not joinable for your account, use the local Studio file.

## Known testing limits

- Game-pass and developer-product IDs are still `0`. Purchases are intentionally unavailable; do not spend Robux in testing.
- The 12 maps are generated blockout maps with themed decor, ceilings, alcoves, practical lights, and per-map night lighting. Review navigation, visibility, spawn positions, and any obvious collision or pathfinding problems.
- No real-device performance or multiplayer soak has been recorded. Studio smoke and automated tests are not substitutes for those checks.
- The shop/meta UI, localization, moderation tooling, telemetry, and other M3/M4 runtime features are incomplete; report defects in implemented flows, but expect unfinished panels/features.

## Feedback to send

Please include as much of this as possible:

```text
Test type: Studio solo / Studio multiplayer / staging
Build: local commit <hash> / staging revision <id>
Device and input: desktop keyboard+mouse / phone+touch / other
Map and round phase:
Steps to reproduce:
Expected:
Actual:
Output-window errors or screenshots:
```

A short clip or screenshot is especially useful for map layout, AI pathing, mobile layout, and timing issues. Do not include account credentials or API keys in screenshots/logs.
