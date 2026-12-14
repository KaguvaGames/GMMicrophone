// ##### extgen :: Auto-generated file do not edit!! #####

#import "GMMicrophoneInternal_ios.h"
#import "native/GMMicrophoneInternal_exports.h"
#import <objc/runtime.h>


extern "C" const char* extOptGetString(char* _ext, char* _opt);

// Adapter: matches const signature expected by the C++ API
static const char* ExtOptGetString(const char* ext, const char* opt)
{
    return extOptGetString(const_cast<char*>(ext), const_cast<char*>(opt));
}

static BOOL GMIsSubclassOf(Class cls, Class base)
{
    for (Class c = cls; c != Nil; c = class_getSuperclass(c)) {
        if (c == base) return YES;
    }
    return NO;
}

static void GMInjectSelectorsIntoSubclass(Class subclass, Class base)
{
    // Build set of methods already defined on subclass
    unsigned subCount = 0;
    Method *subList = class_copyMethodList(subclass, &subCount);

    CFMutableSetRef owned = CFSetCreateMutable(kCFAllocatorDefault, 0, NULL);
    for (unsigned i = 0; i < subCount; ++i) {
        CFSetAddValue(owned, method_getName(subList[i]));
    }

    // Walk base class methods
    unsigned baseCount = 0;
    Method *baseList = class_copyMethodList(base, &baseCount);

    for (unsigned i = 0; i < baseCount; ++i) {
        SEL sel = method_getName(baseList[i]);
        const char *name = sel_getName(sel);

        // Only inject extension selectors (methods prefixed with __EXT_NATIVE__)
        if (!name || strncmp(name, "__EXT_NATIVE__", 13) != 0) continue;

        // Add only if subclass doesn't already have it
        if (!CFSetContainsValue(owned, sel)) {
            IMP imp = method_getImplementation(baseList[i]);
            const char *types = method_getTypeEncoding(baseList[i]);
            if (class_addMethod(subclass, sel, imp, types)) {
                CFSetAddValue(owned, sel);
            }
        }
    }

    if (subList) free(subList);
    if (baseList) free(baseList);
    if (owned) CFRelease(owned);
}

@implementation GMMicrophoneInternal

+ (void)load
{
    // Find all loaded classes
    int num = objc_getClassList(NULL, 0);
    if (num <= 0) return;

    Class *classes = (Class *)malloc(sizeof(Class) * (unsigned)num);
    num = objc_getClassList(classes, num);

    Class base = [GMMicrophoneInternal class];

    for (int i = 0; i < num; ++i) {
        Class cls = classes[i];
        if (cls == base) continue;

        // We only care about direct or indirect subclasses
        if (GMIsSubclassOf(cls, base)) {
            GMInjectSelectorsIntoSubclass(cls, base);
        }
    }

    free(classes);

    gm::details::GMRTRunnerInterface ri{};
    ri.ExtOptGetString = &ExtOptGetString;
    GMExtensionInitialise(&ri, sizeof(ri));
}

- (double)__EXT_NATIVE__mic_device_count
{
    return __EXT_NATIVE__mic_device_count();
}
- (char*)__EXT_NATIVE__mic_device_name:(double)index
{
    return __EXT_NATIVE__mic_device_name(index);
}
- (double)__EXT_NATIVE__mic_device_default
{
    return __EXT_NATIVE__mic_device_default();
}
- (double)__EXT_NATIVE__mic_device_pick
{
    return __EXT_NATIVE__mic_device_pick();
}
- (double)__EXT_NATIVE__mic_start:(double)device
{
    return __EXT_NATIVE__mic_start(device);
}
- (double)__EXT_NATIVE__mic_stop
{
    return __EXT_NATIVE__mic_stop();
}
- (double)__EXT_NATIVE__mic_listen_only
{
    return __EXT_NATIVE__mic_listen_only();
}
- (double)__EXT_NATIVE__mic_device_current
{
    return __EXT_NATIVE__mic_device_current();
}
- (double)__EXT_NATIVE__mic_restarts
{
    return __EXT_NATIVE__mic_restarts();
}
- (double)__EXT_NATIVE__mic_is_running
{
    return __EXT_NATIVE__mic_is_running();
}
- (char*)__EXT_NATIVE__mic_error
{
    return __EXT_NATIVE__mic_error();
}
- (double)__EXT_NATIVE__mic_set_option:(double)option arg1:(double)value
{
    return __EXT_NATIVE__mic_set_option(option, value);
}
- (double)__EXT_NATIVE__mic_get_option:(double)option
{
    return __EXT_NATIVE__mic_get_option(option);
}
- (double)__EXT_NATIVE__mic_packet_next:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__mic_packet_next(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__mic_packet_seq
{
    return __EXT_NATIVE__mic_packet_seq();
}
- (double)__EXT_NATIVE__mic_pcm_next:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__mic_pcm_next(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__mic_level
{
    return __EXT_NATIVE__mic_level();
}
- (double)__EXT_NATIVE__mic_voice
{
    return __EXT_NATIVE__mic_voice();
}
- (double)__EXT_NATIVE__mic_transmitting
{
    return __EXT_NATIVE__mic_transmitting();
}
- (double)__EXT_NATIVE__mic_peer_packet:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__mic_peer_packet(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__mic_peer_remove:(char*)peer
{
    return __EXT_NATIVE__mic_peer_remove(peer);
}
- (double)__EXT_NATIVE__mic_peer_level:(char*)peer
{
    return __EXT_NATIVE__mic_peer_level(peer);
}
- (double)__EXT_NATIVE__mic_peer_set_volume:(char*)peer arg1:(double)volume
{
    return __EXT_NATIVE__mic_peer_set_volume(peer, volume);
}
- (double)__EXT_NATIVE__mic_opus_encoder_create:(double)sample_rate arg1:(double)channels arg2:(double)bitrate
{
    return __EXT_NATIVE__mic_opus_encoder_create(sample_rate, channels, bitrate);
}
- (double)__EXT_NATIVE__mic_opus_encoder_destroy:(double)encoder
{
    return __EXT_NATIVE__mic_opus_encoder_destroy(encoder);
}
- (double)__EXT_NATIVE__mic_opus_encoder_set_bitrate:(double)encoder arg1:(double)bitrate
{
    return __EXT_NATIVE__mic_opus_encoder_set_bitrate(encoder, bitrate);
}
- (double)__EXT_NATIVE__mic_opus_encode:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__mic_opus_encode(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__mic_opus_decoder_create:(double)sample_rate arg1:(double)channels
{
    return __EXT_NATIVE__mic_opus_decoder_create(sample_rate, channels);
}
- (double)__EXT_NATIVE__mic_opus_decoder_destroy:(double)decoder
{
    return __EXT_NATIVE__mic_opus_decoder_destroy(decoder);
}
- (double)__EXT_NATIVE__mic_opus_decode:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__mic_opus_decode(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__mic_opus_decode_lost:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__mic_opus_decode_lost(__arg_buffer, __arg_buffer_length);
}
- (char*)__EXT_NATIVE__mic_opus_error_text:(double)code
{
    return __EXT_NATIVE__mic_opus_error_text(code);
}
- (char*)__EXT_NATIVE__mic_opus_version
{
    return __EXT_NATIVE__mic_opus_version();
}
- (double)__EXT_NATIVE__GMMicrophone_queue_buffer:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__GMMicrophone_queue_buffer(__arg_buffer, __arg_buffer_length);
}
@end

