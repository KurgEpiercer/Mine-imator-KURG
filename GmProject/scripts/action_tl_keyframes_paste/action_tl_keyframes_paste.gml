function action_tl_keyframes_paste(position, mirrored = false)
{
	if (!history_undo && !history_redo && instance_exists(tl_edit) && tl_edit.ik_pose_owner != "")
		return 0
	if (history_undo)
	{
		with (history_data)
		{
			tl_keyframes_deselect_all()
			for (var k = 0; k < paste_count; k++)
			{
				var tl = save_id_find(paste_tl[k]);
				for (var j = 0; j < ds_list_size(tl.keyframe_list); j++)
					if (tl.keyframe_list[|j].position = paste_positions[k])
						tl_keyframe_select(tl.keyframe_list[|j])
			}
			tl_keyframes_remove()
			history_restore_keyframes()
			history_restore_tl_select()

			for (var t = 0; t < paste_static_amount; t++)
			{
				with (save_id_find(paste_static_save_id[t]))
				{
					if (animated)
					{
						value = array_copy_1d(value_default)
						update_matrix = true
					}
					
					animated = false
				}
			}
			// Mark restored keys after history restores selection, which otherwise clears feedback.
			for (var k = 0; k < save_kf_amount; k++)
			{
				var restoredtl = save_id_find(save_kf_tl_save_id[k]);
				for (var j = 0; j < ds_list_size(restoredtl.keyframe_list); j++)
					if (restoredtl.keyframe_list[|j].position = save_kf_pos[k])
						tl_keyframe_highlight(restoredtl.keyframe_list[|j], true)
			}
		}
	}
	else
	{
		var pos;
		
		if (history_redo)
		{
			pos = history_data.paste_pos
			
			mirrored = history_data.paste_mirrored
			with (history_data)
				history_restore_tl_select()
			copy_kf_amount = history_data.copy_kf_amount
			copy_kf_tl_save_id = array_copy_1d(history_data.copy_kf_tl_save_id)
			copy_kf_pos = array_copy_1d(history_data.copy_kf_pos)
			copy_kf_value = array_copy_2d(history_data.copy_kf_value)
			copy_kf_tl_part_of_save_id = array_copy_1d(history_data.copy_kf_tl_part_of_save_id)
			copy_kf_tl_model_part_name = array_copy_1d(history_data.copy_kf_tl_model_part_name)
		}
		else
		{
			pos = position
			
			if (!tl_keyframes_paste(pos, mirrored, true))
				return 0
			with (history_set(action_tl_keyframes_paste))
			{
				paste_pos = pos
				paste_static_amount = 0
				
				with (obj_timeline)
				{
					if (!animated)
					{
						other.paste_static_save_id[other.paste_static_amount] = save_id
						other.paste_static_amount++
					}
				}
				
				paste_mirrored = mirrored
				copy_kf_amount = app.copy_kf_amount
				copy_kf_tl_save_id = array_copy_1d(app.copy_kf_tl_save_id)
				copy_kf_pos = array_copy_1d(app.copy_kf_pos)
				copy_kf_value = array_copy_2d(app.copy_kf_value)
				copy_kf_tl_part_of_save_id = array_copy_1d(app.copy_kf_tl_part_of_save_id)
				copy_kf_tl_model_part_name = array_copy_1d(app.copy_kf_tl_model_part_name)
				
				history_save_tl_select()
			}
		}
		
		tl_keyframes_paste(pos, mirrored)
		var h = (history_redo ? history_data : history[0]);
		h.paste_count = 0
		with (obj_keyframe)
			if (selected)
			{
				h.paste_tl[h.paste_count] = save_id_get(timeline)
				h.paste_positions[h.paste_count] = id.position
				h.paste_count++
				// Apply after automatic selection so the feedback remains visible.
				tl_keyframe_highlight(id)
			}
	}
	
	with (obj_timeline)
		tl_update_values()
	
	tl_update_matrix()
	tl_update_length()
	
	if (setting_timeline_hide_nonanimated)
		tl_update_list()
	
	app_update_tl_edit()
	project_update_counts()
}
