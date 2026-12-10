/// action_tl_loop(mode)
/// @arg mode 1 = cycle, 2 = ping-pong
/// @desc KURG loops: on each track, makes the selected keys (first to last) a loop section,
/// or removes the loop if that section already loops in this mode. The loop repeats until the next key.

function action_tl_loop(mode)
{
	if (history_undo)
	{
		with (history_data)
		{
			tl_keyframes_remove()
			history_restore_keyframes()
			history_restore_tl_select()
		}
	}
	else
	{
		if (history_redo)
			mode = history_data.save_loop_mode
		else
		{
			with (history_set(action_tl_loop))
			{
				history_save_keyframes()
				history_save_tl_select()
				save_loop_mode = mode
			}
		}
		
		with (obj_timeline)
		{
			var first = null;
			var last = null;
			for (var k = 0; k < ds_list_size(keyframe_list); k++)
			{
				var kf = keyframe_list[|k];
				if (!kf.selected)
					continue
				if (first == null)
					first = kf
				last = kf
			}
			
			if (first == null || first == last)
				continue
			
			var remove = (first.value[e_value.LOOP_START] == mode && last.value[e_value.LOOP_END]);
			
			// Clear marks inside the section so loops never nest
			for (var k = 0; k < ds_list_size(keyframe_list); k++)
			{
				var kf = keyframe_list[|k];
				if (kf.selected)
				{
					kf.value[e_value.LOOP_START] = 0
					kf.value[e_value.LOOP_END] = 0
				}
			}
			
			if (!remove)
			{
				first.value[e_value.LOOP_START] = mode
				last.value[e_value.LOOP_END] = true
			}
		}
	}
	
	with (obj_timeline)
		tl_update_values()
	
	tl_update_matrix()
	
	app_update_tl_edit()
}
