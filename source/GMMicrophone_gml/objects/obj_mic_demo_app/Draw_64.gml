// Footer: the engine's state and the last problem
var _w = display_get_gui_width(), _h = display_get_gui_height();
draw_set_colour(c_black);
draw_set_alpha(0.6);
draw_rectangle(0, _h - 30, _w, _h, false);
draw_set_alpha(1);
var _dev = mic_device_current();
var _state = !mic_is_running() ? "stopped" : (mic_listen_only() ? "listening only" : "running");
mic_ui_text(12, _h - 25, "engine: " + _state + "  |  mic: " + ((_dev >= 0) ? mic_device_name(_dev) : "default / none") + "  |  restarts " + string(mic_restarts()) + "  |  packets " + string(round(global.mic_packets_per_s)) + "/s", MIC_COL_DIM);
if (global.mic_message != "") mic_ui_text(_w - 12, _h - 25, global.mic_message, MIC_COL_WARN, fa_right);
if (autotest) mic_ui_text(_w - 12, 60, "AUTOTEST", MIC_COL_WARN, fa_right);
