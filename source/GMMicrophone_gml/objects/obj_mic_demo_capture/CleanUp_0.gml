mic_set_option(MIC_OPTION.PCM_TAP, 0);
global.mic_page_takes_packets = false;
buffer_delete(pkt);
buffer_delete(pcm);
