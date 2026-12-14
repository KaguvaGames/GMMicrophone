/// Capture & levels: my processed voice. The packets are taken here (a game would send them), the PCM tap feeds the scope
mic_set_option(MIC_OPTION.PCM_TAP, 1);
global.mic_page_takes_packets = true;
pkt = buffer_create(4000, buffer_fixed, 1);
pcm = buffer_create(1920, buffer_fixed, 1);
scope = array_create(1200, 0);  // the last ~0.2 s of processed microphone (every 8th sample)
scope_pos = 0;
levels = array_create(300, 0); // mic_level, one per step (~5 s)
voices = array_create(300, false);
sent = array_create(300, false);
bytes_s = 0;
bytes_count = 0;
bytes_time = current_time;
