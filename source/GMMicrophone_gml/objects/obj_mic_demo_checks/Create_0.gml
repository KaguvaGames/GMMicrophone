/// Checks: every function and error case (the autotest's MicTestRunner). The engine is stopped and restarted by them.
runner = variable_global_exists("mic_last_checks") ? global.mic_last_checks : undefined;
running = false;
scroll = 0;
