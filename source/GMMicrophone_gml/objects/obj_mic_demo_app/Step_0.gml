if (keyboard_check_pressed(vk_escape) && !autotest)
{
    if (room != rm_mic_menu) room_goto(rm_mic_menu);
    else game_end();
}

// Android: the permission came: start again with the microphone
if (!android_granted && os_check_permission("android.permission.RECORD_AUDIO"))
{
    android_granted = true;
    if (!autotest) global.mic_demo_start();
}

// Unattended run: the checks first (engine stopped and started by them), then one screenshot per page
if (autotest)
{
    if (!is_undefined(autotest_runner))
    {
        if (autotest_runner.step())
        {
            global.mic_log("checks: " + autotest_runner.summary());
            global.mic_autotest_summary = autotest_runner.summary();
            global.mic_autotest_failed = autotest_runner.failed;
            global.mic_last_checks = autotest_runner;
            autotest_runner = undefined;
            global.mic_demo_start();
            autotest_timer = 30;
        }
    }
    else if (--autotest_timer <= 0)
    {
        if (autotest_index >= 0)
        {
            var _name = room_get_name(room);
            if (!mic_demo_silent()) screen_save(game_save_id + "autotest_" + _name + ".png");
            global.mic_log("page " + _name + ": running=" + string(mic_is_running()) + " listen_only=" + string(mic_listen_only()) + " level=" + string_format(mic_level(), 1, 3) + " message='" + global.mic_message + "'");
        }
        autotest_index++;
        if (autotest_index < array_length(autotest_rooms))
        {
            room_goto(autotest_rooms[autotest_index]);
            autotest_timer = 120;
        }
        else
        {
            // Again at the end: a busy phone's log keeps only the last few seconds
            var _res = global.mic_last_checks.results;
            for (var _i = 0; _i < array_length(_res); _i++)
            {
                var _c = _res[_i];
                if (_c.status != "PASS" || string_pos("expected", _c.name) > 0 || string_pos("my packets", _c.name) > 0 || string_pos("raw", _c.name) > 0)
                    global.mic_log("again: " + _c.status + "  " + _c.name + "  (" + string(_c.detail) + ")");
            }
            global.mic_log("done failed=" + string(global.mic_autotest_failed) + " " + global.mic_autotest_summary + " in " + string((current_time - autotest_start) div 1000) + " s");
            game_end();
            autotest_timer = infinity; // iOS: game_end() does not close the game; write this once
        }
    }
}
