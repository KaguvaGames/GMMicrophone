var _w = display_get_gui_width();
mic_ui_text(_w / 2, 60, "GMMicrophone", MIC_COL_ACCENT, fa_center);
mic_ui_text(_w / 2, 88, "Microphone capture, voice processing and voice playback, plus the Opus codec  |  " + mic_opus_version(), MIC_COL_DIM, fa_center);
mic_ui_text(_w / 2, 112, "Use headphones on the Voices page, or turn on echo cancellation.", MIC_COL_TEXT, fa_center);

var _y = 170;
for (var _i = 0; _i < array_length(pages); _i++)
{
    var _p = pages[_i];
    if (mic_ui_button(_w / 2 - 330, _y, 280, 52, string(_i + 1) + ".  " + _p[0])) room_goto(_p[1]);
    draw_set_colour(MIC_COL_DIM);
    draw_text_ext(_w / 2 - 30, _y + 4, _p[2], 20, 600);
    _y += 72;
}
mic_ui_text(_w / 2, _y + 20, "ESC quits.  libopus, speexdsp, RNNoise (BSD), miniaudio (public domain / MIT-0).", MIC_COL_DIM, fa_center);
