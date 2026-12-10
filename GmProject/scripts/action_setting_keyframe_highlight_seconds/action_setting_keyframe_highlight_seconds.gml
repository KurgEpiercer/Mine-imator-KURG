/// action_setting_keyframe_highlight_seconds(value, add)
function action_setting_keyframe_highlight_seconds(val, add)
{
	setting_keyframe_highlight_seconds = clamp(round(setting_keyframe_highlight_seconds * add + val), 0, 30)
}
