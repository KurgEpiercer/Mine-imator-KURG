/// action_setting_default_project_tempo(value, add)
/// @arg value
/// @arg add

function action_setting_default_project_tempo(val, add)
{
	setting_default_project_tempo = clamp(round(setting_default_project_tempo * add + val), 1, 120)
}
