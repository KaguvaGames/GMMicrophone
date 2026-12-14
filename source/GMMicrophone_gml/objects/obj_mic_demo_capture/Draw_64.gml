mic_draw_header("Capture & levels", "Talk: the level is after echo cancellation, noise suppression and auto gain. Toggle each one and listen with 'Hear myself'.");
var _w = display_get_gui_width();

// Meters and lights
mic_ui_panel(24, 80, 600, 200);
mic_ui_meter(40, 92, 560, "mic_level", mic_level(), MIC_COL_ACCENT);
mic_ui_light(40, 150, "mic_voice (voice detected)", mic_voice());
mic_ui_light(40, 180, "mic_transmitting (packets made)", mic_transmitting(), MIC_COL_WARN);
mic_ui_text(40, 214, "sent: " + string(round(global.mic_packets_per_s)) + " packets/s, " + string_format(bytes_s * 8 / 1000, 1, 1) + " kbit/s (last seq " + string(mic_packet_seq()) + ")", MIC_COL_TEXT);
if (!mic_is_running() || mic_listen_only()) mic_ui_text(40, 244, "No microphone in use: " + mic_error(), MIC_COL_WARN);

// Level history: bar = level, green = voice detected, orange line = sending
mic_ui_panel(24, 296, 600, 130);
mic_ui_text(32, 300, "last 5 s", MIC_COL_DIM);
var _n = array_length(levels);
for (var _i = 0; _i < _n; _i++)
{
    var _x = 30 + _i * 590 / _n;
    draw_set_colour(voices[_i] ? MIC_COL_ACCENT : MIC_COL_DIM);
    draw_line(_x, 420, _x, 420 - clamp(levels[_i], 0, 1) * 100);
    if (sent[_i]) { draw_set_colour(MIC_COL_WARN); draw_point(_x, 423); }
}
// VAD threshold
var _vt = mic_get_option(MIC_OPTION.VAD_THRESHOLD);

// Scope (PCM tap)
var _ordered = array_create(array_length(scope), 0);
for (var _i = 0; _i < array_length(scope); _i++) _ordered[_i] = scope[(scope_pos + _i) mod array_length(scope)];
mic_ui_wave(24, 440, 600, 190, _ordered, MIC_COL_ACCENT, "mic_pcm_next (PCM_TAP): processed microphone");

// Options
var _x = 660;
mic_ui_panel(_x - 12, 80, _w - _x - 12, 560);
var _t = mic_get_option(MIC_OPTION.TRANSMIT);
mic_ui_text(_x, 90, "TRANSMIT", MIC_COL_DIM);
if (mic_ui_button(_x, 112, 160, 32, "0: muted", _t == 0)) mic_set_option(MIC_OPTION.TRANSMIT, 0);
if (mic_ui_button(_x + 170, 112, 160, 32, "1: always", _t == 1)) mic_set_option(MIC_OPTION.TRANSMIT, 1);
if (mic_ui_button(_x + 340, 112, 200, 32, "2: when I talk", _t == 2)) mic_set_option(MIC_OPTION.TRANSMIT, 2);
mic_ui_option_toggle(_x, 160, 265, "Noise suppression", MIC_OPTION.NOISE_SUPPRESSION);
mic_ui_option_toggle(_x + 275, 160, 265, "Echo cancellation", MIC_OPTION.ECHO_CANCEL);
mic_ui_option_toggle(_x, 200, 265, "Auto gain", MIC_OPTION.AUTO_GAIN);
mic_ui_option_toggle(_x + 275, 200, 265, "Hear myself (MONITOR)", MIC_OPTION.MONITOR);
mic_ui_option_slider(_x, 250, 540, "MIC_GAIN", MIC_OPTION.MIC_GAIN, 0, 4, 2);
mic_ui_option_slider(_x, 300, 540, "VAD_THRESHOLD (for TRANSMIT 2)", MIC_OPTION.VAD_THRESHOLD, 0, 1, 2);
var _br = mic_get_option(MIC_OPTION.BITRATE);
var _nbr = round(mic_ui_slider(_x, 350, 540, "BITRATE (bit/s)", _br, 6000, 64000, 0) / 1000) * 1000;
if (_nbr != _br) mic_set_option(MIC_OPTION.BITRATE, _nbr);
var _pv = mic_get_option(MIC_OPTION.PLATFORM_VOICE) >= 0.5;
if (mic_ui_button(_x, 410, 540, 32, "PLATFORM_VOICE (Android): " + (_pv ? "on" : "off") + " (restarts)", _pv))
{
    mic_set_option(MIC_OPTION.PLATFORM_VOICE, _pv ? 0 : 1);
    global.mic_demo_start();
}
draw_set_colour(MIC_COL_DIM);
draw_text_ext(_x, 460, "The engine runs on its own threads: 48000 Hz mono, 20 ms per packet. Options apply at once, except PLATFORM_VOICE and LISTEN_ONLY (read by mic_start). With TRANSMIT 2 a packet is made only while mic_voice() is above VAD_THRESHOLD (now " + string_format(_vt, 1, 2) + ").", 20, _w - _x - 36);
