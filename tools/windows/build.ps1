# Builds GMMicrophone.dll (Release, x64) into the extension folder.
# Needs Visual Studio 2022 (C++ tools) and CMake >= 3.25 + Ninja on PATH (or -Tools pointing at them).
param([string]$Tools = 'C:\SDKs\tools')
$ErrorActionPreference = 'Continue'
if (Test-Path "$Tools\cmake-4.5.1-windows-x86_64\bin") { $env:PATH = "$Tools\cmake-4.5.1-windows-x86_64\bin;$Tools\ninja;$env:PATH" }
$src = Join-Path $PSScriptRoot '..\..\source\GMMicrophone_gml\extensions\GMMicrophone\source'
Set-Location $src
cmake --preset win-x64-release 2>&1 | Select-Object -Last 8
cmake --build --preset win-x64-release 2>&1 | Select-String -Pattern 'error|warning C|-> |FAILED|Linking' | Select-Object -First 80
Get-ChildItem ..\*.dll | Select-Object Name, Length, LastWriteTime
