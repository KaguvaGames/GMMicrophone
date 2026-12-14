// My packets: kept while recording, sent round the fake network when "Me" is on
repeat (32)
{
    var _n = mic_packet_next(pkt, 0);
    if (_n <= 0) break;
    global.mic_packets_seen++;
    var _seq = mic_packet_seq(); // sent with the packet
    if (loopback) net_send("me", _seq, pkt, _n);
    if (record_end > current_time)
    {
        var _b = buffer_create(_n, buffer_fixed, 1);
        buffer_seek(pkt, buffer_seek_start, 0);
        repeat (_n) buffer_write(_b, buffer_u8, buffer_read(pkt, buffer_u8));
        array_push(recording, { buf: _b, size: _n, seq: _seq });
    }
}

// Recording over: play it back as the voice "replay", 20 ms of packets at a time (as if they arrived)
if (record_end > 0 && current_time >= record_end && replay_i < 0)
{
    record_end = 0;
    if (array_length(recording) > 0) { replay_i = 0; replay_start = current_time; }
}
if (replay_i >= 0)
{
    var _due = min(array_length(recording), (current_time - replay_start) div 20 + 1);
    while (replay_i < _due)
    {
        var _p = recording[replay_i];
        mic_peer_packet("replay", _p.seq, _p.buf, 0, _p.size);
        replay_i++;
    }
    if (replay_i >= array_length(recording)) replay_i = -1;
}

// Bots: one packet per 20 ms each, into the fake network
for (var _i = 0; _i < array_length(bots); _i++)
{
    var _bot = bots[_i];
    var _due = (current_time - bots_start) div 20;
    if (!_bot.on) { _bot.sent_frames = _due; continue; }
    repeat (min(10, _due - _bot.sent_frames))
    {
        var _n = bot_frame(_bot);
        if (_n > 0) net_send(_bot.name, _bot.seq, pkt, _n);
        _bot.seq = (_bot.seq + 1) mod 65536;
    }
    _bot.sent_frames = _due;
}

// The fake network delivers what is due (late packets come out of order)
for (var _i = array_length(net) - 1; _i >= 0; _i--)
{
    var _p = net[_i];
    if (_p.due > current_time) continue;
    mic_peer_packet(_p.peer, _p.seq, _p.buf, 0, _p.size);
    buffer_delete(_p.buf);
    array_delete(net, _i, 1);
}
