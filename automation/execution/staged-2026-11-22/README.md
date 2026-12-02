# Staged changes (not applied) — 2026-11-22

Held so the final regression cycle 2 runs on the same revision as cycle 1. Apply after cycle 2 completes:

1. `node fix-280-riyal.mjs <workspace>`: restores the riyal-specific TC-280 check (U+E900 glyph, manual E143/E2330), then run 2 pilot confirmations.
2. `node reorder-011.mjs <workspace>`: moves MOJ-TC-011 to run right after MOJ-TC-009, while the signed-out state exists.
3. `MOJ-TC-995.probe.yaml`: temporary read-only TC-063 probe. Register it in `drafts.json`, run once via `-Registry drafts`, then remove it and restore `drafts.json`.

Then run targeted confirmations and the final regression on the corrected revision.
