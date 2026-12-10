/// Cache neighboring keys once per track update, including seamless loop neighbors.
function tl_update_values_smooth()
{
	var first = 0;
	var last = ds_list_size(keyframe_list) - 1;
	var cycle = 0;
	var start = 0;
	var finish = app.timeline_length;
	if (app.timeline_region_start != null)
	{
		start = app.timeline_region_start
		finish = app.timeline_region_end
	}
	if (app.timeline_seamless_repeat && app.timeline_marker >= start && app.timeline_marker < finish)
	{
		cycle = finish - start
		while (first < last && keyframe_list[|first].position < start)
			first++
		while (last > first && keyframe_list[|last].position > finish)
			last--
	}
	var current_index = ds_list_find_index(keyframe_list, keyframe_current);
	var next_index = ds_list_find_index(keyframe_list, keyframe_next);
	var before_index = current_index - 1;
	var after_index = next_index + 1;
	if (cycle > 0)
	{
		if (before_index < first)
		{
			before_index = last
			// Region endpoints can represent the same instant in a loop.
			if (keyframe_list[|before_index].position - keyframe_current.position >= cycle)
				before_index--
		}
		if (after_index > last)
		{
			after_index = first
			if (keyframe_next.position - keyframe_list[|after_index].position >= cycle)
				after_index++
		}
	}
	keyframe_smooth_before = keyframe_current
	keyframe_smooth_after = keyframe_next
	keyframe_smooth_h0 = 0
	keyframe_smooth_h1 = keyframe_next.position - keyframe_current.position
	keyframe_smooth_h2 = 0
	if (cycle > 0 && keyframe_smooth_h1 <= 0)
		keyframe_smooth_h1 += cycle
	if (before_index >= first && before_index <= last && before_index != current_index)
	{
		keyframe_smooth_before = keyframe_list[|before_index]
		keyframe_smooth_h0 = keyframe_current.position - keyframe_smooth_before.position
		if (cycle > 0 && keyframe_smooth_h0 <= 0)
			keyframe_smooth_h0 += cycle
	}
	if (after_index >= first && after_index <= last && after_index != next_index)
	{
		keyframe_smooth_after = keyframe_list[|after_index]
		keyframe_smooth_h2 = keyframe_smooth_after.position - keyframe_next.position
		if (cycle > 0 && keyframe_smooth_h2 <= 0)
			keyframe_smooth_h2 += cycle
	}
	// KURG parent switch: a neighbour keyed in another parent's space must not bend this segment
	var ptarget = keyframe_current.value[e_value.PARENT_TARGET];
	if (keyframe_smooth_before.value[e_value.PARENT_TARGET] != ptarget)
	{
		keyframe_smooth_before = keyframe_current
		keyframe_smooth_h0 = 0
	}
	if (keyframe_smooth_after.value[e_value.PARENT_TARGET] != ptarget)
	{
		keyframe_smooth_after = keyframe_next
		keyframe_smooth_h2 = 0
	}
}
