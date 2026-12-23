# Builds the demo with Igor and runs its autotest (GMMIC_AUTOTEST=1). Must run in the logged-in desktop session
# (a game started from SSH runs in session 0 and has no audio devices): see run_in_desktop.ps1.
param([string]$Work = "$env:TEMP\GMMicrophone\autotest", [switch]$Silent)   # -Silent: nothing played aloud (checks that need sound are SKIP)
$ErrorActionPreference = 'Continue'
$proj = (Resolve-Path (Join-Path $PSScriptRoot '..\..\source\GMMicrophone_gml\GMMicrophone.yyp')).Path
$out = "$Work\out"
New-Item -ItemType Directory -Force $Work, $out | Out-Null
Get-ChildItem $out -File | Remove-Item -Force
$rtRoot = 'C:\ProgramData\GameMakerStudio2\Cache\runtimes'
$rt = (Get-ChildItem $rtRoot -Directory -Filter 'runtime-*' | Sort-Object { [version]($_.Name -replace 'runtime-', '') } -Descending | Select-Object -First 1).FullName
$igor = Join-Path $rt 'bin\igor\windows\x64\Igor.exe'
$runner = Join-Path $rt 'windows\x64\Runner.exe'
$uf = Get-ChildItem "$env:APPDATA\GameMakerStudio2" -Directory | Where-Object { Test-Path (Join-Path $_.FullName 'licence.plist') } | Select-Object -First 1
"runtime: $rt"
# Igor's cache must go every run: a cached build can run stale GML
Remove-Item -Recurse -Force "$Work\cache", "$Work\temp", "$Work\bin", "$Work\game.zip" -ErrorAction SilentlyContinue
$bin = "$Work\bin"
New-Item -ItemType Directory -Force $bin | Out-Null
Push-Location $Work
& $igor -j=8 "--project=$proj" "--rp=$rt" "--uf=$($uf.FullName)" "--cache=$Work\cache" "--temp=$Work\temp" "--of=$bin\game.win" "--tf=$Work\game.zip" -r=VM -- windows PackageZip *> "$out\igor.log"
Pop-Location
if (-not (Test-Path "$Work\game.zip")) {
    'COMPILE FAILED'
    Select-String -Path "$out\igor.log" -Pattern 'error|Error' | ForEach-Object { $_.Line } | Select-Object -Unique -First 40
    Get-Content "$out\igor.log" -Tail 25
    exit 1
}
'build ok'
Expand-Archive "$Work\game.zip" -DestinationPath $bin -Force
Get-ChildItem $bin -Filter *.dll | ForEach-Object { "  bin: $($_.Name) $($_.Length)" }
$save = Join-Path $env:LOCALAPPDATA 'GMMicrophone'
Get-ChildItem $save -Filter 'autotest_*' -ErrorAction SilentlyContinue | Remove-Item -Force
$env:GMMIC_AUTOTEST = '1'
if ($Silent) { $env:GMMIC_SILENT = '1' }
$p = Start-Process -FilePath $runner -ArgumentList "-game `"$bin\data.win`" -debugoutput `"$out\runner.log`"" -WorkingDirectory $bin -PassThru
if (-not $p.WaitForExit(120000)) { $p.Kill(); 'TIMEOUT' }
"exit code: $($p.ExitCode)"
Get-ChildItem $save -Filter 'autotest_*' -ErrorAction SilentlyContinue | Copy-Item -Destination $out
if (Test-Path "$out\autotest_log.txt") { Get-Content "$out\autotest_log.txt" } else { 'NO autotest_log.txt' }
Select-String -Path "$out\runner.log" -Pattern 'ERROR|exception|Exception|FATAL' | ForEach-Object { $_.Line } | Select-Object -First 30
