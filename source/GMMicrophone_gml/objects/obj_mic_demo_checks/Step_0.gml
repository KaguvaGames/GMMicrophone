if (running && runner.step())
{
    running = false;
    global.mic_last_checks = runner;
    global.mic_demo_start(); // the checks leave the engine stopped
}
scroll = max(0, scroll + (mouse_wheel_down() - mouse_wheel_up()) * 3);
