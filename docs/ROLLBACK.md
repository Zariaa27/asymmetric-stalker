# Rollout and Rollback Runbook

## Release Sequence

1. Build and verify locally.
2. Publish to staging place.
3. Run 12-player staged soak.
4. Verify DataStores and receipts.
5. Publish live experience version.
6. Enable live feature flags conservatively.

## Rollback

1. Disable paid products and batt-pass feature flags.
2. Set `PaidPasses`, `PaidProducts`, and `Crates` feature flags false if urgent.
3. Publish the last verified Rojo build to staging first.
4. Revert live place to the previous version in Creator Hub.
5. Verify profile schema remains compatible; do not downgrade `DataVersion`.
6. Flush profile saves and inspect store diagnostics.
7. Re-enable systems only after smoke verification.

## P0 Data-Loss Response

1. Stop paid grants and purchases.
2. Disable writes for affected services.
3. Export and preserve receipt logs/profile data.
4. Restore last known good place build.
5. Audit granted purchases and retry only deduplicated receipts.
