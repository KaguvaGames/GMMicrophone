// ##### extgen :: Auto-generated file do not edit!! #####

#include "GMMicrophoneInternal_native.h"
#include "GMMicrophoneInternal_exports.h"

using namespace gm_structs;
using namespace gm::wire::codec;

static std::queue<gm::wire::GMBuffer> __buffer_queue;

// Internal function used for queueing buffers to native code
GMEXPORT double __EXT_NATIVE__GMMicrophone_queue_buffer(char* __arg_buffer, double __arg_buffer_length)
{
    gm::wire::GMBuffer __buff{__arg_buffer, static_cast<uint64_t>(__arg_buffer_length)};
    __buffer_queue.push(__buff);

    return 1.0;
}

GMEXPORT double __EXT_NATIVE__mic_device_count()
{
    auto&& __result = mic_device_count();
    return static_cast<double>(__result);
}

GMEXPORT char* __EXT_NATIVE__mic_device_name(double index)
{
    static std::string __result;
    __result = mic_device_name(static_cast<std::int32_t>(index));
    return (char*)__result.c_str();
}

GMEXPORT double __EXT_NATIVE__mic_device_default()
{
    auto&& __result = mic_device_default();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mic_device_pick()
{
    auto&& __result = mic_device_pick();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mic_start(double device)
{
    auto&& __result = mic_start(static_cast<std::int32_t>(device));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mic_stop()
{
    auto&& __result = mic_stop();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mic_listen_only()
{
    auto&& __result = mic_listen_only();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mic_device_current()
{
    auto&& __result = mic_device_current();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mic_restarts()
{
    auto&& __result = mic_restarts();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mic_is_running()
{
    auto&& __result = mic_is_running();
    return static_cast<double>(__result);
}

GMEXPORT char* __EXT_NATIVE__mic_error()
{
    static std::string __result;
    __result = mic_error();
    return (char*)__result.c_str();
}

GMEXPORT double __EXT_NATIVE__mic_set_option(double option, double value)
{
    auto&& __result = mic_set_option(static_cast<std::int32_t>(option), static_cast<double>(value));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mic_get_option(double option)
{
    auto&& __result = mic_get_option(static_cast<std::int32_t>(option));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mic_packet_next(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: out, type: Buffer
    gm::wire::GMBuffer out = __buffer_queue.front();
    __buffer_queue.pop();

    // field: out_offset, type: Int32
    std::int32_t out_offset = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = mic_packet_next(out, out_offset);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mic_packet_seq()
{
    auto&& __result = mic_packet_seq();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mic_pcm_next(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: out, type: Buffer
    gm::wire::GMBuffer out = __buffer_queue.front();
    __buffer_queue.pop();

    // field: out_offset, type: Int32
    std::int32_t out_offset = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = mic_pcm_next(out, out_offset);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mic_level()
{
    auto&& __result = mic_level();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mic_voice()
{
    auto&& __result = mic_voice();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mic_transmitting()
{
    auto&& __result = mic_transmitting();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mic_peer_packet(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: peer, type: String
    std::string_view peer = gm::wire::codec::readValue<std::string_view>(__br);

    // field: seq, type: Int32
    std::int32_t seq = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: packet, type: Buffer
    gm::wire::GMBuffer packet = __buffer_queue.front();
    __buffer_queue.pop();

    // field: packet_offset, type: Int32
    std::int32_t packet_offset = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: packet_bytes, type: Int32
    std::int32_t packet_bytes = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = mic_peer_packet(peer, seq, packet, packet_offset, packet_bytes);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mic_peer_remove(char* peer)
{
    auto&& __result = mic_peer_remove(peer);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mic_peer_level(char* peer)
{
    auto&& __result = mic_peer_level(peer);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mic_peer_set_volume(char* peer, double volume)
{
    auto&& __result = mic_peer_set_volume(peer, static_cast<double>(volume));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mic_opus_encoder_create(double sample_rate, double channels, double bitrate)
{
    auto&& __result = mic_opus_encoder_create(static_cast<std::int32_t>(sample_rate), static_cast<std::int32_t>(channels), static_cast<std::int32_t>(bitrate));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mic_opus_encoder_destroy(double encoder)
{
    auto&& __result = mic_opus_encoder_destroy(static_cast<std::int32_t>(encoder));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mic_opus_encoder_set_bitrate(double encoder, double bitrate)
{
    auto&& __result = mic_opus_encoder_set_bitrate(static_cast<std::int32_t>(encoder), static_cast<std::int32_t>(bitrate));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mic_opus_encode(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: encoder, type: Int32
    std::int32_t encoder = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: pcm, type: Buffer
    gm::wire::GMBuffer pcm = __buffer_queue.front();
    __buffer_queue.pop();

    // field: pcm_offset, type: Int32
    std::int32_t pcm_offset = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: frame_samples, type: Int32
    std::int32_t frame_samples = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: out, type: Buffer
    gm::wire::GMBuffer out = __buffer_queue.front();
    __buffer_queue.pop();

    // field: out_offset, type: Int32
    std::int32_t out_offset = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = mic_opus_encode(encoder, pcm, pcm_offset, frame_samples, out, out_offset);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mic_opus_decoder_create(double sample_rate, double channels)
{
    auto&& __result = mic_opus_decoder_create(static_cast<std::int32_t>(sample_rate), static_cast<std::int32_t>(channels));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mic_opus_decoder_destroy(double decoder)
{
    auto&& __result = mic_opus_decoder_destroy(static_cast<std::int32_t>(decoder));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mic_opus_decode(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: decoder, type: Int32
    std::int32_t decoder = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: packet, type: Buffer
    gm::wire::GMBuffer packet = __buffer_queue.front();
    __buffer_queue.pop();

    // field: packet_offset, type: Int32
    std::int32_t packet_offset = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: packet_bytes, type: Int32
    std::int32_t packet_bytes = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: out, type: Buffer
    gm::wire::GMBuffer out = __buffer_queue.front();
    __buffer_queue.pop();

    // field: out_offset, type: Int32
    std::int32_t out_offset = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = mic_opus_decode(decoder, packet, packet_offset, packet_bytes, out, out_offset);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mic_opus_decode_lost(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: decoder, type: Int32
    std::int32_t decoder = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: out, type: Buffer
    gm::wire::GMBuffer out = __buffer_queue.front();
    __buffer_queue.pop();

    // field: out_offset, type: Int32
    std::int32_t out_offset = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: frame_samples, type: Int32
    std::int32_t frame_samples = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = mic_opus_decode_lost(decoder, out, out_offset, frame_samples);
    return static_cast<double>(__result);
}

GMEXPORT char* __EXT_NATIVE__mic_opus_error_text(double code)
{
    static std::string __result;
    __result = mic_opus_error_text(static_cast<std::int32_t>(code));
    return (char*)__result.c_str();
}

GMEXPORT char* __EXT_NATIVE__mic_opus_version()
{
    static std::string __result;
    __result = mic_opus_version();
    return (char*)__result.c_str();
}

