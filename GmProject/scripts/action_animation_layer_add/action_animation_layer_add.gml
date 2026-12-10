function action_animation_layer_add()
{
	var layer, h;
	if (history_undo)
	{
		layer = save_id_find(history_data.layer_save_id)
		if (instance_exists(layer))
			with (layer)
				tl_remove_clean()
		with (obj_timeline)
			if (delete_ready)
				instance_destroy()
		with (history_data)
			history_restore_tl_select()
	}
	else if (history_redo)
	{
		layer = history_restore_tl(history_data.layer_saved_tree)
		with (layer)
			tl_select_single()
	}
	else
	{
		if (tl_edit = null || tl_edit.animation_layer_root || tl_edit.animation_layer_target != "")
			return 0
		var targets = [];
		for (var i = 0; i < ds_list_size(project_timeline_list); i++)
		{
			var target = project_timeline_list[|i];
			var ancestor = target;
			while (ancestor != app && ancestor != null)
			{
				if (ancestor = tl_edit)
				{
					if (target.value_type[e_value_type.TRANSFORM_POS])
						array_add(targets, target)
					break
				}
				ancestor = ancestor.parent
			}
		}
		if (array_length(targets) = 0)
			return 0
		h = history_set(action_animation_layer_add)
		with (h)
			history_save_tl_select()
		layer = new_tl(e_tl_type.FOLDER)
		layer.animation_layer_root = true
		layer.name = "Animation layer"
		layer.tree_extend = true
		for (var i = 0; i < array_length(targets); i++)
		{
			var target = targets[i];
			var track = new_tl(e_tl_type.FOLDER);
			track.animation_layer_target = target.save_id
			track.name = target.display_name + " (layer)"
			for (var axis = 0; axis < 3; axis++)
			{
				track.value[e_value.POS_X + axis] = 0
				track.value[e_value.ROT_X + axis] = 0
				track.value[e_value.SCA_X + axis] = 1
				track.value[e_value.BEND_ANGLE_X + axis] = 0
			}
			for (var v = 0; v < e_value.amount; v++)
				track.value_default[v] = track.value[v]
			with (track)
			{
				tl_set_parent(layer)
				tl_update()
			}
		}
		with (layer)
		{
			tl_update()
			tl_select_single()
		}
		h.layer_save_id = layer.save_id
		with (h)
			layer_saved_tree = history_save_tl(layer)
	}
	tl_update_list()
	tl_update_matrix()
	app_update_tl_edit()
}
