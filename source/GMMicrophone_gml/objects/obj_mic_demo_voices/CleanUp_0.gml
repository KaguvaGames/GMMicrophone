global.mic_page_takes_packets = false;
for (var _i = 0; _i < array_length(bots); _i++)
{
    mic_peer_remove(bots[_i].name);
    mic_opus_encoder_destroy(bots[_i].enc);
}
mic_peer_remove("me");
mic_peer_remove("replay");
for (var _i = 0; _i < array_length(net); _i++) buffer_delete(net[_i].buf);
for (var _i = 0; _i < array_length(recording); _i++) buffer_delete(recording[_i].buf);
buffer_delete(pkt);
buffer_delete(frame);
