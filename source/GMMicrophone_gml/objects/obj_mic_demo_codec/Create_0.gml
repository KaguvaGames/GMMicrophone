/// Opus codec: mic_opus_* on GameMaker buffers, apart from the voice engine. Encode / decode a tone or a recording of
/// my processed microphone at any rate, channel count, bitrate and frame size, with lost packets concealed; play both.
rates = [8000, 12000, 16000, 24000, 48000];
frame_ms = [2.5, 5, 10, 20, 40, 60];
rate_i = 2;
channels = 1;
bitrate = 16000;
frame_i = 3;
loss = 0;
use_recording = false;

recording = [];        // my processed microphone, 48 kHz mono samples (PCM_TAP)
record_end = 0;
pcm = buffer_create(1920, buffer_fixed, 1);

source = undefined;    // { buf, samples, frames } at the chosen rate / channels
result = undefined;    // mic_demo_round_trip's struct
similarity = 0;
decoded_buf = -1;
sound_src = -1;
sound_dec = -1;
status = "";

free_sounds = function()
{
    audio_stop_all();
    if (sound_src != -1) { audio_free_buffer_sound(sound_src); sound_src = -1; }
    if (sound_dec != -1) { audio_free_buffer_sound(sound_dec); sound_dec = -1; }
};

/// The source at the chosen rate / channels: a 2 s tone, or the recording decimated from 48 kHz
make_source = function(_rate, _ch)
{
    if (!use_recording || array_length(recording) == 0) return mic_demo_tone(_rate, _ch, 2, 440, 554);
    var _step = 48000 div _rate;
    var _frames = array_length(recording) div _step;
    var _buf = buffer_create(_frames * _ch * 2, buffer_fixed, 1);
    var _samples = array_create(_frames * _ch, 0);
    for (var _i = 0; _i < _frames; _i++)
    {
        var _s = recording[_i * _step];
        for (var _c = 0; _c < _ch; _c++) { _samples[_i * _ch + _c] = _s; buffer_write(_buf, buffer_s16, _s); }
    }
    return { buf: _buf, samples: _samples, frames: _frames };
};

run = function()
{
    free_sounds();
    if (!is_undefined(source)) buffer_delete(source.buf);
    if (decoded_buf != -1) { buffer_delete(decoded_buf); decoded_buf = -1; }
    var _rate = rates[rate_i];
    var _frame = round(_rate * frame_ms[frame_i] / 1000);
    source = make_source(_rate, channels);
    result = mic_demo_round_trip(source, _rate, channels, bitrate, _frame, loss);
    if (variable_struct_exists(result, "error"))
    {
        status = result.error;
        global.mic_message = "codec: " + result.error;
        return;
    }
    similarity = use_recording ? -1 : mic_demo_similarity(source.samples, result.samples, _rate, channels);
    decoded_buf = buffer_create(max(2, array_length(result.samples) * 2), buffer_fixed, 1);
    for (var _i = 0; _i < array_length(result.samples); _i++) buffer_write(decoded_buf, buffer_s16, result.samples[_i]);
    var _fmt = (channels == 1) ? audio_mono : audio_stereo;
    sound_src = audio_create_buffer_sound(source.buf, buffer_s16, _rate, 0, source.frames * channels * 2, _fmt);
    sound_dec = audio_create_buffer_sound(decoded_buf, buffer_s16, _rate, 0, array_length(result.samples) * 2, _fmt);
    status = string(result.packets) + " packets of " + string(frame_ms[frame_i]) + " ms, " + string(result.bytes) + " bytes = " + string_format(result.kbps, 1, 1) + " kbit/s, " + string(result.lost) + " lost (concealed)";
};
run();
