[CmdletBinding()]
param(
    [ValidateSet('Egypt', 'Saudi')]
    [string]$Country = 'Egypt',
    [ValidatePattern('^\d{2,9}$')]
    [string]$SuffixDigits,
    [ValidateSet('otp', 'interests', 'celebrities', 'home')]
    [string]$StopAt = 'home',
    [string]$AccountName = 'QA Mojab EG',
    [string]$AccountEmail = '',
    [string]$ApprovedBuild = 'UI53-2026-11-26',
    [string]$ExpectedVersionCode = '2007',
    [string]$ExpectedLastUpdateTime = '2026-11-26 14:27:17',
    [switch]$ClearMojabFirst
)

$ErrorActionPreference = 'Stop'
$serial = 'R5GL561Q5AY'
$appId = 'com.mojab.mojab_app'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../../..')).Path

# Runtime OTP must come from environment variable and is never written to files or stdout.
$runtimeOtp = $env:MOJAB_QA_RUNTIME_OTP
if (!$runtimeOtp -or $runtimeOtp -notmatch '^\d{4,8}$') {
    throw 'MOJAB_QA_RUNTIME_OTP environment variable must be set at runtime (never hardcoded).'
}

# Verify device + Development build UI48 (versionCode=2002) before any registration action.
$adb = (Get-Command adb -CommandType Application).Source
$pkg = (& $adb -s $serial shell dumpsys package $appId 2>$null) -join "`n"
$verCode = [regex]::Match($pkg, '(?m)^\s*versionCode=(\d+)').Groups[1].Value
$updated = [regex]::Match($pkg, '(?m)^\s*lastUpdateTime=(\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2})\s*$').Groups[1].Value
if ($verCode -ne $ExpectedVersionCode -or $updated -ne $ExpectedLastUpdateTime) {
    throw "Build mismatch: expected versionCode=$ExpectedVersionCode / $ExpectedLastUpdateTime, got $verCode / $updated."
}
if ($pkg -match 'android\.permission\.ACCESS_(?:FINE|COARSE)_LOCATION:\s+granted=true') {
    throw 'Location permission is granted; refusing to run outside denied-location baseline.'
}

# Build approved synthetic test number (Egypt: +2010000000XX, Saudi: +966 5X XXX XXXX).
if (!$SuffixDigits) {
    $rng = Get-Random -Minimum 10 -Maximum 99
    if ($Country -eq 'Egypt') {
        $SuffixDigits = "$rng"
    } else {
        $SuffixDigits = ('5' + (Get-Random -Minimum 10000000 -Maximum 99999999))
    }
}
if ($Country -eq 'Egypt') {
    if ($SuffixDigits.Length -ne 2) { throw 'Egypt suffix must be 2 digits for +2010000000XX.' }
    $national = "10000000$SuffixDigits"
    $masked = "***$SuffixDigits"
} else {
    if ($SuffixDigits.Length -ne 9 -or !$SuffixDigits.StartsWith('5')) { throw 'Saudi national number must be 9 digits starting with 5.' }
    $national = $SuffixDigits
    $masked = "***$($SuffixDigits.Substring($SuffixDigits.Length - 2))"
}
if (!$AccountEmail) {
    $AccountEmail = "qa.mojab.$SuffixDigits@example.com"
}

if ($ClearMojabFirst) {
    # Enforce OTP pacing & fail-closed circuit breaker before any fresh OTP send.
    $pacingScript = Join-Path $PSScriptRoot 'otp-pacing.ps1'
    if (Test-Path -LiteralPath $pacingScript -PathType Leaf) {
        & $pacingScript -Action wait-and-record
    }
    # Mojab-only clear to reach Welcome screen cleanly.
    $prevEap = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    $null = & $adb -s $serial shell pm clear $appId 2>&1
    $null = & $adb -s $serial shell am start -n "$appId/.MainActivity" 2>&1
    $ErrorActionPreference = $prevEap
    Start-Sleep -Seconds 3
}

# Locate Maestro CLI
$maestroPrefix = @()
$maestroCmd = Get-Command maestro -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
if ($maestroCmd) {
    $maestroExe = $maestroCmd.Source
} else {
    $studio = Join-Path $env:LOCALAPPDATA 'Programs/Maestro Studio/resources/app.asar.unpacked'
    $maestroExe = Join-Path $studio 'bundled-jvm/windows-x64/bin/java.exe'
    $studioJar = Join-Path $studio 'dist-server/studio-server.jar'
    $maestroPrefix = @('-cp', $studioJar, 'maestro.cli.AppKt')
}

$scratch = Join-Path ([IO.Path]::GetTempPath()) ("mojab-setup-" + [guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($scratch)
$helperFlow = Join-Path $PSScriptRoot 'qa-register-account.yaml'

try {
    $city = if ($Country -eq 'Saudi') { 'Riyadh' } else { 'Cairo' }
    $argsList = @(
        '--no-ansi', "--device=$serial", 'test',
        '--no-reinstall-driver',
        "--debug-output=$scratch", "--test-output-dir=$scratch",
        '-e', "QA_COUNTRY=$Country",
        '-e', "QA_CITY=$city",
        '-e', "QA_PHONE_NATIONAL=$national",
        '-e', "QA_OTP=$runtimeOtp",
        '-e', "QA_NAME=$AccountName",
        '-e', "QA_EMAIL=$AccountEmail",
        '-e', "QA_STOP_AT=$StopAt",
        $helperFlow
    )
    $ErrorActionPreference = 'Continue'
    $mOut = (& $maestroExe @maestroPrefix @argsList 2>&1 | ForEach-Object { [string]$_ }) -join "`n"
    $code = $LASTEXITCODE
    if ($code -ne 0) {
        $safeOut = $mOut.Replace($runtimeOtp, '<REDACTED_OTP>').Replace($national, '<REDACTED_PHONE>')
        $tail = ($safeOut -split "`n" | Where-Object { $_.Trim() } | Select-Object -Last 12) -join "`n"
        throw "QA registration helper failed (exit $code) for $Country account $masked targeting step '$StopAt'.`n$tail"
    }
    [pscustomobject]@{
        ok = $true
        country = $Country
        maskedSuffix = $masked
        stopAt = $StopAt
        build = $ApprovedBuild
        versionCode = $verCode
    } | ConvertTo-Json -Compress
} finally {
    if (Test-Path -LiteralPath $scratch) {
        Remove-Item -LiteralPath $scratch -Recurse -Force -ErrorAction SilentlyContinue
    }
}
