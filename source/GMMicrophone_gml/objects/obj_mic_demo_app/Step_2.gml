// End Step: the packets no page took are dropped here (a game would send them); counted for the footer
if (!global.mic_page_takes_packets && is_undefined(autotest_runner))
{
    repeat (32)
    {
        if (mic_packet_next(global.mic_drop_buffer, 0) <= 0) break;
        global.mic_packets_seen++;
    }
}
if (current_time - packets_time >= 1000)
{
    global.mic_packets_per_s = global.mic_packets_seen * 1000 / (current_time - packets_time);
    global.mic_packets_seen = 0;
    packets_time = current_time;
}
