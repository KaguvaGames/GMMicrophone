package com.gamemaker.ExtensionCore.ExtBridge;
import java.lang.String;
import java.nio.ByteBuffer;
import ${YYAndroidPackageName}.GMExtUtils;

public final class GMMicrophoneBridge {
    static {
        // this is the extension lib name
        System.loadLibrary("GMMicrophone");
        nativeRegister();
    }
    // this registers the native functions on the C++ layer
    private static native void nativeRegister();

    public static String __EXT_JAVA__GetExtensionOption(String extName, String optName)
    {
        return GMExtUtils.GetExtensionOption(extName, optName);
    }

    public static native double __EXT_JNI__GMMicrophone_queue_buffer(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI__mic_device_count();
    public static native String __EXT_JNI__mic_device_name(double index);
    public static native double __EXT_JNI__mic_device_default();
    public static native double __EXT_JNI__mic_device_pick();
    public static native double __EXT_JNI__mic_start(double device);
    public static native double __EXT_JNI__mic_stop();
    public static native double __EXT_JNI__mic_listen_only();
    public static native double __EXT_JNI__mic_device_current();
    public static native double __EXT_JNI__mic_restarts();
    public static native double __EXT_JNI__mic_is_running();
    public static native String __EXT_JNI__mic_error();
    public static native double __EXT_JNI__mic_set_option(double option, double value);
    public static native double __EXT_JNI__mic_get_option(double option);
    public static native double __EXT_JNI__mic_packet_next(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI__mic_packet_seq();
    public static native double __EXT_JNI__mic_pcm_next(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI__mic_level();
    public static native double __EXT_JNI__mic_voice();
    public static native double __EXT_JNI__mic_transmitting();
    public static native double __EXT_JNI__mic_peer_packet(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI__mic_peer_remove(String peer);
    public static native double __EXT_JNI__mic_peer_level(String peer);
    public static native double __EXT_JNI__mic_peer_set_volume(String peer, double volume);
    public static native double __EXT_JNI__mic_opus_encoder_create(double sample_rate, double channels, double bitrate);
    public static native double __EXT_JNI__mic_opus_encoder_destroy(double encoder);
    public static native double __EXT_JNI__mic_opus_encoder_set_bitrate(double encoder, double bitrate);
    public static native double __EXT_JNI__mic_opus_encode(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI__mic_opus_decoder_create(double sample_rate, double channels);
    public static native double __EXT_JNI__mic_opus_decoder_destroy(double decoder);
    public static native double __EXT_JNI__mic_opus_decode(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI__mic_opus_decode_lost(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native String __EXT_JNI__mic_opus_error_text(double code);
    public static native String __EXT_JNI__mic_opus_version();
}