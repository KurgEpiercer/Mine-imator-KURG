/// @desc Adds one layer row directly below each selected timeline.

function action_animation_layer_add()
{
	if (history_undo)
	{
		for (var i = 0; i < history_data.layer_amount; i++)
		{
			var layer = save_id_find(history_data.layer_save_id[i]);
			if (instance_exists(layer))
				with (layer)
					tl_remove_clean()
		}
		with (obj_timeline)
			if (delete_ready)
				instance_destroy()
		with (history_data)
			history_restore_tl_select()
	}
	else if (history_redo)
	{
		tl_deselect_all()
		for (var i = 0; i < history_data.layer_amount; i++)
		{
			var layer = history_restore_tl(history_data.layer_saved_tree[i]);
			with (layer)
				tl_select()
		}
	}
	else
	{
		// A selected layer row stands for its target
		var targets = [];
		for (var i = 0; i < ds_list_size(project_timeline_list); i++)
		{
			var target = project_timeline_list[|i];
			if (!target.selected)
				continue
			if (target.animation_layer_root && target.animation_layer_target != "")
				target = animation_layer_get_target(target)
			if (!instance_exists(target) || target.animation_layer_root || target.animation_layer_target != "" || target.ik_pose_owner != "")
				continue
			if (target.value_type[e_value_type.TRANSFORM_POS] && !array_contains(targets, target))
				array_add(targets, target)
		}
		if (array_length(targets) = 0)
			return 0
		
		var h = history_set(action_animation_layer_add);
		with (h)
		{
			history_save_tl_select()
			layer_amount = 0
		}
		tl_deselect_all()
		
		var layers = [];
		for (var i = 0; i < array_length(targets); i++)
		{
			var target = targets[i];
			var siblings = target.parent.tree_list;
			var index = ds_list_find_index(siblings, target) + 1;
			while (index < ds_list_size(siblings) && siblings[|index].animation_layer_root && siblings[|index].animation_layer_target = target.save_id)
				index++
			
			var layer = new_tl(e_tl_type.FOLDER);
			layer.animation_layer_root = true
			layer.animation_layer_target = target.save_id
			layer.name = "Layer " + string(array_length(target.animation_layer_rows) + 1)
			for (var axis = 0; axis < 3; axis++)
			{
				layer.value[e_value.POS_X + axis] = 0
				layer.value[e_value.ROT_X + axis] = 0
				layer.value[e_value.SCA_X + axis] = 1
				layer.value[e_value.BEND_ANGLE_X + axis] = 0
			}
			for (var v = 0; v < e_value.amount; v++)
				layer.value_default[v] = layer.value[v]
			with (layer)
			{
				tl_set_parent(target.parent, index, false, null, false)
				tl_update()
				tl_select()
			}
			array_add(layers, layer)
		}
		
		// Saved after all were placed, so redo restores every row at its final position
		for (var i = 0; i < array_length(layers); i++)
		{
			var layer = layers[i];
			with (h)
			{
				layer_save_id[i] = layer.save_id
				layer_saved_tree[i] = history_save_tl(layer)
				layer_amount++
			}
		}
	}
	tl_update_list()
	tl_update_matrix()
	app_update_tl_edit()
}
