/// action_tl_graph_key_value(timeline, keyframes, valueids, oldvalues, newvalues)
/// @arg timeline
/// @arg keyframes array, one per moved point
/// @arg valueids array
/// @arg oldvalues array
/// @arg newvalues array
/// @desc Records one graph-editor value drag (every selected key on every shown axis). The drag has already applied newvalues.

function action_tl_graph_key_value(tl = null, kfs = null, vids = null, oldvals = null, newvals = null)
{
	var h;
	if (!history_undo && !history_redo)
	{
		if (tl == null || kfs == null)
			return 0
		var changed = false;
		for (var i = 0; i < array_length(kfs); i++)
			if (oldvals[i] != newvals[i])
				changed = true
		if (!changed)
			return 0
		h = history_set(action_tl_graph_key_value)
		h.graph_tl = save_id_get(tl)
		h.graph_pos = []
		for (var i = 0; i < array_length(kfs); i++)
			h.graph_pos[i] = kfs[i].position
		h.graph_vid = array_copy_1d(vids)
		h.graph_old = array_copy_1d(oldvals)
		h.graph_new = array_copy_1d(newvals)
	}
	else
	{
		h = history_data
		tl = save_id_find(h.graph_tl)
		if (tl == null || !instance_exists(tl))
			return 0
		for (var i = 0; i < array_length(h.graph_pos); i++)
		{
			for (var k = 0; k < ds_list_size(tl.keyframe_list); k++)
			{
				var kf = tl.keyframe_list[|k];
				if (kf.position == h.graph_pos[i])
				{
					kf.value[h.graph_vid[i]] = (history_undo ? h.graph_old[i] : h.graph_new[i])
					break
				}
			}
		}
	}

	tl.update_matrix = true
	with (obj_timeline)
		tl_update_values()
	tl_update_matrix()
}
