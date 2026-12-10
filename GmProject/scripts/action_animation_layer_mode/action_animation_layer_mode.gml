function action_animation_layer_mode(mode)
{
	var layer, h;
	if (history_undo || history_redo)
	{
		layer = save_id_find(history_data.layer_save_id)
		if (!instance_exists(layer))
			return 0
		layer.animation_layer_mode = history_undo ? history_data.layer_old_mode : history_data.layer_new_mode
	}
	else
	{
		layer = tl_edit
		if (layer = null)
			return 0
		if (!layer.animation_layer_root)
			layer = layer.parent
		if (!instance_exists(layer) || !layer.animation_layer_root || layer.animation_layer_mode = mode)
			return 0
		h = history_set(action_animation_layer_mode)
		h.layer_save_id = layer.save_id
		h.layer_old_mode = layer.animation_layer_mode
		h.layer_new_mode = mode
		layer.animation_layer_mode = mode
	}
	with (obj_timeline)
		update_matrix = true
	onion_dirty = true
	render_samples = -1
	tl_update_matrix()
	app_update_tl_edit()
}
