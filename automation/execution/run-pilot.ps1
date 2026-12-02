[CmdletBinding()]
param(
    [ValidatePattern('^MOJ-TC-\d{3}$')]
    [string]$CaseId = 'MOJ-TC-004',
    [ValidateSet('Development', 'Staging')]
    [string]$Environment,
    [ValidatePattern('^UI\d{1,5}-\d{4}-\d{2}-\d{2}$')]
    [string]$ApprovedBuild,
    [ValidatePattern('^\d{1,12}$')]
    [string]$ExpectedVersionCode,
    [ValidatePattern('^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}$')]
    [string]$ExpectedLastUpdateTime,
    [ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })]
    [string]$MaestroPath,
    [Alias('GuestEntryVerified')]
    [switch]$GuestSessionVerified,
    # Session attestations for drafts whose registry entry declares a non-guest sessionType
    # (R12). Exactly one attestation switch may be passed, and it must match the case's sessionType:
    # Guest -> -GuestSessionVerified; DedicatedAccount -> -AccountSessionVerified;
    # Registration -> -RegistrationStateVerified. Pilot cases are guest-only.
    [switch]$AccountSessionVerified,
    [switch]$RegistrationStateVerified,
    [switch]$ReuseDriver,
    [switch]$PreflightOnly,
    # 'pilot' (default) is the production registry (automation/coverage/pilot.json) and behaves exactly as before.
    # 'drafts' runs a case from automation/coverage/drafts.json with the same preflight, lock and
    # evidence handling, but writes records to maestro/reports/drafts and evidence to
    # maestro/evidence/drafts, which the coverage matrix never reads.
    [ValidateSet('pilot', 'drafts')]
    [string]$Registry = 'pilot',
    # Required, together with a matching entry in automation/coverage/draft-approvals.json, for any
    # draft whose registry entry does not set approvalBeforeFirstRun to false (e.g. MOJ-TC-260 and the
    # R11 cart, favorite, network, account and registration drafts). The switch name is historical.
    [switch]$ExternalAppApproved,
    # Optional in-memory runtime variables passed to Maestro via -e KEY=VALUE (e.g. QA_PHONE_NATIONAL,
    # QA_OTP). Never logged, never written to run records, evidence, or console output.
    [hashtable]$MaestroEnv
)

$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../..')).Path
$isDraft = $Registry -eq 'drafts'
$registryFile = if ($isDraft) { 'automation/coverage/drafts.json' } else { 'automation/coverage/pilot.json' }
# Named $registryEntries: PowerShell variable names are case-insensitive, so $registry would collide with -Registry.
$registryEntries = Get-Content -LiteralPath (Join-Path $root $registryFile) -Raw -Encoding UTF8 | ConvertFrom-Json
$pilot = $registryEntries | Where-Object { $_.id -eq $CaseId } | Select-Object -First 1
if (!$pilot -or !$pilot.flow -or !$pilot.checks) { throw "$CaseId has no runnable flow and assertion list in the $Registry registry." }
if ($isDraft) {
    # Drafts must be explicitly named, must never shadow a pilot case, and must stay inside maestro/drafts.
    if (!$PSBoundParameters.ContainsKey('CaseId')) { throw 'A draft run requires an explicit -CaseId.' }
    $pilotIds = @(Get-Content -LiteralPath (Join-Path $root 'automation/coverage/pilot.json') -Raw -Encoding UTF8 | ConvertFrom-Json | ForEach-Object id)
    if ($pilotIds -contains $pilot.id) { throw "$CaseId is a pilot case; run it without -Registry drafts." }
    if ($pilot.status -ne 'draft') { throw "$CaseId is not marked as a draft in $registryFile." }
    $draftsRoot = [IO.Path]::GetFullPath((Join-Path $root 'maestro/drafts')).TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
    $draftFlow = [IO.Path]::GetFullPath((Join-Path $root $pilot.flow))
    if (!$draftFlow.StartsWith($draftsRoot, [StringComparison]::OrdinalIgnoreCase) -or
        [IO.Path]::GetFileName($draftFlow) -ne "$($pilot.id).yaml") {
        throw "$CaseId draft flow must be maestro/drafts/<area>/$($pilot.id).yaml inside the workspace."
    }
    # Approval gate (fail closed): only an explicit false skips it. Checked before any lock or device action.
    if ($pilot.approvalBeforeFirstRun -ne $false) {
        $approvalFile = Join-Path $root 'automation/coverage/draft-approvals.json'
        $approved = $false
        if ($ExternalAppApproved -and (Test-Path -LiteralPath $approvalFile -PathType Leaf)) {
            $approvals = @(Get-Content -LiteralPath $approvalFile -Raw -Encoding UTF8 | ConvertFrom-Json)
            $approved = [bool]($approvals | Where-Object {
                $_.id -eq $pilot.id -and $_.approved -eq $true -and $_.approvedBy -and $_.approvedAt -and $_.scope
            } | Select-Object -First 1)
        }
        if (!$approved) {
            # Generic wording: the gate covers any approval-gated draft (external app, cart, favorite,
            # network or account side effects); the registry's deviceSideEffects text says which.
            $sideEffects = if ($pilot.deviceSideEffects) { " Recorded side effects: $($pilot.deviceSideEffects)" } else { '' }
            [Console]::Error.WriteLine("$CaseId is an approval-gated draft and requires explicit user approval before its first run.$sideEffects " +
                'Record the approval in automation/coverage/draft-approvals.json and pass -ExternalAppApproved. Nothing was run.')
            exit 3
        }
    }
}
# Session-type gate (fail closed; checked before any lock or device action). A missing sessionType
# means Guest, so existing pilot entries and the regression cycle behave exactly as before.
$sessionType = if ($pilot.sessionType) { [string]$pilot.sessionType } else { 'Guest' }
$sessionAttestation = @{
    Guest            = @{ Switch = 'GuestSessionVerified'; Given = [bool]$GuestSessionVerified; Label = 'User-attested' }
    DedicatedAccount = @{ Switch = 'AccountSessionVerified'; Given = [bool]$AccountSessionVerified; Label = 'User-attested: dedicated QA account' }
    Registration     = @{ Switch = 'RegistrationStateVerified'; Given = [bool]$RegistrationStateVerified; Label = 'User-attested: fresh dedicated registration at the stated onboarding step' }
}
if (!$sessionAttestation.ContainsKey($sessionType)) {
    [Console]::Error.WriteLine("$CaseId declares an unknown sessionType '$sessionType' in $registryFile. Nothing was run.")
    exit 4
}
$givenSwitches = @($sessionAttestation.Keys | Where-Object { $sessionAttestation[$_].Given })
$wrongSwitches = @($givenSwitches | Where-Object { $_ -ne $sessionType } | ForEach-Object { "-$($sessionAttestation[$_].Switch)" })
if ($wrongSwitches.Count) {
    [Console]::Error.WriteLine("$CaseId requires sessionType $sessionType (attest with -$($sessionAttestation[$sessionType].Switch)); " +
        "refusing the mismatched attestation $($wrongSwitches -join ', '). Nothing was run.")
    exit 4
}
$sessionVerified = $sessionAttestation[$sessionType].Given
$assertions = [ordered]@{}
foreach ($check in $pilot.checks) { $assertions[$check] = 'Not Run' }
$appId = 'com.mojab.mojab_app'
$serial = 'R5GL561Q5AY'
$model = 'SM-A175F'
$runId = [guid]::NewGuid().ToString('N')
$tempRoot = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$tempName = "mojab-maestro-$runId"
$scratch = Join-Path $tempRoot $tempName
$clock = [Diagnostics.Stopwatch]::StartNew()
# Write JSON as UTF-8 without a byte-order mark. Windows PowerShell 5.1's
# Set-Content -Encoding UTF8 adds a BOM, which made run records inconsistent.
$utf8NoBom = New-Object System.Text.UTF8Encoding $false
function Write-Utf8NoBom([string]$Path, [string]$Text) {
    [IO.File]::WriteAllText($Path, $Text, $utf8NoBom)
}
$run = [ordered]@{
    runId = $runId
    caseId = $pilot.id
    flowPath = $pilot.flow
    flowRevision = $null
    implemented = [bool]$pilot.flow
    invoked = $false
    historicallyVerified = $false
    latestOutcome = 'Not Run'
    at = [DateTimeOffset]::UtcNow.ToString('o')
    build = $null
    device = $null
    environment = $null
    maestroVersion = $null
    maestroPath = $null
    status = 'Not Run'
    resultCategory = 'environment'
    maestroInvoked = $false
    durationMs = $null
    assertionResults = $assertions
    failureReason = $null
    evidencePath = $null
    relatedBug = $null
    fixtureStatus = 'Guest entry required. No API fixture.'
    cleanupStatus = 'No case data created. Device dump cleanup not checked.'
    rawEvidenceCleanup = 'Not needed'
    preflight = [ordered]@{ completed = $false; checks = @(); session = 'Not verified' }
    preflightOnly = [bool]$PreflightOnly
}
# Draft-only record fields and output locations. Pilot records keep their existing format and paths.
$reportDirectory = Join-Path $root 'maestro/reports/local'
$evidenceDirectory = 'maestro/evidence'
if ($isDraft) {
    $reportDirectory = Join-Path $root 'maestro/reports/drafts'
    $evidenceDirectory = 'maestro/evidence/drafts'
    $run.implemented = $false
    $run.registry = 'drafts'
    $run.draftStatus = 'draft - not part of the pilot or the coverage matrix'
    $run.sessionType = $sessionType
}
# One shared lock for pilot and draft runs, so only one Maestro run uses the device at a time.
$lockDirectory = Join-Path $root 'maestro/reports/local'

function Invoke-PinnedAdb {
    param([string[]]$Arguments)
    $output = & $adb.Source -s $serial @Arguments 2>$null
    if ($LASTEXITCODE -ne 0) { throw 'An ADB device verification command failed.' }
    return ($output -join [Environment]::NewLine).Trim()
}

function Invoke-Maestro {
    param([string[]]$Arguments)
    $ErrorActionPreference = 'Continue'
    & $maestroExecutable @maestroPrefix @Arguments 2>&1
    $script:maestroExitCode = $LASTEXITCODE
}

# Locates the deepest FAILED step in Maestro's flattened debug commands (Maestro 2.7 records
# metadata.depth and, for runFlow, the relative sourceDescription). Returns only privacy-safe
# metadata: command type, depth, helper file-name chain, 1-based command index within that file,
# and a fixed error category. No selector, label, UI text, error message, screenshot or hierarchy.
function Get-FailedStepLocation {
    param([object[]]$Commands, [string]$CaseFlowName)
    if (!$Commands -or @($Commands | Where-Object { $null -ne $_.metadata.depth }).Count -eq 0) { return $null }
    $ignored = @('applyConfigurationCommand', 'defineVariablesCommand')
    $files = @{}      # depth -> flow file whose commands run at that depth
    $counters = @{}   # depth -> number of YAML list items seen at that depth in the current file
    $files[0] = $CaseFlowName
    $counters[0] = 0
    $deepest = $null
    foreach ($step in $Commands) {
        $depth = [int]$step.metadata.depth
        $type = ($step.command.PSObject.Properties | Where-Object { $null -ne $_.Value } | Select-Object -First 1).Name
        if ($type -notmatch '^[A-Za-z]+$') { continue }
        $index = $null
        if ($ignored -notcontains $type) {
            $counters[$depth] = [int]$counters[$depth] + 1
            $index = $counters[$depth]
        }
        if ($type -eq 'runFlowCommand') {
            $source = [string]$step.command.runFlowCommand.sourceDescription
            $name = if ($source) { [IO.Path]::GetFileName($source) } else { 'inline-runFlow' }
            if ($name -notmatch '^[A-Za-z0-9._-]{1,80}$') { $name = 'unrecognized' }
            $files[$depth + 1] = $name
            $counters[$depth + 1] = 0
            foreach ($key in @($files.Keys)) { if ($key -gt $depth + 1) { $files.Remove($key); $counters.Remove($key) } }
        }
        if ($step.metadata.status -eq 'FAILED' -and (!$deepest -or $depth -ge $deepest.depth)) {
            $message = [string]$step.metadata.error.message
            $category = switch -Regex ($message) {
                '^No visible element|^Element not found' { 'element-not-found'; break }
                '^Assertion is false' { 'assertion-false'; break }
                '^Comparison error|^Screenshot size mismatch' { 'screenshot-mismatch'; break }
                '(?i)launch' { 'app-launch'; break }
                default { if ($message) { 'other' } else { 'none-reported' } }
            }
            $chain = @(0..$depth | ForEach-Object { $files[$_] })
            $deepest = [ordered]@{
                commandType = $type
                depth = $depth
                flowFile = $files[$depth]
                flowChain = $chain
                commandIndex = $index
                errorCategory = $category
            }
        }
    }
    return $deepest
}

function Test-PreviouslyVerifiedPass {
    foreach ($path in Get-ChildItem -LiteralPath $reportDirectory -File -Filter '*.json' -ErrorAction SilentlyContinue) {
        try { $prior = Get-Content -LiteralPath $path.FullName -Raw -Encoding UTF8 | ConvertFrom-Json } catch { continue }
        if ($prior.caseId -ne $pilot.id -or $prior.flowPath -ne $pilot.flow -or $prior.status -ne 'Passed' -or
            !$prior.maestroInvoked -or !$prior.evidencePath -or !$prior.build.approvedId -or !$prior.environment -or !$prior.device) { continue }
        if ($prior.evidencePath -ne "$evidenceDirectory/$($prior.runId).json") { continue }
        $evidencePath = Join-Path $root $prior.evidencePath
        if (!(Test-Path -LiteralPath $evidencePath -PathType Leaf)) { continue }
        try { $evidence = Get-Content -LiteralPath $evidencePath -Raw -Encoding UTF8 | ConvertFrom-Json } catch { continue }
        if ($evidence.caseId -ne $prior.caseId -or $evidence.maestroStatus -ne 'SUCCESS' -or $evidence.maestroExitCode -ne 0) { continue }
        $complete = $true
        foreach ($check in $pilot.checks) {
            $priorProperty = $prior.assertionResults.PSObject.Properties[$check]
            $evidenceProperty = $evidence.assertionResults.PSObject.Properties[$check]
            if (!$priorProperty -or !$evidenceProperty -or $priorProperty.Value -ne 'Passed' -or $evidenceProperty.Value -ne 'Passed') {
                $complete = $false
                break
            }
        }
        if ($complete) { return $true }
    }
    return $false
}

$lock = $null
$originalFontScale = $null
$fontScaleChanged = $false
$reason = 'Device preflight could not complete.'
$reasonCategory = 'environment'
try {
    [void][IO.Directory]::CreateDirectory($reportDirectory)
    [void][IO.Directory]::CreateDirectory($lockDirectory)
    $reason = 'Another pilot run is using this workspace.'
    $lock = [IO.File]::Open((Join-Path $lockDirectory 'pilot.lock'), 'OpenOrCreate', 'ReadWrite', 'None')

    $reason = 'Node.js is unavailable for the pilot assertion-label preflight.'
    $node = Get-Command node -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (!$node) { throw $reason }
    $reasonCategory = 'automation-preflight'
    $reason = 'A required pilot assertion label does not map to an assertion command in the flow.'
    $contractArguments = @((Join-Path $root 'automation/coverage/validate-pilot.mjs'), '--case', $pilot.id)
    if ($isDraft) { $contractArguments += @('--registry', $registryFile) }
    $contractOutput = @(& $node.Source @contractArguments 2>&1)
    if ($LASTEXITCODE -ne 0) { throw $reason }
    $run.preflight.checks += 'Pilot assertion labels map to assertion commands in the selected flow.'

    $reasonCategory = 'environment'
    $reason = 'ADB executable is unavailable.'
    $adb = Get-Command adb -CommandType Application | Select-Object -First 1
    $reason = 'ADB device enumeration failed.'
    $devices = & $adb.Source devices -l 2>$null
    if ($LASTEXITCODE -ne 0) { throw $reason }
    $target = @($devices | Where-Object { $_ -match "^$serial\s+" })
    $reason = 'The designated physical Samsung is disconnected from ADB.'
    if ($target.Count -ne 1) { throw $reason }
    $reason = 'ADB sees the Samsung, but the connection is offline or unauthorized.'
    if ($target[0] -notmatch "^$serial\s+device(\s|$)") { throw $reason }

    $reason = 'ADB could not confirm the designated physical Samsung.'
    $manufacturer = Invoke-PinnedAdb @('shell', 'getprop', 'ro.product.manufacturer')
    $deviceModel = Invoke-PinnedAdb @('shell', 'getprop', 'ro.product.model')
    $qemu = Invoke-PinnedAdb @('shell', 'getprop', 'ro.kernel.qemu')
    $android = Invoke-PinnedAdb @('shell', 'getprop', 'ro.build.version.release')
    if ($manufacturer -ne 'Samsung' -or $deviceModel -ne $model -or
        $qemu -eq '1' -or $android -notmatch '^\d+(\.\d+)*$') { throw $reason }
    $run.device = "Samsung $model (Android $android)"
    $run.preflight.checks += 'Pinned physical Samsung serial, manufacturer, model, and Android version verified.'

    $reason = 'ADB could not identify the installed Mojab package build.'
    $package = Invoke-PinnedAdb @('shell', 'dumpsys', 'package', $appId)
    $code = [regex]::Match($package, '(?m)^\s*versionCode=(\d+)').Groups[1].Value
    $version = [regex]::Match($package, '(?m)^\s*versionName=([\w.-]{1,40})\s*$').Groups[1].Value
    $updated = [regex]::Match($package, '(?m)^\s*lastUpdateTime=(\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2})\s*$').Groups[1].Value
    if (!$code -or !$version -or !$updated) { throw $reason }
    $run.build = [ordered]@{ versionName = $version; versionCode = $code; installedAt = $updated; approvedId = $null }

    $reason = 'Prior QA UI dump files must be absent before a run; the runner does not delete device files.'
    [void](Invoke-PinnedAdb @('shell', 'test ! -e /sdcard/mojab-window.xml && test ! -e /data/local/tmp/mojab-qa-private-window.xml'))
    $run.cleanupStatus = 'No QA UI dumps present. No device or case data removed.'
    $run.preflight.checks += 'Named QA diagnostic dump paths are absent; no device files were removed.'

    $reason = 'ADB could not verify portrait orientation on the primary display.'
    $displays = Invoke-PinnedAdb @('shell', 'dumpsys', 'window', 'displays')
    $primary = ($displays -split '(?m)^\s*Display:\s+mDisplayId=' | Where-Object { $_ -match '^0\b' } | Select-Object -First 1)
    $rotation = [regex]::Match([string]$primary, '(?m)^\s*mRotation=([0-3])\b').Groups[1].Value
    if ($rotation -in @('1', '3')) {
        $reason = 'The Samsung display is in landscape. The pilot requires portrait.'
        throw $reason
    }
    if ($rotation -notin @('0', '2')) { throw $reason }
    $run.preflight.checks += 'Primary display is in portrait orientation.'

    $reason = 'The Samsung display is off or not interactive.'
    $power = Invoke-PinnedAdb @('shell', 'dumpsys', 'power')
    if ($power -notmatch '(?im)^\s*mWakefulness=Awake\b' -and
        $power -notmatch '(?im)^\s*mInteractive=true\b' -and
        $power -notmatch '(?im)^\s*Display Power: state=ON\b') { throw $reason }
    $run.preflight.checks += 'Display is awake and interactive.'

    $reason = 'The Samsung is locked; unlock it before running Mojab preflight.'
    $policy = Invoke-PinnedAdb @('shell', 'dumpsys', 'window', 'policy')
    if ($policy -match '(?im)^\s*mShowingLockscreen=true\b' -or
        $policy -match '(?im)^\s*mKeyguardShowing=true\b') { throw $reason }
    $run.preflight.checks += 'Keyguard is not showing.'

    $reason = 'The Android notification shade or another System UI window is foreground. Close it manually; the runner does not recover UI state.'
    $windows = Invoke-PinnedAdb @('shell', 'dumpsys', 'window')
    if ($windows -match '(?m)^\s*mCurrentFocus=[^\r\n]*com\.android\.systemui/' -or
        $windows -match '(?m)^\s*mFocusedWindow=[^\r\n]*com\.android\.systemui/') { throw $reason }
    $reason = 'Mojab is not the foreground application on the Samsung. The runner will not launch or recover the app.'
    $escapedAppId = [regex]::Escape($appId)
    if ($windows -notmatch "(?m)^\s*mCurrentFocus=[^\r\n]*\b$escapedAppId/") { throw $reason }
    $run.preflight.checks += 'Mojab package owns the foreground window.'

    $reason = 'The Mojab foreground frame is black or could not be inspected. The runner will not restart the app.'
    $screenInspector = Join-Path $root 'automation/execution/inspect-screen-frame.mjs'
    $screenOutput = @(& $node.Source $screenInspector $adb.Source $serial 2>&1)
    if ($LASTEXITCODE -ne 0) { throw $reason }
    try { $screen = ($screenOutput -join [Environment]::NewLine) | ConvertFrom-Json } catch { throw $reason }
    if ($screen.error -or $screen.blackFrame -ne $false) { throw $reason }
    $run.preflight.checks += 'Foreground screenshot contains visible non-black pixels (frame inspected in memory; not saved).'

    $reason = 'The deployment requires verification on this installation.'
    if (!$Environment -or !$ApprovedBuild -or !$ExpectedVersionCode -or !$ExpectedLastUpdateTime) { throw $reason }
    $reason = 'Installed package metadata differs from the verified QA deployment.'
    if ($code -ne $ExpectedVersionCode -or $updated -ne $ExpectedLastUpdateTime) { throw $reason }
    $run.build.approvedId = $ApprovedBuild
    $run.environment = $Environment
    $run.preflight.checks += "Installed package versionCode and last update match the approved $Environment deployment record."

    $reason = 'The Samsung is outside the denied location-permission baseline.'
    if ($package -match 'android\.permission\.ACCESS_(?:FINE|COARSE)_LOCATION:\s+granted=true') { throw $reason }
    $run.preflight.checks += 'Location permissions remain denied.'
    $reason = if ($sessionType -eq 'Guest') {
        'The signed-out Arabic guest or authorized QA session has not been explicitly verified for this run.'
    } else {
        "The $sessionType session required by this draft has not been explicitly verified for this run (-$($sessionAttestation[$sessionType].Switch))."
    }
    if (!$sessionVerified) { $run.preflight.session = 'Not verified'; throw $reason }
    $run.preflight.session = $sessionAttestation[$sessionType].Label
    $run.fixtureStatus = if ($sessionType -eq 'Guest') {
        'Signed-out Arabic baseline asserted by the case flow. No API fixture.'
    } else {
        "User-attested $sessionType prerequisite; the case flow asserts its starting state. Account identity is not recorded."
    }

    $run.preflight.completed = $true
    if ($PreflightOnly) {
        $run.status = 'Not Run'
        $run.resultCategory = 'preflight'
        $run.failureReason = 'Preflight completed; Maestro test execution was intentionally skipped.'
        $reason = $run.failureReason
    } else {
    $reasonCategory = 'environment'
    $reason = 'Maestro CLI is unavailable or could not report its version.'
    $maestroPrefix = @()
    if ($MaestroPath) {
        $maestroExecutable = (Resolve-Path -LiteralPath $MaestroPath).Path
    } else {
        $maestro = Get-Command maestro -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($maestro) {
            $maestroExecutable = $maestro.Source
        } else {
            $studio = Join-Path $env:LOCALAPPDATA 'Programs/Maestro Studio/resources/app.asar.unpacked'
            $maestroExecutable = Join-Path $studio 'bundled-jvm/windows-x64/bin/java.exe'
            $studioJar = Join-Path $studio 'dist-server/studio-server.jar'
            if (!(Test-Path -LiteralPath $maestroExecutable -PathType Leaf) -or !(Test-Path -LiteralPath $studioJar -PathType Leaf)) { throw $reason }
            $maestroPrefix = @('-cp', $studioJar, 'maestro.cli.AppKt')
        }
    }
    $run.maestroPath = $maestroExecutable
    $versionOutput = @(Invoke-Maestro @('--version'))
    $cliVersion = $versionOutput | Where-Object { $_ -match '^\d+\.\d+\.\d+$' } | Select-Object -Last 1
    if ($maestroExitCode -ne 0 -or !$cliVersion) { throw $reason }
    $run.maestroVersion = [string]$cliVersion

    $reason = 'Maestro did not return verifiable evidence for the selected case.'
    $flow = Join-Path $root $pilot.flow
    $config = Join-Path $root 'maestro/config.yaml'
    $sources = @($flow, $config) + @(Get-ChildItem -LiteralPath (Join-Path $root 'maestro/reusable') -File -Filter '*.yaml' |
        Sort-Object Name | ForEach-Object FullName)
    $hashes = (Get-FileHash -LiteralPath $sources -Algorithm SHA256).Hash -join ','
    $digest = [Security.Cryptography.SHA256]::Create()
    try {
        $run.flowRevision = [BitConverter]::ToString($digest.ComputeHash([Text.Encoding]::UTF8.GetBytes($hashes))).Replace('-', '').ToLowerInvariant()
    } finally {
        $digest.Dispose()
    }
    [void][IO.Directory]::CreateDirectory($scratch)
    $junit = Join-Path $scratch 'result.xml'
    $run.maestroInvoked = $true
    $run.invoked = $true
    $arguments = @('--no-ansi', "--device=$serial", 'test', "--config=$config", '--format=junit',
        "--output=$junit", "--debug-output=$scratch", "--test-output-dir=$scratch", '--flatten-debug-output')
    if ($ReuseDriver) { $arguments += '--no-reinstall-driver' }
    if ($MaestroEnv) {
        foreach ($kv in $MaestroEnv.GetEnumerator()) {
            if ($kv.Key -match '^[A-Za-z_][A-Za-z0-9_]*$') {
                $arguments += @('-e', "$($kv.Key)=$($kv.Value)")
            }
        }
    }
    if ($pilot.deviceSettings -and $pilot.deviceSettings.fontScale) {
        $targetScale = [string]$pilot.deviceSettings.fontScale
        $originalFontScale = Invoke-PinnedAdb @('shell', 'settings', 'get', 'system', 'font_scale')
        if (!$originalFontScale -or $originalFontScale -eq 'null') { $originalFontScale = '1.0' }
        [void](Invoke-PinnedAdb @('shell', 'settings', 'put', 'system', 'font_scale', $targetScale))
        $fontScaleChanged = $true
        $appliedScale = Invoke-PinnedAdb @('shell', 'settings', 'get', 'system', 'font_scale')
        if ($appliedScale -ne $targetScale) { throw "Failed to apply font_scale=$targetScale (observed $appliedScale)." }
        $run.fixtureStatus = "$($run.fixtureStatus) Device font_scale set to $targetScale (original $originalFontScale recorded for restore)."
    }
    $null = Invoke-Maestro ($arguments + $flow)
    $testExitCode = $maestroExitCode

    if (!(Test-Path -LiteralPath $junit -PathType Leaf)) { throw $reason }
    $document = [xml]::new()
    $document.XmlResolver = $null
    $document.Load($junit)
    $testcases = @($document.SelectNodes('/testsuites/testsuite/testcase'))
    if ($testcases.Count -ne 1 -or $testcases[0].GetAttribute('name') -ne $pilot.id) { throw $reason }
    $result = $testcases[0]
    $reportedStatus = $result.GetAttribute('status')
    $failure = $result.SelectSingleNode('failure')
    $maestroFailure = if ($failure) { $failure.InnerText } else { '' }
    $observation = [ordered]@{ caseId = $pilot.id; maestroExitCode = $testExitCode; maestroStatus = 'Unknown' }
    if ($reportedStatus -match '^(SUCCESS|ERROR|CANCELED|STOPPED|WARNING)$') {
        $observation.maestroStatus = $reportedStatus
    }

    # Only manifest labels and Maestro status enums leave the temporary diagnostics.
    $debug = @(Get-ChildItem -LiteralPath $scratch -File -Filter 'commands-*.json' -Recurse) +
        @(Get-ChildItem -LiteralPath $scratch -File -Filter 'commands.json' -Recurse)
    $failedCheck = $null
    $failedPrerequisite = $null
    if ($debug.Count -eq 1) {
        $commands = Get-Content -LiteralPath $debug[0].FullName -Raw -Encoding UTF8 | ConvertFrom-Json
        foreach ($step in $commands) {
            if ($step.metadata.status -eq 'FAILED') {
                $commandType = ($step.command.PSObject.Properties | Where-Object { $null -ne $_.Value } | Select-Object -First 1).Name
                if (!$observation.failedCommand -and $commandType -match '^[A-Za-z]+$') { $observation.failedCommand = $commandType }
            }
            $assertion = $step.command.assertConditionCommand
            if (!$assertion) { $assertion = $step.command.assertScreenshotCommand }
            if (!$assertion) { continue }
            $label = $assertion.label
            if ($label -and $assertions.Contains($label)) {
                if ($step.metadata.status -eq 'COMPLETED') { $assertions[$label] = 'Passed' }
                if ($step.metadata.status -eq 'FAILED' -and $maestroFailure -match '^(Assertion is false:|Comparison error:|Screenshot size mismatch:)') {
                    $assertions[$label] = 'Failed'
                    $failedCheck = $label
                }
            } elseif ($step.metadata.status -eq 'FAILED' -and $label -match '^Prerequisite: [A-Za-z0-9 ,.-]+$') {
                $failedPrerequisite = $label
            }
        }
        # Optional, privacy-safe location of the deepest failed step (e.g. inside a reusable helper).
        $failedStep = Get-FailedStepLocation -Commands $commands -CaseFlowName ([IO.Path]::GetFileName($pilot.flow))
        if ($failedStep) {
            $observation.failedStep = $failedStep
            $run.failedStep = $failedStep
        }
    }
    $incomplete = @($assertions.Values | Where-Object { $_ -ne 'Passed' })
    if ($reportedStatus -eq 'SUCCESS') {
        if ($testExitCode -eq 0 -and !$failure -and !$incomplete.Count) {
            $run.status = 'Passed'
            $run.resultCategory = 'case'
        } else {
            $run.status = 'Incomplete'
            $run.resultCategory = 'incomplete'
            $missing = @($assertions.GetEnumerator() | Where-Object { $_.Value -ne 'Passed' } | ForEach-Object Key)
            if ($missing.Count) {
                $run.failureReason = "Maestro reported SUCCESS, but required assertion command(s) were not confirmed: $($missing -join '; ')."
            } else {
                $run.failureReason = 'Maestro reported SUCCESS with an inconsistent exit code or JUnit failure record.'
            }
        }
    } elseif ($reportedStatus -eq 'ERROR' -and $failedCheck) {
        $run.status = 'Failed'
        $run.resultCategory = 'functional-assertion'
        $run.failureReason = "UI assertion failed: $failedCheck."
    } elseif ($failedPrerequisite) {
        $run.status = 'Blocked'
        $run.resultCategory = 'test-precondition'
        $run.failureReason = $failedPrerequisite
    }
    if ($run.status -eq 'Not Run' -and $run.maestroInvoked) {
        $run.status = 'Blocked'
        $run.resultCategory = 'automation-or-runner'
    }
    if ($run.status -eq 'Blocked' -and !$run.failureReason) {
        if ($observation.failedCommand) {
            $run.failureReason = "Maestro stopped at $($observation.failedCommand) before a verifiable case result."
        } else {
            $run.failureReason = 'Maestro ended without a successful result or a recognized case assertion failure.'
        }
    }
    $observation.missingAssertions = @($assertions.GetEnumerator() | Where-Object { $_.Value -ne 'Passed' } | ForEach-Object Key)
    $observation.assertionResults = $run.assertionResults
    $observation.failureReason = $run.failureReason
    $run.evidencePath = "$evidenceDirectory/$runId.json"
    [void][IO.Directory]::CreateDirectory((Join-Path $root $evidenceDirectory))
    Write-Utf8NoBom (Join-Path $root $run.evidencePath) ($observation | ConvertTo-Json -Depth 5)
    }
} catch {
    if (!$run.maestroInvoked) {
        $run.status = 'Not Run'
        $run.resultCategory = $reasonCategory
    } else {
        $run.status = 'Blocked'
        $run.resultCategory = 'automation-or-runner'
    }
    $run.evidencePath = $null
    $run.failureReason = $reason
} finally {
    if ($fontScaleChanged -and $originalFontScale -and $adb) {
        try {
            $null = & $adb.Source -s $serial shell settings put system font_scale $originalFontScale 2>$null
            $restoredScale = (& $adb.Source -s $serial shell settings get system font_scale 2>$null) -join ''
            if ($restoredScale.Trim() -eq $originalFontScale) {
                $run.cleanupStatus = "$($run.cleanupStatus) Restored font_scale=$originalFontScale."
            } else {
                $run.cleanupStatus = "$($run.cleanupStatus) WARNING: font_scale restore mismatch (expected $originalFontScale, got $($restoredScale.Trim()))."
            }
        } catch {
            $run.cleanupStatus = "$($run.cleanupStatus) WARNING: failed to restore font_scale=$originalFontScale."
        }
    }
    if (Test-Path -LiteralPath $scratch) {
        $entry = Get-Item -LiteralPath $scratch -Force
        $run.rawEvidenceCleanup = 'Failed'
        if ($entry.FullName -eq (Join-Path $tempRoot $tempName) -and
            !($entry.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            Remove-Item -LiteralPath $entry.FullName -Recurse -Force -ErrorAction SilentlyContinue
            if (!(Test-Path -LiteralPath $scratch)) { $run.rawEvidenceCleanup = 'Removed' }
        }
    }
    $run.durationMs = $clock.ElapsedMilliseconds
    $run.historicallyVerified = (Test-PreviouslyVerifiedPass) -or ($run.status -eq 'Passed')
    $run.latestOutcome = $run.status
    if ($lock) { $lock.Dispose() }
    $recordPath = Join-Path $reportDirectory "$runId.json"
    Write-Utf8NoBom "$recordPath.tmp" ($run | ConvertTo-Json -Depth 6)
    Move-Item -LiteralPath "$recordPath.tmp" -Destination $recordPath
    [pscustomobject]$run | ConvertTo-Json -Depth 6
}

if ($run.rawEvidenceCleanup -eq 'Failed') { exit 2 }
switch ($run.status) {
    'Passed' { exit 0 }
    'Failed' { exit 1 }
    default { exit 2 }
}
