package ${YYAndroidPackageName};
import static com.gamemaker.ExtensionCore.ExtBridge.GMMicrophoneBridge.*;
import java.lang.String;
import java.nio.ByteBuffer;

public class GMMicrophoneInternal extends RunnerSocial {
    public double __EXT_NATIVE__GMMicrophone_queue_buffer(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__GMMicrophone_queue_buffer(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE__mic_device_count()
    {
        return __EXT_JNI__mic_device_count();
    }
    public String __EXT_NATIVE__mic_device_name(double index)
    {
        return __EXT_JNI__mic_device_name(index);
    }
    public double __EXT_NATIVE__mic_device_default()
    {
        return __EXT_JNI__mic_device_default();
    }
    public double __EXT_NATIVE__mic_device_pick()
    {
        return __EXT_JNI__mic_device_pick();
    }
    public double __EXT_NATIVE__mic_start(double device)
    {
        return __EXT_JNI__mic_start(device);
    }
    public double __EXT_NATIVE__mic_stop()
    {
        return __EXT_JNI__mic_stop();
    }
    public double __EXT_NATIVE__mic_listen_only()
    {
        return __EXT_JNI__mic_listen_only();
    }
    public double __EXT_NATIVE__mic_device_current()
    {
        return __EXT_JNI__mic_device_current();
    }
    public double __EXT_NATIVE__mic_restarts()
    {
        return __EXT_JNI__mic_restarts();
    }
    public double __EXT_NATIVE__mic_is_running()
    {
        return __EXT_JNI__mic_is_running();
    }
    public String __EXT_NATIVE__mic_error()
    {
        return __EXT_JNI__mic_error();
    }
    public double __EXT_NATIVE__mic_set_option(double option, double value)
    {
        return __EXT_JNI__mic_set_option(option, value);
    }
    public double __EXT_NATIVE__mic_get_option(double option)
    {
        return __EXT_JNI__mic_get_option(option);
    }
    public double __EXT_NATIVE__mic_packet_next(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__mic_packet_next(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE__mic_packet_seq()
    {
        return __EXT_JNI__mic_packet_seq();
    }
    public double __EXT_NATIVE__mic_pcm_next(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__mic_pcm_next(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE__mic_level()
    {
        return __EXT_JNI__mic_level();
    }
    public double __EXT_NATIVE__mic_voice()
    {
        return __EXT_JNI__mic_voice();
    }
    public double __EXT_NATIVE__mic_transmitting()
    {
        return __EXT_JNI__mic_transmitting();
    }
    public double __EXT_NATIVE__mic_peer_packet(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__mic_peer_packet(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE__mic_peer_remove(String peer)
    {
        return __EXT_JNI__mic_peer_remove(peer);
    }
    public double __EXT_NATIVE__mic_peer_level(String peer)
    {
        return __EXT_JNI__mic_peer_level(peer);
    }
    public double __EXT_NATIVE__mic_peer_set_volume(String peer, double volume)
    {
        return __EXT_JNI__mic_peer_set_volume(peer, volume);
    }
    public double __EXT_NATIVE__mic_opus_encoder_create(double sample_rate, double channels, double bitrate)
    {
        return __EXT_JNI__mic_opus_encoder_create(sample_rate, channels, bitrate);
    }
    public double __EXT_NATIVE__mic_opus_encoder_destroy(double encoder)
    {
        return __EXT_JNI__mic_opus_encoder_destroy(encoder);
    }
    public double __EXT_NATIVE__mic_opus_encoder_set_bitrate(double encoder, double bitrate)
    {
        return __EXT_JNI__mic_opus_encoder_set_bitrate(encoder, bitrate);
    }
    public double __EXT_NATIVE__mic_opus_encode(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__mic_opus_encode(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE__mic_opus_decoder_create(double sample_rate, double channels)
    {
        return __EXT_JNI__mic_opus_decoder_create(sample_rate, channels);
    }
    public double __EXT_NATIVE__mic_opus_decoder_destroy(double decoder)
    {
        return __EXT_JNI__mic_opus_decoder_destroy(decoder);
    }
    public double __EXT_NATIVE__mic_opus_decode(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__mic_opus_decode(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE__mic_opus_decode_lost(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__mic_opus_decode_lost(__arg_buffer, __arg_buffer_length);
    }
    public String __EXT_NATIVE__mic_opus_error_text(double code)
    {
        return __EXT_JNI__mic_opus_error_text(code);
    }
    public String __EXT_NATIVE__mic_opus_version()
    {
        return __EXT_JNI__mic_opus_version();
    }
}