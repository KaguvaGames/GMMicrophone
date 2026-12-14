/// Devices: the capture devices the system lists, and starting the engine on one of them
refresh = function()
{
    count = mic_device_count(); // reads the system's list again: not every frame
    names = [];
    for (var _i = 0; _i < count; _i++) array_push(names, mic_device_name(_i));
    def = mic_device_default();
    pick = mic_device_pick();
};
refresh();
