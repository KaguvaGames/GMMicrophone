// ##### extgen :: Auto-generated file do not edit!! #####

// #####################################################################
// # Macros
// #####################################################################

// #####################################################################
// # Enums
// #####################################################################

enum MIC_OPTION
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
}

// #####################################################################
// # Constructors
// #####################################################################

// #####################################################################
// # Codecs
// #####################################################################

// #####################################################################
// # Functions
// #####################################################################

// Skipping function mic_device_count (no wrapper is required)


// Skipping function mic_device_name (no wrapper is required)


// Skipping function mic_device_default (no wrapper is required)


// Skipping function mic_device_pick (no wrapper is required)


// Skipping function mic_start (no wrapper is required)


// Skipping function mic_stop (no wrapper is required)


// Skipping function mic_listen_only (no wrapper is required)


// Skipping function mic_device_current (no wrapper is required)


// Skipping function mic_restarts (no wrapper is required)


// Skipping function mic_is_running (no wrapper is required)


// Skipping function mic_error (no wrapper is required)


// Skipping function mic_set_option (no wrapper is required)


// Skipping function mic_get_option (no wrapper is required)


/**
 * @param {Id.Buffer} _out
 * @param {Real} _out_offset
 * @returns {Real}
 */
function mic_packet_next(_out, _out_offset)
{
    var __available__ = __GMMicrophone_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _out, type: Buffer
    if (!buffer_exists(_out)) show_error($"{_GMFUNCTION_} :: _out expected Id.Buffer", true);
    __GMMicrophone_queue_buffer(buffer_get_address(_out), buffer_get_size(_out));

    // param: _out_offset, type: Int32
    if (!is_numeric(_out_offset)) show_error($"{_GMFUNCTION_} :: _out_offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _out_offset);

    var __return_value__ = __mic_packet_next(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function mic_packet_seq (no wrapper is required)


/**
 * @param {Id.Buffer} _out
 * @param {Real} _out_offset
 * @returns {Real}
 */
function mic_pcm_next(_out, _out_offset)
{
    var __available__ = __GMMicrophone_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _out, type: Buffer
    if (!buffer_exists(_out)) show_error($"{_GMFUNCTION_} :: _out expected Id.Buffer", true);
    __GMMicrophone_queue_buffer(buffer_get_address(_out), buffer_get_size(_out));

    // param: _out_offset, type: Int32
    if (!is_numeric(_out_offset)) show_error($"{_GMFUNCTION_} :: _out_offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _out_offset);

    var __return_value__ = __mic_pcm_next(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function mic_level (no wrapper is required)


// Skipping function mic_voice (no wrapper is required)


// Skipping function mic_transmitting (no wrapper is required)


/**
 * @param {String} _peer
 * @param {Real} _seq
 * @param {Id.Buffer} _packet
 * @param {Real} _packet_offset
 * @param {Real} _packet_bytes
 * @returns {Bool}
 */
function mic_peer_packet(_peer, _seq, _packet, _packet_offset, _packet_bytes)
{
    var __available__ = __GMMicrophone_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _peer, type: String
    if (!is_string(_peer)) show_error($"{_GMFUNCTION_} :: _peer expected string", true);
    buffer_write(__args_buffer__, buffer_u32, string_byte_length(_peer));
    buffer_write(__args_buffer__, buffer_string, _peer);

    // param: _seq, type: Int32
    if (!is_numeric(_seq)) show_error($"{_GMFUNCTION_} :: _seq expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _seq);

    // param: _packet, type: Buffer
    if (!buffer_exists(_packet)) show_error($"{_GMFUNCTION_} :: _packet expected Id.Buffer", true);
    __GMMicrophone_queue_buffer(buffer_get_address(_packet), buffer_get_size(_packet));

    // param: _packet_offset, type: Int32
    if (!is_numeric(_packet_offset)) show_error($"{_GMFUNCTION_} :: _packet_offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _packet_offset);

    // param: _packet_bytes, type: Int32
    if (!is_numeric(_packet_bytes)) show_error($"{_GMFUNCTION_} :: _packet_bytes expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _packet_bytes);

    var __return_value__ = __mic_peer_packet(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return bool(__return_value__);
}

// Skipping function mic_peer_remove (no wrapper is required)


// Skipping function mic_peer_level (no wrapper is required)


// Skipping function mic_peer_set_volume (no wrapper is required)


// Skipping function mic_opus_encoder_create (no wrapper is required)


// Skipping function mic_opus_encoder_destroy (no wrapper is required)


// Skipping function mic_opus_encoder_set_bitrate (no wrapper is required)


/**
 * @param {Real} _encoder
 * @param {Id.Buffer} _pcm
 * @param {Real} _pcm_offset
 * @param {Real} _frame_samples
 * @param {Id.Buffer} _out
 * @param {Real} _out_offset
 * @returns {Real}
 */
function mic_opus_encode(_encoder, _pcm, _pcm_offset, _frame_samples, _out, _out_offset)
{
    var __available__ = __GMMicrophone_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _encoder, type: Int32
    if (!is_numeric(_encoder)) show_error($"{_GMFUNCTION_} :: _encoder expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _encoder);

    // param: _pcm, type: Buffer
    if (!buffer_exists(_pcm)) show_error($"{_GMFUNCTION_} :: _pcm expected Id.Buffer", true);
    __GMMicrophone_queue_buffer(buffer_get_address(_pcm), buffer_get_size(_pcm));

    // param: _pcm_offset, type: Int32
    if (!is_numeric(_pcm_offset)) show_error($"{_GMFUNCTION_} :: _pcm_offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _pcm_offset);

    // param: _frame_samples, type: Int32
    if (!is_numeric(_frame_samples)) show_error($"{_GMFUNCTION_} :: _frame_samples expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _frame_samples);

    // param: _out, type: Buffer
    if (!buffer_exists(_out)) show_error($"{_GMFUNCTION_} :: _out expected Id.Buffer", true);
    __GMMicrophone_queue_buffer(buffer_get_address(_out), buffer_get_size(_out));

    // param: _out_offset, type: Int32
    if (!is_numeric(_out_offset)) show_error($"{_GMFUNCTION_} :: _out_offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _out_offset);

    var __return_value__ = __mic_opus_encode(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function mic_opus_decoder_create (no wrapper is required)


// Skipping function mic_opus_decoder_destroy (no wrapper is required)


/**
 * @param {Real} _decoder
 * @param {Id.Buffer} _packet
 * @param {Real} _packet_offset
 * @param {Real} _packet_bytes
 * @param {Id.Buffer} _out
 * @param {Real} _out_offset
 * @returns {Real}
 */
function mic_opus_decode(_decoder, _packet, _packet_offset, _packet_bytes, _out, _out_offset)
{
    var __available__ = __GMMicrophone_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _decoder, type: Int32
    if (!is_numeric(_decoder)) show_error($"{_GMFUNCTION_} :: _decoder expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _decoder);

    // param: _packet, type: Buffer
    if (!buffer_exists(_packet)) show_error($"{_GMFUNCTION_} :: _packet expected Id.Buffer", true);
    __GMMicrophone_queue_buffer(buffer_get_address(_packet), buffer_get_size(_packet));

    // param: _packet_offset, type: Int32
    if (!is_numeric(_packet_offset)) show_error($"{_GMFUNCTION_} :: _packet_offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _packet_offset);

    // param: _packet_bytes, type: Int32
    if (!is_numeric(_packet_bytes)) show_error($"{_GMFUNCTION_} :: _packet_bytes expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _packet_bytes);

    // param: _out, type: Buffer
    if (!buffer_exists(_out)) show_error($"{_GMFUNCTION_} :: _out expected Id.Buffer", true);
    __GMMicrophone_queue_buffer(buffer_get_address(_out), buffer_get_size(_out));

    // param: _out_offset, type: Int32
    if (!is_numeric(_out_offset)) show_error($"{_GMFUNCTION_} :: _out_offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _out_offset);

    var __return_value__ = __mic_opus_decode(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Real} _decoder
 * @param {Id.Buffer} _out
 * @param {Real} _out_offset
 * @param {Real} _frame_samples
 * @returns {Real}
 */
function mic_opus_decode_lost(_decoder, _out, _out_offset, _frame_samples)
{
    var __available__ = __GMMicrophone_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _decoder, type: Int32
    if (!is_numeric(_decoder)) show_error($"{_GMFUNCTION_} :: _decoder expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _decoder);

    // param: _out, type: Buffer
    if (!buffer_exists(_out)) show_error($"{_GMFUNCTION_} :: _out expected Id.Buffer", true);
    __GMMicrophone_queue_buffer(buffer_get_address(_out), buffer_get_size(_out));

    // param: _out_offset, type: Int32
    if (!is_numeric(_out_offset)) show_error($"{_GMFUNCTION_} :: _out_offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _out_offset);

    // param: _frame_samples, type: Int32
    if (!is_numeric(_frame_samples)) show_error($"{_GMFUNCTION_} :: _frame_samples expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _frame_samples);

    var __return_value__ = __mic_opus_decode_lost(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function mic_opus_error_text (no wrapper is required)


// Skipping function mic_opus_version (no wrapper is required)


/// @ignore
function __GMMicrophone_get_decoders()
{
    static __decoders__ = [];
    return __decoders__;
}
/// @ignore
function __GMMicrophone_is_available()
{
    static __available__ = extension_exists("GMMicrophone");
    return __available__;
}
// #####################################################################
// # Exports
// #####################################################################

#export MIC_OPTION, mic_packet_next, mic_pcm_next, mic_peer_packet, mic_opus_encode, mic_opus_decode, mic_opus_decode_lost
