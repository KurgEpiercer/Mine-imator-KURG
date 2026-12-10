/// action_tl_keyframes_mirror()
/// @desc Mirror selected keyframes in place, swapping occupied opposite-limb frames without shifting time.
function action_tl_keyframes_mirror()
{
	var frames, targets, h;
	frames = []
	targets = []
	if (!history_undo && !history_redo)
	{
		with (obj_keyframe)
			if (selected)
				array_add(frames, id)
		if (array_length(frames) = 0)
			return 0

		// Include occupied destinations before moving anything, so an existing pose is exchanged safely.
		for (var k = 0; k < array_length(frames); k++)
		{
			var target = tl_mirror_timeline(frames[k].timeline);
			if (target = null)
			{
				show_message(text_get("frameeditormirrormissing"))
				return 0
			}
			targets[k] = target
			for (var j = 0; j < ds_list_size(target.keyframe_list); j++)
			{
				var existing = target.keyframe_list[|j];
				if (existing.position = frames[k].position && !array_contains(frames, existing))
					array_add(frames, existing)
			}
		}
		action_tl_play_break()
		h = history_set(action_tl_keyframes_mirror)
		with (h)
			history_save_tl_select()
		h.mirror_count = array_length(frames)
		for (var k = 0; k < h.mirror_count; k++)
		{
			h.mirror_from[k] = save_id_get(frames[k].timeline)
			h.mirror_to[k] = save_id_get(targets[k])
			h.mirror_pos[k] = frames[k].position
			for (var v = e_value.POS_X; v <= e_value.BEND_ANGLE_Z; v++)
				h.mirror_values[k, v] = frames[k].value[v]
		}
	}
	else
	{
		h = history_data
		for (var k = 0; k < h.mirror_count; k++)
		{
			var from = save_id_find(history_undo ? h.mirror_to[k] : h.mirror_from[k]);
			targets[k] = save_id_find(history_undo ? h.mirror_from[k] : h.mirror_to[k])
			for (var j = 0; j < ds_list_size(from.keyframe_list); j++)
				if (from.keyframe_list[|j].position = h.mirror_pos[k])
				{
					frames[k] = from.keyframe_list[|j]
					break
				}
		}
	}

	tl_deselect_all()
	// Detach the entire set first; tl_keyframe_add otherwise moves a colliding frame to a later time.
	for (var k = 0; k < h.mirror_count; k++)
	{
		ds_list_delete_value(frames[k].timeline.keyframe_list, frames[k])
		frames[k].timeline.update_matrix = true
	}
	for (var k = 0; k < h.mirror_count; k++)
	{
		var kf = frames[k];
		for (var v = e_value.POS_X; v <= e_value.BEND_ANGLE_Z; v++)
			kf.value[v] = h.mirror_values[k, v]
		if (!history_undo)
			kf.value = tl_keyframe_mirror_values(kf.value, kf.timeline, targets[k])
		with (targets[k])
		{
			tl_keyframe_add(h.mirror_pos[k], kf)
			update_matrix = true
		}
		tl_keyframe_select(kf)
	}
	if (history_undo)
		with (h)
			history_restore_tl_select()
	with (obj_timeline)
		tl_update_values()
	tl_update_matrix()
	tl_update_length()
	app_update_tl_edit()
}
