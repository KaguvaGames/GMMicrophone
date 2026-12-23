/// GMMicrophone demo app: starts the voice engine, shows its state in the footer, runs the autotest.
/// Persistent: lives across every demo page.

window_set_caption("GMMicrophone demo");
global.mic_message = "";      // the last problem, shown in the footer
global.mic_start_result = -99; // what mic_start returned last
global.mic_device_choice = -1; // -1 = mic_device_pick()
global.mic_packets_per_s = 0;
global.mic_packets_seen = 0;   // packets taken this second (by a page or by the End Step)
global.mic_page_takes_packets = false; // a page sends / keeps my packets itself
global.mic_drop_buffer = buffer_create(4000, buffer_fixed, 1);
packets_time = current_time;

/// (Re)starts the engine on global.mic_device_choice. Returns mic_start's result
global.mic_demo_start = function()
{
    var _r = mic_start(global.mic_device_choice);
    global.mic_start_result = _r;
    global.mic_message = (_r < 0) ? "mic_start failed (" + string(_r) + "): " + mic_error() : ((_r == 1) ? mic_error() : "");
    show_debug_message("[GMMicrophone demo] mic_start(" + string(global.mic_device_choice) + ") = " + string(_r) + " " + mic_error());
    return _r;
};

// Android asks the player for the microphone: the engine starts listening only, and again with the microphone once
// the permission is granted (see Step)
android_granted = (os_type != os_android) || os_check_permission("android.permission.RECORD_AUDIO");
if (!android_granted) os_request_permission("android.permission.RECORD_AUDIO");
if (mic_demo_silent()) audio_master_gain(0); // phone test build: nothing aloud

// Unattended run (CI / test machines): GMMIC_AUTOTEST=1 runs every check (MicTestRunner), then visits every demo page,
// saves a screenshot of each to the save folder, writes autotest_log.txt there and quits.
autotest = MIC_DEMO_AUTOTEST || environment_get_variable("GMMIC_AUTOTEST") != "";
for (var _i = 1; _i <= parameter_count(); _i++) if (parameter_string(_i) == "-gmmic_autotest") autotest = true; // macOS: "open" passes no environment
autotest_rooms = [rm_mic_devices, rm_mic_capture, rm_mic_codec, rm_mic_voices, rm_mic_checks];
autotest_index = -1;
autotest_timer = 0;
autotest_runner = undefined;
autotest_start = current_time;
global.mic_autotest = autotest;

/// Appends a line to <save folder>/autotest_log.txt (show_debug_message does not reach -debugoutput everywhere)
global.mic_log = function(_line)
{
    show_debug_message("[GMMicrophone autotest] " + _line);
    if (!global.mic_autotest) return;
    var _f = file_text_open_append(game_save_id + "autotest_log.txt");
    file_text_write_string(_f, _line);
    file_text_writeln(_f);
    file_text_close(_f);
};

if (autotest)
{
    if (file_exists(game_save_id + "autotest_log.txt")) file_delete(game_save_id + "autotest_log.txt");
    global.mic_log("GMMicrophone autotest on " + string(os_type) + " version " + string(os_version) + ", " + mic_opus_version());
    autotest_runner = new MicTestRunner();
    autotest_runner.log_fn = global.mic_log;
    autotest_runner.run_codec();
}
else
{
    global.mic_demo_start();
}
