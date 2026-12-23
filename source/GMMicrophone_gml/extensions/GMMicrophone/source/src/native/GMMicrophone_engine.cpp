#include "GMMicrophone_native.h"

using namespace gm::wire;
using namespace gm_structs;
using namespace gm_enums;

#include "miniaudio.h"
#include <opus.h>
#include <rnnoise.h>
#include <speex/speex_echo.h>
#include <speex/speex_preprocess.h>

#include <algorithm>
#include <array>
#include <atomic>
#include <chrono>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <deque>
#include <map>
#include <mutex>
#include <string>
#include <thread>
#include <unordered_map>
#include <vector>

// GMMicrophone, voice layer (mic_*): one native engine records the microphone and plays the voices it receives.
//
//   audio thread (miniaudio duplex callback): only moves samples. Microphone -> cap ring; what it plays -> ref ring
//                                             (the echo reference); out ring -> speakers.
//   worker thread, every 20 ms frame:  microphone + reference -> echo cancel (speexdsp) -> RNNoise -> auto gain and
//                                      residual echo (speexdsp) -> voice detection -> Opus -> my packet queue;
//                                      then every voice's jitter buffer -> Opus decode (FEC / concealment) -> mix
//                                      -> out ring. One output frame per input frame: input and output share the
//                                      device clock, so the delay stays constant.
//   GML (game thread): mic_packet_next takes my packets, mic_peer_packet gives others' packets. Both lock g_mutex.
//
// 48000 Hz mono float inside; 20 ms = 960 samples (RNNoise works on 2 x 480).

namespace
{
    constexpr int k_rate = 48000;
    constexpr int k_frame = 960;                // 20 ms
    constexpr int k_half = 480;                 // RNNoise's frame
    constexpr int k_ring_frames = k_rate / 2;   // 500 ms per ring
    constexpr int k_echo_tail = k_rate / 5;     // 200 ms of echo the canceller can learn
    constexpr size_t k_max_queue = 100;         // 2 s of my packets / PCM waiting for GML
    constexpr int k_max_packet = 1500;
    const char *k_self = "\x01self";            // MONITOR: my own packets, played like anybody's

    // ---- options (any thread) ----
    constexpr int k_options = 13;
    const double k_option_default[k_options] = {
        1,     // TRANSMIT
        1,     // NOISE_SUPPRESSION
        1,     // ECHO_CANCEL
        1,     // AUTO_GAIN
        1,     // MIC_GAIN
        1,     // OUTPUT_VOLUME
        0.6,   // VAD_THRESHOLD
        24000, // BITRATE
        0,     // MONITOR
        0,     // PCM_TAP
        3,     // JITTER_FRAMES
        1,     // PLATFORM_VOICE
        0,     // LISTEN_ONLY
    };
    std::atomic<double> g_option[k_options];
    std::once_flag g_options_once;
    void options_init()
    {
        std::call_once(g_options_once, [] {
            for (int i = 0; i < k_options; i++)
                g_option[i].store(k_option_default[i]);
        });
    }
    double opt(int i) { return g_option[i].load(std::memory_order_relaxed); }
    double opt(MIC_OPTION o) { return opt((int)o); }

    // ---- shared state ----
    std::mutex g_mutex;     // peers, my packet / PCM queues, the error text
    std::mutex g_dev_mutex; // start / stop / device list
    std::string g_error;

    struct OutPacket
    {
        std::vector<std::uint8_t> data;
        int seq = 0;
    };
    std::deque<OutPacket> g_packets;
    std::deque<std::array<std::int16_t, k_frame>> g_pcm;
    int g_last_seq = 0;

    std::atomic<float> g_level{0};
    std::atomic<bool> g_voice{false};
    std::atomic<bool> g_transmitting{false};

    // A voice I play: its own decoder and jitter buffer
    struct Peer
    {
        OpusDecoder *dec = nullptr;
        std::map<std::int64_t, std::vector<std::uint8_t>> packets; // by unwrapped sequence
        std::int64_t highest = -1;  // highest unwrapped sequence received
        std::int64_t next = 0;      // the sequence to play next
        bool playing = false;
        int starving = 0;           // frames played with nothing received
        float volume = 1;
        float level = 0;
    };
    std::unordered_map<std::string, Peer> g_peers;

    // ---- the device ----
    struct Engine
    {
        bool context_ok = false;
        ma_context context;
        std::vector<ma_device_info> capture_devices;

        bool running = false;
        bool listen_only = false;           // speakers only: no microphone (none, refused, or LISTEN_ONLY)
        int current_device = -1;            // the microphone's index, -1 = the system's default / none
        int restarts = 0;                   // reopened by itself after the device stopped
        std::atomic<ma_uint32> zero_frames{0}; // Android: captured frames in a row that are exactly 0 (see maintain)
        int silence_reopens = 0;            // since mic_start
        std::atomic<bool> lost{false};      // the device stopped by itself (headset unplugged, default changed)
        std::atomic<bool> closing{false};   // we are stopping it: its "stopped" notification is ours
        ma_device device;
        ma_pcm_rb cap_rb, ref_rb, out_rb;
        std::thread worker;
        std::atomic<bool> stop{false};

        // worker-only
        SpeexEchoState *echo = nullptr;
        SpeexPreprocessState *pre = nullptr;
        DenoiseState *rnn = nullptr;
        OpusEncoder *enc = nullptr;
        int bitrate = 0;
        int pre_agc = -1, pre_denoise = -1;
        bool pre_echo = false;
        int hangover = 0;
        std::uint16_t seq = 0;
    };
    Engine g_engine;

    void set_error(const std::string &text)
    {
        std::lock_guard<std::mutex> lock(g_mutex);
        g_error = text;
    }

    bool fits(const GMBuffer &buffer, std::int64_t offset, std::int64_t bytes)
    {
        return buffer.data() != nullptr && offset >= 0 && bytes >= 0 && (std::uint64_t)(offset + bytes) <= buffer.length();
    }

    std::int16_t to16(float v)
    {
        v = std::max(-32768.0f, std::min(32767.0f, v));
        return (std::int16_t)std::lrintf(v);
    }

    // Ring helpers: at most 4 contiguous chunks (a ring wraps once), count frames moved
    ma_uint32 rb_write(ma_pcm_rb *rb, const float *src, ma_uint32 frames)
    {
        ma_uint32 done = 0;
        for (int i = 0; i < 4 && done < frames; i++)
        {
            ma_uint32 n = frames - done;
            void *ptr = nullptr;
            if (ma_pcm_rb_acquire_write(rb, &n, &ptr) != MA_SUCCESS || n == 0)
                break;
            std::memcpy(ptr, src + done, n * sizeof(float));
            ma_pcm_rb_commit_write(rb, n);
            done += n;
        }
        return done;
    }
    ma_uint32 rb_read(ma_pcm_rb *rb, float *dst, ma_uint32 frames)
    {
        ma_uint32 done = 0;
        for (int i = 0; i < 4 && done < frames; i++)
        {
            ma_uint32 n = frames - done;
            void *ptr = nullptr;
            if (ma_pcm_rb_acquire_read(rb, &n, &ptr) != MA_SUCCESS || n == 0)
                break;
            std::memcpy(dst + done, ptr, n * sizeof(float));
            ma_pcm_rb_commit_read(rb, n);
            done += n;
        }
        return done;
    }

    // ---- audio thread ----
    void data_callback(ma_device *device, void *output, const void *input, ma_uint32 frames)
    {
        Engine *e = static_cast<Engine *>(device->pUserData);
        float *out = static_cast<float *>(output);
        ma_uint32 got = rb_read(&e->out_rb, out, frames);
        if (got < frames)
            std::memset(out + got, 0, (frames - got) * sizeof(float));
        if (input != nullptr)
        {
            rb_write(&e->cap_rb, static_cast<const float *>(input), frames);
#if defined(__ANDROID__)
            const float *in = static_cast<const float *>(input);
            bool zero = true;
            for (ma_uint32 i = 0; i < frames && zero; i++)
                zero = (in[i] == 0.0f);
            e->zero_frames.store(zero ? e->zero_frames.load(std::memory_order_relaxed) + frames : 0, std::memory_order_relaxed);
#endif
            rb_write(&e->ref_rb, out, frames); // the echo reference: exactly what goes to the speakers now
        }
    }

    // ---- worker: my microphone ----
    void process_capture(Engine &e, float *mic, const float *ref)
    {
        const float gain = (float)opt(MIC_OPTION::MIC_GAIN);
        std::int16_t m16[k_frame], r16[k_frame], e16[k_frame];
        for (int i = 0; i < k_frame; i++)
        {
            m16[i] = to16(mic[i] * gain * 32768.0f);
            r16[i] = to16(ref[i] * 32768.0f);
        }

        // 1. Echo: what I play, removed from what I hear
        const bool echo_on = opt(MIC_OPTION::ECHO_CANCEL) >= 0.5;
        if (echo_on)
            speex_echo_cancellation(e.echo, m16, r16, e16);
        else
            std::memcpy(e16, m16, sizeof(m16));

        // 2. Noise: RNNoise (also gives the voice probability, so it runs even when its output isn't used)
        float x[k_frame], denoised[k_frame];
        for (int i = 0; i < k_frame; i++)
            x[i] = e16[i];
        float vad = 0;
        for (int h = 0; h < 2; h++)
            vad = std::max(vad, rnnoise_process_frame(e.rnn, denoised + h * k_half, x + h * k_half));
        const bool ns_on = opt(MIC_OPTION::NOISE_SUPPRESSION) >= 0.5;
        std::int16_t y[k_frame];
        for (int i = 0; i < k_frame; i++)
            y[i] = to16(ns_on ? denoised[i] : x[i]);

        // 3. Auto gain + residual echo (speexdsp preprocess; its own denoise only serves the echo suppression)
        const int agc = opt(MIC_OPTION::AUTO_GAIN) >= 0.5 ? 1 : 0;
        const int denoise = echo_on ? 1 : 0;
        if (agc != e.pre_agc)
        {
            int v = agc;
            speex_preprocess_ctl(e.pre, SPEEX_PREPROCESS_SET_AGC, &v);
            e.pre_agc = agc;
        }
        if (denoise != e.pre_denoise)
        {
            int v = denoise;
            speex_preprocess_ctl(e.pre, SPEEX_PREPROCESS_SET_DENOISE, &v);
            int suppress = -6; // light: RNNoise does the real noise work
            speex_preprocess_ctl(e.pre, SPEEX_PREPROCESS_SET_NOISE_SUPPRESS, &suppress);
            e.pre_denoise = denoise;
        }
        if (echo_on != e.pre_echo)
        {
            speex_preprocess_ctl(e.pre, SPEEX_PREPROCESS_SET_ECHO_STATE, echo_on ? e.echo : nullptr);
            e.pre_echo = echo_on;
        }
        if (agc || echo_on)
            speex_preprocess_run(e.pre, y);

        // 4. Level and voice
        double sum = 0;
        for (int i = 0; i < k_frame; i++)
            sum += (double)y[i] * y[i];
        const float rms = (float)(std::sqrt(sum / k_frame) / 32768.0);
        const float prev = g_level.load(std::memory_order_relaxed);
        g_level.store(rms > prev ? rms : prev * 0.85f + rms * 0.15f, std::memory_order_relaxed);
        const bool voice = vad >= (float)opt(MIC_OPTION::VAD_THRESHOLD);
        g_voice.store(voice, std::memory_order_relaxed);
        if (voice)
            e.hangover = 20; // 400 ms: words aren't cut between syllables
        else if (e.hangover > 0)
            e.hangover--;

        const int mode = (int)std::lround(opt(MIC_OPTION::TRANSMIT));
        const bool send = (mode == 1) || (mode == 2 && e.hangover > 0);
        g_transmitting.store(send, std::memory_order_relaxed);

        if (opt(MIC_OPTION::PCM_TAP) >= 0.5)
        {
            std::array<std::int16_t, k_frame> frame;
            std::memcpy(frame.data(), y, sizeof(y));
            std::lock_guard<std::mutex> lock(g_mutex);
            g_pcm.push_back(frame);
            while (g_pcm.size() > k_max_queue)
                g_pcm.pop_front();
        }

        // 5. Opus
        if (!send)
            return;
        const int bitrate = (int)opt(MIC_OPTION::BITRATE);
        if (bitrate != e.bitrate && bitrate >= 6000 && bitrate <= 128000)
        {
            opus_encoder_ctl(e.enc, OPUS_SET_BITRATE(bitrate));
            e.bitrate = bitrate;
        }
        unsigned char packet[k_max_packet];
        const int n = opus_encode(e.enc, y, k_frame, packet, k_max_packet);
        if (n <= 0)
            return;
        OutPacket p;
        p.data.assign(packet, packet + n);
        p.seq = e.seq++;
        const bool monitor = opt(MIC_OPTION::MONITOR) >= 0.5;

        std::lock_guard<std::mutex> lock(g_mutex);
        if (monitor)
        {
            Peer &self = g_peers[k_self];
            if (self.dec == nullptr)
            {
                int err = 0;
                self.dec = opus_decoder_create(k_rate, 1, &err);
            }
            std::int64_t s = p.seq;
            if (self.highest >= 0)
                s = self.highest + (std::int16_t)(std::uint16_t)(p.seq - (std::uint16_t)self.highest);
            if (!self.playing || s >= self.next)
                self.packets[s] = p.data;
            self.highest = std::max(self.highest, s);
        }
        g_packets.push_back(std::move(p));
        while (g_packets.size() > k_max_queue)
            g_packets.pop_front();
    }

    // ---- worker: the voices I hear ----
    // 20 ms of one voice into pcm (silence when it has nothing): jitter buffer, FEC, concealment. g_mutex held
    bool peer_frame(Peer &p, std::int16_t *pcm)
    {
        const size_t target = (size_t)std::max(1.0, std::min(25.0, opt(MIC_OPTION::JITTER_FRAMES)));
        if (p.dec == nullptr)
            return false;
        if (!p.playing)
        {
            if (p.packets.size() < target)
                return false;
            p.playing = true;
            p.next = p.packets.begin()->first;
            p.starving = 0;
        }
        // Too far behind (the app was paused, a burst arrived): skip ahead
        while (p.packets.size() > target + 6)
        {
            p.packets.erase(p.packets.begin());
            p.next = p.packets.begin()->first;
        }
        // Packets older than what plays now are useless
        while (!p.packets.empty() && p.packets.begin()->first < p.next)
            p.packets.erase(p.packets.begin());

        int n = 0;
        auto it = p.packets.find(p.next);
        if (it != p.packets.end())
        {
            n = opus_decode(p.dec, it->second.data(), (opus_int32)it->second.size(), pcm, k_frame, 0);
            p.packets.erase(it);
            p.starving = 0;
        }
        else if (!p.packets.empty())
        {
            // A hole: the next packet carries a rough copy of this one (in-band FEC), else conceal
            auto nx = p.packets.find(p.next + 1);
            if (nx != p.packets.end())
                n = opus_decode(p.dec, nx->second.data(), (opus_int32)nx->second.size(), pcm, k_frame, 1);
            else
                n = opus_decode(p.dec, nullptr, 0, pcm, k_frame, 0);
        }
        else
        {
            // Nothing left: conceal 40 ms (a short gap), then the voice has stopped talking
            if (++p.starving > 2)
            {
                p.playing = false;
                return false;
            }
            n = opus_decode(p.dec, nullptr, 0, pcm, k_frame, 0);
        }
        p.next++;
        if (n < k_frame)
            std::memset(pcm + std::max(0, n), 0, (k_frame - std::max(0, n)) * sizeof(std::int16_t));
        return n > 0;
    }

    void mix_output(Engine &e)
    {
        float mix[k_frame] = {};
        const float master = (float)opt(MIC_OPTION::OUTPUT_VOLUME);
        const bool monitor = opt(MIC_OPTION::MONITOR) >= 0.5;
        {
            std::lock_guard<std::mutex> lock(g_mutex);
            for (auto &kv : g_peers)
            {
                Peer &p = kv.second;
                std::int16_t pcm[k_frame];
                if (!peer_frame(p, pcm))
                {
                    p.level *= 0.8f;
                    continue;
                }
                if (kv.first == k_self && !monitor)
                    continue;
                double sum = 0;
                const float v = p.volume * master / 32768.0f;
                for (int i = 0; i < k_frame; i++)
                {
                    const float s = pcm[i] * v;
                    mix[i] += s;
                    sum += (double)s * s;
                }
                const float rms = (float)std::sqrt(sum / k_frame);
                p.level = rms > p.level ? rms : p.level * 0.85f + rms * 0.15f;
            }
        }
        for (int i = 0; i < k_frame; i++)
            mix[i] = std::max(-1.0f, std::min(1.0f, mix[i]));
        // Keep the delay steady: never more than 6 frames (120 ms) waiting for the speakers
        if (ma_pcm_rb_available_read(&e.out_rb) <= (ma_uint32)(k_frame * 6))
            rb_write(&e.out_rb, mix, k_frame);
    }

    void worker_main(Engine *e)
    {
        float mic[k_frame], ref[k_frame];
        while (!e->stop.load())
        {
            if (e->listen_only)
            {
                // No microphone to pace the output: keep 60 ms waiting for the speakers
                for (int n = 0; n < 10 && ma_pcm_rb_available_read(&e->out_rb) < (ma_uint32)(k_frame * 3); n++)
                    mix_output(*e);
                std::this_thread::sleep_for(std::chrono::milliseconds(2));
                continue;
            }
            int frames = 0;
            while (frames < 25 && ma_pcm_rb_available_read(&e->cap_rb) >= (ma_uint32)k_frame &&
                   ma_pcm_rb_available_read(&e->ref_rb) >= (ma_uint32)k_frame)
            {
                rb_read(&e->cap_rb, mic, k_frame);
                rb_read(&e->ref_rb, ref, k_frame);
                process_capture(*e, mic, ref);
                mix_output(*e);
                frames++;
            }
            // The speakers ran dry (the worker was late): one frame of silence so they don't keep starving
            if (ma_pcm_rb_available_read(&e->out_rb) < (ma_uint32)(k_frame / 2))
            {
                float zero[k_frame] = {};
                rb_write(&e->out_rb, zero, k_frame);
            }
            std::this_thread::sleep_for(std::chrono::milliseconds(2));
        }
    }

    // ---- devices ----
    bool context_ensure()
    {
        Engine &e = g_engine;
        if (e.context_ok)
            return true;
        ma_context_config cfg = ma_context_config_init();
        // iOS: record and play together, speakers (not the earpiece), Bluetooth headsets, and GameMaker's sounds keep playing
        cfg.coreaudio.sessionCategory = ma_ios_session_category_play_and_record;
        cfg.coreaudio.sessionCategoryOptions = ma_ios_session_category_option_default_to_speaker |
                                               ma_ios_session_category_option_allow_bluetooth |
                                               ma_ios_session_category_option_mix_with_others;
        ma_result r = ma_context_init(nullptr, 0, &cfg, &e.context);
        if (r != MA_SUCCESS)
        {
            set_error(std::string("no audio system: ") + ma_result_description(r));
            return false;
        }
        e.context_ok = true;
        return true;
    }

    // Linux: PulseAudio / PipeWire list every output's "Monitor of ..." among the sources. It records what the speakers
    // play: taken as the microphone, everybody's voices would be sent back to them. Its id ends in ".monitor"
#if defined(__linux__) && !defined(__ANDROID__)
    bool is_monitor_id(const char *id)
    {
        const char *suffix = ".monitor";
        const size_t n = id ? std::strlen(id) : 0, m = std::strlen(suffix);
        return n >= m && std::strcmp(id + n - m, suffix) == 0;
    }
#endif

    bool is_speaker_monitor(const ma_context &context, const ma_device_info &info)
    {
#if defined(__linux__) && !defined(__ANDROID__)
        return context.backend == ma_backend_pulseaudio && is_monitor_id(info.id.pulse);
#else
        (void)context;
        (void)info;
        return false;
#endif
    }

    void devices_refresh()
    {
        Engine &e = g_engine;
        e.capture_devices.clear();
        if (!context_ensure())
            return;
        ma_device_info *play = nullptr, *cap = nullptr;
        ma_uint32 play_count = 0, cap_count = 0;
        if (ma_context_get_devices(&e.context, &play, &play_count, &cap, &cap_count) != MA_SUCCESS)
            return;
        for (ma_uint32 i = 0; i < cap_count && i < 64; i++)
            if (!is_speaker_monitor(e.context, cap[i]))
                e.capture_devices.push_back(cap[i]);
    }

    bool is_virtual(const char *name)
    {
        std::string s(name);
        std::transform(s.begin(), s.end(), s.begin(), [](unsigned char c) { return (char)std::tolower(c); });
        return s.find("steam streaming") != std::string::npos || s.find("virtual") != std::string::npos ||
               s.find("vb-audio") != std::string::npos;
    }

    int device_pick()
    {
        const auto &list = g_engine.capture_devices;
        for (size_t i = 0; i < list.size(); i++)
            if (list[i].isDefault && !is_virtual(list[i].name))
                return (int)i;
        for (size_t i = 0; i < list.size(); i++)
            if (!is_virtual(list[i].name))
                return (int)i;
        return list.empty() ? -1 : 0;
    }

    void engine_release(Engine &e)
    {
        if (e.echo) speex_echo_state_destroy(e.echo);
        if (e.pre) speex_preprocess_state_destroy(e.pre);
        if (e.rnn) rnnoise_destroy(e.rnn);
        if (e.enc) opus_encoder_destroy(e.enc);
        e.echo = nullptr;
        e.pre = nullptr;
        e.rnn = nullptr;
        e.enc = nullptr;
    }

    // The device stopped by itself (headset unplugged, default device changed): reopened by maintain()
    void notification_callback(const ma_device_notification *n)
    {
        Engine *e = static_cast<Engine *>(n->pDevice->pUserData);
        if (n->type == ma_device_notification_type_stopped && !e->closing.load())
            e->lost.store(true);
#if defined(__linux__) && !defined(__ANDROID__)
        // The microphone was unplugged and PulseAudio moved the recording to a speaker monitor: reopen (listening only
        // when there is no other microphone). Called on PulseAudio's own thread, where asking the stream is allowed
        if (n->type == ma_device_notification_type_rerouted && !e->closing.load() &&
            n->pDevice->pContext->backend == ma_backend_pulseaudio && n->pDevice->pulse.pStreamCapture != nullptr &&
            n->pDevice->pContext->pulse.pa_stream_get_device_name != nullptr)
        {
            using get_device_name = const char *(*)(void *);
            const auto fn = reinterpret_cast<get_device_name>(n->pDevice->pContext->pulse.pa_stream_get_device_name);
            if (is_monitor_id(fn(n->pDevice->pulse.pStreamCapture)))
                e->lost.store(true);
        }
#endif
    }

    void rings_uninit(Engine &e)
    {
        ma_pcm_rb_uninit(&e.cap_rb);
        ma_pcm_rb_uninit(&e.ref_rb);
        ma_pcm_rb_uninit(&e.out_rb);
    }

    // Opens the device and starts the worker (g_dev_mutex held). With the microphone (duplex), else speakers only:
    // no microphone, the system refuses it, or LISTEN_ONLY. 0 = with the microphone, 1 = listening only, < 0 = error
    int engine_open(Engine &e, int device)
    {
        devices_refresh();
        if (!e.context_ok)
            return -1;
        int index = device >= 0 ? device : device_pick();
        if (index >= (int)e.capture_devices.size())
            index = -1;

        // Processing
        int err = 0;
        e.echo = speex_echo_state_init(k_frame, k_echo_tail);
        int rate = k_rate;
        speex_echo_ctl(e.echo, SPEEX_ECHO_SET_SAMPLING_RATE, &rate);
        e.pre = speex_preprocess_state_init(k_frame, k_rate);
        float agc_level = 12000; // where speech ends up (of 32768)
        speex_preprocess_ctl(e.pre, SPEEX_PREPROCESS_SET_AGC_LEVEL, &agc_level);
        int max_gain = 30; // dB: a very quiet microphone is raised at most 30x
        speex_preprocess_ctl(e.pre, SPEEX_PREPROCESS_SET_AGC_MAX_GAIN, &max_gain);
        int off = 0; // (its VAD is off by default: setting it only prints a warning)
        speex_preprocess_ctl(e.pre, SPEEX_PREPROCESS_SET_DEREVERB, &off);
        e.pre_agc = -1;
        e.pre_denoise = -1;
        e.pre_echo = false;
        e.rnn = rnnoise_create(nullptr);
        e.enc = opus_encoder_create(k_rate, 1, OPUS_APPLICATION_VOIP, &err);
        if (!e.echo || !e.pre || !e.rnn || !e.enc)
        {
            engine_release(e);
            set_error("voice processing could not start");
            return -2;
        }
        e.bitrate = (int)opt(MIC_OPTION::BITRATE);
        opus_encoder_ctl(e.enc, OPUS_SET_BITRATE(e.bitrate));
        opus_encoder_ctl(e.enc, OPUS_SET_SIGNAL(OPUS_SIGNAL_VOICE));
        opus_encoder_ctl(e.enc, OPUS_SET_INBAND_FEC(1));
        opus_encoder_ctl(e.enc, OPUS_SET_PACKET_LOSS_PERC(10));
        opus_encoder_ctl(e.enc, OPUS_SET_COMPLEXITY(5)); // phones too
        e.hangover = 0;

        ma_pcm_rb_init(ma_format_f32, 1, k_ring_frames, nullptr, nullptr, &e.cap_rb);
        ma_pcm_rb_init(ma_format_f32, 1, k_ring_frames, nullptr, nullptr, &e.ref_rb);
        ma_pcm_rb_init(ma_format_f32, 1, k_ring_frames, nullptr, nullptr, &e.out_rb);
        float zero[k_frame * 2] = {};
        rb_write(&e.out_rb, zero, k_frame * 2); // 40 ms ahead of the speakers

        ma_result r = MA_ERROR;
        std::string mic_problem;
        const bool want_mic = opt(MIC_OPTION::LISTEN_ONLY) < 0.5;
        if (!want_mic)
            mic_problem = "";
        else if (e.capture_devices.empty())
            mic_problem = "no microphone";
        else
        {
            ma_device_config cfg = ma_device_config_init(ma_device_type_duplex);
            // The system's default microphone is opened as "the default": the system then moves it by itself (a
            // headset plugged in) instead of stopping
            const bool is_default = index >= 0 && e.capture_devices[index].isDefault;
            cfg.capture.pDeviceID = (index >= 0 && !is_default) ? &e.capture_devices[index].id : nullptr;
            cfg.capture.format = ma_format_f32;
            cfg.capture.channels = 1;
            cfg.playback.pDeviceID = nullptr;
            cfg.playback.format = ma_format_f32;
            cfg.playback.channels = 1;
            cfg.sampleRate = k_rate;
            cfg.periodSizeInMilliseconds = 10;
            cfg.performanceProfile = ma_performance_profile_low_latency;
            cfg.dataCallback = data_callback;
            cfg.notificationCallback = notification_callback;
            cfg.pUserData = &e;
            if (opt(MIC_OPTION::PLATFORM_VOICE) >= 0.5)
            {
                // Android: the system's voice path (its own echo / noise processing on most phones)
                cfg.aaudio.inputPreset = ma_aaudio_input_preset_voice_communication;
                cfg.opensl.recordingPreset = ma_opensl_recording_preset_voice_communication;
            }
            r = ma_device_init(&e.context, &cfg, &e.device);
            if (r != MA_SUCCESS)
                mic_problem = std::string("the microphone could not open: ") + ma_result_description(r) +
                              " (Android: is RECORD_AUDIO granted?)";
        }
        e.listen_only = (r != MA_SUCCESS);
        if (e.listen_only)
        {
            // Speakers only: the others are still heard
            ma_device_config cfg = ma_device_config_init(ma_device_type_playback);
            cfg.playback.pDeviceID = nullptr;
            cfg.playback.format = ma_format_f32;
            cfg.playback.channels = 1;
            cfg.sampleRate = k_rate;
            cfg.periodSizeInMilliseconds = 10;
            cfg.performanceProfile = ma_performance_profile_low_latency;
            cfg.dataCallback = data_callback;
            cfg.notificationCallback = notification_callback;
            cfg.pUserData = &e;
            r = ma_device_init(&e.context, &cfg, &e.device);
        }
        if (r != MA_SUCCESS)
        {
            rings_uninit(e);
            engine_release(e);
            set_error(std::string("no audio device could open: ") + ma_result_description(r));
            return -3;
        }
        e.current_device = e.listen_only ? -1 : index;
        e.zero_frames.store(0);
        e.lost.store(false);
        e.closing.store(false);
        e.stop.store(false);
        e.worker = std::thread(worker_main, &e);
        r = ma_device_start(&e.device);
        if (r != MA_SUCCESS)
        {
            e.closing.store(true);
            ma_device_uninit(&e.device);
            e.stop.store(true);
            e.worker.join();
            rings_uninit(e);
            engine_release(e);
            e.closing.store(false);
            set_error(std::string("audio could not start: ") + ma_result_description(r));
            return -4;
        }
        e.running = true;
        set_error(e.listen_only && want_mic ? mic_problem + ": listening only" : "");
        return e.listen_only ? 1 : 0;
    }

    // Stops the device and the worker (g_dev_mutex held). clear_voices: also forget the voices being played (a
    // reopen keeps them and their decoders, so nobody has to resend anything)
    void engine_close(Engine &e, bool clear_voices)
    {
        e.closing.store(true);
        ma_device_uninit(&e.device); // stops the callback for good
        e.stop.store(true);
        if (e.worker.joinable())
            e.worker.join();
        rings_uninit(e);
        engine_release(e);
        e.running = false;
        e.listen_only = false;
        e.current_device = -1;
        e.closing.store(false);
        g_level.store(0);
        g_voice.store(false);
        g_transmitting.store(false);
        std::lock_guard<std::mutex> lock(g_mutex);
        g_packets.clear();
        g_pcm.clear();
        if (clear_voices)
        {
            for (auto &kv : g_peers)
                if (kv.second.dec)
                    opus_decoder_destroy(kv.second.dec);
            g_peers.clear();
        }
        else
        {
            for (auto &kv : g_peers)
            {
                kv.second.packets.clear();
                kv.second.playing = false;
            }
        }
    }

    // Called by the functions GML calls every step: a device that stopped by itself is reopened on the new default
    void maintain()
    {
        Engine &e = g_engine;
#if defined(__ANDROID__)
        // Android silences a recording started while the app is not in front: the microphone opened while the
        // permission question was closing gives exact zeros for good (Pixel 9, 2026-12-22). A real microphone always
        // has some noise, so 1.5 s of pure zeros means "silenced": reopen it, at most 3 times per mic_start (the
        // system's "microphone access" switch also gives zeros)
        if (e.running && !e.listen_only && e.silence_reopens < 3 && e.zero_frames.load() >= (ma_uint32)(k_rate * 3 / 2))
        {
            e.zero_frames.store(0);
            e.silence_reopens++;
            e.lost.store(true);
        }
#endif
        if (!e.lost.load())
            return;
        std::lock_guard<std::mutex> lock(g_dev_mutex);
        if (!e.running || !e.lost.load())
            return;
        engine_close(e, false);
        engine_open(e, -1);
        e.restarts++;
    }
}

std::int32_t mic_device_count()
{
    options_init();
    std::lock_guard<std::mutex> lock(g_dev_mutex);
    devices_refresh();
    return (std::int32_t)g_engine.capture_devices.size();
}

std::string mic_device_name(std::int32_t index)
{
    std::lock_guard<std::mutex> lock(g_dev_mutex);
    if (g_engine.capture_devices.empty())
        devices_refresh();
    if (index < 0 || index >= (std::int32_t)g_engine.capture_devices.size())
        return "";
    return g_engine.capture_devices[index].name;
}

std::int32_t mic_device_default()
{
    std::lock_guard<std::mutex> lock(g_dev_mutex);
    if (g_engine.capture_devices.empty())
        devices_refresh();
    for (size_t i = 0; i < g_engine.capture_devices.size(); i++)
        if (g_engine.capture_devices[i].isDefault)
            return (std::int32_t)i;
    return -1;
}

std::int32_t mic_device_pick()
{
    std::lock_guard<std::mutex> lock(g_dev_mutex);
    if (g_engine.capture_devices.empty())
        devices_refresh();
    return device_pick();
}

bool mic_stop()
{
    std::lock_guard<std::mutex> lock(g_dev_mutex);
    Engine &e = g_engine;
    if (!e.running)
        return false;
    engine_close(e, true);
    return true;
}

std::int32_t mic_start(std::int32_t device)
{
    options_init();
    std::lock_guard<std::mutex> lock(g_dev_mutex);
    Engine &e = g_engine;
    if (e.running)
        engine_close(e, true);
    e.restarts = 0;
    e.silence_reopens = 0;
    return engine_open(e, device);
}

bool mic_listen_only()
{
    std::lock_guard<std::mutex> lock(g_dev_mutex);
    return g_engine.running && g_engine.listen_only;
}

std::int32_t mic_device_current()
{
    std::lock_guard<std::mutex> lock(g_dev_mutex);
    return g_engine.running ? g_engine.current_device : -1;
}

std::int32_t mic_restarts()
{
    std::lock_guard<std::mutex> lock(g_dev_mutex);
    return g_engine.restarts;
}

bool mic_is_running()
{
    std::lock_guard<std::mutex> lock(g_dev_mutex);
    return g_engine.running;
}

std::string mic_error()
{
    std::lock_guard<std::mutex> lock(g_mutex);
    return g_error;
}

bool mic_set_option(std::int32_t option, double value)
{
    options_init();
    if (option < 0 || option >= k_options || !std::isfinite(value))
        return false;
    g_option[option].store(value);
    return true;
}

double mic_get_option(std::int32_t option)
{
    options_init();
    if (option < 0 || option >= k_options)
        return 0;
    return opt(option);
}

std::int32_t mic_packet_next(GMBuffer out, std::int32_t out_offset)
{
    maintain();
    std::lock_guard<std::mutex> lock(g_mutex);
    if (g_packets.empty())
        return 0;
    const OutPacket &p = g_packets.front();
    if (!fits(out, out_offset, (std::int64_t)p.data.size()))
        return OPUS_BAD_ARG;
    std::memcpy(static_cast<unsigned char *>(out.data()) + out_offset, p.data.data(), p.data.size());
    g_last_seq = p.seq;
    const std::int32_t n = (std::int32_t)p.data.size();
    g_packets.pop_front();
    return n;
}

std::int32_t mic_packet_seq()
{
    std::lock_guard<std::mutex> lock(g_mutex);
    return g_last_seq;
}

std::int32_t mic_pcm_next(GMBuffer out, std::int32_t out_offset)
{
    std::lock_guard<std::mutex> lock(g_mutex);
    if (g_pcm.empty())
        return 0;
    const std::int64_t bytes = k_frame * (std::int64_t)sizeof(std::int16_t);
    if (!fits(out, out_offset, bytes))
        return OPUS_BAD_ARG;
    std::memcpy(static_cast<unsigned char *>(out.data()) + out_offset, g_pcm.front().data(), (size_t)bytes);
    g_pcm.pop_front();
    return (std::int32_t)bytes;
}

double mic_level()
{
    maintain();
    return g_level.load(std::memory_order_relaxed);
}

bool mic_voice()
{
    return g_voice.load(std::memory_order_relaxed);
}

bool mic_transmitting()
{
    return g_transmitting.load(std::memory_order_relaxed);
}

bool mic_peer_packet(std::string_view peer, std::int32_t seq, GMBuffer packet, std::int32_t packet_offset,
                       std::int32_t packet_bytes)
{
    maintain();
    if (packet_bytes <= 0 || packet_bytes > k_max_packet || !fits(packet, packet_offset, packet_bytes))
        return false;
    if (!mic_is_running())
        return false;
    const unsigned char *data = static_cast<const unsigned char *>(packet.data()) + packet_offset;
    std::lock_guard<std::mutex> lock(g_mutex);
    if (g_peers.size() >= 64 && g_peers.find(std::string(peer)) == g_peers.end())
        return false;
    Peer &p = g_peers[std::string(peer)];
    if (p.dec == nullptr)
    {
        int err = 0;
        p.dec = opus_decoder_create(k_rate, 1, &err);
        if (p.dec == nullptr)
            return false;
    }
    // Sequence numbers wrap at 65536: place this one next to the highest seen
    const std::uint16_t s16 = (std::uint16_t)seq;
    std::int64_t s = s16;
    if (p.highest >= 0)
        s = p.highest + (std::int16_t)(std::uint16_t)(s16 - (std::uint16_t)p.highest);
    if (p.playing && s < p.next)
        return false; // late: its moment has passed
    p.packets[s].assign(data, data + packet_bytes);
    while (p.packets.size() > 100)
        p.packets.erase(p.packets.begin());
    p.highest = std::max(p.highest, s);
    return true;
}

bool mic_peer_remove(std::string_view peer)
{
    std::lock_guard<std::mutex> lock(g_mutex);
    auto it = g_peers.find(std::string(peer));
    if (it == g_peers.end())
        return false;
    if (it->second.dec)
        opus_decoder_destroy(it->second.dec);
    g_peers.erase(it);
    return true;
}

double mic_peer_level(std::string_view peer)
{
    std::lock_guard<std::mutex> lock(g_mutex);
    auto it = g_peers.find(std::string(peer));
    return it == g_peers.end() ? 0.0 : (double)it->second.level;
}

bool mic_peer_set_volume(std::string_view peer, double volume)
{
    if (!std::isfinite(volume) || volume < 0)
        return false;
    std::lock_guard<std::mutex> lock(g_mutex);
    auto it = g_peers.find(std::string(peer));
    if (it == g_peers.end())
        return false;
    it->second.volume = (float)volume;
    return true;
}
