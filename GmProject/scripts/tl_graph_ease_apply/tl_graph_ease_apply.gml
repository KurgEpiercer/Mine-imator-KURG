/// tl_graph_ease_apply(keyframe)
/// @arg keyframe
/// @desc Writes the graph's ease drag (timeline_graph_ease_p) into the key's main transition, or the per-axis overrides of every shown axis.

function tl_graph_ease_apply(kf)
{
	var p = timeline_graph_ease_p;
	var tvs = timeline_graph_ease_tvs;
	if (array_length(tvs) > 0)
	{
		var s = tl_axis_trans_encode(p);
		for (var i = 0; i < array_length(tvs); i++)
			kf.value[tvs[i]] = s
		return 0
	}
	kf.value[e_value.TRANSITION] = p[0]
	kf.value[e_value.EASE_IN_X] = p[1]
	kf.value[e_value.EASE_IN_Y] = p[2]
	kf.value[e_value.EASE_OUT_X] = p[3]
	kf.value[e_value.EASE_OUT_Y] = p[4]
}
