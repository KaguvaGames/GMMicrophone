// GMMicrophone demo: a small immediate-mode UI (Draw GUI only), shared by every demo page.

#macro MIC_COL_BG      make_colour_rgb(22, 26, 32)
#macro MIC_COL_PANEL   make_colour_rgb(34, 40, 50)
#macro MIC_COL_BTN     make_colour_rgb(50, 58, 72)
#macro MIC_COL_BTN_HOT make_colour_rgb(68, 80, 100)
#macro MIC_COL_ACCENT  make_colour_rgb(80, 210, 160)
#macro MIC_COL_WARN    make_colour_rgb(255, 180, 70)
#macro MIC_COL_BAD     make_colour_rgb(255, 90, 90)
#macro MIC_COL_TEXT    make_colour_rgb(230, 232, 238)
#macro MIC_COL_DIM     make_colour_rgb(140, 146, 160)

function mic_ui_text(_x, _y, _text, _col = MIC_COL_TEXT, _halign = fa_left)
{
    draw_set_halign(_halign);
    draw_set_valign(fa_top);
    draw_set_colour(_col);
    draw_text(_x, _y, _text);
    draw_set_halign(fa_left);
}

function mic_ui_panel(_x, _y, _w, _h)
{
    draw_set_colour(MIC_COL_PANEL);
    draw_set_alpha(0.92);
    draw_rectangle(_x, _y, _x + _w, _y + _h, false);
    draw_set_alpha(1);
}

/// A button; returns true on the frame it is clicked. `_on` draws it highlighted (a selected option).
function mic_ui_button(_x, _y, _w, _h, _label, _on = false)
{
    var _mx = device_mouse_x_to_gui(0), _my = device_mouse_y_to_gui(0);
    var _hot = point_in_rectangle(_mx, _my, _x, _y, _x + _w, _y + _h);
    draw_set_colour(_on ? MIC_COL_ACCENT : (_hot ? MIC_COL_BTN_HOT : MIC_COL_BTN));
    draw_roundrect_ext(_x, _y, _x + _w, _y + _h, 8, 8, false);
    mic_ui_text(_x + _w / 2, _y + (_h - string_height("A")) / 2, _label, _on ? c_black : MIC_COL_TEXT, fa_center);
    return _hot && mouse_check_button_pressed(mb_left);
}

/// An on / off button for a MIC_OPTION: flips it when clicked; returns true when it changed
function mic_ui_option_toggle(_x, _y, _w, _label, _option)
{
    var _on = mic_get_option(_option) >= 0.5;
    if (mic_ui_button(_x, _y, _w, 32, _label + (_on ? ": on" : ": off"), _on))
    {
        mic_set_option(_option, _on ? 0 : 1);
        return true;
    }
    return false;
}

/// A horizontal slider; returns the (possibly changed) value. `_fmt`: decimals shown.
function mic_ui_slider(_x, _y, _w, _label, _value, _min, _max, _fmt = 2)
{
    static __drag = "";
    var _mx = device_mouse_x_to_gui(0), _my = device_mouse_y_to_gui(0);
    var _key = _label + "@" + string(_x) + "," + string(_y);
    var _ty = _y + 26;
    if (mouse_check_button_pressed(mb_left) && point_in_rectangle(_mx, _my, _x - 6, _ty - 10, _x + _w + 6, _ty + 10)) __drag = _key;
    if (!mouse_check_button(mb_left) && __drag == _key) __drag = "";
    if (__drag == _key) _value = lerp(_min, _max, clamp((_mx - _x) / _w, 0, 1));

    mic_ui_text(_x, _y, _label + ": " + string_format(_value, 1, _fmt), MIC_COL_TEXT);
    draw_set_colour(MIC_COL_BTN);
    draw_rectangle(_x, _ty - 3, _x + _w, _ty + 3, false);
    var _k = _x + _w * clamp((_value - _min) / (_max - _min), 0, 1);
    draw_set_colour(MIC_COL_ACCENT);
    draw_rectangle(_x, _ty - 3, _k, _ty + 3, false);
    draw_circle(_k, _ty, 8, false);
    return _value;
}

/// A slider bound to a MIC_OPTION
function mic_ui_option_slider(_x, _y, _w, _label, _option, _min, _max, _fmt = 2)
{
    var _v = mic_get_option(_option);
    var _n = mic_ui_slider(_x, _y, _w, _label, _v, _min, _max, _fmt);
    if (_n != _v) mic_set_option(_option, _n);
}

/// A meter bar (0..1) with a label; `_mark` draws a threshold line
function mic_ui_meter(_x, _y, _w, _label, _value, _col = MIC_COL_ACCENT, _mark = -1)
{
    mic_ui_text(_x, _y, _label + ": " + string_format(_value, 1, 3), MIC_COL_DIM);
    draw_set_colour(MIC_COL_BTN);
    draw_rectangle(_x, _y + 22, _x + _w, _y + 34, false);
    draw_set_colour(_col);
    draw_rectangle(_x, _y + 22, _x + _w * clamp(_value, 0, 1), _y + 34, false);
    if (_mark >= 0)
    {
        draw_set_colour(c_white);
        draw_line(_x + _w * _mark, _y + 18, _x + _w * _mark, _y + 38);
    }
}

/// A round indicator light
function mic_ui_light(_x, _y, _label, _on, _col = MIC_COL_ACCENT)
{
    draw_set_colour(_on ? _col : MIC_COL_BTN);
    draw_circle(_x + 8, _y + 10, 8, false);
    mic_ui_text(_x + 24, _y, _label, _on ? MIC_COL_TEXT : MIC_COL_DIM);
}

/// Draws signed 16-bit samples (an array of reals) as a waveform in a box
function mic_ui_wave(_x, _y, _w, _h, _samples, _col = MIC_COL_ACCENT, _label = "")
{
    mic_ui_panel(_x, _y, _w, _h);
    if (_label != "") mic_ui_text(_x + 6, _y + 4, _label, MIC_COL_DIM);
    var _n = array_length(_samples);
    if (_n < 2) return;
    draw_set_colour(_col);
    var _mid = _y + _h / 2, _step = _n / _w;
    var _px = _x, _py = _mid;
    for (var _i = 0; _i < _w; _i++)
    {
        var _s = _samples[min(_n - 1, floor(_i * _step))];
        var _ny = _mid - clamp(_s / 32768, -1, 1) * (_h / 2 - 4);
        if (_i > 0) draw_line(_px, _py, _x + _i, _ny);
        _px = _x + _i;
        _py = _ny;
    }
}

/// Title and help line, common to every demo page
function mic_draw_header(_title, _help)
{
    mic_ui_text(24, 14, _title, MIC_COL_ACCENT);
    mic_ui_text(24, 38, _help, MIC_COL_DIM);
    if (os_type == os_ios || os_type == os_android)   // no ESC key there: a button
    {
        var _bx = display_get_gui_width() - 190;
        draw_set_alpha(0.25);
        draw_roundrect(_bx, 4, _bx + 182, 50, false);
        draw_set_alpha(1);
        mic_ui_text(_bx + 91, 14, "Back to menu", MIC_COL_DIM, fa_center);
        if (mouse_check_button_pressed(mb_left) && point_in_rectangle(device_mouse_x_to_gui(0), device_mouse_y_to_gui(0), _bx, 0, _bx + 190, 54)) room_goto(rm_mic_menu);
    }
    else mic_ui_text(display_get_gui_width() - 24, 14, "ESC: back to the menu", MIC_COL_DIM, fa_right);
}

/// Reads `_bytes` bytes of signed 16-bit samples from a buffer the extension wrote, into an array
/// (buffer_read, never buffer_peek / buffer_copy on what the extension filled)
function mic_buffer_to_samples(_buf, _offset, _bytes)
{
    var _n = _bytes div 2;
    var _out = array_create(_n, 0);
    buffer_seek(_buf, buffer_seek_start, _offset);
    for (var _i = 0; _i < _n; _i++) _out[_i] = buffer_read(_buf, buffer_s16);
    return _out;
}

/// Best normalised correlation between `_a` and `_b` shifted by 0.._max_lag samples (the codec delays its output)
function mic_correlation(_a, _b, _from, _max_lag, _lag_step = 4)
{
    var _best = 0;
    var _n = min(array_length(_a), array_length(_b) - _max_lag);
    for (var _lag = 0; _lag <= _max_lag; _lag += _lag_step)
    {
        var _sxy = 0, _sxx = 0, _syy = 0;
        for (var _i = _from; _i < _n; _i += 3)
        {
            var _y = _b[_i + _lag];
            _sxy += _a[_i] * _y;
            _sxx += _a[_i] * _a[_i];
            _syy += _y * _y;
        }
        if (_sxx > 0 && _syy > 0) _best = max(_best, _sxy / sqrt(_sxx * _syy));
    }
    return _best;
}

/// `_count` values of `_array` from `_from` (fewer at the end)
function mic_array_part(_array, _from, _count)
{
    var _n = clamp(array_length(_array) - _from, 0, _count);
    var _out = array_create(_n, 0);
    array_copy(_out, 0, _array, _from, _n);
    return _out;
}
