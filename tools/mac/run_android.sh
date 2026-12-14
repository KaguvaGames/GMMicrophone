#!/bin/bash
# Runs the autotest APK (tools/windows/build_apk.ps1 -Autotest) on the Mac mini's Android emulator until its result line,
# and leaves its log and logcat in ~/emu/com.kaguva.gmmicrophone/.
# Usage (on the Mac): bash run_android.sh <apk> [seconds]. Takes the same lock as ~/tools/emu_run.sh: one user at a time.
export JAVA_HOME=~/tools/jdk17/Contents/Home ANDROID_HOME=~/Library/Android/sdk
A="$ANDROID_HOME/platform-tools/adb -s emulator-5554"; P=com.kaguva.gmmicrophone; O=~/emu/$P; L=~/emu/.lock
for i in $(seq 1 240); do
    mkdir $L 2>/dev/null && { echo $$ > $L/pid; break; }
    H=$(cat $L/pid 2>/dev/null); [ -n "$H" ] && ! kill -0 $H 2>/dev/null && rm -rf $L
    sleep 5
done
[ "$(cat $L/pid 2>/dev/null)" = $$ ] || { echo "emulator busy"; exit 9; }
trap 'rm -rf $L' EXIT
bash ~/tools/emu_start.sh </dev/null >/dev/null 2>&1
rm -rf $O; mkdir -p $O
ACT=$($ANDROID_HOME/build-tools/35.0.0/aapt2 dump badging "$1" 2>/dev/null | sed -n "s/^launchable-activity: name='\([^']*\)'.*/\1/p" | head -1)
$A uninstall $P >/dev/null 2>&1; $A install -r -g "$1" 2>&1 | tail -1
# the virtual phone's sound off (the checks play tones), and back as it was afterwards
V=$($A shell cmd media_session volume --stream 3 --get 2>/dev/null | grep -oE 'volume is [0-9]+' | grep -oE '[0-9]+')
$A shell cmd media_session volume --stream 3 --set 0 >/dev/null 2>&1
$A logcat -c; $A shell am start -W -n "$P/$ACT" 2>&1 | grep -E 'Status|TotalTime|Error'
E=$(( $(date +%s) + ${2:-240} )); R="time limit"
while [ $(date +%s) -lt $E ]; do sleep 3
    # Android keeps the process after game_end: wait for the result line, not for the process
    $A logcat -d 2>/dev/null | grep -q 'GMMicrophone autotest\] done failed=' && { R="result line"; sleep 2; break; }
    $A shell pidof $P >/dev/null || { R="app gone"; break; }
done
echo "end: $R"
$A logcat -d > $O/logcat.txt
# a release APK's save folder can't be read: the lines come from logcat
sed -n 's/^.*GMMicrophone autotest\] //p' $O/logcat.txt > $O/autotest_log.txt
grep -E 'FATAL|signal [0-9]+ \(SIG|UnsatisfiedLink|dlopen failed' $O/logcat.txt | head -8
[ -n "$V" ] && $A shell cmd media_session volume --stream 3 --set $V >/dev/null 2>&1
$A shell am force-stop $P; $A uninstall $P >/dev/null
cat $O/autotest_log.txt
