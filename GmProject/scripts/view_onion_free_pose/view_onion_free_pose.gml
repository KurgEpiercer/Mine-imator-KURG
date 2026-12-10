function view_onion_free_pose(pose)
{
	for (var i = 0; i < array_length(pose); i++)
	{
		var entry = pose[i];
		if (array_length(entry) < 5)
			continue
		var owned = entry[4];
		for (var b = 0; b < array_length(owned); b++)
			vbuffer_destroy(owned[b])
		if (entry[3] != null)
			ds_map_destroy(entry[3])
	}
}
