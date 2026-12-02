[CmdletBinding()]
param(
    [ValidateSet('wait-and-record', 'mark-throttled', 'status', 'clear-throttle')]
    [string]$Action = 'wait-and-record',
    [int]$MinIntervalSeconds = 30,
    [int]$WindowMinutes = 30,
    [int]$MaxPerWindow = 4,
    [int]$ThrottleCooldownMinutes = 30
)

$ErrorActionPreference = 'Stop'
# Stores ONLY UTC timestamps (never phone numbers, OTPs, or secrets).
$statePath = Join-Path ([IO.Path]::GetTempPath()) 'mojab-otp-pacing.json'
$utf8NoBom = New-Object System.Text.UTF8Encoding $false

function Load-State {
    if (Test-Path -LiteralPath $statePath -PathType Leaf) {
        try {
            $raw = Get-Content -LiteralPath $statePath -Raw -Encoding UTF8 | ConvertFrom-Json
            return [ordered]@{
                timestamps = @($raw.timestamps | Where-Object { $_ })
                throttledUntil = $raw.throttledUntil
            }
        } catch {}
    }
    return [ordered]@{ timestamps = @(); throttledUntil = $null }
}

function Save-State($state) {
    [IO.File]::WriteAllText($statePath, ($state | ConvertTo-Json -Depth 4), $utf8NoBom)
}

$now = [DateTimeOffset]::UtcNow
$state = Load-State
$cutoff = $now.AddMinutes(-$WindowMinutes)
$recent = @($state.timestamps | Where-Object { [DateTimeOffset]::Parse($_) -ge $cutoff })
$state.timestamps = $recent

switch ($Action) {
    'status' {
        [pscustomobject]@{
            recentCount = $recent.Count
            maxPerWindow = $MaxPerWindow
            windowMinutes = $WindowMinutes
            throttledUntil = $state.throttledUntil
        } | ConvertTo-Json -Compress
        exit 0
    }
    'mark-throttled' {
        $state.throttledUntil = $now.AddMinutes($ThrottleCooldownMinutes).ToString('o')
        Save-State $state
        Write-Output "OTP_CIRCUIT_BREAKER_TRIPPED until $($state.throttledUntil)"
        exit 0
    }
    'clear-throttle' {
        $state.throttledUntil = $null
        Save-State $state
        exit 0
    }
    'wait-and-record' {
        if ($state.throttledUntil) {
            $until = [DateTimeOffset]::Parse($state.throttledUntil)
            if ($now -lt $until) {
                $rem = [int][Math]::Ceiling(($until - $now).TotalSeconds)
                throw "OTP circuit breaker active: Development backend recently throttled OTP sends. Remaining cooldown: ${rem}s (until $($state.throttledUntil))."
            }
            $state.throttledUntil = $null
        }
        if ($recent.Count -ge $MaxPerWindow) {
            $oldest = [DateTimeOffset]::Parse($recent[0])
            $unlockAt = $oldest.AddMinutes($WindowMinutes)
            $rem = [int][Math]::Ceiling(($unlockAt - $now).TotalSeconds)
            throw "OTP sliding-window cap reached ($($recent.Count)/$MaxPerWindow in ${WindowMinutes}m). Next slot in ${rem}s."
        }
        if ($recent.Count -gt 0) {
            $last = [DateTimeOffset]::Parse($recent[-1])
            $elapsed = ($now - $last).TotalSeconds
            if ($elapsed -lt $MinIntervalSeconds) {
                $sleepSec = [int][Math]::Ceiling($MinIntervalSeconds - $elapsed)
                Start-Sleep -Seconds $sleepSec
            }
        }
        $state.timestamps = @($recent) + @([DateTimeOffset]::UtcNow.ToString('o'))
        Save-State $state
        exit 0
    }
}
