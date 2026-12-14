/// Voices: the playback side. Packets go through a fake network (loss, jitter: late and out of order) into
/// mic_peer_packet, as a game's would. Bots sing short melodies; "Me" sends my own packets round the same network;
/// "Record 5 s" keeps my packets and plays them back as a voice: exactly what the others hear.
global.mic_page_takes_packets = true;
pkt = buffer_create(4000, buffer_fixed, 1);
frame = buffer_create(1920, buffer_fixed, 1);
net = [];          // packets in flight: { due, peer, seq, buf, size }
net_loss = 0;      // 0..1
net_jitter = 40;   // ms of random extra delay (packets arrive out of order)
loopback = false;  // my packets -> peer "me"

bots = [];
var _melodies = [[262, 330, 392, 523], [196, 247, 294, 247], [440, 392, 349, 330, 294]];
for (var _i = 0; _i < 3; _i++)
{
    array_push(bots, {
        name: "bot" + string(_i + 1), on: global.mic_autotest, volume: 1, notes: _melodies[_i],
        enc: mic_opus_encoder_create(48000, 1, 24000), seq: irandom(65535), phase: 0, t: 0, sent_frames: 0,
    });
}
bots_start = current_time;

recording = [];    // [{buf, size, seq}] my packets while recording
record_end = 0;
replay_i = -1;
replay_start = 0;

/// A packet into the fake network (copied: the source buffer is reused)
net_send = function(_peer, _seq, _src, _size)
{
    if (random(1) < net_loss) return;
    var _b = buffer_create(_size, buffer_fixed, 1);
    buffer_seek(_src, buffer_seek_start, 0);
    repeat (_size) buffer_write(_b, buffer_u8, buffer_read(_src, buffer_u8)); // byte by byte: the extension wrote _src
    array_push(net, { due: current_time + 30 + random(net_jitter), peer: _peer, seq: _seq, buf: _b, size: _size });
};

/// The next 20 ms of a bot's melody, encoded
bot_frame = function(_bot)
{
    buffer_seek(frame, buffer_seek_start, 0);
    var _note_len = 0.25 * 48000;
    for (var _i = 0; _i < 960; _i++)
    {
        var _k = (_bot.t div _note_len) mod array_length(_bot.notes);
        var _in = (_bot.t mod _note_len) / _note_len;           // 0..1 inside the note
        var _env = min(1, _in * 20) * (1 - _in);               // short attack, long fade
        _bot.phase += 2 * pi * _bot.notes[_k] / 48000;
        buffer_write(frame, buffer_s16, round(7000 * _env * sin(_bot.phase)));
        _bot.t++;
    }
    if (_bot.phase > 2 * pi * 1000) _bot.phase -= 2 * pi * 1000;
    return mic_opus_encode(_bot.enc, frame, 0, 960, pkt, 0);
};
