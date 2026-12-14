#include "GMMicrophone_native.h"

using namespace gm::wire;
using namespace gm_structs;
using namespace gm_enums;

#include <opus.h>

#include <cstdint>
#include <cstring>
#include <iostream>
#include <mutex>
#include <string>
#include <unordered_map>

// GMMicrophone, codec layer (mic_opus_*): the Opus codec (libopus, vendored in ../vendor/opus-1.4) on GameMaker buffers,
// for whoever records / plays by other means (GameMaker's own audio_start_recording, voice messages, replays). The voice
// engine (mic_*) is in GMMicrophone_engine.cpp. Signed 16-bit PCM in and out.
// Encoders / decoders live in tables behind integer handles (> 0). Every offset and size is checked against the real
// GameMaker buffer before libopus touches it: a bad call returns OPUS_BAD_ARG, never writes outside the buffer.

namespace
{
    struct Encoder
    {
        OpusEncoder *enc = nullptr;
        int channels = 1;
    };
    struct Decoder
    {
        OpusDecoder *dec = nullptr;
        int channels = 1;
        int sample_rate = 16000;
    };

    std::mutex g_mutex;
    std::unordered_map<std::int32_t, Encoder> g_encoders;
    std::unordered_map<std::int32_t, Decoder> g_decoders;
    std::int32_t g_next_handle = 1;

    constexpr int k_max_packet_bytes = 4000; // libopus' own recommended maximum packet size

    bool valid_rate(std::int32_t rate)
    {
        return rate == 8000 || rate == 12000 || rate == 16000 || rate == 24000 || rate == 48000;
    }

    // [offset, offset + bytes) inside the buffer
    bool fits(const GMBuffer &buffer, std::int64_t offset, std::int64_t bytes)
    {
        return buffer.data() != nullptr && offset >= 0 && bytes >= 0 && (std::uint64_t)(offset + bytes) <= buffer.length();
    }

    std::int32_t new_handle()
    {
        std::int32_t h = g_next_handle++;
        if (g_next_handle <= 0) // wrapped after 2^31 creations
            g_next_handle = 1;
        return h;
    }
}

std::int32_t mic_opus_encoder_create(std::int32_t sample_rate, std::int32_t channels, std::int32_t bitrate)
{
    if (!valid_rate(sample_rate) || (channels != 1 && channels != 2))
        return OPUS_BAD_ARG;

    int err = OPUS_OK;
    OpusEncoder *enc = opus_encoder_create(sample_rate, channels, OPUS_APPLICATION_VOIP, &err);
    if (err != OPUS_OK || enc == nullptr)
        return err != OPUS_OK ? err : OPUS_ALLOC_FAIL;

    if (bitrate > 0)
        opus_encoder_ctl(enc, OPUS_SET_BITRATE(bitrate));
    opus_encoder_ctl(enc, OPUS_SET_SIGNAL(OPUS_SIGNAL_VOICE));
    opus_encoder_ctl(enc, OPUS_SET_INBAND_FEC(1));        // lets the next packet rebuild a lost one
    opus_encoder_ctl(enc, OPUS_SET_PACKET_LOSS_PERC(10)); // expected loss on game networks (unreliable sends)

    std::lock_guard<std::mutex> lock(g_mutex);
    std::int32_t h = new_handle();
    g_encoders[h] = {enc, channels};
    return h;
}

bool mic_opus_encoder_destroy(std::int32_t encoder)
{
    std::lock_guard<std::mutex> lock(g_mutex);
    auto it = g_encoders.find(encoder);
    if (it == g_encoders.end())
        return false;
    opus_encoder_destroy(it->second.enc);
    g_encoders.erase(it);
    return true;
}

std::int32_t mic_opus_encoder_set_bitrate(std::int32_t encoder, std::int32_t bitrate)
{
    std::lock_guard<std::mutex> lock(g_mutex);
    auto it = g_encoders.find(encoder);
    if (it == g_encoders.end() || bitrate <= 0)
        return OPUS_BAD_ARG;
    return opus_encoder_ctl(it->second.enc, OPUS_SET_BITRATE(bitrate));
}

std::int32_t mic_opus_encode(std::int32_t encoder, GMBuffer pcm, std::int32_t pcm_offset, std::int32_t frame_samples,
                           GMBuffer out, std::int32_t out_offset)
{
    std::lock_guard<std::mutex> lock(g_mutex);
    auto it = g_encoders.find(encoder);
    if (it == g_encoders.end() || frame_samples <= 0)
        return OPUS_BAD_ARG;

    const std::int64_t pcm_bytes = (std::int64_t)frame_samples * it->second.channels * (std::int64_t)sizeof(opus_int16);
    if (!fits(pcm, pcm_offset, pcm_bytes) || !fits(out, out_offset, 1))
        return OPUS_BAD_ARG;

    // PCM straight from the GameMaker buffer (it may be unaligned: copy when needed)
    const unsigned char *src = static_cast<const unsigned char *>(pcm.data()) + pcm_offset;
    opus_int16 frame[5760 * 2]; // the largest frame: 120 ms at 48 kHz, stereo
    if (pcm_bytes > (std::int64_t)sizeof(frame))
        return OPUS_BAD_ARG;
    std::memcpy(frame, src, (size_t)pcm_bytes);

    std::int64_t room = (std::int64_t)out.length() - out_offset;
    int max_bytes = (int)(room < k_max_packet_bytes ? room : k_max_packet_bytes);
    unsigned char *dst = static_cast<unsigned char *>(out.data()) + out_offset;
    return opus_encode(it->second.enc, frame, frame_samples, dst, max_bytes);
}

std::int32_t mic_opus_decoder_create(std::int32_t sample_rate, std::int32_t channels)
{
    if (!valid_rate(sample_rate) || (channels != 1 && channels != 2))
        return OPUS_BAD_ARG;

    int err = OPUS_OK;
    OpusDecoder *dec = opus_decoder_create(sample_rate, channels, &err);
    if (err != OPUS_OK || dec == nullptr)
        return err != OPUS_OK ? err : OPUS_ALLOC_FAIL;

    std::lock_guard<std::mutex> lock(g_mutex);
    std::int32_t h = new_handle();
    g_decoders[h] = {dec, channels, sample_rate};
    return h;
}

bool mic_opus_decoder_destroy(std::int32_t decoder)
{
    std::lock_guard<std::mutex> lock(g_mutex);
    auto it = g_decoders.find(decoder);
    if (it == g_decoders.end())
        return false;
    opus_decoder_destroy(it->second.dec);
    g_decoders.erase(it);
    return true;
}

namespace
{
    // Decodes into out at out_offset: data == nullptr = a lost packet (concealment of frame_samples samples)
    std::int32_t decode_into(Decoder &d, const unsigned char *data, std::int32_t bytes, GMBuffer &out,
                             std::int32_t out_offset, std::int32_t frame_samples)
    {
        if (!fits(out, out_offset, 0))
            return OPUS_BAD_ARG;
        const std::int64_t frame_bytes = (std::int64_t)d.channels * (std::int64_t)sizeof(opus_int16);
        std::int64_t room_samples = ((std::int64_t)out.length() - out_offset) / frame_bytes;
        const int max_samples = d.sample_rate * 120 / 1000; // 120 ms: the longest Opus packet
        if (room_samples > max_samples)
            room_samples = max_samples;
        if (data == nullptr && frame_samples > room_samples)
            return OPUS_BUFFER_TOO_SMALL;

        opus_int16 pcm[5760 * 2];
        int n = opus_decode(d.dec, data, bytes, pcm, data ? (int)room_samples : frame_samples, 0);
        if (n < 0)
            return n;
        std::memcpy(static_cast<unsigned char *>(out.data()) + out_offset, pcm, (size_t)(n * frame_bytes));
        return n;
    }
}

std::int32_t mic_opus_decode(std::int32_t decoder, GMBuffer packet, std::int32_t packet_offset, std::int32_t packet_bytes,
                           GMBuffer out, std::int32_t out_offset)
{
    std::lock_guard<std::mutex> lock(g_mutex);
    auto it = g_decoders.find(decoder);
    if (it == g_decoders.end() || packet_bytes <= 0 || !fits(packet, packet_offset, packet_bytes))
        return OPUS_BAD_ARG;
    const unsigned char *data = static_cast<const unsigned char *>(packet.data()) + packet_offset;
    return decode_into(it->second, data, packet_bytes, out, out_offset, 0);
}

std::int32_t mic_opus_decode_lost(std::int32_t decoder, GMBuffer out, std::int32_t out_offset, std::int32_t frame_samples)
{
    std::lock_guard<std::mutex> lock(g_mutex);
    auto it = g_decoders.find(decoder);
    if (it == g_decoders.end() || frame_samples <= 0)
        return OPUS_BAD_ARG;
    return decode_into(it->second, nullptr, 0, out, out_offset, frame_samples);
}

std::string mic_opus_error_text(std::int32_t code)
{
    return opus_strerror(code);
}

std::string mic_opus_version()
{
    return opus_get_version_string();
}
