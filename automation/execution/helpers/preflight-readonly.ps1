# Read-only device/build preflight. Writes automation/execution/preflight-<date>.txt. Changes nothing on the device.
param([string]$Serial = 'R5GL561Q5AY', [string]$Package = 'com.mojab.mojab_app')
$root = Resolve-Path (Join-Path $PSScriptRoot '..\..\..')
$out  = Join-Path $root ("automation\execution\preflight-{0}.txt" -f (Get-Date -Format 'yyyy-MM-dd-HHmm'))
$lines = @()
$lines += "== timestamp: $(Get-Date -Format o)"
$lines += "== adb devices"; $lines += (adb devices -l 2>&1 | Out-String)
$lines += "== package"; $lines += (adb -s $Serial shell dumpsys package $Package 2>&1 | Select-String 'versionCode|versionName|lastUpdateTime' | Out-String)
$lines += "== window"; $lines += (adb -s $Serial shell dumpsys window 2>&1 | Select-String 'mCurrentFocus|mRotation=|isKeyguardShowing|mDreamingLockscreen' | Out-String)
$lines += "== power"; $lines += (adb -s $Serial shell dumpsys power 2>&1 | Select-String 'mWakefulness=' | Out-String)
$lines += "== settings"
foreach ($k in @(@('global','stay_on_while_plugged_in'),@('system','font_scale'),@('global','airplane_mode_on'))) {
  $lines += ("{0}={1}" -f $k[1], (adb -s $Serial shell settings get $k[0] $k[1] 2>&1 | Out-String).Trim())
}
$lines += "== location permissions"; $lines += (adb -s $Serial shell dumpsys package $Package 2>&1 | Select-String 'ACCESS_(FINE|COARSE)_LOCATION' | Out-String)
$lines | Out-File -FilePath $out -Encoding utf8
Write-Host "Wrote $out"
