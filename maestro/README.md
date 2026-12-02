# Mojab Maestro UI automation

The pilot contains 73 unique cases from the manual campaign (47 from Batches 1–3, plus MOJ-TC-053, MOJ-TC-093, MOJ-TC-099 and MOJ-TC-073, promoted from the drafts on 2026-11-20, and MOJ-TC-148, MOJ-TC-149, MOJ-TC-152, MOJ-TC-086, MOJ-TC-151, MOJ-TC-154 and MOJ-TC-049, promoted on 2026-11-21; and MOJ-TC-068, 080, 096, 279, 281, 150, 153, 155, 156, 161 and 280, promoted on 2026-11-22 after the requirement-gap review, MOJ-TC-011, promoted on 2026-11-22 and run right after MOJ-TC-009 while the signed-out entry state exists, and MOJ-TC-002, promoted on 2026-11-22 and run right after MOJ-TC-011 from the signed-out entry; regression cycles start with a Mojab-only app-data clear and the app opened by the operator; and MOJ-TC-100 and 168, promoted on 2026-11-22 after three draft passes each; each adds and removes one QA guest cart line). Six pilot cases change guest cart data (148, 149, 152, 086, 151, 154: each adds QA lines and removes them in the flow), and MOJ-TC-049 temporarily enables airplane mode (restored by its onFlowComplete hook). Open the [coverage matrix](reports/coverage-matrix.md) for the order, current results, case IDs and per-run records. Every selected case has its own flow.

The authentication input cases start at Arabic signed-out entry with Egypt’s +20 form. The phone field has no accessibility identifier on this build. Its percentage selector was verified against the physical Samsung’s current hierarchy. The inputs are blank, letters, symbols and an incomplete two-digit value. The app stays signed out throughout these cases.

## Run a case

1. Connect the designated physical Samsung SM-A175F over ADB. Keep the phone unlocked and in portrait, and keep location permission denied.
2. Confirm that the installed Mojab build connects to an approved Development or Staging environment using deployment information for that installation. Identify the in-app build label and check the package version code and last-update time. Version code 2001 was shared by multiple UI revisions.
3. Verify the Arabic guest session. For MOJ-TC-004, MOJ-TC-006 and MOJ-TC-009, open the sign-in choices with متابعة عبر الجوال and متابعة كزائر. For the storefront cases, use the guest session on Home. The cold-launch case enters the guest storefront where needed. Leave an unrecognized signed-in account untouched.
4. From the automation workspace root, supply the values verified in steps 2 and 3. The variables below are PowerShell variables for those values.

~~~powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File automation/execution/run-pilot.ps1 -CaseId MOJ-TC-062 -Environment $ApprovedEnvironment -ApprovedBuild $VerifiedBuildId -ExpectedVersionCode $VerifiedVersionCode -ExpectedLastUpdateTime $VerifiedLastUpdateTime -GuestSessionVerified -MaestroPath "$env:LOCALAPPDATA\Programs\Maestro CLI 2.7.0\maestro\bin\maestro.bat" -ReuseDriver
~~~

Use the manual QA environment ID format for the build, such as the recorded historical ID UI36-2026-11-15. Use yyyy-MM-dd HH:mm:ss for the ADB package update time. Add `-PreflightOnly` to verify the environment and record the result without invoking Maestro. The PowerShell execution option applies to the child process.

The runner accepts an explicit `-MaestroPath` so a side-by-side CLI can be selected without changing Maestro Studio or the machine PATH. Arabic search cases require Maestro CLI 2.7.0 or newer; 2.6.1 cannot enter Arabic text on Android. The Windows 2.7.0 release is installed at `%LOCALAPPDATA%\Programs\Maestro CLI 2.7.0\maestro\bin\maestro.bat` on this workstation. Add `-ReuseDriver` when the compatible Maestro Android driver is already installed. ADB identifies the target and checks the existing state. Maestro performs the UI actions and assertions.

The runner pins the recorded physical device and verifies package metadata, portrait, awake/unlocked state, foreground app, visible screen frame and denied location permission. A locked screen, notification shade, black frame, wrong foreground, or environment mismatch ends with a `Not Run` record categorized as `environment`; the runner does not launch or restart Mojab to recover. It checks that the two named temporary QA dumps are absent and never deletes files from the device. Authentication flows return to the sign-in choices. Storefront flows use Home as their starting point and return there after completion. The Home layout and carousel cases relaunch Mojab with app data preserved before starting, so a prior scroll offset cannot carry into the next case. Review the guest session and fixture after an interrupted flow.

Storefront cases use the published Development or Staging content available during the run. Several scenarios require a specific catalog fixture. The selected-state checks depend on the Samsung’s verified viewport. The profile and favorite checks also use [cropped visual fixtures](fixtures/README.md).

## Coverage and evidence

- [Coverage matrix](reports/coverage-matrix.md) lists all manual cases, readiness, blockers, and the 73 selected pilot cases in order.
- The manual source is the sibling MOJAB Manual testing/mojab-qa repository. It supplies cases, historical attempts, QA constraints, Figma references and fixture history. The automation report generator reads those sources in place.
- Each preflight or run writes a separate record under maestro/reports/local. A real run with a matching Maestro JUnit result produces a privacy-safe assertion summary under maestro/evidence. Maestro's raw reports, logs and screenshots are processed in a local temporary directory and removed. Review any cleanup failure reported by the runner.
- An assertion-confirmed failure, incomplete assertion evidence, and an environment preflight stop have different results. A Passed result requires a matching successful Maestro JUnit result and an executed `COMPLETED` command for every assertion named in `automation/coverage/pilot.json`. A Maestro `SUCCESS` missing any required assertion is `Incomplete`, never Passed. Mixed Passed and Failed results for comparable runs are flagged as Flaky in the matrix.
- The matrix separates implemented, invoked, historically verified, and latest outcome by unique MOJ-TC ID. Cycle-history records also store these as separate fields.
- The latest outcome comes only from a Maestro-invoked run. Preflight-only records (`maestroInvoked: false`, and `preflightOnly: true` on new records) never replace it; the matrix shows them in a separate "Environment gate after latest run" column. A case shows `Not Run` only if it has never been invoked. Batch preflight events from any `automation/execution/*.jsonl` history appear in the "Batch-level preflights" table. Without `-CaseId`, the runner files a preflight under its default case, MOJ-TC-004; that record is a probe, not a TC-004 result.
- Draft flows live in `maestro/drafts/` and are registered in `automation/coverage/drafts.json`. They are outside the suite glob (`flows/*/`) and outside `pilot.json`, so the regression runner, its pilot-registry check and the matrix ignore them. A draft is **not implemented or verified** until it is promoted into `maestro/flows/` and `pilot.json` and passes on the device. Validate drafts with `node automation/coverage/validate-pilot.mjs --registry automation/coverage/drafts.json` and lint them with `node automation/coverage/lint-maestro.mjs --flows maestro/drafts --out <report>`.
- **Running a draft:** `run-pilot.ps1 -Registry drafts -CaseId MOJ-TC-0xx` plus the usual deployment and `-MaestroPath` arguments and the session attestation that matches the draft's `sessionType`:

  | sessionType | Attestation switch |
  |---|---|
  | `Guest` | `-GuestSessionVerified` |
  | `DedicatedAccount` | `-AccountSessionVerified` (the signed-in dedicated QA account, confirmed in chat by alias only) |
  | `Registration` | `-RegistrationStateVerified` (fresh dedicated registration at the stated onboarding step) |

  - A mismatched or extra attestation switch, an unknown type, or a pilot case declaring a non-guest type is refused with exit code 4, before any lock or device action, and no record is written.
  - Pilot cases are guest-only; a missing `sessionType` means `Guest`.
  - Draft records store `sessionType` but never the account identity.
  - The preflight, shared `pilot.lock`, assertion evidence, privacy handling and temp cleanup are identical to a pilot run.
  - Records go to `maestro/reports/drafts/` and evidence to `maestro/evidence/drafts/`. The coverage matrix never reads either, so draft results never appear as pilot outcomes.
  - Records carry `registry: drafts` and `implemented: false`.
  - The runner refuses a draft run without an explicit `-CaseId`, a draft ID that is also a pilot case, or a flow outside `maestro/drafts/`.
  - `run-regression-cycle.ps1` never passes `-Registry`, so it runs exactly the cases in `pilot.json`, in order. It requires a non-empty registry with unique IDs, and every flow must pass the assertion-label validator.
  - **Promoting a draft:** move its flow into `maestro/flows/<area>/` (commands unchanged), append it to `pilot.json`, remove it from `drafts.json`, archive the draft file under `automation/archive/`, and add its data-contract entry. Draft runs never count as production verification; the case needs its own pilot run. MOJ-TC-053 was promoted this way in Phase R6.
  - Draft attempt histories (for example `automation/execution/draft-runs-<date>.jsonl`) must put `"registry": "drafts"` on every line. The coverage generator skips such events, so draft preflights never appear in the matrix's batch-preflight table.
- **Approval-gated drafts:** any draft whose registry entry does not set `approvalBeforeFirstRun: false` (currently MOJ-TC-260, which opens the device mail app, and 21 of the R11 drafts: cart, favorite or network changes, and cases that need a signed-in dedicated account, sandbox fixtures or a fresh registration) is refused, with exit code 3 and no record, lock or device action. It runs only when **both** of these hold:
  1. `automation/coverage/draft-approvals.json` contains `{"id", "approved": true, "approvedBy", "approvedAt", "scope"}` for it, added only after the user approves in chat.
  2. `-ExternalAppApproved` is passed.

  The draft validator also rejects any draft that taps a send or call control.

  R11 drafts also carry a `prerequisites` list (for example a signed-in dedicated QA account, a sandbox order state, an empty guest cart, or a temporary network change). A draft must not run until its prerequisites are in place. Account and registration drafts also need a session attestation other than the guest one before any run.
- When a run fails or stops, the record and evidence summary may carry an optional `failedStep`. It locates the deepest failed Maestro step from the debug output's `depth` and `runFlow` source: `commandType`, `depth`, `flowFile`, `flowChain` (file names only), 1-based `commandIndex` within that file, and an `errorCategory` (`element-not-found`, `assertion-false`, `screenshot-mismatch`, `app-launch`, `other`, `none-reported`). It never stores selectors, labels, UI text, error messages, screenshots or hierarchy.
- Run records, evidence summaries and cycle histories are written as UTF-8 without a BOM. Records written before 2026-11-20 may begin with a BOM; the generator strips it when reading.
- `maestro/fixtures/data-contract.md` and `.json` preserve literal expected counts and catalog/content values with source locations and dataset-version status. Unknown or mismatched current data must not be used to rewrite expected values.
- Run `node automation/coverage/validate-pilot.mjs` to check assertion-label contracts and `node automation/coverage/lint-maestro.mjs` to regenerate the static lint report. Neither script runs Maestro or contacts a device.

Regenerate the matrix from the automation workspace root. Pass the manual QA directory as the first argument if it lives elsewhere.

~~~powershell
node automation/coverage/generate.mjs
~~~

## API fixtures

This pilot uses a signed-out local session and existing storefront fixtures. The manual workspace has a historical Swagger access follow-up and a read-only Development admin review. Cases that require API fixtures need a verified mobile deployment and its corresponding API contract before fixture setup or cleanup can run.

For each future API-backed case, use documented endpoints for QA-owned resources. Confirm that the mobile build and the fixture API target the same approved environment, load credentials from the approved local secret store at runtime, and record the fixture owner, resource aliases, allowed mutations and cleanup result in the automation run. Verify cleanup through the documented API. The matrix links pending business rules and fixtures to their canonical case IDs.
