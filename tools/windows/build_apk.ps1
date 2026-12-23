param(
    [string]$Out = "$env:TEMP\GMMicrophone\android",
    [string]$Jdk = $env:JAVA_HOME,                       # JDK 17
    [string]$Sdk = $(if ($env:ANDROID_HOME) { $env:ANDROID_HOME } else { $env:ANDROID_SDK_ROOT }),
    [string]$GmUser = $env:GMMIC_GM_USER,                # a copy of GameMaker's user folder (see below)
    [string]$Runtime = "C:\ProgramData\GameMakerStudio2\Cache\runtimes\runtime-2024.14.4.268",
    [switch]$Autotest, [switch]$Phone)
# Builds the GMMicrophone demo APK on Windows, from a COPY of the project (never the repo folder).
#   powershell -ExecutionPolicy Bypass -File tools\windows\build_apk.ps1
# Output: <Out>\gmmicrophone-demo-debugkey-<yyyyMMdd-HHmm>-<commit>.apk, a release build signed with Android's
# debug key (install it with: adb install -r <apk>).
# Toolchain: -Jdk (JDK 17, default JAVA_HOME), -Sdk (Android SDK, default ANDROID_HOME), and -GmUser (default
# GMMIC_GM_USER): a copy of GameMaker's user folder (licence + local_settings.json with the jdk / sdk / ndk paths),
# so the IDE's own settings stay untouched. -Runtime: GameMaker runtime 2024.14.4.268.
# Igor's release build stops at Gradle without a keystore ("path may not be null"): the script then removes the empty
# release signing from the generated Gradle project, signs with the debug key and runs assembleRelease itself.
$ErrorActionPreference = "Continue"  # PowerShell 5 turns a native tool's stderr into errors: failures are checked below
$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$project = "$repo\source\GMMicrophone_gml"
$rt = $Runtime
$igor = "$rt\bin\igor\windows\x64\Igor.exe"
foreach ($n in 'Jdk', 'Sdk', 'GmUser') { $v = Get-Variable $n -ValueOnly; if (-not $v -or -not (Test-Path $v)) { throw "Set -$n (now '$v')" } }
if (-not (Test-Path $igor)) { throw "No Igor in -Runtime $rt" }
$env:JAVA_HOME = $Jdk; $env:ANDROID_HOME = $Sdk; $env:ANDROID_SDK_ROOT = $Sdk
$env:GRADLE_OPTS = "-Dorg.gradle.daemon=false"   # a leftover daemon kept Igor's log open (PO_1, 2026-11-26)

$stamp = Get-Date -Format "yyyyMMdd-HHmm"
$commit = (git -C $repo rev-parse --short HEAD 2>$null)
if (-not $commit) { $commit = "nocommit" } else { $commit = $commit.Trim() }
if (git -C $repo status --porcelain 2>$null) { $commit += "-dirty" }
$src = "$Out\src_$stamp"
New-Item -ItemType Directory -Force $src | Out-Null
robocopy $project $src /E /NFL /NDL /NJH /NJS /NP | Out-Null
# the native libraries first: tools\windows\build_android.ps1 (on a machine with an NDK)
foreach ($l in 'arm64-v8a', 'x86_64') {
    if (-not (Test-Path "$src\extensions\GMMicrophone\AndroidSource\libs\$l\libGMMicrophone.so")) { throw "Missing libGMMicrophone.so for $l" }
}
# phones (arm64) and emulators (x86_64)
$opt = "$src\options\android\options_android.yy"
[IO.File]::WriteAllText($opt, [IO.File]::ReadAllText($opt).Replace('"option_android_arch_x86_64":false', '"option_android_arch_x86_64":true'))
$kind = 'demo'
if ($Autotest) {
    $kind = 'autotest'
    $s = "$src\scripts\scr_mic_demo_tests\scr_mic_demo_tests.gml"
    [IO.File]::WriteAllText($s, [IO.File]::ReadAllText($s).Replace('MIC_DEMO_AUTOTEST false', 'MIC_DEMO_AUTOTEST true'))
    if ($Phone) {
        # a real phone with a person: asks for the microphone, waits for speech, plays nothing aloud
        $kind = 'phone'
        [IO.File]::WriteAllText($s, [IO.File]::ReadAllText($s).Replace('MIC_DEMO_EXPECT ""', 'MIC_DEMO_EXPECT "voice"').Replace('MIC_DEMO_SILENT false', 'MIC_DEMO_SILENT true'))
    }
}
$pkg = "com.kaguva.gmmicrophone"

$log = "$Out\igor_$stamp.log"
Start-Process -WindowStyle Hidden "$env:ANDROID_HOME\platform-tools\adb.exe" "start-server"; Start-Sleep 3
Push-Location $src   # Igor writes output\<Project> under the folder it starts from: keep it in the copy
& $igor -j=8 "--project=$src\GMMicrophone.yyp" "--user=$GmUser" "--runtimePath=$rt" "--cache=$src\_cache" "--temp=$src\_temp" "--config=Default" "--tf=$src\GMMicrophone.apk" -- Android Package *> $log
Pop-Location
$proj = "$src\_cache\android\Default"
$gradle = "$proj\$pkg\build.gradle"
if (-not (Test-Path $gradle)) { throw "Igor made no Gradle project: see $log" }
$g = [IO.File]::ReadAllText($gradle)
$g = [regex]::Replace($g, "(?s)\tsigningConfigs \{.*?\n    \}\r?\n", "", 1)
$g = $g.Replace("signingConfig signingConfigs.release", "")
$g = $g.Replace("getIsDefault().set(true)", "getIsDefault().set(true)`n`t`t`tsigningConfig signingConfigs.debug")
[IO.File]::WriteAllText($gradle, $g)
Remove-Item "$proj\$pkg\build\outputs\apk\release\*.apk" -ErrorAction SilentlyContinue
& cmd /c "`"$proj\gradle\gradlew.bat`" --no-daemon -p `"$proj`" assembleRelease" *>> $log
$apk = Get-ChildItem "$proj\$pkg\build\outputs\apk\release\*.apk" -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty FullName
if (-not $apk) { throw "No APK: see $log" }
$final = "$Out\gmmicrophone-$kind-debugkey-$stamp-$commit.apk"
Copy-Item $apk $final
"APK: $final ($([math]::Round((Get-Item $final).Length/1MB, 1)) MB)"
"Log: $log"
