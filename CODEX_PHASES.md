# MOJAB Maestro — Codex Phase Prompts

How to use: start a NEW Codex task for each phase. Paste the **Common preamble** first, then the phase prompt. Do not start the next phase until you've reviewed the report of the previous one.
Workspace: `C:\Users\Hassanien\OneDrive\Dokumenter\ChatGPT\Mojab_Mobile_UI_Automation`

Phase order: 0 Audit → 1 Framework hardening → 2 Failure triage → 3 Fixtures & unblock → 4A/4B/4C New batches → 5 Full regression → 6 Remaining-120 roadmap.

---

## Common preamble (paste at the start of every phase)

```
You are continuing the MOJAB Maestro mobile UI automation project.
First read: any AGENTS.md, PROJECT_HANDOFF_AND_MASTER_PROMPT.md, maestro/README.md, maestro/reports/coverage-matrix.md, automation/coverage/pilot.json, automation/coverage/generate.mjs, automation/execution/*.md, and the sibling manual QA repo ../MOJAB Manual testing/mojab-qa (cases.json, attempts.jsonl — READ-ONLY, never edit).

Checkpoint (updated 2026-11-20): 47 flows / 47 unique MOJ-TC IDs. Latest two full cycles (2026-11-17): 26 Passed, 7 Failed, 14 Blocked, 0 Not Run, no flaky; 28 historically verified. Phases 0–5 below ran on 2026-11-19; every device step stopped at the ADB gate (Not Run (environment), not case results). Phase 6 has not started. Manual baseline: 217 Passed cases; 167 eligible; 120 eligible without a flow, of which only 92 are manual Passed candidates. Relative-coordinate taps: 26 (23 flow + 3 reusable). Latest state: automation/execution/claude-phase0-baseline-2026-11-20.md and phase-r1-report-2026-11-20.md.
Device: Samsung SM-A175F, Android 16, ADB R5GL561Q5AY, Maestro CLI 2.7.0, package com.mojab.mojab_app, Development build UI36-2026-11-15 (versionCode 2001), guest session.

Hard rules:
- Maestro only for mobile UI. One test per invocation, sequential.
- Never weaken assertions or change expected results to get a pass. Never count generated/incomplete flows as verified.
- Never retry a failure silently; every attempt is a new recorded attempt (cycle, status, duration, assertion evidence, whether Maestro actually ran).
- Before any device/API action verify: device serial/model, portrait + unlocked, Mojab foreground, package/version/build, Development vs Staging, permissions, guest or authorized QA session. Stop if anything fails.
- No payments, no real orders, no clearing app data, no reinstall, no logout, no device file deletion, no shared-data writes without my explicit approval.
- APIs only for approved isolated QA fixtures, after confirming mobile and API environments match. Clean up only what the test created.
- No credentials / OTPs / personal data / raw UI dumps in project artifacts.
- Preserve all manual history and previous automation records (append, never overwrite).
- Complete ONLY the requested phase. Do not start the next one. End with a linked report and wait for my approval.
```

---

## Phase 0 — Audit & reconciliation (read-only)

```
PHASE 0 — Read-only audit. Do not run the device and do not edit any flow.

1. Regenerate the coverage matrix (node automation/coverage/generate.mjs) and verify that counts reconcile by unique MOJ-TC ID against the handoff: 47 implemented, 26 stable Passed, 7 Failed, 14 Blocked, 28 historically verified, 217 manual Passed, 167 eligible, 120 without a flow.
2. Report any discrepancy between handoff, matrix, JSONL histories and maestro/reports/local.
3. Build a table of all 120 eligible-but-unautomated cases: ID, priority, workflow area, required fixtures (account / OTP / cart / catalog / address), API need, blocking dependency, estimated difficulty.
4. Group them into fixture-dependency clusters: (a) guest-only read-only, (b) needs catalog fixture, (c) needs QA account, (d) needs QA cart/address, (e) checkout-adjacent.
5. Verify the 23 relative-coordinate taps list: file, line, control, and which could get an accessibility ID.

Deliverable: automation/execution/phase0-audit.md. No flow/runner changes.
```

---

## Phase 1 — Framework hardening (no new test cases)

```
PHASE 1 — Framework hardening. No new MOJ-TC flows.

Implement, without weakening any existing assertion:
1. Preflight check in the runner/generator: every assertion label in pilot.json must correspond to an executed command in the flow; a Maestro SUCCESS with missing assertions must be reported as "Incomplete", never Passed (lesson from TC-103).
2. A static lint script (node) that reports: relative coordinate taps, fixed waits, clearState:true, flows missing a start-state helper, flows with no assertions. Output a markdown report.
3. Document a fixture/data contract file (maestro/fixtures/data-contract.md + machine-readable JSON): expected result counts, collections, brands, categories per case — each with dataset version and source. Do NOT edit expected values to match current data; mark mismatches as "needs owner decision".
4. Safer recovery: runner should detect black screen / notification shade / wrong foreground and stop with a clear "Not Run (environment)" record instead of auto-recovering destructively.
5. Make the runner's cycle history and matrix show: implemented / invoked / historically verified / latest outcome — all separately.

Validate by running syntax validation on all 47 flows and the matrix generator only. Run on the device only the minimum needed to confirm preflight still works (preflight-only, no test execution) unless I approve more.
Deliverable: automation/execution/phase1-hardening-report.md.
```

---

## Phase 2 — Failure triage (7 failed cases)

```
PHASE 2 — Triage the 7 repeated failures: MOJ-TC-042, 056, 062, 063, 071, 111, 117.

For each case:
1. Compare the original manual expected result/evidence (cases.json, attempts.jsonl) with the flow assertions and with the failure evidence in maestro/evidence.
2. Classify the cause with evidence only: app behavior | data/catalog mismatch | stale/over-specific snapshot | selector | timing | environment | tooling | unknown.
3. If the cause is an automation defect (selector/timing/snapshot specificity): fix it WITHOUT weakening the original expected behavior, and run once as a new recorded attempt (then once more for confirmation).
4. If it looks like an app/data issue: do NOT change the assertion and do NOT label it an app bug without evidence. Prepare a privacy-safe evidence pack and a draft bug/question note for me.
5. TC-071 was unstable in Batch 3: run it 3 sequential attempts and report variance.

Run only these 7 cases. Record every attempt in a new JSONL (automation/execution/triage-<date>.jsonl). Update the matrix.
Deliverable: automation/execution/phase2-triage-report.md with a per-case table: cause, evidence link, action taken, status, recommended owner.
```

---

## Phase 3 — Fixtures & unblocking plan (needs my approval before any write)

```
PHASE 3 — Unblock the 14 blocked cases: MOJ-TC-004, 006, 009, 021, 047, 057, 061, 085, 095, 108, 114, 115, 116, 158.

Stage A (read-only, do first and stop for my review):
1. For each blocked case list the exact missing prerequisite (Welcome/sign-in choices screen, QA account, event/Shahid/Adidas/Casio/dresses/golden-ticket/Golden Era content, guest cart).
2. Check the manual QA repo and any Swagger/admin notes for approved API endpoints and fixture history. List what is available, what needs access, and who owns it.
3. Propose a safe way to reach Welcome without clearing app data (e.g., a supported in-app path or a dedicated second device/profile) — present options and risks, do NOT execute anything destructive.
4. Design the fixture layer: maestro/fixtures/api/ scripts (create/verify/cleanup), aliases for test-owned resources, secret loading from a local secret store at runtime (no secrets in the repo), environment match check between mobile build and API target.

Stage B (only after I approve in writing): implement the fixture scripts for approved isolated QA data only, dry-run first, verify cleanup through the documented API, then re-run the blocked cases once each as new recorded attempts.

Deliverable: automation/execution/phase3-fixtures-plan.md (and Stage B report if approved). If a prerequisite needs me (device state, QA account, OTP channel), ask me explicitly and wait.
```

---

## Phase 4A — Batch 4A: read-only PDP cases (no cart, no account)

```
PHASE 4A — Implement and run: MOJ-TC-086 (color selection updates SKU), MOJ-TC-092 (PDP quantity boundaries), MOJ-TC-096 (PDP price matches sticky CTA).

1. Confirm each is manual Passed, unautomated, and eligible. Read original manual steps/assertions.
2. Identify a known stable variant/priced product in Development and record the data it depends on in the data contract (Phase 1). If no stable fixture exists, stop and report.
3. Write one flow per case using reusable helpers, independent start state, meaningful original-behavior assertions, no fixed waits, prefer accessibility IDs/text over coordinates. Do not add to cart.
4. Register assertion labels in pilot.json; run syntax validation; run each case once individually on the device, then one confirmation cycle as a distinct recorded attempt.
5. Update matrix and histories. Report counts, durations, evidence, failures with triage.

Stop after 4A. Do not start 4B.
```

---

## Phase 4B — Batch 4B: authentication cases (requires approved QA identity/challenge)

```
PHASE 4B — Candidates: MOJ-TC-002 (guest entry reaches Home), 007 (valid authorized registration/login), 012 (invalid verification code), 015 (expired code), 018 (repeated Continue while pending).

Prerequisites (verify first; if any is missing, stop and ask me): reachable Welcome screen (see Phase 3), dedicated QA identity, a secure OTP/challenge mechanism that does NOT put OTPs or credentials into repo files/logs, controlled expired-challenge setup for 015, observable pending state for 018.

Then: implement one flow per case with independent setup and safe cleanup; secrets loaded at runtime only; mask any sensitive text in evidence; run each case once and one confirmation cycle; no logout/app-data-clear without my explicit approval (if a case needs it, stop and ask).
Report as in 4A.
```

---

## Phase 4C — Batch 4C: cart / checkout / addresses (requires dedicated QA cart + account)

```
PHASE 4C — Candidates: MOJ-TC-148, 149, 154, 161, 169, 172, 267.

Prerequisites: dedicated QA account, dedicated cart with known stock/prices (two-variant fixture for 154, known prices/quantities for 161), restorable addresses for 267, approved API fixture scripts from Phase 3 with verified cleanup.

Absolute limits: STOP BEFORE ORDER SUBMISSION. No electronic payment. 169 and 172 are validation/summary only.
Implement per-case flows with test-owned line cleanup, verify cleanup via API, run each once + one confirmation cycle, record everything. Do not modify shared data. If any prerequisite is missing or environments don't match, stop and report.
```

---

## Phase 5 — Full regression & coverage report

```
PHASE 5 — Full regression of all implemented flows (now 47 + approved new ones).

1. Full device/build/session verification first. If the build differs from UI36-2026-11-15, record the new build identity and do not compare silently to old runs.
2. Run two sequential cycles, one invocation per case, into a separate JSONL (automation/execution/full-regression-<date>.jsonl). No silent retries.
3. Report: implemented / executed / verified / Passed / Failed / Blocked / Flaky / Not Run, cycle durations, stable passes, historical verification, coverage vs 217, failure triage, blockers, cleanup status, risks, framework fixes, and the recommended next 15 cases.
Deliverable: automation/execution/regression-<date>.md. Stop after delivering.
```

---

## Phase 6 — Roadmap for the remaining ~120 cases

```
PHASE 6 — Planning only; no implementation.

Using the Phase 0 clusters and fixture status, produce a wave plan to automate the remaining eligible cases: waves of 10–15 cases, ordered by P0/P1 priority and fixture readiness, with per-wave prerequisites, risks, expected runtime, and an approval checklist. Include a recommendation on when to move to CI/scheduled runs and what device setup that needs.
Deliverable: automation/execution/roadmap-<date>.md.
```
