/// action_tl_disable_bend(enable)
/// @arg enable
/// @desc KURG: keep the limbs of the selected objects straight (bend values are ignored, nothing is deleted).

function action_tl_disable_bend(enable)
{
	if (history_undo)
	{
		with (history_data)
			for (var t = 0; t < save_var_amount; t++)
				with (save_id_find(save_var_save_id[t]))
					disable_bend = other.save_var_old_value[t]
	}
	else if (history_redo)
	{
		with (history_data)
			for (var t = 0; t < save_var_amount; t++)
				with (save_id_find(save_var_save_id[t]))
					disable_bend = other.save_var_new_value[t]
	}
	else
	{
		var hobj = history_save_var_start(action_tl_disable_bend, false);
		
		with (obj_timeline)
		{
			if (!selected)
				continue
			
			with (hobj)
				history_save_var(other.id, other.disable_bend, enable)
			
			disable_bend = enable
		}
	}
	
	// Children follow their object, so refresh everything
	with (obj_timeline)
		update_matrix = true
	render_low_drawing = 0
	tl_update_matrix()
}
