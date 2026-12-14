// ##### extgen :: Auto-generated file do not edit!! #####

#pragma once
#include <cstdint>
#include <string_view>
#include <vector>
#include <array>
#include <optional>
#include "core/GMExtWire.h"

namespace gm_consts
{
}


namespace gm_enums
{
    enum class MIC_OPTION : std::int64_t
    {
        TRANSMIT = 0,
        NOISE_SUPPRESSION = 1,
        ECHO_CANCEL = 2,
        AUTO_GAIN = 3,
        MIC_GAIN = 4,
        OUTPUT_VOLUME = 5,
        VAD_THRESHOLD = 6,
        BITRATE = 7,
        MONITOR = 8,
        PCM_TAP = 9,
        JITTER_FRAMES = 10,
        PLATFORM_VOICE = 11,
        LISTEN_ONLY = 12
    };

}


namespace gm_structs
{

}

namespace gm::wire::codec
{
}

namespace gm::wire::details
{
}

std::int32_t mic_device_count();
std::string mic_device_name(std::int32_t index);
std::int32_t mic_device_default();
std::int32_t mic_device_pick();
std::int32_t mic_start(std::int32_t device);
bool mic_stop();
bool mic_listen_only();
std::int32_t mic_device_current();
std::int32_t mic_restarts();
bool mic_is_running();
std::string mic_error();
bool mic_set_option(std::int32_t option, double value);
double mic_get_option(std::int32_t option);
std::int32_t mic_packet_next(gm::wire::GMBuffer out, std::int32_t out_offset);
std::int32_t mic_packet_seq();
std::int32_t mic_pcm_next(gm::wire::GMBuffer out, std::int32_t out_offset);
double mic_level();
bool mic_voice();
bool mic_transmitting();
bool mic_peer_packet(std::string_view peer, std::int32_t seq, gm::wire::GMBuffer packet, std::int32_t packet_offset, std::int32_t packet_bytes);
bool mic_peer_remove(std::string_view peer);
double mic_peer_level(std::string_view peer);
bool mic_peer_set_volume(std::string_view peer, double volume);
std::int32_t mic_opus_encoder_create(std::int32_t sample_rate, std::int32_t channels, std::int32_t bitrate);
bool mic_opus_encoder_destroy(std::int32_t encoder);
std::int32_t mic_opus_encoder_set_bitrate(std::int32_t encoder, std::int32_t bitrate);
std::int32_t mic_opus_encode(std::int32_t encoder, gm::wire::GMBuffer pcm, std::int32_t pcm_offset, std::int32_t frame_samples, gm::wire::GMBuffer out, std::int32_t out_offset);
std::int32_t mic_opus_decoder_create(std::int32_t sample_rate, std::int32_t channels);
bool mic_opus_decoder_destroy(std::int32_t decoder);
std::int32_t mic_opus_decode(std::int32_t decoder, gm::wire::GMBuffer packet, std::int32_t packet_offset, std::int32_t packet_bytes, gm::wire::GMBuffer out, std::int32_t out_offset);
std::int32_t mic_opus_decode_lost(std::int32_t decoder, gm::wire::GMBuffer out, std::int32_t out_offset, std::int32_t frame_samples);
std::string mic_opus_error_text(std::int32_t code);
std::string mic_opus_version();
