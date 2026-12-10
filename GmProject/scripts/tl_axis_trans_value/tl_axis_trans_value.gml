/// tl_axis_trans_value(valueid, params, valuestart, valueend)
/// @arg valueid
/// @arg params from tl_key_trans
/// @arg valuestart
/// @arg valueend
/// @desc KURG per-axis transitions: one channel's value between the current and next key (track scope, like tl_value_interpolate).

function tl_axis_trans_value(vid, p, v1, v2)
{
	var tr = p[0];
	if (tr == "smooth" || tr == "spline")
	{
		tl_update_values_smooth()
		var q = tl_key_trans(keyframe_next_values, tl_axis_trans_vid(vid));
		if (tr == "spline")
			return spline_curve(keyframe_smooth_before.value[vid], v1, v2, keyframe_smooth_after.value[vid], keyframe_progress, p[5], p[6], q[5], q[6])
		return smooth_curve(keyframe_smooth_before.value[vid], v1, v2, keyframe_smooth_after.value[vid], keyframe_smooth_h0, keyframe_smooth_h1, keyframe_smooth_h2, keyframe_progress, p[5], p[6], q[5], q[6])
	}
	var e;
	if (tr == "bezier")
		e = ease_bezier_curve([0, 0], [p[1], p[2]], [p[3], p[4]], [1, 1], keyframe_progress)
	else
		e = ease(tr, keyframe_progress)
	return v1 + e * (v2 - v1)
}
