# Mojab Mobile UI Automation

End-to-end Android UI automation suite for the **Mojab** mobile application built with [Maestro](https://maestro.mobile.dev/), PowerShell execution runners, and Node.js validation/coverage tooling.

- **96 promoted test flows** in `maestro/flows/` (registered in `automation/coverage/pilot.json`)
- **121 draft test flows** in `maestro/drafts/` (registered in `automation/coverage/drafts.json`)
- **11 reusable subflows** in `maestro/reusable/`

---

## Repository Structure

```text
Mojab_MOB_Automation/
├── README.md
├── .gitignore
├── automation/
│   ├── coverage/                    # Registries, static linting, validation & matrix generator
│   │   ├── pilot.json               # Promoted pilot flow registry (96 cases)
│   │   ├── drafts.json              # Draft flow registry (121 cases)
│   │   ├── draft-approvals.json     # Explicit approvals for side-effecting drafts
│   │   ├── validate-pilot.mjs       # Validates flow assertion contracts
│   │   ├── lint-maestro.mjs         # Static linter for Maestro YAML flows
│   │   └── generate.mjs             # Generates maestro/reports/coverage-matrix.md
│   └── execution/                   # Device execution runners & session helpers
│       ├── run-pilot.ps1            # Run a single pilot or draft flow with preflight & evidence
│       ├── run-regression-cycle.ps1 # Run the full pilot regression suite in order
│       ├── inspect-screen-frame.mjs # Screen frame visibility check helper
│       └── helpers/                 # Shared PowerShell & Maestro session helpers
└── maestro/
    ├── config.yaml                  # Maestro suite glob (flows/*/MOJ-TC-*.yaml)
    ├── README.md                    # Detailed runner rules, gates & evidence spec
    ├── flows/                       # Promoted test flows grouped by domain
    │   ├── account/
    │   ├── authentication/
    │   ├── cart/
    │   ├── catalog/
    │   ├── checkout/
    │   ├── discovery/
    │   ├── home/
    │   ├── orders/
    │   ├── personalization/
    │   └── wishlist/
    ├── drafts/                      # Work-in-progress flows awaiting verification & promotion
    ├── reusable/                    # Shared subflows invoked via runFlow
    ├── fixtures/                    # Data contract & reference screenshots for visual checks
    └── reports/
        └── coverage-matrix.md       # Current test coverage & execution matrix
```

> Local execution outputs (`maestro/reports/local/`, `maestro/reports/drafts/`, `maestro/evidence/`, `*_diff.png`, and local logs) are ignored via `.gitignore`.

---

## Prerequisites

1. **Android Debug Bridge (ADB)** installed and available on `PATH`, with a test Android device connected, unlocked, in portrait orientation, and location permission denied.
2. **Maestro CLI `>= 2.7.0`** (required for Arabic text input on Android; older versions such as `2.6.1` cannot enter Arabic text).
3. **Node.js `>= 18`** (for validation, linting, and coverage matrix scripts).
4. **Windows PowerShell** (for `run-pilot.ps1` and `run-regression-cycle.ps1`).

---

## Quick Start

### 1. Validate & Lint Flows (Offline — No Device Required)

Run these before committing any flow or registry changes:

```powershell
# Validate promoted pilot flows against pilot.json
node automation/coverage/validate-pilot.mjs

# Validate draft flows against drafts.json
node automation/coverage/validate-pilot.mjs --registry automation/coverage/drafts.json

# Run static Maestro linter
node automation/coverage/lint-maestro.mjs
```

### 2. Run a Single Promoted Flow

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File automation/execution/run-pilot.ps1 `
  -CaseId MOJ-TC-062 `
  -Environment Development `
  -ApprovedBuild UI36-2026-11-15 `
  -ExpectedVersionCode 2001 `
  -ExpectedLastUpdateTime "2026-11-15 12:00:00" `
  -GuestSessionVerified `
  -MaestroPath "$env:LOCALAPPDATA\Programs\Maestro CLI 2.7.0\maestro\bin\maestro.bat" `
  -ReuseDriver
```

- Add `-PreflightOnly` to check device/environment readiness without invoking Maestro.

### 3. Run a Draft Flow

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File automation/execution/run-pilot.ps1 `
  -Registry drafts `
  -CaseId MOJ-TC-257 `
  -Environment Development `
  -ApprovedBuild UI36-2026-11-15 `
  -ExpectedVersionCode 2001 `
  -ExpectedLastUpdateTime "2026-11-15 12:00:00" `
  -AccountSessionVerified `
  -MaestroPath "$env:LOCALAPPDATA\Programs\Maestro CLI 2.7.0\maestro\bin\maestro.bat" `
  -ReuseDriver
```

Session attestation switches must match the draft's `sessionType` in `automation/coverage/drafts.json`:
- `Guest` → `-GuestSessionVerified`
- `DedicatedAccount` → `-AccountSessionVerified`
- `Registration` → `-RegistrationStateVerified`

### 4. Run Full Pilot Regression

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File automation/execution/run-regression-cycle.ps1
```

---

## Team Workflow

1. **Add new test cases as drafts first** under `maestro/drafts/<domain>/MOJ-TC-XXX.yaml` and register them in `automation/coverage/drafts.json`.
2. **Validate locally** with `validate-pilot.mjs` and `lint-maestro.mjs`.
3. **Promote verified drafts** by moving the flow to `maestro/flows/<domain>/`, moving its registry entry from `drafts.json` to `pilot.json`, updating `maestro/fixtures/data-contract.json` if needed, and running a fresh pilot verification.
4. **Never commit credentials, OTPs, personal device logs, or raw screenshots.** Pass runtime secrets via `-MaestroEnv` only.

---

## Further Documentation

- [Maestro Runner & Gate Rules](maestro/README.md)
- [Visual Fixtures & Data Contract](maestro/fixtures/README.md)
- [Coverage Matrix](maestro/reports/coverage-matrix.md)
