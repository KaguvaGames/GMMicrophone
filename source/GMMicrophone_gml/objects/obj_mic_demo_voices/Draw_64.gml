mic_draw_header("Voices (playback)", "Every voice is mixed by the engine. Losses are concealed, late packets reordered by the jitter buffer.");
var _w = display_get_gui_width();

// Voices
mic_ui_panel(24, 80, 700, 380);
var _y = 92;
for (var _i = 0; _i < array_length(bots); _i++)
{
    var _bot = bots[_i];
    if (mic_ui_button(40, _y, 120, 36, _bot.name + (_bot.on ? ": on" : ": off"), _bot.on)) _bot.on = !_bot.on;
    var _v = mic_ui_slider(180, _y - 6, 220, "volume", _bot.volume, 0, 2, 2);
    if (_v != _bot.volume) { _bot.volume = _v; mic_peer_set_volume(_bot.name, _v); }
    mic_ui_meter(430, _y - 6, 270, "mic_peer_level", mic_peer_level(_bot.name), MIC_COL_ACCENT, 0.02);
    _y += 64;
}
var _can_rec = mic_is_running() && !mic_listen_only();
if (mic_ui_button(40, _y, 120, 36, "Me: " + (loopback ? "on" : "off"), loopback) && _can_rec) loopback = !loopback;
mic_ui_meter(430, _y - 6, 270, "mic_peer_level(\"me\")", mic_peer_level("me"), MIC_COL_WARN, 0.02);
mic_ui_text(180, _y + 8, "my voice via the network", MIC_COL_DIM);
_y += 64;
var _rec_label = (record_end > current_time) ? "Recording... " + string(ceil((record_end - current_time) / 1000)) : ((replay_i >= 0) ? "Playing back..." : "Record 5 s");
if (mic_ui_button(40, _y, 200, 36, _rec_label) && _can_rec && record_end == 0 && replay_i < 0)
{
    for (var _i = 0; _i < array_length(recording); _i++) buffer_delete(recording[_i].buf);
    recording = [];
    record_end = current_time + 5000;
}
mic_ui_meter(430, _y - 6, 270, "mic_peer_level(\"replay\")", mic_peer_level("replay"), MIC_COL_WARN, 0.02);
if (!_can_rec) mic_ui_text(40, _y + 50, "No microphone in use: bots only. " + mic_error(), MIC_COL_WARN);

// Network and playback options
var _x = 760;
mic_ui_panel(_x - 16, 80, _w - _x - 8, 380);
net_loss = mic_ui_slider(_x, 96, 440, "Network: packets lost", net_loss, 0, 0.5, 2);
net_jitter = mic_ui_slider(_x, 150, 440, "Network: jitter (ms)", net_jitter, 0, 200, 0);
var _jf = mic_get_option(MIC_OPTION.JITTER_FRAMES);
var _njf = round(mic_ui_slider(_x, 204, 440, "JITTER_FRAMES (20 ms each)", _jf, 1, 15, 0));
if (_njf != _jf) mic_set_option(MIC_OPTION.JITTER_FRAMES, _njf);
mic_ui_option_slider(_x, 258, 440, "OUTPUT_VOLUME (every voice)", MIC_OPTION.OUTPUT_VOLUME, 0, 2, 2);
mic_ui_option_toggle(_x, 318, 440, "Echo cancellation (no headphones)", MIC_OPTION.ECHO_CANCEL);
mic_ui_text(_x, 368, "in flight: " + string(array_length(net)) + " packets", MIC_COL_DIM);
draw_set_colour(MIC_COL_DIM);
draw_text_ext(_x, 396, "Jitter above JITTER_FRAMES x 20 ms makes packets arrive after their turn: they are dropped and concealed.", 20, _w - _x - 24);

draw_set_colour(MIC_COL_DIM);
draw_text_ext(40, 480, "A game sends mic_packet_next's packet with mic_packet_seq() over its network (unreliable), and gives each one it receives to mic_peer_packet(peer, seq, buffer, offset, size). The engine keeps one jitter buffer and Opus decoder per peer, conceals the losses and mixes every voice. mic_peer_remove when a player leaves.", 22, _w - 80);
