# Production Release Checklist

## Staging Experience

- Universe ID: `10787337555`
- Staging place ID: `98377939933229`
- This place is staging only; production place will be created separately.
- Staging publish verified by Open Cloud: revision `4`, `isPublished: true`.

## External Roblox Creator Hub Inputs Required

- Universe ID and published place ID
- Published experience name and thumbnail
- Pass IDs: VIP, Hunter Bias, Extra Gadget Slot, Supporter
- Developer product IDs: Be Next Hunter, Server 2× Coins, 3 Keys, 10 Keys
- Private-server/supporter entitlement configuration
- OrderedDataStore/Badge/DataStore enablement
- MarketplaceService ProcessReceipt configuration
- Chat, privacy, age rating, moderation, and paid-random-item disclosure review
- Group permissions for publishing and admin/refund/ban actions
- Open Cloud/API keys only if external leaderboards or telemetry require them

## Creator Hub Steps

1. Close Studio/Team Create editing sessions on the target staging place, then run `node scripts/publish-staging.mjs` (builds `build/staging.rbxlx`, publishes staging place `98377939933229`, and waits for the Open Cloud operation result).
2. Enable Studio API access and the required DataStores.
3. Create all passes and developer products.
4. Update `src/ReplicatedStorage/Shared/Config/MonetizationConfig.luau` ProductId fields.
5. Set up paid-random odds disclosure before purchase confirmation.
6. Configure private supporter access and lobby permissions.
7. Run a 12-player 30-minute staged soak.
8. Verify 55+ FPS on a mid-tier Android target.
9. Verify BindToClose, receipt retries, and profile saves.
10. Publish to the live experience only after checklist sign-off.

## Repository Gates Already Automated

- Rojo build
- StyLua format check
- Selene lint
- Luau-LSP strict analysis
- Unit/fuzz suite
- Headless Studio smoke
- 12-map readiness audit
- 10-round soak simulation
- 12-player roster and role checks
- 1,000-transaction ledger conservation test
- Receipt dedupe unit test
- Paid item stat-advantage guardrails

## Staging Publish Attempt

The Open Cloud key was accepted for the staging upload, but Roblox returned `PlaceOngoingTeamCreateSession` for place `98377939933229`. No version was published. Close/leave any active Studio Team Create session on that place, wait briefly, and rerun `node scripts/publish-staging.mjs`.

## Manual Gates Remaining

- Real 12-player Studio/mid-tier Android soak
- 72-hour soft-launch telemetry
- D1/D7 retention targets
- Paid-random-item odds confirmation
- Age/chat/privacy/compliance sign-off
- Creator Hub publisher IDs and product IDs
- Final live-place publish and rollback verification
