function action_tl_folder()
{
	if (history_undo)
	{
		if (history_data.folder_parented)
			action_tl_parent(null, 0)

		with (history_data)
		{
			with (save_id_find(spawn_save_id))
			{
				tl_remove_clean()
				instance_destroy()
			}

			history_restore_tl_select()
			for (var t = 0; t < extend_amount; t++)
				with (save_id_find(extend_save_id[t]))
					tree_extend = other.extend_value[t]
		}
	}
	else
	{
		var hobj, tl, par;

		if (history_redo)
			hobj = history_data
		else
		{
			hobj = history_set(action_tl_folder)
			with (hobj)
			{
				history_save_tl_select()
				folder_parented = tl_edit_amount > 0
				folder_shift = keyboard_check(vk_shift)
				extend_amount = 0
			}
			hobj.folder_center = tl_folder_center()
		}
		
		tl = new_tl(e_tl_type.FOLDER)
		if (tl_edit != null)
			with (tl)
			{
				tl_set_parent(tl_edit.parent, ds_list_find_index(tl_edit.parent.tree_list, tl_edit))
				inherit_rot_point = tl_edit.inherit_rot_point
			}
		
		if (!history_redo)
			hobj.spawn_save_id = save_id_get(tl)
		
		// KURG: start at the center of the contents. The rotation point cancels the position out, so keyframed contents stay in place
		if (is_array(hobj.folder_center))
		{
			var center = point3D_mul_matrix(hobj.folder_center, matrix_inverse_ext(tl_parent_switch_parent_matrix(tl, null)));
			with (tl)
			{
				tl_value_set_vec3(e_value.POS_X, center)
				tl_value_set_vec3(e_value.POS_X, center, true)
				rot_point_custom = true
				rot_point = point3D_copy(center)
				tl_update_rot_point()
			}
			tl_update_list()
			tl_update_matrix()
		}
		
		if (hobj.folder_parented)
			action_tl_parent(tl, 0, hobj)

		par = tl.parent
		while (par != app)
		{
			if (!history_redo)
			{
				hobj.extend_save_id[hobj.extend_amount] = par.save_id
				hobj.extend_value[hobj.extend_amount] = par.tree_extend
				hobj.extend_amount++
			}
			
			par.tree_extend = true
			par = par.parent
		}

		if (!hobj.folder_shift)
			tl_deselect_all()
		
		with (tl)
		{
			tl_update_recursive_select()
			tl_select()
		}
	}
	
	tl_update_list()
	tl_update_matrix()
	
	app_update_tl_edit()
	project_update_counts()
}

/// tl_folder_center()
/// @desc KURG: middle of the world positions of the selected objects, or null. Folders with contents count as their contents.
function tl_folder_center()
{
	var low, high;
	low = null
	high = null
	
	for (var i = 0; i < ds_list_size(project_timeline_list); i++)
	{
		var tl = project_timeline_list[|i];
		if (!tl.value_type[e_value_type.TRANSFORM_POS] || tl.animation_layer_target != "" || (tl.type = e_tl_type.FOLDER && ds_list_size(tl.tree_list) > 0))
			continue
		
		var root = tl;
		while (!root.selected && root.parent != app && root.parent.type = e_tl_type.FOLDER)
			root = root.parent
		if (!root.selected || root.part_of != null)
			continue
		
		if (!is_array(low))
		{
			low = point3D_copy(tl.world_pos)
			high = point3D_copy(tl.world_pos)
		}
		for (var axis = X; axis <= Z; axis++)
		{
			low[axis] = min(low[axis], tl.world_pos[axis])
			high[axis] = max(high[axis], tl.world_pos[axis])
		}
	}
	
	if (!is_array(low))
		return null
	return point3D((low[X] + high[X]) / 2, (low[Y] + high[Y]) / 2, (low[Z] + high[Z]) / 2)
}
