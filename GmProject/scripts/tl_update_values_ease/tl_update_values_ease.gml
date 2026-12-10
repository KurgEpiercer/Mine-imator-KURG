/// tl_update_values_ease(valueid)
/// @arg valueid

function tl_update_values_ease(vid)
{
	var oldval, curval, nextval, val;
	oldval = value[vid]
	
	if (keyframe_animate)
	{
		curval = keyframe_current_values[vid]
		nextval = keyframe_next_values[vid]
		
		// KURG per-axis transition overrides the key's main transition for this channel
		var tv = tl_axis_trans_vid(vid);
		if (tv >= 0 && keyframe_current_values[tv] != "")
		{
			var p = tl_key_trans(keyframe_current_values, tv);
			if ((oldval = curval) && (oldval = nextval) && p[0] != "spline")
				return 0
			val = tl_axis_trans_value(vid, p, curval, nextval)
		}
		else
		{
			if ((oldval = curval) && (oldval = nextval) && keyframe_current_values[e_value.TRANSITION] != "spline")
				return 0
			
			val = tl_value_interpolate(vid, keyframe_progress_ease, curval, nextval, keyframe_current_values[e_value.TRANSITION] = "smooth" || keyframe_current_values[e_value.TRANSITION] = "spline")
		}
	}
	else if (keyframe_next)
		val = keyframe_next_values[vid]
	else
		val = value_default[vid]
	
	if (oldval != val)
	{
		update_matrix = true
		value[vid] = val
	}
}
