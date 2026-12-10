/// tl_graph_sample(timeline, valueid, starttime, timestep, count)
/// @arg timeline
/// @arg valueid
/// @arg starttime
/// @arg timestep
/// @arg count
/// @desc Evaluates one keyed channel at count evenly spaced times without changing the track's live values.
/// Walks the keys once (segment data is cached per segment), so a whole curve costs O(keys + samples).
/// Mirrors tl_update_values for Instant/Linear/Ease/Bezier/Smooth/Spline (seamless repeat is not wrapped; KURG loops are).

function tl_graph_sample(tl, vid, t0, dt, count)
{
	var out = array_create(count, 0);
	var list = tl.keyframe_list;
	var n = ds_list_size(list);
	if (n == 0)
	{
		var v0 = tl.value[vid];
		for (var i = 0; i < count; i++)
			out[i] = v0
		return out
	}

	var firstval = list[|0].value[vid];
	var lastval = list[|n - 1].value[vid];
	var ci = -1;
	var segci = -2;
	var curpos = 0;
	var h1 = 0;
	var v1 = 0;
	var v2 = 0;
	var tr = "";
	var mode = 0; // 0 ease, 1 bezier, 2 smooth, 3 spline
	var bx1 = 0;
	var by1 = 0;
	var bx2 = 0;
	var by2 = 0;
	var vb = 0;
	var va = 0;
	var h0 = 0;
	var h2 = 0;
	var st1 = 0;
	var sb1 = 0;
	var st2 = 0;
	var sb2 = 0;
	var tv = tl_axis_trans_vid(vid); // KURG per-axis transitions

	for (var i = 0; i < count; i++)
	{
		var t = tl_loop_time(tl, t0 + i * dt);
		if (ci >= 0 && t < list[|ci].position) // a loop wrapped back: walk the keys again
		{
			ci = -1
			segci = -2
		}
		while (ci + 1 < n && list[|ci + 1].position <= t)
			ci++

		if (ci < 0)
		{
			out[i] = firstval
			continue
		}
		if (ci >= n - 1)
		{
			out[i] = lastval
			continue
		}

		// Entered a new segment: read its keys once
		if (ci != segci)
		{
			segci = ci
			var cur = list[|ci];
			var nxt = list[|ci + 1];
			curpos = cur.position
			h1 = nxt.position - cur.position
			v1 = cur.value[vid]
			v2 = nxt.value[vid]
			var ptr = tl_key_trans(cur.value, tv);
			tr = ptr[0]
			mode = 0
			if (cur.value[e_value.PARENT_TARGET] != nxt.value[e_value.PARENT_TARGET])
				mode = 4 // parent switch: hold
			else if (tr == "bezier")
			{
				mode = 1
				bx1 = ptr[1]
				by1 = ptr[2]
				bx2 = ptr[3]
				by2 = ptr[4]
			}
			else if (tr == "smooth" || tr == "spline")
			{
				mode = (tr == "spline" ? 3 : 2)
				var before = cur;
				var after = nxt;
				if (ci > 0 && list[|ci - 1].value[e_value.PARENT_TARGET] == cur.value[e_value.PARENT_TARGET])
					before = list[|ci - 1]
				if (ci + 2 < n && list[|ci + 2].value[e_value.PARENT_TARGET] == cur.value[e_value.PARENT_TARGET])
					after = list[|ci + 2]
				vb = before.value[vid]
				va = after.value[vid]
				h0 = cur.position - before.position
				h2 = after.position - nxt.position
				var pnx = tl_key_trans(nxt.value, tv);
				st1 = ptr[5]
				sb1 = ptr[6]
				st2 = pnx[5]
				sb2 = pnx[6]
			}
		}

		var p = 0;
		if (h1 > 0)
			p = (t - curpos) / h1

		if (mode == 4)
			out[i] = v1
		else if (mode == 3)
			out[i] = spline_curve(vb, v1, v2, va, p, st1, sb1, st2, sb2)
		else if (mode == 2)
			out[i] = smooth_curve(vb, v1, v2, va, h0, h1, h2, p, st1, sb1, st2, sb2)
		else if (mode == 1)
			out[i] = v1 + tl_graph_bezier(bx1, by1, bx2, by2, p) * (v2 - v1)
		else
			out[i] = v1 + ease(tr, p) * (v2 - v1)
	}

	return out
}
