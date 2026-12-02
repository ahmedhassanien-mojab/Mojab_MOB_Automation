[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^MOJ-TC-\d{3}$')]
    [string]$CaseId,
    [ValidateSet('Guest', 'DedicatedAccount', 'Registration')]
    [string]$SessionType = 'Guest',
    [ValidateSet('drafts', 'pilot')]
    [string]$Registry = 'drafts',
    [string]$AttemptLabel = '',
    [string]$HistoryFile = 'automation/execution/draft-runs-2026-11-26-2007.jsonl',
    [string]$ApprovedBuild = 'UI53-2026-11-26',
    [string]$ExpectedVersionCode = '2007',
    [string]$ExpectedLastUpdateTime = '2026-11-26 14:27:17',
    [switch]$ExternalAppApproved,
    [hashtable]$MaestroEnv
)

$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../../..')).Path
$runner = Join-Path $root 'automation/execution/run-pilot.ps1'
$historyPath = Join-Path $root $HistoryFile

$params = @{
    CaseId = $CaseId
    Registry = $Registry
    Environment = 'Development'
    ApprovedBuild = $ApprovedBuild
    ExpectedVersionCode = $ExpectedVersionCode
    ExpectedLastUpdateTime = $ExpectedLastUpdateTime
    ReuseDriver = $true
}
switch ($SessionType) {
    'Guest'            { $params.GuestSessionVerified = $true }
    'DedicatedAccount' { $params.AccountSessionVerified = $true }
    'Registration'     { $params.RegistrationStateVerified = $true }
}
if ($ExternalAppApproved) { $params.ExternalAppApproved = $true }
if ($MaestroEnv) { $params.MaestroEnv = $MaestroEnv }

$ErrorActionPreference = 'Continue'
$raw = & $runner @params 2>&1
$exitCode = $LASTEXITCODE
$ErrorActionPreference = 'Stop'

$jsonText = ($raw | ForEach-Object { [string]$_ }) -join [Environment]::NewLine
# Extract JSON object from output
$startIdx = $jsonText.IndexOf('{')
if ($startIdx -lt 0) { throw "No JSON output from run-pilot.ps1 for $CaseId (exit $exitCode): $jsonText" }
$run = $jsonText.Substring($startIdx) | ConvertFrom-Json

$entry = [ordered]@{
    attempt = if ($AttemptLabel) { $AttemptLabel } else { "$CaseId-$(Get-Date -Format 'HHmmss')" }
    registry = $Registry
    recordedAt = [DateTimeOffset]::UtcNow.ToString('o')
    run = $run
}
$utf8NoBom = New-Object System.Text.UTF8Encoding $false
[IO.File]::AppendAllText($historyPath, (($entry | ConvertTo-Json -Depth 8 -Compress) + [Environment]::NewLine), $utf8NoBom)

$passed = @($run.assertionResults.PSObject.Properties | Where-Object { $_.Value -eq 'Passed' }).Count
$total = @($run.assertionResults.PSObject.Properties).Count
$revShort = if ($run.flowRevision) { $run.flowRevision.Substring(0, 8) } else { 'none' }
Write-Output ("[{0}] {1} ({2}): {3} | {4}/{5} | {6} ms | rev={7} | runId={8} | {9}" -f $Registry, $CaseId, $AttemptLabel, $run.status, $passed, $total, $run.durationMs, $revShort, $run.runId.Substring(0,8), $run.failureReason)
exit $exitCode
