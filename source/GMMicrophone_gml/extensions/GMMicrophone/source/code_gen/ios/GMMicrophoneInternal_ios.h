// ##### extgen :: Auto-generated file do not edit!! #####

#import <Foundation/Foundation.h>

@interface GMMicrophoneInternal : NSObject
- (double)__EXT_NATIVE__mic_device_count;
- (char*)__EXT_NATIVE__mic_device_name:(double)index;
- (double)__EXT_NATIVE__mic_device_default;
- (double)__EXT_NATIVE__mic_device_pick;
- (double)__EXT_NATIVE__mic_start:(double)device;
- (double)__EXT_NATIVE__mic_stop;
- (double)__EXT_NATIVE__mic_listen_only;
- (double)__EXT_NATIVE__mic_device_current;
- (double)__EXT_NATIVE__mic_restarts;
- (double)__EXT_NATIVE__mic_is_running;
- (char*)__EXT_NATIVE__mic_error;
- (double)__EXT_NATIVE__mic_set_option:(double)option arg1:(double)value;
- (double)__EXT_NATIVE__mic_get_option:(double)option;
- (double)__EXT_NATIVE__mic_packet_next:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__mic_packet_seq;
- (double)__EXT_NATIVE__mic_pcm_next:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__mic_level;
- (double)__EXT_NATIVE__mic_voice;
- (double)__EXT_NATIVE__mic_transmitting;
- (double)__EXT_NATIVE__mic_peer_packet:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__mic_peer_remove:(char*)peer;
- (double)__EXT_NATIVE__mic_peer_level:(char*)peer;
- (double)__EXT_NATIVE__mic_peer_set_volume:(char*)peer arg1:(double)volume;
- (double)__EXT_NATIVE__mic_opus_encoder_create:(double)sample_rate arg1:(double)channels arg2:(double)bitrate;
- (double)__EXT_NATIVE__mic_opus_encoder_destroy:(double)encoder;
- (double)__EXT_NATIVE__mic_opus_encoder_set_bitrate:(double)encoder arg1:(double)bitrate;
- (double)__EXT_NATIVE__mic_opus_encode:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__mic_opus_decoder_create:(double)sample_rate arg1:(double)channels;
- (double)__EXT_NATIVE__mic_opus_decoder_destroy:(double)decoder;
- (double)__EXT_NATIVE__mic_opus_decode:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__mic_opus_decode_lost:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (char*)__EXT_NATIVE__mic_opus_error_text:(double)code;
- (char*)__EXT_NATIVE__mic_opus_version;
- (double)__EXT_NATIVE__GMMicrophone_queue_buffer:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
@end

