function action_setting_fps(value, add)
{
	game_set_speed(gamespeed_fps, clamp(round(game_get_speed(gamespeed_fps) * add + value), 30, 360))
}
