function action_animation_layer_mode(mode)
{
	if (history_undo || history_redo)
	{
		for (var i = 0; i < history_data.layer_amount; i++)
		{
			var layer = save_id_find(history_data.layer_save_id[i]);
			if (instance_exists(layer))
				layer.animation_layer_mode = history_undo ? history_data.layer_old_mode[i] : history_data.layer_new_mode
		}
	}
	else
	{
		// Layers of all selected rows, or the folder of a selected track
		var layers = [];
		with (obj_timeline)
		{
			if (!selected)
				continue
			var layer = animation_layer_root ? id : parent;
			if (layer = app || !instance_exists(layer))
				continue
			if (layer.animation_layer_root && layer.animation_layer_mode != mode && !array_contains(layers, layer))
				array_add(layers, layer)
		}
		if (array_length(layers) = 0)
			return 0
		
		var h = history_set(action_animation_layer_mode);
		h.layer_amount = array_length(layers)
		h.layer_new_mode = mode
		for (var i = 0; i < array_length(layers); i++)
		{
			var layer = layers[i];
			with (h)
			{
				layer_save_id[i] = layer.save_id
				layer_old_mode[i] = layer.animation_layer_mode
			}
			layer.animation_layer_mode = mode
		}
	}
	with (obj_timeline)
		update_matrix = true
	onion_dirty = true
	render_samples = -1
	tl_update_matrix()
	app_update_tl_edit()
}
