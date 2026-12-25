function action_tl_duplicate()
{
	if (history_undo)
	{
		with (obj_timeline)
			if (selected && part_of = null)
				tl_remove_clean()
		
		with (obj_timeline)
			if (delete_ready)
				instance_destroy()
		
		with (history_data)
			history_restore_tl_select()
	}
	else
	{
		var contexttl, contextselected;
		contexttl = null
		contextselected = false
		
		with (obj_timeline)
		{
			root_copy = null
			copy = null
		}
		
		if (!history_redo)
		{
			with (history_set(action_tl_duplicate))
			{
				history_save_tl_select()
				
				if (list_item_value != null)
				{
					tl_context_save_id = list_item_value.save_id
					tl_context_selected = list_item_value.selected
				}
				else
				{
					tl_context_save_id = null
					tl_context_selected = false
				}
			}
			
			contexttl = save_id_find(history[0].tl_context_save_id)
			contextselected = history[0].tl_context_selected
		}
		else
		{
			contexttl = save_id_find(history_data.tl_context_save_id)
			contextselected = history_data.tl_context_selected
		}
		
		// Duplicate selected timelines
		if (contexttl = null || contextselected)
		{
			animation_layer_select_attached()
			
			// KURG: in timeline order. Creation order changes with undo, redo then gave the copies each other's save IDs
			for (var i = 0; i < ds_list_size(project_timeline_list); i++) with (project_timeline_list[|i])
			{
				if (!selected || (part_of != null && !block_timeline) || copy != null || parent_is_selected)
					continue
				
				tl_duplicate()
				
				root_copy = copy
				with (root_copy)
					tl_set_parent_root()
			}
		}
		else
		{
			for (var i = 0; i < ds_list_size(project_timeline_list); i++) with (project_timeline_list[|i])
			{
				if (id != contexttl && !(animation_layer_root && animation_layer_target = contexttl.save_id && contexttl.part_of = null))
					continue
				if ((part_of != null && !block_timeline) || copy != null || parent_is_selected)
					continue
				
				tl_duplicate()
				
				root_copy = copy
				with (root_copy)
					tl_set_parent_root()
			}
		}
		
		// When a rig and its layer are copied together, bind copied tracks to copied targets.
		with (obj_timeline)
		{
			if (copy = null || animation_layer_target = "")
				continue
			var target = save_id_find(animation_layer_target);
			if (instance_exists(target) && target.copy != null)
				copy.animation_layer_target = target.copy.save_id
		}
		with (obj_timeline)
		{
			if (copy = null || ik_pose_owner = "")
				continue
			var owner = save_id_find(ik_pose_owner);
			if (instance_exists(owner) && owner.copy != null)
				copy.ik_pose_owner = owner.copy.save_id
		}
		tl_deselect_all()
		
		for (var i = 0; i < ds_list_size(project_timeline_list); i++) with (project_timeline_list[|i])
		{
			with (root_copy)
			{
				tl_update_recursive_select()
				tl_select()
				tl_set_parent(other.parent)
			}
		}
	}
	
	tl_update_list()
	tl_update_matrix()
	
	app_update_tl_edit()
	project_update_counts()
}
