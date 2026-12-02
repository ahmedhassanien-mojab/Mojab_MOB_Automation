# Mojab Maestro Mobile Automation — Project Handoff

**Prepared:** 18 November 2026 · **Updated:** 21 November 2026 (master-prompt closeout)  
**Workspace:** `C:\Users\Hassanien\OneDrive\Dokumenter\ChatGPT\Mojab_Mobile_UI_Automation` (not a Git repository)  
**Current phase:** master-prompt closeout, **not complete**.
- **Pilot: 58 implemented** · 31 Passed · 8 Failed · 16 Blocked · 3 Flaky · 0 Not Run · 41 verified.
- **Drafts:** 26 (all unverified).
- **217 manual-Passed:** 58 pilot / 26 draft / 133 no flow, each with a recorded blocker.
- **Final regression:** two cycles on 2026-11-21.
- **Remaining work depends on external prerequisites:** a dedicated QA account session, a fresh registration, app-data clear authorization, content-owner decisions and requirement-gap answers.

This document is the portable project handoff and reusable prompt. The linked execution records and coverage matrix remain the authoritative detailed records.

## Status update — 20 November 2026

### Current status (paused, 2026-11-22)

- **Pilot: 70 implemented** · 50 latest Passed · 6 Failed · 11 Blocked · 3 Flaky (103, 097, 259) · 0 Not Run · **57 historically verified**.
- **217 split:** 70 pilot + 25 drafts + 122 no flow. **Not complete.**
- **Promoted and verified 2/2 today (12):** 068, 080, 096, 150, 153, 155, 156, 161, 279, 280, 281, 011.
- **Remediated and confirmed 2/2:** 158, 062, 071, 004, 006, 009. 004/006/009 open the sign-in choices from the UI36 Welcome screen and need a fresh app state, set up by a Mojab-only app-data clear (standing authorization; guest-only state verified first).
- **Final regression (`full-regression-2026-11-22.jsonl`):**
  - Cycle 1 completed: 53 Passed · 6 Failed · 11 Blocked.
  - Cycle 2 stopped at its first preflight ("display off"); no case ran. **Paused at your request.**
- **Staged, not applied (to keep cycle 2 on cycle 1's revision):**
  - TC-280 riyal-specific assertion (U+E900 glyph from manual E143/E2330). Until applied and run, TC-280 does not verify the riyal requirement.
  - TC-011 moved to run after TC-009 (`automation/execution/staged-2026-11-22/`).
  - TC-063 probe (field/erase/re-type).
- **Resume order:**
  1. Wake the device and keep it awake, then cycle 2.
  2. Apply the staged changes and run targeted confirmations.
  3. Run the final regression on the corrected revision.
  4. Reconcile the matrix, inventory and reports.
- **External blockers unchanged:**
  - dedicated QA account (18 drafts + 021);
  - fresh registration (031, 036);
  - content-owner decisions (104, 105, 061, 043, 047, 114, 115, 116, 056, 095, 117, 085, 057, 108);
  - TC-063 open diagnosis;
  - admin/payment/order fixtures for most no-flow cases.

### Status at the continuation, 2026-11-22 (earlier)

- **Production unchanged:** 58 pilot · 31 latest Passed · 8 Failed · 16 Blocked · 3 Flaky · 41 historically verified.
- **Remediation applied offline, awaiting device confirmation:** TC-158 (cart seeding and evidence labels), 062 and 063 (search focus double-tap), 071 (merged Adele suggestion label). Contract re-synced.
- **11 new drafts** from the requirement-gap review: 068, 080, 096, 150, 153, 155, 156, 161, 279, 280, 281. **Drafts total: 37.** Inventory: 58 pilot / 37 drafts / 122 no flow, each with a case-specific blocker.
- **Device:** connected (`R5GL561Q5AY`) but its network is unstable. The app showed "لا يوجد اتصال بالإنترنت" and pings lost 40–50%. Live work is paused until the network is stable.
- See the [closeout §8](automation/execution/master-closeout-2026-11-21.md).

### Status at the master-prompt closeout (2026-11-21)

- **Not complete.** See the [closeout report](automation/execution/master-closeout-2026-11-21.md) and the [217-case inventory](automation/execution/master-217-inventory-2026-11-21.md).
- **Baseline:** UI36-2026-11-15 / 2001 on R5GL561Q5AY.
- **Production pilot: 58 implemented** · 31 Passed · 8 Failed · 16 Blocked · 3 Flaky (103, 097, 259) · 0 Not Run · **41 historically verified**.
- **Final regression:** cycle 1 33/10/15, cycle 2 34/8/16 (Passed/Failed/Blocked); both exit 0.
- **217 manual-Passed:** 58 pilot, 26 drafts (Guest 6, DedicatedAccount 18, Registration 2), 133 with no flow. Each has a recorded blocker.
- **Starting state of the master-prompt execution:** 52 pilot / 29 latest Passed / 35 historically verified. TC-148 had been promoted just before.
- **This execution:** promoted and production-verified **6** cases (149, 152, 086, 151, 154, 049). Pilot **52 → 58**; historically verified **35 → 41**. Fixed the cart removal-confirm step, the swatch coordinate and the dropped TC-049 hook. No production expected value changed.
- **Counts:**
  - 186 of the 217 have no latest Passed result (217 − 31).
  - 159 are not implemented in production (26 drafts + 133 no flow).
  - 10 are historically verified but not latest Passed: 006, 009, 099, 148 Blocked; 104, 105, 043 Failed; 103, 259, 097 Flaky.
- **External blockers:**
  - dedicated QA account session (19 cases incl. pilot 021);
  - fresh registration (031, 036);
  - app-data clear / signed-out entry (011, 004, 006, 009);
  - content-owner decisions (17 pilot cases + drafts 084, 088, 064, 163);
  - TC-260 mail account;
  - 78 cases on requirement gaps G01–G28.

### Status after promoting MOJ-TC-148

- **R13 draft validation:** MOJ-TC-148 passed 2 of 2 draft runs (5/5) after a UI36 removal-confirm step ("حذف") was added to the seven cart drafts.
- **Promoted into the pilot as #52 and production-verified** ([promotion report](automation/execution/promotion-148-2026-11-21.md)). With your approval for production cart-mutation runs, the pilot preflight passed and the pilot runs passed **2 of 2 (5/5)**. The in-flow cleanup emptied the cart both times.
- **Pilot:** 52 implemented · **29 Passed** · 8 Failed · 14 Blocked · 1 Flaky · 0 Not Run · **35 verified** (13.4% passing / 16.1% verified of 217).
- **Drafts:** 31.
- **TC-148 is the first pilot case that changes data:** it adds one guest cart line and removes it in the flow. Pilot runs, including future full regressions, will mutate the guest cart.
- **Next candidates:** the remaining guest cart drafts (149, 152, then the Nike-variant drafts), each needing its own approval. The R8 backlog stays deferred.

### Status after Phase R12 (planning only)

- **R12 prepared the [draft execution readiness plan](automation/execution/phase-r12-draft-readiness-2026-11-21.md)** for the 29 R11 drafts. For each case it lists evidence, prerequisite, approval, cleanup check and risks, sorted into setup groups G1–G9.
- **Session-type attestation is implemented** (plan §8).
  - Each draft declares `sessionType`: Guest 12, DedicatedAccount 18, Registration 2.
  - The runner accepts only the matching flag (`-GuestSessionVerified`, `-AccountSessionVerified` or `-RegistrationStateVerified`) and refuses mismatches with exit 4 before any device action.
  - Pilot cases stay guest-only.
- **Still needed before any live run:**
  1. Your in-chat confirmation of the signed-in dedicated account (by alias) and its fixture state, per run.
  2. Per-case approvals in `draft-approvals.json`.
  3. A route to signed-out entry for 011.
  4. The fixtures in plan §4.2.
- **Runner change:** the approval-gate refusal message now describes the generic gate and prints the draft's recorded side effects. Gate behaviour is unchanged (fail-closed, exit 3).
- **Unchanged:** no device action and no promotion. Production, drafts, the matrix and the R8 backlog are unchanged.

### Status after Phase R11 (offline)

- **R11 built 25 new drafts** from eligible manual-Passed cases. They are not run, not implemented in the pilot and not verified:
  - 011, 049;
  - 148, 149, 152;
  - 126, 127, 129, 130, 131, 133, 135, 138, 144;
  - 204, 207, 208, 209, 210, 230, 241, 251;
  - 272, 031, 036.
  - Each records its prerequisites: a signed-in dedicated account, sandbox order states, an empty guest cart, a network change or a fresh registration. **24 are approval-gated.**
- **Addendum:** 4 cart-variant drafts were added (086, 088, 151, 154; approval-gated cart mutations).
- **30-case build target: 30 of 30 built** (TC-073 verified in production + 29 drafts); **gap 0**. None of the drafts counts as implemented or verified until it has an isolated draft run passing 2 of 2, promotion, and its own pilot runs.
- **Production is unchanged:** 51 implemented · 28 Passed · 8 Failed · 14 Blocked · 1 Flaky · 34 verified. The matrix is byte-identical.
- **Drafts: 32 in total.** The R8 remediation backlog is untouched.
- See the [R11 report](automation/execution/phase-r11-new-cases-2026-11-21.md).

### Status after TC-073 was verified with the sheet-open wait

- **Production pilot: 51 cases.** **51 implemented · 28 Passed · 8 Failed · 14 Blocked · 1 Flaky · 0 Not Run · 34 historically verified** (12.9% passing / 15.7% verified of 217).
- **MOJ-TC-073 (#51):** the flow now waits for the brand sheet (`extendedWaitUntil visible '^تطبيق$'`, 10 s, event-based) after tapping `ماركات` and before the search-field focus tap. No assertion, selector or expected value changed; data-contract line references shifted +5.
  - **Pilot runs Passed 2 of 2, 9/9 each** (`11cc81b5…`, `8b9fd651…`, revision `ba751392…`), after preflight `7614be6b…` passed. An earlier preflight stopped because the display was off and was not retried until you reconfirmed.
  - The two earlier pilot runs (revision `52a8b9d1…`, Blocked at command 10) are kept as history. See the [promotion report](automation/execution/promotion-073-2026-11-20.md) §8.
- **Drafts:** 064, 084, 260.

### Status after promoting TC-073 (before the sheet-open wait)

- **Production pilot then: 51 cases.** **51 implemented · 27 Passed · 8 Failed · 15 Blocked · 1 Flaky · 0 Not Run · 33 historically verified** (12.4% passing / 15.2% verified of 217).
- **MOJ-TC-073 (#51)** was promoted after 2 of 2 draft passes (9/9). Its **pilot runs were Blocked 2 of 2**, both at command 10: the brand-search result `^Nike\s+14 منتج$` was not found after typing "Nike". The same step passed in 4 of 4 earlier draft runs and the command body is byte-identical, so the cause is unknown.
  - It is **not production-verified** and is listed as Blocked.
  - **Isolated search-step probe** (diagnostic draft MOJ-TC-999, removed afterwards; production untouched): all 5 probes passed, and 9/9 original assertions passed. The sheet was open before typing, there was no leftover text, the field held exactly "Nike", and the `Nike⏎14 منتج` entry was present.
  - The likely cause is that the focus tap and typing ran before the brand sheet finished opening (unconfirmed).
  - Proposed fix at the time: `extendedWaitUntil visible '^تطبيق$'` after tapping `ماركات`, then 2 pilot runs. See the [promotion report](automation/execution/promotion-073-2026-11-20.md).
- **Drafts:** 064, 084, 260.

### Status after Phase R10

- **Production pilot unchanged:** 50 cases · 27 Passed · 8 Failed · 14 Blocked · 1 Flaky · 33 historically verified. The matrix is byte-identical after R10.
- **R10, target 30 new cases; 1 qualified:** **MOJ-TC-073** (single brand filter and clear), added as a **draft**. It is not executed and not implemented in the pilot.
  - All other 85 eligible manual-Passed cases with no flow need cart fixtures, a QA account or OTP, settings or network changes, the Welcome screen (an app-data clear), or data that changed or is unavailable. One needs a numeric-sort comparison the conventions can't make without weakening the expected result.
  - Exact exclusions are in the [R10 report](automation/execution/phase-r10-new-cases-2026-11-20.md).
- **Draft registry:** 064 (owner question), 084 (Casio count), 260 (approval-gated), **073 (new)**.
  - **TC-073 draft runs (2026-11-20):**
    - Attempt 1: Blocked at the empty-cart prerequisite (transient).
    - Confirmation: **filter half passed 6/6** (chip, 14 Nike products, only Nike cards), then failed at the clear-count comparison.
  - **Yes/no probe (draft restored afterwards):** the capture works, and on UI36 Clear restores the count, closes the sheet and removes the badge. All 9 original assertions passed in the probe run.
  - The earlier failure most likely came from timing: the count was compared immediately after Clear. That is unconfirmed.
  - **Sync added and re-verified:** an `extendedWaitUntil notVisible '^14 منتج$'` (15 s, event-based) after Clear, with no assertion changes. **TC-073 then passed 9/9 in 2 of 2 draft runs.** It is ready for promotion, which is a separate step.

### Status after promoting 093 and 099

- **Production pilot: 50 cases** (#49 MOJ-TC-093 size guide, #50 MOJ-TC-099 related recommendation). **50 implemented · 27 Passed · 8 Failed · 14 Blocked · 1 Flaky (TC-259) · 0 Not Run · 33 historically verified**: 12.4% passing / 15.2% verified of 217 manual Passed cases; 117 eligible cases still without a flow.
- **Production verification:** TC-093 passed 8/8 and TC-099 6/6, in 2 of 2 pilot runs each. Draft passes are not counted. See the [promotion report](automation/execution/promotion-093-099-2026-11-20.md).
- **Draft registry:** 064 (owner question), 084 (Casio count), 260 (approval-gated).
- **Deferred remediation backlog:** unchanged from R9.

### Status after Phase R9

- **Production pilot unchanged:** 48 implemented · 25 Passed · 8 Failed · 14 Blocked · 1 Flaky · 31 historically verified (the R8 results). The matrix is byte-identical after R9.
- **New drafts (offline; not executed, not implemented in the pilot):**
  - **MOJ-TC-093** (size guide opens and closes).
  - **MOJ-TC-099** (related recommendation navigation).
  - Both use the Nike profile route that MOJ-TC-111 passes on UI36. TC-099 substitutes the originating product (disclosed).
  - **Draft runs (2026-11-20), 2 runs each:** both reach and tap the sneaker card. They then stop on the PDP because the size, colour and size-guide link are not visible on first open: commands 5 and 7, with variation between runs.
  - **Fixed and re-verified:** a `scrollUntilVisible '^دليل المقاسات$'` after the card tap was added, with no assertion changes. **TC-093 then passed 8/8 and TC-099 6/6, in 2 of 2 draft runs each.** Both are ready for promotion, which is a separate step. Draft passes do not count as production verification.
  - See the [R9 report](automation/execution/phase-r9-new-cases-2026-11-20.md) and [draft-runs-2026-11-20-r9.jsonl](automation/execution/draft-runs-2026-11-20-r9.jsonl).
- **Draft registry:** 064 (owner question), 084 (Casio count), 260 (approval-gated), 093 (new), 099 (new).
- **Deferred remediation backlog (untouched in R9):** TC-104, 105, 043, 061 (R8 content changes); TC-259 (flaky screenshot); TC-117 and 085 (Casio counts); 056, 062, 063, 071; TC-064 owner question; plus the long-standing Blocked cases.

### Status after Phase R8

- **Full regression, 2026-11-20:** 2 cycles × 48 cases, all invoked. See the [R8 report](automation/execution/phase-r8-full-regression-2026-11-20.md) and [full-regression-2026-11-20-r8.jsonl](automation/execution/full-regression-2026-11-20-r8.jsonl).
  - **Cycle 1:** 23 Passed · 9 Failed · 16 Blocked.
  - **Cycle 2:** 26 Passed · 8 Failed · 14 Blocked.
- **Matrix (latest valid outcome):** 48 implemented · **25 Passed · 8 Failed · 14 Blocked · 1 Flaky (TC-259)** · 0 Not Run · **31 historically verified**. 23 cases passed in both cycles.
- **Newly failing in both cycles (were passing on 2026-11-17 or earlier):**
  - TC-104: Picks curated products.
  - TC-105: Adele Best Sellers collection. TC-061 is now Blocked earlier on the same collection.
  - TC-043: campaign product-list route.

  These are **likely content/data changes on Development since 2026-11-17 (unconfirmed)**. No assertion was changed.
- **Varied between cycles:** TC-259 (FAQ screenshot; Failed, then Passed: the matrix shows Flaky), TC-040 (Blocked at relaunch, then Passed) and TC-053 (refresh indicator not cleared within 15 s, then Passed).
- **Environment stops:** two in Cycle 2, both before TC-054 was invoked: a black frame, then the display off. The cycle was resumed through the same history file after your confirmation.
- **Runner:** `run-regression-cycle.ps1` now has a **TC-021 logout guard**: TC-021 runs only after TC-254 confirms a guest session in the same cycle.

### Status after Phase R6

- **Production pilot: 48 cases.** **48 implemented · 29 Passed · 4 Failed · 15 Blocked · 0 Not Run · 31 historically verified** (13.4% passing / 14.3% verified of 217 manual Passed cases; 119 eligible cases still without a flow).
- **MOJ-TC-053 (Home content refresh)** was promoted from the drafts as pilot #48. Its flow is `maestro/flows/home/MOJ-TC-053.yaml`, with commands unchanged from the draft. The draft file is archived at `automation/archive/2026-11-20-promoted-drafts/`.
  - **Production verification:** 2 of 2 pilot runs passed 8/8 (`2d3a6f9c…`, `d5ac9ae1…`). The earlier draft passes are not counted.
  - **Disclosed:** it depends on the UI36 hoodie bestseller card (shared with TC-046). "Refresh progress clears" does not prove the indicator appeared.
  - See the [R6 report](automation/execution/phase-r6-promote-tc053-2026-11-20.md).
- **Remaining drafts (isolated):** 064, 084 (waits on the Casio count question) and 260 (approval-gated).
  - **064 (Phase R7):** the route was corrected to the manually supported one: clear the input with the X that TC-065 uses, instead of Back plus a relaunch. It **still fails** at "Reopened search shows its recent-search section" (2 of 2 valid runs). Leaving and reopening search is therefore not the cause.
    - **Probe (yes/no only; the draft was restored byte-identical afterwards):** after clearing, the no-results state is gone and the popular-searches and bestsellers headings are visible, so the clear works. **No label starting with `بحثت عنه` is visible.**
    - **Chip probe:** after clearing, popular searches are visible (control) but the `QA-MAESTRO-HISTORY` entry is **not**.
    - **Result:** on UI36, recent searches, including the just-submitted no-results query, do not appear after clearing, unlike UI29 (E1087). This is a behavior difference, **not** a draft defect. It is not called an app bug. A draft owner question is in the R7 report. TC-064 stays a draft, blocked on the owner's answer. See the [R7 report](automation/execution/phase-r7-tc064-report-2026-11-20.md).
- **Regression runner:** `run-regression-cycle.ps1` now follows the validated `pilot.json` size, requiring a non-empty registry, unique IDs and valid flows, instead of a fixed 47.

### Status after Phase R5

**Production pilot (unchanged by R5):** 47 implemented · 28 Passed · 4 Failed · 15 Blocked · 30 historically verified. The matrix is byte-identical before and after R5.

**Drafts (isolated; not part of the pilot or the matrix)**, run via `run-pilot.ps1 -Registry drafts`. Records are in `maestro/reports/drafts/` and evidence in `maestro/evidence/drafts/`. See the [R5 report](automation/execution/phase-r5-draft-runs-2026-11-20.md) and [draft-runs-2026-11-20.jsonl](automation/execution/draft-runs-2026-11-20.jsonl).

| Draft | Attempt 1 | Confirmation | Note |
|---|---|---|---|
| MOJ-TC-053 Home refresh | Passed 8/8 | Passed 8/8 | Candidate for promotion. The check that refresh progress clears does not prove the indicator appeared. |
| MOJ-TC-064 Search history | Failed 1/7 | Failed 1/7 | Stops at "Reopened search shows its recent-search section" (command 11, assertion false). The UI29 heading matches the selector, so the cause on UI36 is unknown. `QA-MAESTRO-HISTORY` was left in local search history as intended. |
| MOJ-TC-084, MOJ-TC-260 | Not run | — | TC-084 depends on the Casio count question; TC-260 is approval-gated. |

R5 also fixed a leak: draft preflight events in a JSONL had appeared in the matrix's batch-preflight table. `generate.mjs` now skips events marked `registry: "drafts"`.

### Status after Phase T4

- **Phase T4 (TC-085 only):** the manual dumps show the Casio brand profile's All products section, its count and the A168WA card all below the fold on first open. A plain `scrollUntilVisible '^جميع المنتجات$'` was added before the `^4 منتج$` prerequisite.
- **On the device (2 of 2):** the scroll **completes**, then `^4 منتج$` is **still false** (`failedStep` command 3, assertion-false).
- TC-085 stays **Blocked** at "Prerequisite: recorded Casio product gallery fixture is available". Visibility is now ruled out as far as the evidence can show, so this is an **unresolved current-data or wording question for the content owner**; 4 is unchanged. TC-117's campaign count is a separate question.
- Counts are unchanged: 28 Passed · 4 Failed · 15 Blocked · 30 historically verified. See the [T4 report](automation/execution/phase-t4-tc085-report-2026-11-20.md).

### Status after Phase T3

- **Per-case baseline:** 47 implemented · **28 Passed · 4 Failed · 15 Blocked · 0 Not Run · 30 historically verified** (12.9% passing / 13.8% verified of the 217 manual Passed cases). The matrix is regenerated from run records.
- **Device runs:** Samsung SM-A175F, Android 16, Mojab 1.0.0 / 2001 / installed 2026-11-10 17:23:02, which matches the approved **UI36-2026-11-15 Development** record (re-verified on 2026-11-20). **Start the ADB server in a normal terminal (`adb devices -l`) before automation; the runner cannot start it.** Live runs also need a fresh user guest-session attestation.
- **Fixed and confirmed on 2026-11-20:**
  - **TC-042:** merged-label selectors. Passed 2 of 2.
  - **TC-111:** double-space heading, count form, doubled title, plus a missing scroll. Passed 8/8 in 2 of 2.
- **Casio helper (`open-casio-brand-profile.yaml`), Phase T3:**
  - The stop was at helper command 3, `tapOn '^علامات تجارية$'`, element not found. Brands has no standalone node while it is the active Categories segment, which shows only as `الفئات⏎علامات تجارية`. So the helper failed whenever an earlier run had left Brands selected.
  - **Fixed:** the tap is now conditional, plus a new "Brands is the active Categories segment" prerequisite. After the fix TC-085 passes the helper 2 of 2.
  - See the [T3 report](automation/execution/phase-t3-casio-helper-report-2026-11-20.md).
- **Open:**
  - TC-085 is now Blocked at its own `^4 منتج$` prerequisite on the Casio brand profile (2 of 2).
  - TC-117 failed at `^4 منتج$` on the Casio campaign (1 of 1 that reached it). Its latest result is Blocked inside the old helper; it has not been rerun since the fix.
  - The **UI36 Casio product count needs the content owner's answer**. The manual 4 is from UI29. On the brand profile, a below-the-fold count, like TC-111's, is also possible and unconfirmed.
  - Failures still unexplained: 056, 062, 063, 071. 14 other Blocked cases. Drafts 053, 064 and 084 have not been run; TC-260 is approval-gated.
- **Runner:**
  - `run-pilot.ps1` records an optional, privacy-safe `failedStep` location (command type, depth, helper file chain, command index, error category).
  - `-Registry drafts` runs drafts in isolation.
  - Records are written as UTF-8 without a BOM.
  - Any change to `maestro/reusable/*.yaml` changes every case's `flowRevision`, because the revision hashes all reusable flows.

### History

- **After Phase T2 (2026-11-20):** 28 Passed · 4 Failed · 15 Blocked · 30 historically verified. TC-111 now passes 8/8 in 2 of 2 runs after a missing `scrollUntilVisible` was added. See the [T2 report](automation/execution/phase-t2-tc111-report-2026-11-20.md).
- Earlier baseline after the live T-validation: 27 Passed · 5 Failed · 15 Blocked · 29 historically verified. See the [live report](automation/execution/phase-t-validation-2026-11-20-live.md).
  - The TC-042 selector fix is confirmed: 2 of 2 runs passed.
  - The fixed heading steps in TC-111 and TC-117 now pass. Both cases fail later at unchanged steps: TC-111 at the all-products section; TC-117 at the 4-product count, and its confirmation run was Blocked inside the Casio helper.
  - **Start the ADB server in a normal terminal (`adb devices -l`) before automation.** The runner cannot start it itself.
- Previous baseline, 2026-11-17 to 2026-11-20: 26 Passed · 7 Failed · 14 Blocked · 28 historically verified. See the [Phase 0 baseline](automation/execution/claude-phase0-baseline-2026-11-20.md) and the [Phase R1 report](automation/execution/phase-r1-report-2026-11-20.md).
- **Environment gate:** since 2026-11-19, ADB could not start or could not enumerate the Samsung. One Phase 2 batch check, five per-case `-PreflightOnly` probes filed under MOJ-TC-004 (Phases 3, 4B and 5), and the Phase 5 batch check were all `Not Run (environment)`. The installed build, environment and session have been unverified since 2026-11-17.
- Before R1, the matrix let those TC-004 probes replace its latest Blocked result, so it showed "13 Blocked + 1 Not Run". The generator now keeps preflight-only records in a separate column.
- **Phase gates reached on 2026-11-19:**
  - 2: all seven causes unknown; TC-071 got 0 of 3 attempts.
  - 3B: no HTTPS API contract, QA tenant/scope or vault alias. **A credential pasted in chat must be rotated.**
  - 4A: 086 has no Development fixture; 092 waits on G11 and 096 on G06.
  - 4B: Welcome screen and OTP runtime path unverified; 015 waits on G02; 018 has no observable pending state.
  - 4C: no fixtures; 161 waits on G06; 172 and 267 wait on G18.
  - Phase 6 (roadmap) has not started.
- **Phase R2 / T (2026-11-20, offline):**
  - Four draft flows (053, 064, 084, 260) are in `maestro/drafts/`. They are outside the suite and have not been run; TC-260 needs approval before its first run. See the [R2 report](automation/execution/phase-r2-report-2026-11-20.md).
  - Selector fixes for TC-042, TC-111 and TC-117 were applied first (validated later the same day; see Current status). The [Phase T-Validation](automation/execution/phase-t-validation-2026-11-20.md) attempt on 2026-11-20 stopped at its single preflight with "ADB device enumeration failed", so no case ran and the fixes remain unverified. A [retry](automation/execution/phase-t-validation-2026-11-20-retry.md) at 09:43 UTC failed the same way, even though the user confirmed `adb devices -l` lists the Samsung in their own terminal. A third, user-approved run outside the tool sandbox failed the same way, so the sandbox was not the cause. A read-only check then found no `adb.exe` process and nothing listening on TCP 5037 in this Windows session. The user's device listing must come from an ADB server or port this session cannot see; see the retry report's addendum for the commands to check it. See the [Phase T doc](automation/execution/phase-t-proposed-selector-fixes-2026-11-20.md).
  - The likely cause was merged or double-spaced accessibility labels.
- **True candidates:** 92 of the 120 eligible-without-flow cases are manual Passed. The other 28 are manual Failed and must be manually re-passed first.
- **Disclosure:** on 2026-11-16, an ad-hoc setup script outside the suite (now archived at `automation/archive/2026-11-16-adhoc/setup/setup-guest-1794826358121/reset-local-mojab.yaml`; do not run) ran `launchApp clearState: true` to completion, clearing Mojab's app data once. Owner clarification 2026-11-15 authorized clearing app data in the manual context. None of the 47 flows or reusable helpers uses `clearState: true`, and no app data was cleared during the 2026-11-17 cycles.

## Project purpose and rules

Automate MOJAB's manually tested Android app flows with Maestro on the designated physical Samsung. Keep each test tied to its original MOJ-TC ID and original manual expected behavior. Preserve manual execution history and all prior automation attempts.

- Use Maestro for all mobile UI automation. Run tests sequentially and independently on the physical device.
- Only automate cases that are manually **Passed**, and reconcile eligibility and prior automation before selecting new cases.
- Never count a generated flow or an incomplete assertion set as verified. Never weaken assertions or change expected results to turn a failure into a pass.
- Never retry a failure silently. Record each new attempt, its cycle, status, duration, assertion evidence, and whether Maestro actually ran.
- Verify device, installed build, environment and session before running tests or APIs. Stop affected execution if any verification fails or authorization is lost.
- Use APIs only for approved, isolated QA fixture preparation or cleanup after verifying the mobile and API environments match. Do not change shared data.
- Never perform an electronic payment or submit a real order. Do not clear app data, reinstall, log out, delete device files, or perform other destructive actions without explicit authorization.
- Capture privacy-safe evidence for failures. Do not retain credentials, OTPs, personal account data, or raw private UI dumps in shared artifacts.
- Keep fixtures repeatable and clean up only resources created by that test. Record when no cleanup was needed or could not be performed.
- Ask for user help only when a physical-device state or authorization genuinely blocks safe progress. Preserve unrelated work while waiting.

## Project state as of the 2026-11-17 stabilization cycles (still the latest executed results)

- Three implementation batches have produced **47 flows for 47 unique MOJ-TC IDs**.
- The latest full validation ran every implemented case individually in two sequential cycles on the physical Samsung.
- Each cycle: **26 Passed, 7 Failed, 14 Blocked, 0 Not Run**. All 47 IDs were invoked in each completed cycle. No result changed between cycles, so there were no outcome-level flaky cases.
- Historically automation-verified cases: **28**. “Historically verified” means at least one approved Maestro run completed every required assertion with matching evidence. It does not mean the latest run passed.
- Current stable passes: **26 of 217 manual Passed cases (12.0%)**. Historical verified coverage: **28/217 (12.9%)**.
- Manual baseline: **306 cases, 795 historical attempts**: Passed 217, Failed 37, Blocked 21, Not Run 0, Not Applicable 31.
- Current readiness: 167 eligible cases, 47 implemented, **120 eligible cases without a flow** (92 manual Passed and 28 manual Failed; only the 92 are candidates).
- Cycle runtimes: Cycle 1 39m 41s, Cycle 2 38m 40s; total per-case runtime **1h 18m 21s**. The recovery interruption before completing Cycle 1 is excluded.
- The two cycles were run against the Development deployment baseline identified as `UI36-2026-11-15`, package version 1.0.0, versionCode 2001. Android reports install time `2026-11-10 17:23:02`; the deployment label itself is sourced from QA records because package metadata does not expose it.
- Device: Samsung SM-A175F, Android 16, ADB serial `R5GL561Q5AY`; Maestro CLI 2.7.0. App package: `com.mojab.mojab_app`.
- Device session was signed-out guest. No credential or OTP was entered. No API fixture, payment, logout, app-data clear, reinstall, shared data write, order, cart mutation or persistent wishlist change occurred.
- TC-065 writes a query into local search history; the flow clears the active query but does not delete the local history entry.
- A failed Maestro recovery attempt produced a black app screen. The user restored Mojab to guest Home and both cycles completed. The privacy-safe image is retained. A task-created temp diagnostics directory remains because automatic review rejected cleanup attempts; see the current validation report.

## Reconciled results by unique MOJ-TC ID

**Passed in both regression cycles (26):**

`MOJ-TC-005, MOJ-TC-040, MOJ-TC-043, MOJ-TC-044, MOJ-TC-045, MOJ-TC-046, MOJ-TC-048, MOJ-TC-050, MOJ-TC-051, MOJ-TC-054, MOJ-TC-055, MOJ-TC-065, MOJ-TC-066, MOJ-TC-072, MOJ-TC-097, MOJ-TC-103, MOJ-TC-104, MOJ-TC-105, MOJ-TC-106, MOJ-TC-107, MOJ-TC-113, MOJ-TC-124, MOJ-TC-147, MOJ-TC-254, MOJ-TC-259, MOJ-TC-261`.

**Failed in both cycles (7):**

`MOJ-TC-042, MOJ-TC-056, MOJ-TC-062, MOJ-TC-063, MOJ-TC-071, MOJ-TC-111, MOJ-TC-117`.

Repeat assertions: TC-042 Categories section absent; TC-056 recorded Dresses count mismatch; TC-062 recorded Arabic search-result count mismatch; TC-063 Nike suggestion type/label mismatch; TC-071 Adele suggestion absent after rapid edit; TC-111 Nike collection section absent; TC-117 Casio collection section absent. Their manual history is Passed, but current Development runs fail. Root cause is not conclusively established: catalog/content version mismatch, current search behavior/data, and over-specific snapshots are plausible. No application bug has been confirmed and no expected behavior was changed.

**Blocked in both cycles (14):**

`MOJ-TC-004, MOJ-TC-006, MOJ-TC-009, MOJ-TC-021, MOJ-TC-047, MOJ-TC-057, MOJ-TC-061, MOJ-TC-085, MOJ-TC-095, MOJ-TC-108, MOJ-TC-114, MOJ-TC-115, MOJ-TC-116, MOJ-TC-158`.

Main blockers: missing sign-in choice screen for TC-004/006/009; authorized QA account absent for TC-021; missing/unreachable event, Shahid, Adidas, Casio, dresses, golden-ticket and Golden Era content for TC-047/057/061/085/095/108/114/115/116; dedicated guest cart fixture absent for TC-158. No payment or order submission was attempted. No confirmed Maestro engine defect was found.

## Stabilization changes already made

- Matrix generation now reports pilot cases by unique ID and distinguishes implemented, latest attempt invoked, ever executed, historically verified, latest Passed/Failed/Blocked/Flaky/Not Run. Preflight-only attempts with `maestroInvoked: false` are Not Run, not test Blocked results.
- Regression runner can write to a separate JSONL history; resumes at the first uninvoked case; handles the 47-element JSON array correctly in Windows PowerShell; records each result and refreshes the matrix.
- Device cleanup is now non-destructive: the runner checks that named temporary QA dumps are absent and does not issue `adb rm`.
- README counts and cleanup description now match the 47-flow suite.
- Previously confirmed flow corrections remain: TC-103 has its required screenshot/portrait assertion; TC-113 matches the live share sheet and verifies cancel behavior; TC-065 handles Arabic diacritics and refocuses the search field. They passed the latest cycles.
- Static review found **26 relative coordinate taps** (23 in test flows and 3 in reusable flows; the original 23 omitted the reusable ones), no fixed waits, and no `clearState: true` in flows or reusable flows. See [phase1-static-lint.md](automation/execution/phase1-static-lint.md). Coordinate use remains a portability risk. All cases run as independent Maestro invocations and use reusable starting-state helpers; real account/content prerequisites still need fixtures.

## Recommended next 15 manual Passed candidates

These are candidates only; they have not been implemented in Batch 4. Confirm present eligibility, original manual steps/assertions, API requirements and current device state before selecting a batch.

| MOJ-TC | Priority | Workflow | Key precondition |
|---|---|---|---|
| 002 | P0 | Guest entry reaches Home | Supported welcome/guest entry, no OTP |
| 007 | P0 | Valid authorized registration/login | Dedicated identity and secure OTP configuration |
| 012 | P0 | Invalid verification code | Dedicated QA challenge |
| 015 | P0 | Expired verification code | Controlled expired QA challenge |
| 018 | P0 | Repeated Continue while request is pending | Authorized QA challenge and observable pending state |
| 086 | P0 | Color selection updates SKU | Known variant fixture; dedicated cart only if needed |
| 092 | P0 | PDP quantity boundaries | Known stock/cap fixture; avoid adding to cart |
| 096 | P0 | PDP price matches sticky CTA | Known priced variant; read-only |
| 148 | P0 | Add selected SKU and inspect cart | Dedicated QA cart and test-owned line cleanup |
| 149 | P0 | Increase/decrease cart quantity | Dedicated cart and known stock |
| 154 | P0 | Distinguish product variants in cart | Dedicated two-variant cart fixture |
| 161 | P0 | Cart subtotal arithmetic | Dedicated cart with known prices and quantities |
| 169 | P0 | Checkout initial summary | Dedicated account/cart/address; stop before order submission |
| 172 | P0 | Missing required address fields | Dedicated account/cart; validation only |
| 267 | P0 | Saved addresses add/edit/default | Dedicated QA account and owned/restorable addresses |

## Authoritative project files

- [Automation coverage matrix](maestro/reports/coverage-matrix.md) — current per-case classification, outcome, run links and environment gates.
- [Phase 0 baseline, 2026-11-20](automation/execution/claude-phase0-baseline-2026-11-20.md) and [Phase R1 report](automation/execution/phase-r1-report-2026-11-20.md) — latest reconciliation, blockers, cleanup proposals and phase sequence.
- 2026-11-19 phase reports: [phase0-audit](automation/execution/phase0-audit.md), [phase1](automation/execution/phase1-hardening-report.md), [phase2](automation/execution/phase2-triage-report.md), [phase3 plan](automation/execution/phase3-fixtures-plan.md) / [Stage B](automation/execution/phase3-stageb-report.md), [4A](automation/execution/phase4a-report.md), [4B](automation/execution/phase4b-readiness-report.md), [4C](automation/execution/phase4c-readiness-report.md), [Phase 5 regression gate](automation/execution/regression-2026-11-19.md).
- [Stabilization report](automation/execution/stability-reconciliation-2026-11-17.md) — latest two-cycle results, failure/blocker triage, cleanup, risks and recommendations.
- [Stabilization cycle history](automation/execution/stability-reconciliation-2026-11-17.jsonl) — new per-case attempts; Cycle 1 includes a preflight-only record.
- [Earlier full-regression report](automation/execution/full-regression-2026-11-17.md) and [its history](automation/execution/full-regression-2026-11-17.jsonl) — retained unchanged.
- [Batch 3 progress](automation/execution/batch-3-progress.md) and [Batch 3 final report](automation/execution/batch-3-final-report.md).
- [Pilot registry and required assertion labels](automation/coverage/pilot.json).
- [Coverage generator](automation/coverage/generate.mjs), [case runner](automation/execution/run-pilot.ps1), [sequential cycle runner](automation/execution/run-regression-cycle.ps1).
- [Maestro README](maestro/README.md), [Maestro config](maestro/config.yaml), [flows](maestro/flows/), [reusable flows](maestro/reusable/), [fixture guidance](maestro/fixtures/README.md), [per-run records](maestro/reports/local/), [privacy-safe evidence](maestro/evidence/).
- The sibling manual QA repository is `../MOJAB Manual testing/mojab-qa`. Its `qa/test-cases/cases.json` and `qa/execution/attempts.jsonl` are read-only sources. Do not edit them from automation work.

## Reusable master prompt

Copy this prompt into a future chat when continuing with new test cases. Replace the batch size/objective as needed; keep the safety and reconciliation rules.

> # MOJAB Maestro — Continue Automation with Reconciliation
>
> Continue the MOJAB mobile UI automation project from `PROJECT_HANDOFF_AND_MASTER_PROMPT.md` and the latest Automation Coverage Matrix. First read applicable `AGENTS.md`, the handoff, manual QA cases and history, coverage generator, pilot registry, reports, and existing Maestro flows.
>
> **Current checkpoint:** 47 unique flows have been implemented across three batches. The latest two full cycles (2026-11-17) each recorded 26 Passed, 7 Failed, 14 Blocked, 0 Not Run, with no flaky outcomes. Since 2026-11-19, every device preflight has stopped at ADB as `Not Run (environment)`; these are environment gates, not case results. Of the 120 eligible cases without a flow, only the 92 manual Passed cases are candidates. Do not assume prior results passed. Preserve all manual history and previous automation records.
>
> **Objective for this task:** [describe requested cases/batch size or stabilization work]. Do not start a later batch unless explicitly requested.
>
> **Required process**
>
> 1. Reconcile implemented flows, actual Maestro invocations, assertion evidence, readiness, and latest outcomes by original unique MOJ-TC ID. Generated or incomplete flows are never Verified.
> 2. Select only unautomated manual cases whose canonical manual status is Passed. Prioritize P0/P1 business-critical cases, while respecting each case's fixture, product clarification, account, and approval requirements.
> 3. Reuse reusable flows and approved fixtures. Give each case independent known setup, meaningful original-behavior assertions, and safe cleanup.
> 4. Before any device/UI/API action, verify the physical Samsung serial/model/connectivity, portrait and unlocked state, Mojab foreground, package/version/build identity, actual Development/Staging target, permissions, and guest or explicitly authorized QA session. Do not infer the build label from versionCode alone. Stop affected execution if verification fails or authorization is lost.
> 5. Use Maestro exclusively for mobile UI actions and assertions. Run sequentially, one test per invocation. Use APIs only for approved isolated QA data after verifying API and mobile environments match. Never make electronic payments or submit real orders.
> 6. Do not clear app data, reinstall, log out, change shared data, or remove device files without explicit authorization. A blocked state is not permission to reset it. Do not silently retry a failure; any approved follow-up is a distinct recorded attempt.
> 7. Capture privacy-safe failure evidence. Keep raw credentials, OTPs, personal data and raw dumps out of project artifacts. Verify cleanup of only resources created by the case.
> 8. Fix confirmed automation defects without weakening assertions or changing expected behavior. Do not call a failed assertion an app bug without evidence; distinguish app behavior, data/fixture mismatch, selector, timing, environment and tooling where supported.
> 9. Append new attempts to a separate execution history when appropriate. Update the matrix from actual run/evidence records, keep historical verification separate from latest outcome, and reconcile counts against unique IDs.
> 10. Report implemented/executed/verified/passed/failed/blocked/flaky/not-run counts, cycle outcomes and duration, stable passes, failures with evidence and triage, blockers, data cleanup, cumulative coverage against the 217 manual Passed baseline, risks, framework fixes, and recommended next cases.
>
> **Stop condition:** Complete only the requested scope. Do not begin the next batch. Deliver a linked report and wait for approval when approval is required.


---

## Offline draft audit (2026-11-22, late night) — read this before continuing

Full report: `automation/execution/r14-offline-audit-2026-11-22.md`. No device, regression or draft run was performed for it.

- **Coverage:** the 217 manual-Passed IDs equal the 73 pilot IDs plus the 144 draft IDs exactly (no missing ID, no duplicate, no ID in both registries, no unrelated case). **No case lacks a flow.**
- **Known issues kept documented:**
  - **MOJ-TC-028 (developer issue):** after a Mojab-only clear and "اكتشف معجب", the UI36 fresh start is inconsistent (invitation sometimes missing, black screen, Home not loading); Blocked 3/3. It needs a developer/owner look. It is recorded in its draft entry and in the 217 inventory.
  - **MOJ-TC-280 (flaky country restore):** pilot TC-280 passed in 4 of 5 recent runs. In final cycle 2 the restore-to-Egypt phase failed (element not found) and left the app on an Account layout without the guest invitation or a visible "البلد" row, so `onFlowComplete` could not restore Egypt. The isolated probe MOJ-TC-994 did not reproduce it. The production flow is unchanged; if it recurs, a Mojab-only clear restores the default country.
- **Held, not run:** MOJ-TC-052 (needs the operator to set the system font scale) and MOJ-TC-283 (its Saudi leg is not yet stable). Both are drafts that passed twice earlier.
- **Operational rules that held in this session:** never touch OS update dialogs; never unlock the device; Mojab-only app-data clears only; run a read-only preflight before each device batch and stop the batch if the device is not in a verified state.
