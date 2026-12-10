function animation_layers_end()
{
	app.animation_layers_depth--
	if (app.animation_layers_depth > 0)
		return 0
	for (var i = 0; i < ds_list_size(app.project_timeline_list); i++)
	{
		var track = app.project_timeline_list[|i];
		if (track.animation_layer_target = "")
			continue
		var target = animation_layer_get_target(track);
		if (!instance_exists(target))
			continue
		// Position offset controls at the target, while retaining separate editable key values.
		track.world_pos = array_copy_1d(target.world_pos)
		track.matrix = array_copy_1d(target.matrix)
		track.matrix_render = array_copy_1d(target.matrix_render)
		track.matrix_parent = array_copy_1d(target.matrix_parent)
	}
	for (var i = 0; i < array_length(app.animation_layers_saved_tl); i++)
	{
		var target = app.animation_layers_saved_tl[i];
		if (instance_exists(target))
		{
			target.value = app.animation_layers_saved_value[i]
			// Recompute when a layer is muted/deleted, even if the playhead did not move.
			target.update_matrix = true
		}
	}
	app.animation_layers_saved_tl = []
	app.animation_layers_saved_value = []
}
