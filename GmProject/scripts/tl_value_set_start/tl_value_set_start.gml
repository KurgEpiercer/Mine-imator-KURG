function tl_value_set_start(script, combine, refreshscene = true)
{
	if (ik_pose_edit_start(script))
		return 0
	with (app)
	{
		action_tl_play_break()
		timeline_marker = round(timeline_marker)
	}
	
	// KURG: viewport posing always keys the playhead, selected keys elsewhere are left alone. Keyframe-property
	// edits (transition, ease, Tension/Bias, smear switch) apply to every selected key, and so do panel edits
	// when several keys of a track are selected.
	var keyprop = tl_value_set_is_keyframe_property(script);
	if (!keyprop && !app.viewport_edit)
	{
		with (obj_timeline)
			if (selected && keyframe_select_amount > 1)
				keyprop = true
	}

	// Used only in here
	with (obj_keyframe)
	{
		edit = (selected && (keyprop || position == app.timeline_marker))
		created = false
	}

	// Add new keyframes
	with (obj_timeline)
	{
		if (!selected || (keyprop && keyframe_select != null) || !animated)
			continue

		// If marker is on a keyframe, edit that, if not, add new keyframe
		var atmarker = null;
		for (var k = 0; k < ds_list_size(keyframe_list); k++)
		{
			var kfm = keyframe_list[|k];
			if (kfm.position = app.timeline_marker)
			{
				atmarker = kfm
				break
			}
			if (kfm.position > app.timeline_marker)
				break
		}

		if (atmarker != null)
			atmarker.edit = true
		else
		{
			var newkf = tl_keyframe_add(app.timeline_marker);
			newkf.created = true
			newkf.edit = true
			combine = false
		}
	}
	
	// Register history
	history_pop(refreshscene)

	// KURG: an edit of other keys than the previous one is a new step, combining would change the previous keys
	if (combine && history_amount > 0 && history[0].par_script = script && !tl_value_set_same_keys(history[0]))
		combine = false
	
	if (combine && !history_separate && history_amount > 0 &&
		history[0].par_script = script &&
		history[0].save_axis_edit = axis_edit &&
		history[0].save_camera_effect_type_edit = camera_effect_type_edit &&
		(script != action_env_biome_color || history[0].save_biome_color_edit = biome_color_edit))
	{
		history_data = history[0]
	}
	else
	{
		history_push()
		
		history_data = new_history(tl_value_set)
		history_data.par_script = script
		
		history_data.par_set_amount = 0
		history_data.tl_set_amount = 0
		history_data.kf_add_amount = 0
		history_data.kf_set_amount = 0

		with (obj_timeline)
		{
			if (!selected)
				continue

			history_data.tl_set_save_id[history_data.tl_set_amount] = save_id
			history_data.tl_set_animated[history_data.tl_set_amount] = animated
			history_data.tl_set_amount++
		}
		
		with (obj_keyframe)
		{
			if (created)
			{
				history_data.kf_add_tl_save_id[history_data.kf_add_amount] = save_id_get(timeline)
				history_data.kf_add_index[history_data.kf_add_amount] = ds_list_find_index(timeline.keyframe_list, id)
				history_data.kf_add_pos[history_data.kf_add_amount] = position
				history_data.kf_add_amount++
			}
			
			if (edit)
			{
				history_data.kf_set_tl_save_id[history_data.kf_set_amount] = save_id_get(timeline)
				history_data.kf_set_index[history_data.kf_set_amount] = ds_list_find_index(timeline.keyframe_list, id)
				history_data.kf_set_created[history_data.kf_set_amount] = created
				history_data.kf_set_amount++
			}
		}
		
		history[0] = history_data
		
		//log("Action", script_get_name(script))
	}
	
	history_data.par_set_n = 0
}
