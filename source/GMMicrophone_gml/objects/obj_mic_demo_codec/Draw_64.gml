mic_draw_header("Opus codec (mic_opus_*)", "Pick the settings, then Encode + decode. Compare the original with what the other side gets.");
var _w = display_get_gui_width();
var _x = 40;

mic_ui_panel(24, 80, _w - 48, 250);
mic_ui_text(_x, 90, "Sample rate", MIC_COL_DIM);
for (var _i = 0; _i < array_length(rates); _i++)
    if (mic_ui_button(_x + _i * 110, 112, 100, 32, string(rates[_i]), _i == rate_i)) { rate_i = _i; run(); }
mic_ui_text(_x + 580, 90, "Channels", MIC_COL_DIM);
if (mic_ui_button(_x + 580, 112, 100, 32, "mono", channels == 1)) { channels = 1; run(); }
if (mic_ui_button(_x + 690, 112, 100, 32, "stereo", channels == 2)) { channels = 2; run(); }
mic_ui_text(_x, 156, "Frame size (ms)", MIC_COL_DIM);
for (var _i = 0; _i < array_length(frame_ms); _i++)
    if (mic_ui_button(_x + _i * 90, 178, 80, 32, string(frame_ms[_i]), _i == frame_i)) { frame_i = _i; run(); }
var _b = mic_ui_slider(_x + 580, 156, 420, "Bitrate (bit/s)", bitrate, 6000, 128000, 0);
bitrate = round(_b / 1000) * 1000;
loss = mic_ui_slider(_x + 580, 210, 420, "Packets lost (concealed by mic_opus_decode_lost)", loss, 0, 0.5, 2);

mic_ui_text(_x, 222, "Source", MIC_COL_DIM);
if (mic_ui_button(_x, 244, 140, 36, "Tone", !use_recording)) { use_recording = false; run(); }
var _rec_label = (record_end > 0) ? "Recording..." : ((array_length(recording) > 0) ? "My recording" : "Record 3 s");
if (mic_ui_button(_x + 150, 244, 180, 36, _rec_label, use_recording))
{
    if (array_length(recording) > 0 && !use_recording) { use_recording = true; run(); }
    else if (record_end == 0 && mic_is_running() && !mic_listen_only())
    {
        recording = [];
        mic_set_option(MIC_OPTION.PCM_TAP, 1);
        record_end = current_time + 3000;
    }
}
if (mic_ui_button(_x + 340, 244, 180, 36, "Record again") && record_end == 0 && mic_is_running() && !mic_listen_only())
{
    recording = [];
    mic_set_option(MIC_OPTION.PCM_TAP, 1);
    record_end = current_time + 3000;
}
if (mic_ui_button(_x + 640, 270, 180, 44, "Encode + decode")) run();
if (mic_ui_button(_x + 830, 270, 100, 44, "Play in") && sound_src != -1) { audio_stop_all(); audio_play_sound(sound_src, 1, false); }
if (mic_ui_button(_x + 940, 270, 110, 44, "Play out") && sound_dec != -1) { audio_stop_all(); audio_play_sound(sound_dec, 1, false); }

mic_ui_text(_x, 296, status, MIC_COL_TEXT);
if (!is_undefined(source) && !is_undefined(result) && !variable_struct_exists(result, "error"))
{
    // the middle 30 ms of each, so the waves can be compared by eye
    var _rate = rates[rate_i];
    var _len = round(_rate * 0.03) * channels;
    var _from = max(0, (array_length(source.samples) div 2) - _len div 2);
    mic_ui_wave(24, 344, (_w - 60) / 2, 280, mic_array_part(source.samples, _from, _len), MIC_COL_DIM, "in: " + (use_recording ? "my recording" : "tone 440 / 554 Hz") + " (30 ms)");
    mic_ui_wave(36 + (_w - 60) / 2, 344, (_w - 60) / 2, 280, mic_array_part(result.samples, _from, _len), MIC_COL_ACCENT, "out: after Opus" + ((similarity >= 0) ? "  similarity " + string_format(similarity, 1, 3) : "") + "  (the codec delays it a few ms)");
}
