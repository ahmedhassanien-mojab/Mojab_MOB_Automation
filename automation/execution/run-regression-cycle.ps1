[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateRange(1, 2)]
    [int]$Cycle,
    [Parameter(Mandatory = $true)]
    [ValidateSet('Development', 'Staging')]
    [string]$Environment,
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^UI\d{1,5}-\d{4}-\d{2}-\d{2}$')]
    [string]$ApprovedBuild,
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^\d{1,12}$')]
    [string]$ExpectedVersionCode,
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}$')]
    [string]$ExpectedLastUpdateTime,
    [Parameter(Mandatory = $true)]
    [ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })]
    [string]$MaestroPath,
    [ValidatePattern('^[A-Za-z0-9_./\\-]+\.jsonl$')]
    [string]$HistoryFile = 'automation/execution/full-regression-2026-11-17.jsonl'
)

$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../..')).Path
$pilotPath = Join-Path $root 'automation/coverage/pilot.json'
$pilot = Get-Content -LiteralPath $pilotPath -Raw -Encoding UTF8 | ConvertFrom-Json
$pilotCount = $pilot.Count
$ids = @($pilot | ForEach-Object { $_.id })
$uniqueIds = $ids | Select-Object -Unique
if ($pilotCount -lt 1 -or $ids.Count -ne $pilotCount -or $uniqueIds.Count -ne $pilotCount) {
    throw "The regression requires a non-empty set of unique pilot cases; found $pilotCount entries and $($uniqueIds.Count) IDs."
}
$node = Get-Command node -CommandType Application | Select-Object -First 1
$contractOutput = @(& $node.Source (Join-Path $root 'automation/coverage/validate-pilot.mjs') 2>&1)
if ($LASTEXITCODE -ne 0) { throw "Pilot assertion-label preflight failed: $($contractOutput -join ' ')" }

$reportDirectory = Join-Path $root 'maestro/reports/local'
$historyPath = [IO.Path]::GetFullPath((Join-Path $root $HistoryFile))
$rootPrefix = $root.TrimEnd([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar) + [IO.Path]::DirectorySeparatorChar
if (!$historyPath.StartsWith($rootPrefix, [StringComparison]::OrdinalIgnoreCase)) {
    throw 'The execution history must stay inside the automation workspace.'
}
$existingCycle = @()
if (Test-Path -LiteralPath $historyPath) {
    $existingCycle = @(Get-Content -LiteralPath $historyPath -Encoding UTF8 |
        Where-Object { $_ } | ForEach-Object { $_ | ConvertFrom-Json } |
        Where-Object { $_.cycle -eq $Cycle })
}
$startIndex = 0
if ($existingCycle.Count -gt 0) {
    $executedCycle = @($existingCycle | Where-Object { $_.run.maestroInvoked })
    $seenIds = @($executedCycle | ForEach-Object { $_.run.caseId })
    $expectedPrefix = @($ids | Select-Object -First $seenIds.Count)
    if (($seenIds -join ',') -ne ($expectedPrefix -join ',')) {
        throw "Cycle $Cycle history is not a valid prefix of the pilot order; refusing to continue."
    }
    # Preflight-only records do not consume a case. Retry the first case without an invoked run.
    $startIndex = $seenIds.Count
}

$runner = Join-Path $PSScriptRoot 'run-pilot.ps1'
$adb = Get-Command adb -CommandType Application | Select-Object -First 1
$childPowerShell = (Get-Process -Id $PID).Path
$ordinal = 0
$cycleClock = [Diagnostics.Stopwatch]::StartNew()
foreach ($test in @($pilot | Select-Object -Skip $startIndex)) {
    # Logout safety guard (Phase R8): MOJ-TC-021 taps Logout if an authenticated profile shows it.
    # Invoke it only after the app itself confirmed a guest session earlier in this same cycle
    # (MOJ-TC-254's guest-invitation assertion passed), so a signed-in account is never logged out.
    if ($test.id -eq 'MOJ-TC-021') {
        $priorGuest = @(Get-Content -LiteralPath $historyPath -Encoding UTF8 -ErrorAction SilentlyContinue |
            Where-Object { $_ } | ForEach-Object { $_ | ConvertFrom-Json } |
            Where-Object { $_.cycle -eq $Cycle -and $_.run.caseId -eq 'MOJ-TC-254' -and $_.run.maestroInvoked -and
                $_.run.assertionResults.'Guest account identity and sign-in invitation are clear' -eq 'Passed' })
        if (!$priorGuest.Count) {
            Write-Output 'STOP: MOJ-TC-021 (logout) not invoked because no guest-session confirmation (MOJ-TC-254) passed earlier in this cycle.'
            break
        }
    }
    $ordinal = $startIndex + 1
    $startIndex++
    $started = [DateTimeOffset]::UtcNow
    $arguments = @(
        '-NoLogo', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $runner,
        '-CaseId', $test.id,
        '-Environment', $Environment,
        '-ApprovedBuild', $ApprovedBuild,
        '-ExpectedVersionCode', $ExpectedVersionCode,
        '-ExpectedLastUpdateTime', $ExpectedLastUpdateTime,
        '-GuestSessionVerified', '-ReuseDriver', '-MaestroPath', $MaestroPath
    )
    $output = @(& $childPowerShell @arguments 2>&1 | ForEach-Object { [string]$_ })
    $runnerExitCode = $LASTEXITCODE
    try {
        $run = ($output -join [Environment]::NewLine) | ConvertFrom-Json
    } catch {
        throw "Could not parse the run record for $($test.id). Child exit code: $runnerExitCode."
    }

    $entry = [ordered]@{
        cycle = $Cycle
        ordinal = $ordinal
        recordedAt = [DateTimeOffset]::UtcNow.ToString('o')
        caseState = [ordered]@{
            implemented = [bool]$run.implemented
            invoked = [bool]$run.invoked
            historicallyVerified = [bool]$run.historicallyVerified
            latestOutcome = [string]$run.latestOutcome
        }
        run = $run
    }
    $line = $entry | ConvertTo-Json -Depth 8 -Compress
    # Append as UTF-8 without a BOM (Windows PowerShell 5.1 Add-Content -Encoding UTF8 adds one to new files).
    [IO.File]::AppendAllText($historyPath, $line + [Environment]::NewLine, (New-Object System.Text.UTF8Encoding $false))

    $nodeOutput = & node (Join-Path $root 'automation/coverage/generate.mjs') 2>&1
    if ($LASTEXITCODE -ne 0) { throw "Coverage refresh failed after $($test.id): $($nodeOutput -join ' ')" }

    Write-Output ("Cycle {0} {1}/{5} {2}: {3} ({4} ms)" -f $Cycle, $ordinal, $run.caseId, $run.status, $run.durationMs, $pilotCount)
    if ($run.failureReason) { Write-Output ("  {0}" -f $run.failureReason) }

    if (!$run.maestroInvoked) {
        Write-Output ("STOP: {0} was not invoked ({1}: {2})." -f $run.caseId, $run.resultCategory, $run.failureReason)
        break
    }

    $deviceLines = & $adb.Source devices -l 2>$null
    $deviceState = @($deviceLines | Where-Object { $_ -match '^R5GL561Q5AY\s+device(\s|$)' })
    if ($LASTEXITCODE -ne 0 -or $deviceState.Count -ne 1) {
        Write-Output ("STOP: designated Samsung connectivity was lost after {0}." -f $run.caseId)
        break
    }
}
$cycleClock.Stop()
Write-Output ("Cycle {0} elapsed wall time: {1} ms" -f $Cycle, $cycleClock.ElapsedMilliseconds)
