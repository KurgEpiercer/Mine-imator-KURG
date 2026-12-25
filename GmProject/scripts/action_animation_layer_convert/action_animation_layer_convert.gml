/// @desc Turns all old layer folders (a folder with one track per part) into layer rows. Tracks without keyframes add nothing and are dropped.

function action_animation_layer_convert()
{
	if (history_undo || history_redo)
	{
		// Undo: rows out, folders back. Redo: the reverse
		var remove, restore, amount;
		with (history_data)
		{
			remove = history_undo ? row_save_id : folder_save_id
			restore = history_undo ? folder_saved_tree : row_saved_tree
			amount = history_undo ? folder_amount : row_amount
			for (var i = 0; i < (history_undo ? row_amount : folder_amount); i++)
				with (save_id_find(remove[i]))
					tl_remove_clean()
		}
		with (obj_timeline)
			if (delete_ready)
				instance_destroy()
		
		for (var i = 0; i < amount; i++)
			history_restore_tl(restore[i])
		
		tl_deselect_all()
		if (history_undo)
			with (history_data)
				history_restore_tl_select()
	}
	else
	{
		var folders = [];
		for (var i = 0; i < ds_list_size(project_timeline_list); i++)
			if (animation_layer_convertible(project_timeline_list[|i]))
				array_add(folders, project_timeline_list[|i])
		if (array_length(folders) = 0)
			return 0
		
		var h = history_set(action_animation_layer_convert);
		with (h)
		{
			history_save_tl_select()
			row_amount = 0
			folder_amount = array_length(folders)
			for (var i = 0; i < folder_amount; i++)
			{
				folder_save_id[i] = folders[i].save_id
				folder_saved_tree[i] = history_save_tl(folders[i])
			}
		}
		tl_deselect_all()
		
		var rows = [];
		for (var i = 0; i < array_length(folders); i++)
		{
			var folder = folders[i];
			var weight, shown;
			weight = ds_list_size(folder.keyframe_list) > 0 ? folder.keyframe_list[|0].value[e_value.ALPHA] : folder.value[e_value.ALPHA]
			shown = ds_list_size(folder.keyframe_list) > 0 ? folder.keyframe_list[|0].value[e_value.VISIBLE] : folder.value[e_value.VISIBLE]
			
			var tracks = [];
			for (var t = 0; t < ds_list_size(folder.tree_list); t++)
				if (ds_list_size(folder.tree_list[|t].keyframe_list) > 0)
					array_add(tracks, folder.tree_list[|t])
			
			for (var t = 0; t < array_length(tracks); t++)
			{
				var row = tracks[t];
				var target = animation_layer_get_target(row);
				var newparent, index;
				newparent = folder.parent
				index = -1
				row.name = folder.name
				if (instance_exists(target))
				{
					// Layers apply in timeline order, so go below the rows that came before this folder
					newparent = target.parent
					index = ds_list_find_index(newparent.tree_list, target) + 1
					while (index < ds_list_size(newparent.tree_list))
					{
						var sibling = newparent.tree_list[|index];
						if (!sibling.animation_layer_root || sibling.animation_layer_target != target.save_id ||
							ds_list_find_index(project_timeline_list, sibling) > ds_list_find_index(project_timeline_list, row))
							break
						index++
					}
					if (folder.name = "Animation layer" || folder.name = "")
						row.name = "Layer " + string(array_length(target.animation_layer_rows) + 1)
					array_push(target.animation_layer_rows, row)
				}
				
				row.animation_layer_root = true
				row.animation_layer_mode = folder.animation_layer_mode
				row.hide = row.hide || folder.hide
				row.value[e_value.ALPHA] = weight
				row.value_default[e_value.ALPHA] = weight
				for (var k = 0; k < ds_list_size(row.keyframe_list); k++)
				{
					row.keyframe_list[|k].value[e_value.ALPHA] = weight
					if (!shown)
						row.keyframe_list[|k].value[e_value.VISIBLE] = false
				}
				with (row)
				{
					tl_set_parent(newparent, index, false, null, false)
					tl_update()
					tl_update_values()
				}
				array_add(rows, row)
			}
			
			with (folder)
				tl_remove_clean()
		}
		with (obj_timeline)
			if (delete_ready)
				instance_destroy()
		
		// Saved in timeline order after all were placed, so redo restores every row at its final position
		tl_update_list()
		for (var i = 0; i < ds_list_size(project_timeline_list); i++)
		{
			var row = project_timeline_list[|i];
			if (!array_contains(rows, row))
				continue
			with (h)
			{
				row_save_id[row_amount] = row.save_id
				row_saved_tree[row_amount] = history_save_tl(row)
				row_amount++
			}
		}
	}
	
	with (obj_timeline)
		update_matrix = true
	tl_update_list()
	tl_update_length()
	tl_update_matrix()
	app_update_tl_edit()
	project_update_counts()
}

/// @desc Whether the timeline is an old layer folder whose result a row can match exactly.
/// Not when its weight or visibility changes over time, as rows share their keyframes with the pose,
/// and not for Follow-through, which replaces its own folder when baked again.

function animation_layer_convertible(folder)
{
	if (!folder.animation_layer_root || folder.animation_layer_target != "" || string_pos("Follow-through", folder.name) = 1)
		return false
	
	for (var k = 1; k < ds_list_size(folder.keyframe_list); k++)
		if (folder.keyframe_list[|k].value[e_value.ALPHA] != folder.keyframe_list[|0].value[e_value.ALPHA] ||
			folder.keyframe_list[|k].value[e_value.VISIBLE] != folder.keyframe_list[|0].value[e_value.VISIBLE])
			return false
	
	// Something else was put into the folder
	for (var t = 0; t < ds_list_size(folder.tree_list); t++)
		if (folder.tree_list[|t].animation_layer_root || folder.tree_list[|t].animation_layer_target = "" || ds_list_size(folder.tree_list[|t].tree_list) > 0)
			return false
	
	return true
}
