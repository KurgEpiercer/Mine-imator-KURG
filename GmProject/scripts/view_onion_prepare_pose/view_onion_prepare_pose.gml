function view_onion_prepare_pose(pose)
{
	for (var i = 0; i < array_length(pose); i++)
	{
		var entry = pose[i];
		var tl = entry[0];
		var map = null;
		var owned = [];
		if (instance_exists(tl) && tl.type = e_tl_type.MODEL_PART && tl.model_part != null)
		{
			map = ds_map_create()
			model_part_fill_shape_vbuffer_map(tl.model_part, map, tl.model_shape_alpha_map, array_copy_1d(entry[2]))
			var key = ds_map_find_first(map);
			while (!is_undefined(key))
			{
				if (map[?key] != key.vbuffer_default)
					array_add(owned, map[?key])
				key = ds_map_find_next(map, key)
			}
		}
		entry[3] = map
		entry[4] = owned
		pose[i] = entry
	}
	return pose
}
