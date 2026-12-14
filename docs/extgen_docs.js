/**
 * @function_partial mic_device_count
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mic_device_name
 * @param {Real} index
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial mic_device_default
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mic_device_pick
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mic_start
 * @param {Real} device
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mic_stop
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial mic_listen_only
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial mic_device_current
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mic_restarts
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mic_is_running
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial mic_error
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial mic_set_option
 * @param {Real} option
 * @param {Real} value
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial mic_get_option
 * @param {Real} option
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mic_packet_next
 * @param {Buffer} out
 * @param {Real} out_offset
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mic_packet_seq
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mic_pcm_next
 * @param {Buffer} out
 * @param {Real} out_offset
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mic_level
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mic_voice
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial mic_transmitting
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial mic_peer_packet
 * @param {String} peer
 * @param {Real} seq
 * @param {Buffer} packet
 * @param {Real} packet_offset
 * @param {Real} packet_bytes
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial mic_peer_remove
 * @param {String} peer
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial mic_peer_level
 * @param {String} peer
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mic_peer_set_volume
 * @param {String} peer
 * @param {Real} volume
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial mic_opus_encoder_create
 * @param {Real} sample_rate
 * @param {Real} channels
 * @param {Real} bitrate
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mic_opus_encoder_destroy
 * @param {Real} encoder
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial mic_opus_encoder_set_bitrate
 * @param {Real} encoder
 * @param {Real} bitrate
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mic_opus_encode
 * @param {Real} encoder
 * @param {Buffer} pcm
 * @param {Real} pcm_offset
 * @param {Real} frame_samples
 * @param {Buffer} out
 * @param {Real} out_offset
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mic_opus_decoder_create
 * @param {Real} sample_rate
 * @param {Real} channels
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mic_opus_decoder_destroy
 * @param {Real} decoder
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial mic_opus_decode
 * @param {Real} decoder
 * @param {Buffer} packet
 * @param {Real} packet_offset
 * @param {Real} packet_bytes
 * @param {Buffer} out
 * @param {Real} out_offset
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mic_opus_decode_lost
 * @param {Real} decoder
 * @param {Buffer} out
 * @param {Real} out_offset
 * @param {Real} frame_samples
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mic_opus_error_text
 * @param {Real} code
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial mic_opus_version
 * @returns {String}
 * @function_end
 */

/**
 * @enum_partial MIC_OPTION
 * @member TRANSMIT
 * @member NOISE_SUPPRESSION
 * @member ECHO_CANCEL
 * @member AUTO_GAIN
 * @member MIC_GAIN
 * @member OUTPUT_VOLUME
 * @member VAD_THRESHOLD
 * @member BITRATE
 * @member MONITOR
 * @member PCM_TAP
 * @member JITTER_FRAMES
 * @member PLATFORM_VOICE
 * @member LISTEN_ONLY
 * @enum_end
 */

