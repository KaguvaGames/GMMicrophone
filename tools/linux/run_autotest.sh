#!/bin/bash
# The autotest on Linux with PipeWire, without a real microphone.
#   bash run_autotest.sh <folder of the built game> <program> none
#   bash run_autotest.sh <folder of the built game> <program> voice|unplug <speech.wav, mono 48 kHz s16, minutes long>
# none: the machine must have no microphone (speaker monitors don't count). voice / unplug: makes a virtual microphone
# that hears the recording; unplug also removes it when the log says "UNPLUG NOW". Run it inside the desktop session.
# Use speech, not a tone: the noise suppression removes steady tones. Needs pw-cli, pw-play, pw-link, pw-record, python3.
# PipeWire's virtual microphone sometimes goes silent when the game starts (3 of 10 starts, 2026-12-12; the system's own
# recorder hears nothing either). So pw-record listens beside the game: when it hears silence the run says nothing
# about the extension and is repeated, up to 4 times.
D=$1; P=$2; MODE=$3; WAV=$4; LOG=~/.config/$P/autotest_log.txt
export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}

run_game() { (cd "$D" && GMMIC_AUTOTEST=1 GMMIC_EXPECT=$MODE LD_LIBRARY_PATH="$D/assets:/opt/gmrunner-libs:$LD_LIBRARY_PATH" timeout -k 5 "${LIMIT:-600}" "./$P" >/dev/null 2>&1 </dev/null); }

if [ "$MODE" = none ]; then rm -f "$LOG"; run_game; cat "$LOG"; exit; fi

W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
for try in 1 2 3 4; do
    rm -f "$LOG" "$W"/*
    pw-cli create-node adapter '{ factory.name=support.null-audio-sink node.name=gmmic_test_mic node.description="Test Microphone" media.class=Audio/Source/Virtual object.linger=true audio.position=[MONO] }' >/dev/null
    sleep 1
    ID=$(pw-cli ls Node | awk '/^\s*id /{gsub(",","",$2);i=$2} /node.name = "gmmic_test_mic"/{print i}')
    # linked by hand: pw-play --target sends it to the speakers instead of a source
    pw-play -P '{ node.autoconnect=false node.name=gmmic_player }' "$WAV" >/dev/null 2>&1 & PLAYER=$!
    sleep 1.5
    pw-link gmmic_player:output_MONO gmmic_test_mic:input_MONO || echo "the recording is not linked to the microphone"
    ( # what the system hears while the game records
      for _ in $(seq 1 600); do grep -q "mic_start(-1)" "$LOG" 2>/dev/null && break; sleep 0.1; done
      timeout 1.5 pw-record --target gmmic_test_mic --rate 48000 --channels 1 "$W/ref.wav"
      python3 -c "import array,sys; b=open(sys.argv[1],'rb').read()[44:]; a=array.array('h',b[:len(b)//2*2]); print(max(map(abs,a)) if a else 0)" "$W/ref.wav" > "$W/peak"
    ) >/dev/null 2>&1 & REF=$!
    if [ "$MODE" = unplug ]; then
        (for _ in $(seq 1 4000); do grep -q "UNPLUG NOW" "$LOG" 2>/dev/null && { sleep 2; pw-cli destroy "$ID"; break; }; sleep 0.1; done) >/dev/null 2>&1 & UNPLUG=$!
    fi
    run_game
    wait $REF; kill "$PLAYER" $UNPLUG 2>/dev/null
    pw-cli ls Node | grep -q gmmic_test_mic && pw-cli destroy "$ID"
    PEAK=$(cat "$W/peak" 2>/dev/null || echo 0)
    echo "try $try: pw-record heard a peak of $PEAK from the virtual microphone"
    [ "$PEAK" -gt 1000 ] && break
    [ $try = 4 ] && echo "the virtual microphone stayed silent: this result says nothing about the extension"
    sleep 1
done
cat "$LOG"
