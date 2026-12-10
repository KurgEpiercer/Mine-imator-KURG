/// action_tl_frame_smooth_tension(value, add)
/// @arg value
/// @arg add
/// @desc KURG: Smooth/Spline tension of the selected keys (percent, -100..100).

function action_tl_frame_smooth_tension(val, add)
{
	tl_value_set_start(action_tl_frame_smooth_tension, true)
	tl_value_set(e_value.SMOOTH_TENSION, val / 100, add)
	tl_value_set_done()
}

/// action_tl_frame_smooth_bias(value, add)
/// @desc KURG: Smooth/Spline bias of the selected keys (percent, -100 anticipation .. 100 follow-through).
function action_tl_frame_smooth_bias(val, add)
{
	tl_value_set_start(action_tl_frame_smooth_bias, true)
	tl_value_set(e_value.SMOOTH_BIAS, val / 100, add)
	tl_value_set_done()
}
