# Builds libGMMicrophone.so for arm64-v8a, armeabi-v7a and x86_64 into AndroidSource/libs/<abi>.
# Needs the Android NDK (r25c or newer; tested with r27c 27.2.12479018) and CMake + Ninja.
# (cmake runs through cmd with its output in a log: PowerShell 5's 2>&1 on native stderr breaks the configure)
param([string]$Ndk = $env:ANDROID_NDK_HOME, [string]$Tools = 'C:\SDKs\tools')
if (-not $Ndk -or -not (Test-Path "$Ndk\build\cmake\android.toolchain.cmake")) { "ANDROID_NDK_HOME / -Ndk must point at an NDK (got '$Ndk')"; exit 1 }
$env:ANDROID_NDK_HOME = $Ndk
if (Test-Path "$Tools\cmake-4.5.1-windows-x86_64\bin") { $env:PATH = "$Tools\cmake-4.5.1-windows-x86_64\bin;$Tools\ninja;$env:PATH" }
Set-Location (Join-Path $PSScriptRoot '..\..\source\GMMicrophone_gml\extensions\GMMicrophone\source')
foreach ($abi in 'arm64-v8a', 'armeabi-v7a', 'x86_64') {
    $dir = "out/build/android-$abi-release"
    $log = "out/android-$abi.log"
    New-Item -ItemType Directory -Force out | Out-Null
    "== $abi"
    cmd /c "cmake --preset android-arm64-v8a-release -B $dir -DANDROID_ABI=$abi -Wno-deprecated > $log 2>&1 && cmake --build $dir >> $log 2>&1"
    if ($LASTEXITCODE -ne 0) { "  FAILED (log: $log)"; Get-Content $log | Select-String -Pattern 'error|FAILED' | Select-Object -First 20 }
    Get-Content $log | Select-String -Pattern 'warning:' | Select-Object -First 10
    $so = Get-ChildItem "..\AndroidSource\libs\$abi\libGMMicrophone.so" -ErrorAction SilentlyContinue
    if ($so) { "  $($so.FullName) $($so.Length)" } else { "  NO libGMMicrophone.so for $abi" }
}
