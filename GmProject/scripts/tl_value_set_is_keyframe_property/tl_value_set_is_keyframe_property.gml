/// tl_value_set_is_keyframe_property(script)
/// @arg script
/// @desc KURG: true for edits that describe the keys themselves (how they animate), which apply to all selected keys.
/// Everything else is a pose/value edit and keys the playhead instead (see tl_value_set_start).

function tl_value_set_is_keyframe_property(script)
{
	return (script == action_tl_frame_transition ||
			script == action_tl_frame_ease_all ||
			script == action_tl_frame_ease_set_all ||
			script == action_tl_frame_ease_in ||
			script == action_tl_frame_ease_in_x ||
			script == action_tl_frame_ease_in_y ||
			script == action_tl_frame_ease_out ||
			script == action_tl_frame_ease_out_x ||
			script == action_tl_frame_ease_out_y ||
			script == action_tl_frame_smooth_tension ||
			script == action_tl_frame_smooth_bias ||
			script == action_smear_key)
}
