mic_draw_header("Checks", "PASS / FAIL / SKIP for every function and error case. SKIP: this machine can't show it (no microphone).");
var _w = display_get_gui_width(), _h = display_get_gui_height();
if (mic_ui_button(24, 70, 220, 40, running ? "Running..." : "Run all checks") && !running)
{
    runner = new MicTestRunner();
    runner.run_codec();
    running = true;
    scroll = 0;
}
if (is_undefined(runner))
{
    mic_ui_text(24, 130, "Not run yet. The engine checks take about 6 s and use the speakers (a short tone).", MIC_COL_DIM);
    exit;
}
mic_ui_text(264, 80, runner.summary() + (running ? "  (engine checks running...)" : ""), (runner.failed > 0) ? MIC_COL_BAD : MIC_COL_ACCENT);
var _rows = floor((_h - 170) / 22);
var _n = array_length(runner.results);
scroll = min(scroll, max(0, _n - _rows * 2));
for (var _k = 0; _k < _rows * 2; _k++)
{
    var _i = scroll + _k;
    if (_i >= _n) break;
    var _r = runner.results[_i];
    var _x = 24 + (_k div _rows) * (_w / 2);
    var _y = 124 + (_k mod _rows) * 22;
    var _col = (_r.status == "PASS") ? MIC_COL_ACCENT : ((_r.status == "FAIL") ? MIC_COL_BAD : MIC_COL_WARN);
    mic_ui_text(_x, _y, _r.status, _col);
    var _line = _r.name + ((_r.detail != "") ? "  - " + string(_r.detail) : "");
    if (string_length(_line) > 60) _line = string_copy(_line, 1, 58) + "..";
    mic_ui_text(_x + 56, _y, _line, MIC_COL_TEXT);
}
if (_n > _rows * 2) mic_ui_text(_w - 24, 80, "mouse wheel: more", MIC_COL_DIM, fa_right);
