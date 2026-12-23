// GMMicrophone checks: every feature and every error case, as PASS / FAIL / SKIP lines.
// Used by the "Checks" page (a button) and by the unattended autotest (GMMIC_AUTOTEST=1).
// Codec checks run at once (run_codec); the engine checks need real time and run as a state machine (step()).
// SKIP = the machine can't show it (no microphone: the Mac mini has none), never a hidden failure.
// GMMIC_EXPECT (environment) says what the test machine has, so a wrong result fails instead of passing or skipping:
//   none    no microphone: must be listening only
//   voice   a microphone with somebody speaking into it (a virtual one that plays a recording)
//   unplug  the same, and the microphone is removed when the log says "UNPLUG NOW": must end listening only

#macro MIC_DEMO_AUTOTEST false // tools/windows/build_apk.ps1 -Autotest turns it on: Android has no environment variables
#macro MIC_DEMO_EXPECT ""        // build_apk.ps1 -Phone: "voice" (a person speaks into the phone; GMMIC_EXPECT elsewhere)
#macro MIC_DEMO_SILENT false     // build_apk.ps1 -Phone (or GMMIC_SILENT=1): nothing aloud, no screenshots; checks that need sound are SKIP

/// Phone runs with a person: nothing played aloud, no pictures saved (the capture page draws the voice)
function mic_demo_silent() { return MIC_DEMO_SILENT || environment_get_variable("GMMIC_SILENT") != ""; }

/// A tone as signed 16-bit PCM: `_seconds` long, interleaved when stereo (left `_f1` Hz, right `_f2` Hz).
/// Returns {buf (a fixed buffer), samples (the same values as an array), frames (samples per channel)}
function mic_demo_tone(_rate, _channels, _seconds, _f1 = 440, _f2 = 660, _amp = 8000)
{
    var _frames = round(_rate * _seconds);
    var _n = _frames * _channels;
    var _buf = buffer_create(_n * 2, buffer_fixed, 1);
    var _samples = array_create(_n, 0);
    for (var _i = 0; _i < _frames; _i++)
    {
        for (var _c = 0; _c < _channels; _c++)
        {
            var _s = round(_amp * sin(2 * pi * ((_c == 0) ? _f1 : _f2) * _i / _rate));
            _samples[_i * _channels + _c] = _s;
            buffer_write(_buf, buffer_s16, _s);
        }
    }
    return { buf: _buf, samples: _samples, frames: _frames };
}

/// Encodes then decodes `_tone` (from mic_demo_tone) in `_frame` samples-per-channel packets.
/// `_loss`: 0..1 share of packets dropped (decoded with mic_opus_decode_lost). Returns a struct with the decoded
/// samples and the numbers, or {error} when a call failed
function mic_demo_round_trip(_tone, _rate, _channels, _bitrate, _frame, _loss = 0)
{
    var _enc = mic_opus_encoder_create(_rate, _channels, _bitrate);
    var _dec = mic_opus_decoder_create(_rate, _channels);
    if (_enc <= 0 || _dec <= 0)
    {
        if (_enc > 0) mic_opus_encoder_destroy(_enc);
        if (_dec > 0) mic_opus_decoder_destroy(_dec);
        return { error: "create: " + mic_opus_error_text(min(_enc, _dec)) };
    }
    var _packets = _tone.frames div _frame;
    var _pkt = buffer_create(4000, buffer_fixed, 1);
    var _out = buffer_create(_packets * _frame * _channels * 2, buffer_fixed, 1);
    var _written = 0, _bytes = 0, _lost = 0, _error = "";
    for (var _p = 0; _p < _packets; _p++)
    {
        var _n = mic_opus_encode(_enc, _tone.buf, _p * _frame * _channels * 2, _frame, _pkt, 0);
        if (_n < 0) { _error = "encode: " + mic_opus_error_text(_n); break; }
        _bytes += _n;
        var _s;
        if (_loss > 0 && _p > 0 && (_p mod round(1 / _loss)) == 0)
        {
            _lost++;
            _s = mic_opus_decode_lost(_dec, _out, _written * _channels * 2, _frame);
        }
        else _s = mic_opus_decode(_dec, _pkt, 0, _n, _out, _written * _channels * 2);
        if (_s < 0) { _error = "decode: " + mic_opus_error_text(_s); break; }
        _written += _s;
    }
    var _samples = mic_buffer_to_samples(_out, 0, _written * _channels * 2);
    mic_opus_encoder_destroy(_enc);
    mic_opus_decoder_destroy(_dec);
    buffer_delete(_pkt);
    buffer_delete(_out);
    if (_error != "") return { error: _error };
    return {
        samples: _samples, frames: _written, packets: _packets, bytes: _bytes, lost: _lost,
        kbps: _bytes * 8 / (_packets * _frame / _rate) / 1000,
    };
}

/// How alike two tones are after the codec: correlation over a window in the middle, the codec's delay searched
function mic_demo_similarity(_src, _dst, _rate, _channels)
{
    var _n = min(array_length(_src), array_length(_dst));
    var _max_lag = round(_rate * 0.02) * _channels; // the codec's delay is under 20 ms
    var _from = max(0, (_n div 2) - 1200 * _channels);
    var _to = min(_n - _max_lag, _from + 2400 * _channels);
    var _best = 0;
    for (var _lag = 0; _lag <= _max_lag; _lag += _channels)
    {
        var _sxy = 0, _sxx = 0, _syy = 0;
        for (var _i = _from; _i < _to; _i += 3)
        {
            var _y = _dst[_i + _lag];
            _sxy += _src[_i] * _y;
            _sxx += _src[_i] * _src[_i];
            _syy += _y * _y;
        }
        if (_sxx > 0 && _syy > 0) _best = max(_best, _sxy / sqrt(_sxx * _syy));
    }
    return _best;
}

function MicTestRunner() constructor
{
    results = [];   // { name, status: "PASS" | "FAIL" | "SKIP", detail }
    passed = 0;
    failed = 0;
    skipped = 0;
    done = false;
    phase = 0;
    phase_start = 0;
    expect = (MIC_DEMO_EXPECT != "") ? MIC_DEMO_EXPECT : environment_get_variable("GMMIC_EXPECT");
    silent = mic_demo_silent();
    voice_wait = (os_type == os_android || os_type == os_ios) ? 30000 : 10000; // a person talking needs longer than a recording
    perm_start = -1;
    log_fn = undefined; // optional function(line): each result as it is made

    pkt = buffer_create(4000, buffer_fixed, 1);
    pcm = buffer_create(1920, buffer_fixed, 1);
    tone = undefined;
    enc = -1;
    has_mic = false;
    saved = [];

    static add = function(_name, _status, _detail = "")
    {
        array_push(results, { name: _name, status: _status, detail: _detail });
        if (_status == "PASS") passed++;
        else if (_status == "FAIL") failed++;
        else skipped++;
        if (!is_undefined(log_fn)) log_fn(_status + "  " + _name + ((_detail != "") ? "  (" + string(_detail) + ")" : ""));
    };
    static check = function(_name, _ok, _detail = "") { add(_name, _ok ? "PASS" : "FAIL", _detail); };
    static skip = function(_name, _why) { add(_name, "SKIP", _why); };
    /// A check that needs a voice played aloud: SKIP when silent
    static check_sound = function(_name, _ok, _detail = "")
    {
        if (silent) skip(_name, "not tried (plays sound)");
        else check(_name, _ok, _detail);
    };

    // ---------------------------------------------------------------- codec (instant)
    static run_codec = function()
    {
        var _v = mic_opus_version();
        check("mic_opus_version", string_pos("libopus", _v) > 0, _v);
        check("mic_opus_error_text(0)", mic_opus_error_text(0) == "success", mic_opus_error_text(0));
        check("mic_opus_error_text(-1)", mic_opus_error_text(-1) == "invalid argument", mic_opus_error_text(-1));

        // Round trip at every rate, mono and stereo
        var _rates = [8000, 12000, 16000, 24000, 48000];
        for (var _r = 0; _r < array_length(_rates); _r++)
        {
            for (var _ch = 1; _ch <= 2; _ch++)
            {
                var _rate = _rates[_r];
                var _t = mic_demo_tone(_rate, _ch, 1);
                var _frame = _rate div 50; // 20 ms
                var _bitrate = (_ch == 1) ? 16000 : 64000;
                var _rt = mic_demo_round_trip(_t, _rate, _ch, _bitrate, _frame);
                var _name = "round trip " + string(_rate) + " Hz " + ((_ch == 1) ? "mono" : "stereo");
                if (variable_struct_exists(_rt, "error")) check(_name, false, _rt.error);
                else
                {
                    var _sim = mic_demo_similarity_channels(_t.samples, _rt.samples, _rate, _ch);
                    check(_name, _rt.frames == _t.frames && _sim > 0.9 && _rt.kbps < _bitrate / 1000 * 1.5,
                        $"{_rt.frames}/{_t.frames} samples, similarity {string_format(_sim, 1, 3)}, {string_format(_rt.kbps, 1, 1)} kbit/s");
                }
                buffer_delete(_t.buf);
            }
        }

        // Every Opus frame size at 48 kHz (2.5 .. 60 ms)
        var _t48 = mic_demo_tone(48000, 1, 0.6);
        var _sizes = [120, 240, 480, 960, 1920, 2880];
        var _sizes_ok = true, _sizes_detail = "";
        for (var _i = 0; _i < array_length(_sizes); _i++)
        {
            var _rt = mic_demo_round_trip(_t48, 48000, 1, 24000, _sizes[_i]);
            var _ok = !variable_struct_exists(_rt, "error") && _rt.frames == (_t48.frames div _sizes[_i]) * _sizes[_i];
            _sizes_ok = _sizes_ok && _ok;
            _sizes_detail += string(_sizes[_i] / 48) + "ms:" + (_ok ? "ok " : "FAIL ");
        }
        check("frame sizes 2.5-60 ms", _sizes_ok, _sizes_detail);

        // Packet loss concealment: 20 % of the packets lost, the tone must survive
        var _rt = mic_demo_round_trip(_t48, 48000, 1, 24000, 960, 0.2);
        if (variable_struct_exists(_rt, "error")) check("loss concealment (20 % lost)", false, _rt.error);
        else
        {
            var _sim = mic_demo_similarity(_t48.samples, _rt.samples, 48000, 1);
            check("loss concealment (20 % lost)", _rt.lost > 0 && _rt.frames == _t48.frames && _sim > 0.5,
                $"{_rt.lost} of {_rt.packets} lost, similarity {string_format(_sim, 1, 3)}");
        }

        // Handles and bitrate
        var _e1 = mic_opus_encoder_create(48000, 1, 24000), _e2 = mic_opus_encoder_create(16000, 2, 32000);
        var _d1 = mic_opus_decoder_create(48000, 1);
        check("handles are > 0 and distinct", _e1 > 0 && _e2 > 0 && _d1 > 0 && _e1 != _e2, $"{_e1} {_e2} {_d1}");
        check("mic_opus_encoder_set_bitrate", mic_opus_encoder_set_bitrate(_e1, 12000) == 0);
        check("set_bitrate(0) is refused", mic_opus_encoder_set_bitrate(_e1, 0) < 0);

        // Bad arguments: refused with a negative code, nothing written outside the buffers
        var _src = _t48.buf;
        var _small = buffer_create(16, buffer_fixed, 1);
        check("encoder: 44100 Hz refused", mic_opus_encoder_create(44100, 1, 24000) < 0);
        check("encoder: 3 channels refused", mic_opus_encoder_create(48000, 3, 24000) < 0);
        check("decoder: 22050 Hz refused", mic_opus_decoder_create(22050, 1) < 0);
        check("decoder: 0 channels refused", mic_opus_decoder_create(48000, 0) < 0);
        check("encode: unknown handle", mic_opus_encode(999999, _src, 0, 960, pkt, 0) < 0);
        check("encode: invalid frame size (100)", mic_opus_encode(_e1, _src, 0, 100, pkt, 0) < 0);
        check("encode: PCM past the buffer's end", mic_opus_encode(_e1, _src, buffer_get_size(_src) - 100, 960, pkt, 0) < 0);
        check("encode: negative offset", mic_opus_encode(_e1, _src, -2, 960, pkt, 0) < 0);
        check("encode: output offset past the end", mic_opus_encode(_e1, _src, 0, 960, pkt, buffer_get_size(pkt)) < 0);
        var _one = mic_opus_encode(_e1, _src, 0, 960, _small, 15);
        check("encode: 1 byte of room gives at most 1 byte", _one >= -1 && _one <= 1, string(_one));
        var _n = mic_opus_encode(_e1, _src, 0, 960, pkt, 0);
        check("encode: a valid frame", _n > 0, $"{_n} bytes");
        var _out = buffer_create(960 * 2, buffer_fixed, 1);
        check("decode: unknown handle", mic_opus_decode(999999, pkt, 0, _n, _out, 0) < 0);
        check("decode: 0 bytes", mic_opus_decode(_d1, pkt, 0, 0, _out, 0) < 0);
        check("decode: packet past the buffer's end", mic_opus_decode(_d1, pkt, buffer_get_size(pkt) - 2, 10, _out, 0) < 0);
        check("decode: output too small", mic_opus_decode(_d1, pkt, 0, _n, _small, 0) < 0);
        buffer_fill(_small, 0, buffer_u8, 255, 16);
        check("decode: corrupt packet", mic_opus_decode(_d1, _small, 0, 16, _out, 0) < 0);
        check("decode: a valid packet", mic_opus_decode(_d1, pkt, 0, _n, _out, 0) == 960);
        check("decode_lost: valid", mic_opus_decode_lost(_d1, _out, 0, 960) == 960);
        check("decode_lost: more than the buffer holds", mic_opus_decode_lost(_d1, _out, 0, 1920) < 0);
        check("decode_lost: unknown handle", mic_opus_decode_lost(999999, _out, 0, 960) < 0);

        check("encoder_destroy", mic_opus_encoder_destroy(_e1));
        check("encoder_destroy twice is refused", !mic_opus_encoder_destroy(_e1));
        check("encode after destroy is refused", mic_opus_encode(_e1, _src, 0, 960, pkt, 0) < 0);
        check("decoder_destroy", mic_opus_decoder_destroy(_d1));
        check("decoder_destroy twice is refused", !mic_opus_decoder_destroy(_d1));
        mic_opus_encoder_destroy(_e2);
        buffer_delete(_small);
        buffer_delete(_out);
        buffer_delete(_t48.buf);
    };

    // ---------------------------------------------------------------- engine (over ~6 s and more with GMMIC_EXPECT, call step() every Step)
    static options_save = function()
    {
        saved = array_create(13, 0);
        for (var _i = 0; _i < 13; _i++) saved[_i] = mic_get_option(_i);
    };
    static options_restore = function()
    {
        for (var _i = 0; _i < array_length(saved); _i++) mic_set_option(_i, saved[_i]);
    };

    /// Feeds the 20 ms tone frames due since phase_start to `_peer`, sequence numbers from `_seq0` (wraps at 65536)
    tone_sent = 0;
    static feed_tone = function(_peer, _seq0)
    {
        var _due = min(tone.frames div 960, (current_time - phase_start) div 20 + 1);
        while (tone_sent < _due)
        {
            var _n = mic_opus_encode(enc, tone.buf, (tone_sent * 960) * 2, 960, pkt, 0);
            if (_n > 0) mic_peer_packet(_peer, (_seq0 + tone_sent) mod 65536, pkt, 0, _n);
            tone_sent++;
        }
    };

    static drain = function()
    {
        repeat (32)
        {
            var _n = mic_packet_next(pkt, 0);
            if (_n <= 0) break;
            var _seq = mic_packet_seq();
            if (last_seq >= 0 && _seq != (last_seq + 1) mod 65536) seq_gaps++;
            last_seq = _seq;
            packets++;
            if (voice_dec > 0)
            {
                var _got = mic_opus_decode(voice_dec, pkt, 0, _n, pcm, 0);
                buffer_seek(pcm, buffer_seek_start, 0);
                repeat (max(0, _got)) voice_peak = max(voice_peak, abs(buffer_read(pcm, buffer_s16)));
            }
        }
        repeat (32)
        {
            if (mic_pcm_next(pcm, 0) <= 0) break;
            pcm_frames++;
            buffer_seek(pcm, buffer_seek_start, 0);
            repeat (960) sec_pcm = max(sec_pcm, abs(buffer_read(pcm, buffer_s16)));
            buffer_seek(pcm, buffer_seek_start, 0);
            if (voice_dec > 0)
            {
                buffer_seek(pcm, buffer_seek_start, 0);
                repeat (960) pcm_peak = max(pcm_peak, abs(buffer_read(pcm, buffer_s16)));
            }
        }
    };
    packets = 0;
    pcm_frames = 0;
    last_seq = -1;
    seq_gaps = 0;
    peak = 0;
    peak_after_wrap = 0;
    level_max = 0;
    voice_dec = -1;   // decodes my own packets (GMMIC_EXPECT=voice)
    voice_peak = 0;
    voice_steps = 0;
    raw_peak = [0, 0];
    pcm_peak = 0;     // loudest sample of mic_pcm_next
    sec_pcm = 0;      // the same, this second (the per-second lines of a phone run)
    sec_level = 0;
    sec_voice = 0;
    sec_time = 0;
    /// Phone runs: one line a second, so a person's speech can be seen in the log
    static tick = function(_label)
    {
        sec_level = max(sec_level, mic_level());
        if (mic_voice()) sec_voice++;
        if (current_time - sec_time < 1000) return;
        if (!is_undefined(log_fn) && silent)
            log_fn($"{_label} {(current_time - phase_start) div 1000} s: level {string_format(sec_level, 1, 4)}, voice {sec_voice} steps, PCM peak {sec_pcm}");
        sec_time = current_time; sec_level = 0; sec_voice = 0; sec_pcm = 0;
    };
    first_ms = -1;    // how long the microphone took to send its first packet
    in_2s = -1;
    pcm_in_2s = -1;

    static next_phase = function(_p) { phase = _p; phase_start = current_time; tone_sent = 0; peak = 0; };

    /// Returns true once every engine check is done (the engine is left stopped, options as they were)
    static step = function()
    {
        if (done) return true;
        switch (phase)
        {
        case 0: // ---- before start
            if (os_type == os_android && !os_check_permission("android.permission.RECORD_AUDIO"))
            {
                // The player answers the microphone question first (up to 3 minutes; "Don't allow" ends listening only)
                if (perm_start < 0)
                {
                    perm_start = current_time;
                    if (!is_undefined(log_fn)) log_fn("waiting for the microphone permission");
                }
                if (current_time - perm_start < 180000) break;
            }
            options_save();
            if (silent) mic_set_option(MIC_OPTION.OUTPUT_VOLUME, 0);
            mic_stop();
            check("not running before start", !mic_is_running());
            check("mic_stop when stopped returns false", !mic_stop());
            check("mic_packet_next before start returns 0", mic_packet_next(pkt, 0) == 0);
            check("mic_pcm_next before start returns 0", mic_pcm_next(pcm, 0) == 0);
            check("mic_peer_packet before start is refused", !mic_peer_packet("x", 0, pkt, 0, 10));
            check("mic_listen_only false when stopped", !mic_listen_only());
            check("mic_device_current -1 when stopped", mic_device_current() == -1);

            var _count = mic_device_count();
            var _names = "";
            var _named = true;
            for (var _i = 0; _i < _count; _i++)
            {
                var _nm = mic_device_name(_i);
                _named = _named && (_nm != "");
                _names += ((_i > 0) ? ", " : "") + _nm;
            }
            check("mic_device_count / names", _count >= 0 && _named, $"{_count}: {_names}");
            var _def = mic_device_default(), _pick = mic_device_pick();
            if (os_type == os_linux)
            {
                // PulseAudio / PipeWire record the speakers through "Monitor of ..." sources: never a microphone
                check("no speaker monitor among the microphones", string_pos("Monitor of", _names) == 0, _names);
            }
            if (expect == "none") check("expected: no microphone listed", _count == 0, string(_count));
            check("mic_device_default in range", _def >= -1 && _def < max(1, _count), string(_def));
            check("mic_device_pick in range", _pick >= -1 && _pick < max(1, _count), (_pick >= 0) ? mic_device_name(_pick) : "none");
            check("mic_device_name out of range is empty", mic_device_name(-1) == "" && mic_device_name(_count) == "");

            check("set/get option", mic_set_option(MIC_OPTION.BITRATE, 32000) && mic_get_option(MIC_OPTION.BITRATE) == 32000);
            check("unknown option refused", !mic_set_option(-1, 1) && !mic_set_option(99, 1) && mic_get_option(99) == 0);
            check("NaN option value refused", !mic_set_option(MIC_OPTION.MIC_GAIN, NaN) && mic_get_option(MIC_OPTION.MIC_GAIN) == saved[MIC_OPTION.MIC_GAIN]);

            mic_set_option(MIC_OPTION.TRANSMIT, 1);
            mic_set_option(MIC_OPTION.PCM_TAP, 1);
            mic_set_option(MIC_OPTION.LISTEN_ONLY, 0);
            var _r = mic_start(-1);
            check("mic_start(-1)", _r >= 0, "returned " + string(_r) + ": " + ((_r == 0) ? "microphone open" : mic_error()));
            if (_r < 0)
            {
                skip("engine checks", "the engine could not start: " + mic_error());
                next_phase(9);
                break;
            }
            has_mic = (_r == 0);
            if (expect == "none") check("expected: listening only", _r == 1, mic_error());
            if (expect == "voice" || expect == "unplug")
            {
                check("expected: the microphone opens", _r == 0, mic_error());
                voice_dec = mic_opus_decoder_create(48000, 1);
                if (_r == 0 && !is_undefined(log_fn)) log_fn("TALK NOW");
            }
            check("mic_is_running", mic_is_running());
            check("mic_listen_only matches the result", mic_listen_only() == !has_mic);
            next_phase(1);
            break;

        case 1: // ---- capture for 2 s
            drain();
            tick("as shipped");
            level_max = max(level_max, mic_level());
            if (mic_voice()) voice_steps++;
            if (has_mic && first_ms < 0)
            {
                // The system can take a moment to start the microphone: the 2 s count from the first packet
                if (packets == 0 && current_time - phase_start < 5000) break;
                first_ms = current_time - phase_start;
                phase_start = current_time;
            }
            if (current_time - phase_start < 2000) break;
            if (in_2s < 0) { in_2s = packets; pcm_in_2s = pcm_frames; }
            if (expect == "voice" || expect == "unplug")
            {
                // A busy machine can send silence at first: up to 10 s for the speech to show
                if ((level_max <= 0.02 || voice_steps <= 10 || voice_peak <= 1000) && current_time - phase_start < voice_wait) break;
                check("expected: speech raises mic_level", level_max > 0.02, string_format(level_max, 1, 4) + ", reopened " + string(mic_restarts()) + " times");
                check("expected: mic_voice detects the speech", voice_steps > 10, $"{voice_steps} steps");
                check("expected: my packets decode to the speech", voice_peak > 1000, $"peak {voice_peak} of 32767");
                check("expected: the PCM tap holds the speech", pcm_peak > 1000, $"peak {pcm_peak} of 32767");
                mic_opus_decoder_destroy(voice_dec);
                voice_dec = -1;
            }
            if (has_mic)
            {
                check("my packets (50 per second)", in_2s >= 70, $"{in_2s} in 2 s, the first after {first_ms} ms");
                check("sequence numbers follow each other", seq_gaps == 0, $"{seq_gaps} gaps");
                check("PCM tap (20 ms frames)", pcm_in_2s >= 70, $"{pcm_in_2s} in 2 s");
                check("mic_level in 0..1", level_max >= 0 && level_max <= 1, string_format(level_max, 1, 4));
                check("mic_device_current", mic_device_current() >= -1, string(mic_device_current()));
            }
            else
            {
                var _why = mic_error();
                skip("my packets (50 per second)", _why);
                skip("PCM tap (20 ms frames)", _why);
                check("listening only sends nothing", packets == 0, $"{packets}");
            }
            mic_set_option(MIC_OPTION.TRANSMIT, 0);
            drain();
            packets = 0;
            // Phone runs with a person: what the raw microphone hears, without any processing, through Android's
            // voice-call input and then its default input (8 s each; the checks above stay the verdict)
            next_phase((silent && has_mic && expect == "voice") ? 10 : 2);
            if (phase == 10)
            {
                mic_set_option(MIC_OPTION.NOISE_SUPPRESSION, 0);
                mic_set_option(MIC_OPTION.ECHO_CANCEL, 0);
                mic_set_option(MIC_OPTION.AUTO_GAIN, 0);
                raw_peak = [0, 0];
            }
            break;

        case 10: // ---- raw, voice-call input (PLATFORM_VOICE 1)
        case 11: // ---- raw, default input (PLATFORM_VOICE 0)
            drain();
            var _k = phase - 10;
            var _before = sec_pcm;
            tick((_k == 0) ? "raw voice-call input" : "raw default input");
            raw_peak[_k] = max(raw_peak[_k], _before, sec_pcm);
            if (current_time - phase_start < 8000) break;
            if (_k == 0)
            {
                mic_stop();
                mic_set_option(MIC_OPTION.PLATFORM_VOICE, 0);
                mic_set_option(MIC_OPTION.TRANSMIT, 0);
                mic_start(-1);
                next_phase(11);
                break;
            }
            check("raw microphone: something heard (diagnostic)", max(raw_peak[0], raw_peak[1]) > 300,
                $"peak {raw_peak[0]} voice-call input, {raw_peak[1]} default input");
            mic_stop();
            mic_set_option(MIC_OPTION.PLATFORM_VOICE, saved[MIC_OPTION.PLATFORM_VOICE]);
            mic_set_option(MIC_OPTION.NOISE_SUPPRESSION, saved[MIC_OPTION.NOISE_SUPPRESSION]);
            mic_set_option(MIC_OPTION.ECHO_CANCEL, saved[MIC_OPTION.ECHO_CANCEL]);
            mic_set_option(MIC_OPTION.AUTO_GAIN, saved[MIC_OPTION.AUTO_GAIN]);
            mic_set_option(MIC_OPTION.TRANSMIT, 0);
            mic_start(-1);
            drain();
            packets = 0;
            next_phase(2);
            break;

        case 2: // ---- muted: TRANSMIT 0 makes no packets
            drain();
            if (current_time - phase_start < 500) break;
            check("TRANSMIT 0 sends nothing", packets == 0, $"{packets}");
            mic_set_option(MIC_OPTION.TRANSMIT, 1);
            mic_set_option(MIC_OPTION.PCM_TAP, 0);
            enc = mic_opus_encoder_create(48000, 1, 24000);
            tone = mic_demo_tone(48000, 1, 1.6, 440, 440, 9000);
            check("peer: 0 bytes refused", !mic_peer_packet("test_tone", 0, pkt, 0, 0));
            check("peer: packet past the buffer's end refused", !mic_peer_packet("test_tone", 0, pkt, buffer_get_size(pkt) - 4, 10));
            check("peer: negative offset refused", !mic_peer_packet("test_tone", 0, pkt, -1, 10));
            next_phase(3);
            break;

        case 3: // ---- a voice played: tone packets as a peer, sequence numbers wrapping past 65535
            drain();
            feed_tone("test_tone", 65530);
            var _lv = mic_peer_level("test_tone");
            peak = max(peak, _lv);
            if (tone_sent > 20) peak_after_wrap = max(peak_after_wrap, _lv);
            if (current_time - phase_start < 1700) break;
            check_sound("a peer's voice plays (mic_peer_level)", peak > 0.02, "peak " + string_format(peak, 1, 3));
            check_sound("sequence numbers wrap at 65536", peak_after_wrap > 0.02, "peak after the wrap " + string_format(peak_after_wrap, 1, 3));
            check("mic_peer_set_volume", mic_peer_set_volume("test_tone", 0.5));
            check("negative volume refused", !mic_peer_set_volume("test_tone", -1));
            check("unknown peer: set_volume refused", !mic_peer_set_volume("nobody", 1));
            check("unknown peer: level 0", mic_peer_level("nobody") == 0);
            check("mic_peer_remove", mic_peer_remove("test_tone"));
            check("mic_peer_remove twice is refused", !mic_peer_remove("test_tone"));
            check("mic_stop", mic_stop());
            check("not running after stop", !mic_is_running());
            mic_set_option(MIC_OPTION.LISTEN_ONLY, 1);
            var _r = mic_start(-1);
            check("LISTEN_ONLY: mic_start returns 1", _r == 1, $"{_r} {mic_error()}");
            check("LISTEN_ONLY: mic_listen_only", mic_listen_only());
            packets = 0;
            next_phase(4);
            break;

        case 4: // ---- listening only: voices still play, nothing is sent
            drain();
            feed_tone("test_tone", 100);
            peak = max(peak, mic_peer_level("test_tone"));
            if (current_time - phase_start < 1000) break;
            check_sound("LISTEN_ONLY: a voice still plays", peak > 0.02, "peak " + string_format(peak, 1, 3));
            check("LISTEN_ONLY: nothing sent", packets == 0, $"{packets}");
            mic_peer_remove("test_tone");
            mic_stop();
            if (expect != "unplug") { next_phase(9); break; }
            mic_set_option(MIC_OPTION.LISTEN_ONLY, 0);
            check("unplug: the microphone opens", mic_start(-1) == 0, mic_error());
            if (!is_undefined(log_fn)) log_fn("UNPLUG NOW");
            next_phase(5);
            break;

        case 5: // ---- the microphone is removed while running: the engine reopens without it, voices still play
            drain();
            if (!mic_listen_only() && current_time - phase_start < 15000) break;
            check("unplug: listening only afterwards", mic_listen_only(), $"after {current_time - phase_start} ms: {mic_error()}");
            check("unplug: still running", mic_is_running());
            drain();
            packets = 0;
            next_phase(6);
            break;

        case 6:
            drain();
            feed_tone("test_tone", 100);
            peak = max(peak, mic_peer_level("test_tone"));
            if (current_time - phase_start < 1000) break;
            check_sound("unplug: a voice still plays", peak > 0.02, "peak " + string_format(peak, 1, 3));
            check("unplug: nothing sent", packets == 0, $"{packets}");
            mic_peer_remove("test_tone");
            mic_stop();
            next_phase(9);
            break;

        case 9: // ---- clean up
            options_restore();
            if (silent) mic_set_option(MIC_OPTION.OUTPUT_VOLUME, 0); // the demo pages stay silent too
            if (enc > 0) mic_opus_encoder_destroy(enc);
            if (!is_undefined(tone)) buffer_delete(tone.buf);
            buffer_delete(pkt);
            buffer_delete(pcm);
            done = true;
            break;
        }
        return done;
    };

    static summary = function()
    {
        return $"{passed} passed, {failed} failed, {skipped} skipped";
    };
}

/// mic_demo_similarity for each channel on its own (stereo coding moves energy between channels): the worst channel
function mic_demo_similarity_channels(_src, _dst, _rate, _channels)
{
    if (_channels == 1) return mic_demo_similarity(_src, _dst, _rate, 1);
    var _worst = 1;
    for (var _c = 0; _c < _channels; _c++)
    {
        var _a = [], _b = [];
        for (var _i = _c; _i < array_length(_src); _i += _channels) array_push(_a, _src[_i]);
        for (var _i = _c; _i < array_length(_dst); _i += _channels) array_push(_b, _dst[_i]);
        _worst = min(_worst, mic_demo_similarity(_a, _b, _rate, 1));
    }
    return _worst;
}
