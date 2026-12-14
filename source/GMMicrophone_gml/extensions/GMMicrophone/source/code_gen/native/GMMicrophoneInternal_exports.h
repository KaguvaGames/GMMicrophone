// ##### extgen :: Auto-generated file do not edit!! #####

#pragma once
#include "core/GMExtUtils.h"

// Internal function used for queueing buffers to native code
GMEXPORT double __EXT_NATIVE__GMMicrophone_queue_buffer(char* __arg_buffer, double __arg_buffer_length);

GMEXPORT double __EXT_NATIVE__mic_device_count();
GMEXPORT char* __EXT_NATIVE__mic_device_name(double index);
GMEXPORT double __EXT_NATIVE__mic_device_default();
GMEXPORT double __EXT_NATIVE__mic_device_pick();
GMEXPORT double __EXT_NATIVE__mic_start(double device);
GMEXPORT double __EXT_NATIVE__mic_stop();
GMEXPORT double __EXT_NATIVE__mic_listen_only();
GMEXPORT double __EXT_NATIVE__mic_device_current();
GMEXPORT double __EXT_NATIVE__mic_restarts();
GMEXPORT double __EXT_NATIVE__mic_is_running();
GMEXPORT char* __EXT_NATIVE__mic_error();
GMEXPORT double __EXT_NATIVE__mic_set_option(double option, double value);
GMEXPORT double __EXT_NATIVE__mic_get_option(double option);
GMEXPORT double __EXT_NATIVE__mic_packet_next(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__mic_packet_seq();
GMEXPORT double __EXT_NATIVE__mic_pcm_next(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__mic_level();
GMEXPORT double __EXT_NATIVE__mic_voice();
GMEXPORT double __EXT_NATIVE__mic_transmitting();
GMEXPORT double __EXT_NATIVE__mic_peer_packet(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__mic_peer_remove(char* peer);
GMEXPORT double __EXT_NATIVE__mic_peer_level(char* peer);
GMEXPORT double __EXT_NATIVE__mic_peer_set_volume(char* peer, double volume);
GMEXPORT double __EXT_NATIVE__mic_opus_encoder_create(double sample_rate, double channels, double bitrate);
GMEXPORT double __EXT_NATIVE__mic_opus_encoder_destroy(double encoder);
GMEXPORT double __EXT_NATIVE__mic_opus_encoder_set_bitrate(double encoder, double bitrate);
GMEXPORT double __EXT_NATIVE__mic_opus_encode(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__mic_opus_decoder_create(double sample_rate, double channels);
GMEXPORT double __EXT_NATIVE__mic_opus_decoder_destroy(double decoder);
GMEXPORT double __EXT_NATIVE__mic_opus_decode(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__mic_opus_decode_lost(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT char* __EXT_NATIVE__mic_opus_error_text(double code);
GMEXPORT char* __EXT_NATIVE__mic_opus_version();

