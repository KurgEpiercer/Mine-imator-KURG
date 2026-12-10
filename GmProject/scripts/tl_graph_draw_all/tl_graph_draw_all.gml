/// tl_graph_draw_all(timeline, x, y, width, height, starttime, axisoffsets, axiscolors)
/// @desc KURG graph "All" tab: every shown position/rotation/scale curve, each scaled to fit on its own,
/// so the overall motion and timing can be compared. View only (keys are edited on the other tabs).
/// Position is drawn strongest, then rotation, then scale.

function tl_graph_draw_all(tl, px, py, pw, ph, startpos, axisoff, axiscolor)
{
	var groupfirst = [e_value.POS_X, e_value.ROT_X, e_value.SCA_X];
	var grouptypes = [e_value_type.TRANSFORM_POS, e_value_type.TRANSFORM_ROT, e_value_type.TRANSFORM_SCA];
	var groupalpha = [0.9, 0.6, 0.35];
	var scount = floor(pw / 2) + 1;
	var list = tl.keyframe_list;
	var n = ds_list_size(list);
	
	tl_loop_draw(tl, px, py, pw, ph)
	
	// Key times
	for (var k = 0; k < n; k++)
	{
		var kx = px + list[|k].position * timeline_zoom - timeline.hor_scroll.value;
		if (kx >= px && kx <= px + pw)
			draw_box(floor(kx), py, 1, ph, false, list[|k].selected ? c_accent : c_border, list[|k].selected ? 0.8 : a_border)
	}
	
	var top = py + 6;
	var hei = ph - 12;
	for (var g = 0; g < 3; g++)
	{
		if (!tl.value_type[grouptypes[g]])
			continue
		for (var a = 0; a < 3; a++)
		{
			if (!timeline_graph_axis[a])
				continue
			var arr = tl_graph_sample(tl, groupfirst[g] + axisoff[a], startpos, 2 / timeline_zoom, scount);
			var vmin = arr[0];
			var vmax = arr[0];
			for (var i = 1; i < scount; i++)
			{
				vmin = min(vmin, arr[i])
				vmax = max(vmax, arr[i])
			}
			if (vmax - vmin < 0.0001) // a still channel adds nothing to the timing picture
				continue
			draw_primitive_begin(pr_linestrip)
			for (var i = 0; i < scount; i++)
				draw_vertex_color(px + i * 2, top + hei - ((arr[i] - vmin) / (vmax - vmin)) * hei, axiscolor[a], groupalpha[g] * draw_get_alpha())
			draw_primitive_end()
		}
	}
}
