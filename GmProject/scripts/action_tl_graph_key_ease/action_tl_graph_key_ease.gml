/// action_tl_graph_key_ease(timeline, keyframe, oldvalues, newvalues)
/// @arg timeline
/// @arg keyframe
/// @arg oldvalues [transition, ease in x, ease in y, ease out x, ease out y]
/// @arg newvalues
/// @desc Records one graph-editor curve drag that reshaped a key's outgoing Bezier ease. The drag already applied newvalues.

function action_tl_graph_key_ease(tl = null, kf = null, oldvals = null, newvals = null, vids = null)
{
	var h;
	if (!history_undo && !history_redo)
	{
		if (tl == null || kf == null || oldvals == null || newvals == null)
			return 0
		if (vids == null) // KURG per-axis transitions pass the override value instead
			vids = [e_value.TRANSITION, e_value.EASE_IN_X, e_value.EASE_IN_Y, e_value.EASE_OUT_X, e_value.EASE_OUT_Y]
		var changed = false;
		for (var i = 0; i < array_length(vids); i++)
			if (oldvals[i] != newvals[i])
				changed = true
		if (!changed)
			return 0
		h = history_set(action_tl_graph_key_ease)
		h.graph_tl = save_id_get(tl)
		h.graph_pos = kf.position
		h.graph_vids = array_copy_1d(vids)
		for (var i = 0; i < array_length(vids); i++)
		{
			h.graph_old[i] = oldvals[i]
			h.graph_new[i] = newvals[i]
		}
	}
	else
	{
		h = history_data
		vids = h.graph_vids
		tl = save_id_find(h.graph_tl)
		if (tl == null || !instance_exists(tl))
			return 0
		kf = null
		for (var k = 0; k < ds_list_size(tl.keyframe_list); k++)
		{
			if (tl.keyframe_list[|k].position == h.graph_pos)
			{
				kf = tl.keyframe_list[|k]
				break
			}
		}
		if (kf == null)
			return 0
		for (var i = 0; i < array_length(vids); i++)
			kf.value[vids[i]] = (history_undo ? h.graph_old[i] : h.graph_new[i])
	}

	tl.update_matrix = true
	with (obj_timeline)
		tl_update_values()
	tl_update_matrix()
}
