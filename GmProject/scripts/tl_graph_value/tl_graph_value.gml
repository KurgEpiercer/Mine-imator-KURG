/// tl_graph_value(timeline, valueid, time)
/// @arg timeline
/// @arg valueid
/// @arg time
/// @desc Evaluates one keyed channel at one time without changing the track's live values (see tl_graph_sample).

function tl_graph_value(tl, vid, t)
{
	var one = tl_graph_sample(tl, vid, t, 0, 1);
	return one[0]
}
