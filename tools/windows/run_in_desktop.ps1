# Runs run_autotest.ps1 as a one-time scheduled task in the logged-in user's desktop session (/IT) and prints its
# transcript. Use this from SSH: a game started straight from SSH runs in session 0 without audio devices or a window.
param([string]$Work = "$env:TEMP\GMMicrophone\autotest", [string]$TaskName = 'GMMicrophone_autotest', [switch]$Silent)
New-Item -ItemType Directory -Force $Work | Out-Null
$log = "$Work\task.log"; $done = "$Work\task.done"; $cmd = "$Work\task.cmd"; $wrap = "$Work\task_wrap.ps1"
$script = Join-Path $PSScriptRoot 'run_autotest.ps1'
Remove-Item $log, $done -ErrorAction SilentlyContinue
Set-Content -Path $wrap -Encoding ascii -Value "Start-Transcript -Path `"$log`" -Force | Out-Null`r`n& '$script' -Work '$Work'$(if ($Silent) { ' -Silent' })`r`nStop-Transcript | Out-Null`r`nSet-Content -Path `"$done`" -Value done"
Set-Content -Path $cmd -Encoding ascii -Value "@echo off`r`npowershell -NoProfile -ExecutionPolicy Bypass -File `"$wrap`""
schtasks /Create /TN $TaskName /TR "`"$cmd`"" /SC ONCE /ST 00:00 /RU $env:USERNAME /IT /F | Out-Null
schtasks /Run /TN $TaskName | Out-Null
$t0 = Get-Date
while (-not (Test-Path $done) -and ((Get-Date) - $t0).TotalSeconds -lt 900) { Start-Sleep -Seconds 2 }
schtasks /Delete /TN $TaskName /F | Out-Null
if (Test-Path $log) { Get-Content $log } else { 'TIMEOUT: no output (is anyone logged on?)' }
