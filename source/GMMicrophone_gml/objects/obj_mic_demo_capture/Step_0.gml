// My packets: counted (a game sends each one with mic_packet_seq())
repeat (32)
{
    var _n = mic_packet_next(pkt, 0);
    if (_n <= 0) break;
    bytes_count += _n;
    global.mic_packets_seen++;
}
if (current_time - bytes_time >= 1000)
{
    bytes_s = bytes_count * 1000 / (current_time - bytes_time);
    bytes_count = 0;
    bytes_time = current_time;
}
// The PCM tap: 20 ms of processed microphone per call (s16, 48 kHz mono)
repeat (32)
{
    if (mic_pcm_next(pcm, 0) <= 0) break;
    buffer_seek(pcm, buffer_seek_start, 0);
    for (var _i = 0; _i < 960; _i++)
    {
        var _s = buffer_read(pcm, buffer_s16); // buffer_read, never peek, on what the extension wrote
        if ((_i mod 8) != 0) continue;
        scope[scope_pos] = _s;
        scope_pos = (scope_pos + 1) mod array_length(scope);
    }
}
array_delete(levels, 0, 1); array_push(levels, mic_level());
array_delete(voices, 0, 1); array_push(voices, mic_voice());
array_delete(sent, 0, 1); array_push(sent, mic_transmitting());
