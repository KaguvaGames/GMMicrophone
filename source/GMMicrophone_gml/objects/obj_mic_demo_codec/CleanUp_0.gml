free_sounds();
if (record_end > 0) mic_set_option(MIC_OPTION.PCM_TAP, 0);
if (!is_undefined(source)) buffer_delete(source.buf);
if (decoded_buf != -1) buffer_delete(decoded_buf);
buffer_delete(pcm);
