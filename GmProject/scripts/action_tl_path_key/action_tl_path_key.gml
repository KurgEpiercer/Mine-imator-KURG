/// action_tl_path_key(timeline, keyframe, oldpos, newpos)
/// @arg timeline
/// @arg keyframe
/// @arg oldpos
/// @arg newpos
/// @desc Records one viewport path drag of a key's position. The drag has already applied newpos.

function action_tl_path_key(tl = null, kf = null, oldpos = null, newpos = null)
{
	var h;
	if (!history_undo && !history_redo)
	{
		if (tl == null || kf == null || (oldpos[X] == newpos[X] && oldpos[Y] == newpos[Y] && oldpos[Z] == newpos[Z]))
			return 0
		h = history_set(action_tl_path_key)
		h.path_tl = save_id_get(tl)
		h.path_pos = kf.position
		h.path_old = array_copy_1d(oldpos)
		h.path_new = array_copy_1d(newpos)
	}
	else
	{
		h = history_data
		tl = save_id_find(h.path_tl)
		if (tl == null || !instance_exists(tl))
			return 0
		kf = null
		for (var k = 0; k < ds_list_size(tl.keyframe_list); k++)
		{
			if (tl.keyframe_list[|k].position == h.path_pos)
			{
				kf = tl.keyframe_list[|k]
				break
			}
		}
		if (kf == null)
			return 0
		var p = (history_undo ? h.path_old : h.path_new);
		for (var i = X; i <= Z; i++)
			kf.value[e_value.POS_X + i] = p[i]
	}
	
	tl.update_matrix = true
	with (obj_timeline)
		tl_update_values()
	tl_update_matrix()
}
