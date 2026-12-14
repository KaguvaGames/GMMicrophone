// Recording: my processed microphone from the PCM tap (48 kHz mono, 20 ms per call), up to 3 s
if (record_end > 0)
{
    repeat (32)
    {
        if (mic_pcm_next(pcm, 0) <= 0) break;
        buffer_seek(pcm, buffer_seek_start, 0);
        repeat (960) array_push(recording, buffer_read(pcm, buffer_s16));
    }
    if (current_time >= record_end)
    {
        record_end = 0;
        mic_set_option(MIC_OPTION.PCM_TAP, 0);
        use_recording = true;
        run();
    }
}
