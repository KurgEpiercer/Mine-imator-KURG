/// action_setting_disable_bend(enable)
/// @arg enable
/// @desc KURG: turn bend off everywhere (limbs stay straight, bend controls hidden). Saved in Preferences.

function action_setting_disable_bend(enable)
{
	setting_disable_bend = enable
	if (enable)
		setting_tool_bend = false
	
	with (obj_timeline)
		update_matrix = true
	render_low_drawing = 0
	tl_update_matrix()
}
