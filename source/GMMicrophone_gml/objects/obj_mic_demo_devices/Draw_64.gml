mic_draw_header("Devices", "mic_device_count / name / default / pick list the microphones. Click one to start the engine on it.");
var _w = display_get_gui_width();
var _cur = mic_device_current();

mic_ui_panel(24, 80, 760, 560);
mic_ui_text(40, 92, string(count) + " capture device(s)", MIC_COL_TEXT);
var _y = 124;
for (var _i = 0; _i < count; _i++)
{
    var _tags = "";
    if (_i == def) _tags += "  [default]";
    if (_i == pick) _tags += "  [picked]";
    if (mic_is_running() && !mic_listen_only() && (_i == _cur || (_cur < 0 && _i == def))) _tags += "  [in use]";
    var _label = string(_i) + ": " + names[_i];
    if (string_length(_label) > 44) _label = string_copy(_label, 1, 42) + "..";
    if (mic_ui_button(40, _y, 720, 40, _label + _tags, global.mic_device_choice == _i))
    {
        global.mic_device_choice = _i;
        mic_set_option(MIC_OPTION.LISTEN_ONLY, 0);
        global.mic_demo_start();
    }
    _y += 48;
    if (_y > 560) break;
}
if (count == 0) mic_ui_text(40, _y, "No microphone: the engine can still play the others (listening only).", MIC_COL_WARN);

var _x = 820;
mic_ui_panel(_x - 16, 80, _w - _x - 8, 560);
if (mic_ui_button(_x, 96, 200, 40, "Start (picked)", global.mic_device_choice == -1)) { global.mic_device_choice = -1; global.mic_demo_start(); }
if (mic_ui_button(_x + 216, 96, 200, 40, "Stop")) { mic_stop(); global.mic_message = ""; }
var _lo = mic_get_option(MIC_OPTION.LISTEN_ONLY) >= 0.5;
if (mic_ui_button(_x, 148, 200, 40, "Listen only: " + (_lo ? "on" : "off"), _lo))
{
    mic_set_option(MIC_OPTION.LISTEN_ONLY, _lo ? 0 : 1); // read at mic_start
    global.mic_demo_start();
}
if (mic_ui_button(_x + 216, 148, 200, 40, "Refresh list")) refresh();

var _ty = 210;
mic_ui_text(_x, _ty, "mic_is_running: " + string(mic_is_running()), MIC_COL_TEXT); _ty += 24;
mic_ui_text(_x, _ty, "mic_listen_only: " + string(mic_listen_only()), MIC_COL_TEXT); _ty += 24;
mic_ui_text(_x, _ty, "mic_start returned: " + string(global.mic_start_result), MIC_COL_TEXT); _ty += 24;
mic_ui_text(_x, _ty, "mic_device_current: " + string(_cur) + ((_cur < 0) ? " (default / none)" : ""), MIC_COL_TEXT); _ty += 24;
mic_ui_text(_x, _ty, "mic_device_default: " + string(def) + "   mic_device_pick: " + string(pick), MIC_COL_TEXT); _ty += 24;
mic_ui_text(_x, _ty, "mic_restarts: " + string(mic_restarts()), MIC_COL_TEXT); _ty += 24;
draw_set_colour(MIC_COL_DIM);
draw_text_ext(_x, _ty + 8, "mic_error: " + mic_error(), 20, _w - _x - 24);
draw_text_ext(_x, _ty + 90, "Unplug a headset or change the system's default device while running: the engine reopens by itself (mic_restarts counts it) and keeps playing the voices.", 20, _w - _x - 24);
if (os_type == os_android) mic_ui_text(_x, 600, "RECORD_AUDIO granted: " + string(os_check_permission("android.permission.RECORD_AUDIO")), MIC_COL_TEXT);
