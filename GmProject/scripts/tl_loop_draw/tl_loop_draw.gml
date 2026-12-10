/// tl_loop_draw(timeline, x, y, width, height)
/// @arg timeline
/// @arg x
/// @arg y
/// @arg width
/// @arg height
/// @desc KURG loops: see-through boxes over each loop section and a fainter one over where it repeats.

function tl_loop_draw(tl, xx, yy, w, h)
{
	var list = tl.keyframe_list;
	var n = ds_list_size(list);
	
	for (var k = 0; k < n; k++)
	{
		if (list[|k].value[e_value.LOOP_START] == 0)
			continue
		
		// Find this loop's end key (same pairing as tl_loop_time)
		var e = k + 1;
		while (e < n && !list[|e].value[e_value.LOOP_END] && list[|e].value[e_value.LOOP_START] == 0)
			e++
		if (e >= n || !list[|e].value[e_value.LOOP_END])
			continue
		
		var x1 = xx + list[|k].position * timeline_zoom - timeline.hor_scroll.value;
		var x2 = xx + list[|e].position * timeline_zoom - timeline.hor_scroll.value;
		var x3 = (e + 1 < n ? xx + list[|e + 1].position * timeline_zoom - timeline.hor_scroll.value : xx + w);
		var pingpong = (list[|k].value[e_value.LOOP_START] == 2);
		
		var a = max(x1, xx);
		var b = min(x2, xx + w);
		if (b > a)
			draw_box(a, yy, b - a, h, false, c_accent, 0.22)
		
		a = max(x2, xx)
		b = min(x3, xx + w)
		if (b > a)
			draw_box(a, yy, b - a, h, false, c_accent, (pingpong ? 0.12 : 0.08))
		
		// Solid edges mark where the loop starts and ends
		if (x1 >= xx && x1 < xx + w)
			draw_box(x1, yy, 1, h, false, c_accent, 0.7)
		if (x2 >= xx && x2 < xx + w)
			draw_box(x2, yy, 1, h, false, c_accent, 0.7)
		
		k = e - 1
	}
}
