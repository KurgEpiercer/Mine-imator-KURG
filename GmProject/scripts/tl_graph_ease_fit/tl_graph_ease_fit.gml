/// tl_graph_ease_fit(timeline, keyindex, valueid)
/// @arg timeline
/// @arg keyindex
/// @arg valueid
/// @desc Least-squares Bezier ease (control X fixed at 1/3 and 2/3) matching the segment's current normalized curve.
/// Returns [ease in y, ease out y]. With these X values the Bezier is an exact polynomial in progress.

function tl_graph_ease_fit(tl, ci, vid)
{
	var cur = tl.keyframe_list[|ci];
	var nxt = tl.keyframe_list[|ci + 1];
	var v1 = cur.value[vid];
	var dv = nxt.value[vid] - v1;
	var len = nxt.position - cur.position;
	if (dv == 0 || len <= 0)
		return [1 / 3, 2 / 3]

	var a11 = 0;
	var a12 = 0;
	var a22 = 0;
	var b1 = 0;
	var b2 = 0;
	for (var i = 1; i < 20; i++)
	{
		var u = i / 20;
		var r = (tl_graph_value(tl, vid, cur.position + u * len) - v1) / dv - u * u * u;
		var c1 = 3 * (1 - u) * (1 - u) * u;
		var c2 = 3 * (1 - u) * u * u;
		a11 += c1 * c1
		a12 += c1 * c2
		a22 += c2 * c2
		b1 += c1 * r
		b2 += c2 * r
	}
	var det = a11 * a22 - a12 * a12;
	if (abs(det) < 0.0000001)
		return [1 / 3, 2 / 3]
	return [clamp((b1 * a22 - b2 * a12) / det, -3, 4), clamp((a11 * b2 - a12 * b1) / det, -3, 4)]
}
