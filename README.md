# GMMicrophone

Microphone capture, voice processing and voice playback for GameMaker, plus the Opus codec. One extension for
Windows, macOS, Linux, Android and iOS, built with YoYo's extgen.

- **Voice** (`mic_*`): a native engine records the microphone, cleans it (echo cancellation, noise suppression, auto
  gain, voice detection), encodes Opus packets for you to send, and plays the packets you receive from other players
  (one jitter buffer and decoder per player, losses concealed, every voice mixed). GML only moves packets.
- **Codec** (`mic_opus_*`): plain Opus encode / decode on GameMaker buffers (voice messages, replays, your own
  pipeline). Not `opus_*`: libopus' own C functions have those names.

Version 1.0.0 (`extensionVersion` in the extension). libopus 1.4, speexdsp 1.2.1, RNNoise 0.2, miniaudio 0.11.21, all
compiled into the one binary per platform: nothing else to ship.

## When to use it

**A good choice for:**

- Voice chat between players, with noise and echo removed and lost packets covered up.
- Sending voice with little data: about 24 kbit a second for each speaker.
- Showing who is talking, talking only while a key is held, and a volume for each player.

**Better with something else:**

- Only recording raw sound: GameMaker's audio_start_recording is built in and needs no extension.
- Web games: it doesn't run in HTML5, so use a voice app such as Discord beside the game.
- Blowing, clapping or singing as controls: GMBreath is made for that and also works in browsers.

## How it works

```
mic -> echo cancellation -> noise suppression -> auto gain -> voice detection -> Opus -> mic_packet_next()  -> you send it
you receive it -> mic_peer_packet() -> jitter buffer (per player) -> Opus decode (+ FEC / concealment) -> mix -> speakers
                                                                                                             '-> echo reference
```

Everything runs on the extension's own threads (an audio callback and a worker). Inside: 48000 Hz mono, 20 ms
packets (~24 kbit/s by default).

## Voice chat in a game

```gml
// Create (Android: ask os_request_permission("android.permission.RECORD_AUDIO") first, start again once granted)
mic_start(-1);                                // -1: the default microphone, skipping silent virtual ones
                                              // 0 = started, 1 = listening only (no microphone / not allowed:
                                              // the others are still heard), < 0 = error (mic_error())
mic_set_option(MIC_OPTION.TRANSMIT, 2);       // 0 muted, 1 always (push-to-talk: 1 while held), 2 when I talk

// Step: send my packets (any transport), with their sequence number
repeat (16) {
    var _n = mic_packet_next(buf, 3);         // the packet, written after my 3 header bytes
    if (_n <= 0) break;
    buffer_poke(buf, 0, buffer_u8, MSG_VOICE);
    buffer_poke(buf, 1, buffer_u16, mic_packet_seq());
    send_unreliable(buf, 3 + _n);
}

// A voice message received from player _id (seq + packet)
mic_peer_packet(string(_id), _seq, rx_buf, 3, _size - 3);

// Draw: who is talking
if (mic_peer_level(string(_id)) > 0.02) draw_circle(x, y, 40, true);

// Player left / room end
mic_peer_remove(string(_id));
mic_stop();
```

Send voice **unreliably**: a late packet is useless, and the extension conceals lost ones. Read the packets with
`buffer_read`, not `buffer_peek` / `buffer_copy`, when you copy what the extension wrote.

## Functions

| Group | Functions |
|---|---|
| Devices | `mic_device_count`, `mic_device_name(i)`, `mic_device_default`, `mic_device_pick` (skips virtual ones such as "Steam Streaming Microphone", which record silence) |
| Engine | `mic_start(device)`, `mic_stop`, `mic_is_running`, `mic_listen_only`, `mic_device_current`, `mic_restarts`, `mic_error`, `mic_set_option`, `mic_get_option` |
| My voice | `mic_packet_next(buf, offset)`, `mic_packet_seq`, `mic_pcm_next(buf, offset)` (PCM_TAP), `mic_level`, `mic_voice`, `mic_transmitting` |
| Other voices | `mic_peer_packet(peer, seq, buf, offset, size)`, `mic_peer_remove`, `mic_peer_level`, `mic_peer_set_volume` |
| Codec | `mic_opus_encoder_create(rate, channels, bitrate)`, `mic_opus_encoder_destroy`, `mic_opus_encoder_set_bitrate`, `mic_opus_encode`, `mic_opus_decoder_create`, `mic_opus_decoder_destroy`, `mic_opus_decode`, `mic_opus_decode_lost` (PLC), `mic_opus_error_text`, `mic_opus_version` |

Codec PCM is signed 16-bit, interleaved when stereo; rates 8000 / 12000 / 16000 / 24000 / 48000, frames of 2.5 to
60 ms. Handles are > 0; negative results are Opus error codes (`mic_opus_error_text`). Every offset and size is
checked against the real buffer: a bad call returns an error and never writes outside it.

## Options (`mic_set_option(MIC_OPTION.X, value)`)

| Option | Default | |
|---|---|---|
| `TRANSMIT` | 1 | 0 muted, 1 always, 2 when a voice is detected (open mic) |
| `NOISE_SUPPRESSION` | 1 | RNNoise |
| `ECHO_CANCEL` | 1 | removes the voices I play from my microphone (no headphones needed) |
| `AUTO_GAIN` | 1 | quiet and loud microphones end at the same level |
| `MIC_GAIN` | 1 | multiplier before everything |
| `OUTPUT_VOLUME` | 1 | every voice I play (per voice: `mic_peer_set_volume`) |
| `VAD_THRESHOLD` | 0.6 | voice probability needed for `TRANSMIT` 2 |
| `BITRATE` | 24000 | Opus bits per second |
| `MONITOR` | 0 | hear my own processed voice |
| `PCM_TAP` | 0 | keep my processed audio for `mic_pcm_next` (s16 48 kHz mono, 20 ms per call) |
| `JITTER_FRAMES` | 3 | 20 ms frames a voice waits before playing |
| `PLATFORM_VOICE` | 1 | Android's voice-communication input (its own echo / noise processing). Read at `mic_start` |
| `LISTEN_ONLY` | 0 | never open the microphone, only play the others (spectators, "mic off"). Read at `mic_start` |

## Devices changing

- **No microphone** (a Mac mini, a PC without one, the permission refused): `mic_start` returns 1 and the engine plays
  the others anyway (`mic_listen_only()`, the reason in `mic_error()`). Nothing is sent.
- **Headset plugged in / out, default device changed**: the default microphone is opened as "the default", so the
  system moves it by itself; if the device stops anyway, the engine reopens on the new default and keeps the voices it
  plays (`mic_restarts()` counts it, `mic_device_current()` tells which microphone it uses now).

## Platform notes

- **Android**: `RECORD_AUDIO` is in the extension's manifest, but Android also asks the player: call
  `os_request_permission` and start the engine again once `os_check_permission` is true (the demo does).
  Android silences a recording started while the app is not in front (as when the permission question is closing): a
  microphone that gives exact digital silence for 1.5 s is reopened, at most 3 times per `mic_start` (`mic_restarts`).
  `PLATFORM_VOICE` 1 (the voice-call input) is about 3x quieter before processing than the default input on a Pixel 9;
  `AUTO_GAIN` makes up for it.
- **iOS**: the microphone prompt text is in the extension (`ioscodeinjection`, inside `<YYIosPlist>`: change it for your game). The audio
  session is set to play-and-record, speaker output, Bluetooth, mixed with the game's sounds.
- **macOS**: GameMaker's Mac app already carries `NSMicrophoneUsageDescription` (runtime 2024.14), so macOS asks the
  player the first time. A sandboxed App Store build also needs the `com.apple.security.device.audio-input`
  entitlement.
- **Windows**: `mic_device_pick` skips "Steam Streaming Microphone" and other virtual ones (they record silence).
  Windows' privacy setting "Let desktop apps access your microphone" must be on.
- **Linux**: PulseAudio (also PipeWire's) / ALSA are opened at run time: a dedicated server without sound still loads the
  extension. The "Monitor of ..." sources that record the speakers are left out of the microphones (with them, a player
  without a microphone would send everybody's voices back). libopus and RNNoise are not exported, so another
  extension's copy can't clash with them.
- **HTML5 / consoles**: not supported (the functions are absent there).

## Status (2026-12-22)

| Platform | Built | Verified |
|---|---|---|
| Windows x64 | yes (VS 2022, /W4 clean) | autotest 83 / 83 PASS on a PC with a real microphone (capture, packets, PCM tap, playback, listen-only, codec, errors) |
| macOS (arm64 + x86_64) | yes | autotest 79 PASS, 0 FAIL, 2 SKIP on a Mac mini, which has **no microphone**: capture not verified; playback, listen-only and codec verified |
| iOS | yes (XCFramework, device + simulator) | **iPhone 13, real microphone** (2026-12-22): 86 PASS, 0 FAIL, 3 SKIP (the 3 play sound aloud, left out on purpose); the permission question answered by a person; the speech was a computer voice from a nearby laptop speaker, not a person |
| Android arm64-v8a / armeabi-v7a / x86_64 | yes (NDK r27c, 16 KB pages) | **Pixel 9, real microphone, a person speaking** (2026-12-22): 86 PASS, 0 FAIL, 3 SKIP (the 3 play sound aloud, left out on purpose); the permission question answered by the person. Android 15 emulator: 83 PASS. armeabi-v7a and x86_64 not run |
| Linux x64 | yes (Ubuntu 22.04 libraries, glibc 2.34+) | autotest on Ubuntu 24.04 (PipeWire) in a virtual machine: no microphone 82 PASS, 2 SKIP; virtual microphone playing speech 88 PASS twice, but 87 PASS and 2 FAIL in the last run (64 packets in 2 s instead of about 100: this virtual machine drops sound at times, its own recorder too); that microphone removed while running 94 PASS. No real microphone; plain PulseAudio and ALSA not run |

## The demo project

`source/GMMicrophone_gml/GMMicrophone.yyp`. Open it in GameMaker (2024.14 or newer) and run it:

| Page | Shows |
|---|---|
| Devices | the microphones, default / picked / in use; start on one, stop, listen only, restarts |
| Capture & levels | my processed voice: level, voice detection, what is sent, every option live, the PCM tap scope |
| Opus codec | `mic_opus_*` round trip of a tone or a 3 s recording at any rate / channels / bitrate / frame size, with lost packets; play the original and the result |
| Voices (playback) | record 5 s and hear it as the others would; three bot voices through a fake network (loss, jitter), per-voice volume, `JITTER_FRAMES`, `OUTPUT_VOLUME` |
| Checks | every function and error case as PASS / FAIL / SKIP (the autotest's checks) |

### Autotest

Set `GMMIC_AUTOTEST=1` (or pass `-gmmic_autotest` on the runner's command line): the demo runs every check
(`scripts/scr_mic_demo_tests`: 83 of them, up to 94 with `GMMIC_EXPECT`), visits every page, writes `autotest_log.txt` and one screenshot per page
to the save folder, and quits. The last line is `done failed=<n> ...`.

- Windows: `tools/windows/run_autotest.ps1` (in the desktop session; from SSH use `tools/windows/run_in_desktop.ps1`,
  which runs it as a one-time `/IT` scheduled task).
- macOS: `bash tools/mac/run_autotest.sh` (starts the runner with `open`).
- Linux: `bash tools/linux/run_autotest.sh <game folder> <program> none|voice|unplug [speech.wav]` (a virtual PipeWire
  microphone plays the recording).
- Android: `tools/windows/build_apk.ps1 -Autotest`, then `tools/mac/run_android.sh <apk>` on the emulator's machine.
  `-Phone` builds the version for a real phone with a person: it asks for the microphone, waits for speech, logs one
  line a second (processed, then the raw microphone through both Android inputs) and plays nothing aloud.
  Elsewhere the same is `GMMIC_EXPECT=voice GMMIC_SILENT=1`.

`GMMIC_EXPECT=none|voice|unplug` says what the machine has, so a wrong result fails instead of passing or skipping.

Checks that need hardware the machine lacks are SKIP, never PASS (a machine without a microphone skips the capture
checks and still checks listening-only playback).

## Building

The glue (`source/code_gen`, the `.yy` functions, `scripts/GMMicrophone_API`, `scripts/ExtensionCore_api`, the Java /
iOS bridges, `docs/extgen_docs.js`) is generated by extgen from `spec.gmidl`: edit the spec, run
`extgen --config config.json` in `source/GMMicrophone_gml/extensions/GMMicrophone/source/`, never edit generated
files. Hand-written: `source/src/native/GMMicrophone_engine.cpp` (voice), `GMMicrophone_native.cpp` (codec),
`source/third_party/` (how the vendored libraries are compiled in).

All commands from `source/GMMicrophone_gml/extensions/GMMicrophone/source/`:

| Platform | Needs | Command | Output |
|---|---|---|---|
| Windows | VS 2022, CMake, Ninja | `cmake --preset win-x64-release` + `cmake --build --preset win-x64-release` (or `tools/windows/build.ps1`) | `GMMicrophone.dll` |
| macOS | Xcode, CMake, Ninja | `cmake --preset macos-release` + `cmake --build --preset macos-release` | `libGMMicrophone.dylib` (arm64 + x86_64) |
| iOS | Xcode, CMake | `cmake --preset ios-xcframework-native-release` + `cmake --build out/build/ios-xcframework-native-release --target package_ios_xcframework --config Release` | `iOSSourceFromMac/GMMicrophone.zip` (XCFramework: device arm64, simulator arm64 + x86_64) |
| Android | NDK r25c+ (`ANDROID_NDK_HOME`), CMake, Ninja | `tools/windows/build_android.ps1` (preset `android-arm64-v8a-release` with `-DANDROID_ABI=` each ABI) | `AndroidSource/libs/{arm64-v8a,armeabi-v7a,x86_64}/libGMMicrophone.so` (16 KB pages) |
| Linux | clang, CMake, Ninja (build on the oldest Ubuntu you support) | `cmake --preset linux-clang-x64-release` + `cmake --build --preset linux-clang-x64-release` | `libGMMicrophone.so` |

The binaries are not in git (`.gitignore`): they go in the release package.

## Third-party code

Vendored in `source/GMMicrophone_gml/extensions/GMMicrophone/source/third_party/vendor/`, compiled into the binary.
See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

| Library | Version | License | Use |
|---|---|---|---|
| libopus | 1.4 | BSD-3-Clause | codec |
| speexdsp | 1.2.1 | BSD-3-Clause | echo cancellation, auto gain |
| RNNoise | 0.2 | BSD-3-Clause | noise suppression, voice probability (its release tarball lacks `os_support.h`: `third_party/rnnoise_shim`) |
| miniaudio | 0.11.21 | public domain / MIT-0 | microphone and speakers on every platform |

## Support

GMMicrophone is free, also in games that you sell (see the licence). If it helps your game, you can support Kaguva Games
on Ko-fi: https://ko-fi.com/kaguva. Tips pay for new extensions and test devices. They are never required.

## Licence

GMMicrophone: free to use, also in games you sell. Your game's credits must say "Uses GMMicrophone by Kaguva Games". See [LICENSE](LICENSE).
