/// action_tl_axis_transition(transition, overridevids)
/// @arg transition "" reverts the channels to the key's main transition
/// @arg overridevids array of e_value.AXIS_TRANS_*
/// @desc KURG per-axis transitions: sets the transition of some channels on every selected key.

function action_tl_axis_transition(tr, vids)
{
	if (history_undo)
	{
		with (history_data)
		{
			tl_keyframes_remove()
			history_restore_keyframes()
			history_restore_tl_select()
		}
	}
	else
	{
		if (history_redo)
		{
			tr = history_data.save_axis_tr
			vids = history_data.save_axis_vids
		}
		else
		{
			with (history_set(action_tl_axis_transition))
			{
				history_save_keyframes()
				history_save_tl_select()
				save_axis_tr = tr
				save_axis_vids = array_copy_1d(vids)
			}
		}
		
		with (obj_timeline)
		{
			for (var k = 0; k < ds_list_size(keyframe_list); k++)
			{
				var kf = keyframe_list[|k];
				if (!kf.selected)
					continue
				for (var i = 0; i < array_length(vids); i++)
				{
					if (tr == "")
						kf.value[vids[i]] = ""
					else
					{
						var p = tl_key_trans(kf.value, vids[i]);
						p[0] = tr
						kf.value[vids[i]] = tl_axis_trans_encode(p)
					}
				}
			}
		}
	}
	
	with (obj_timeline)
		tl_update_values()
	
	tl_update_matrix()
	
	app_update_tl_edit()
}
