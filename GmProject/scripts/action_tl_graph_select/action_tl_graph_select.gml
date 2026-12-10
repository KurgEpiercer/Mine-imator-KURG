/// action_tl_graph_select(keyframes, mode)
/// @arg keyframes  Keys inside the graph editor's selection box
/// @arg mode       0 replace the selection, 1 add (Shift), 2 remove (Ctrl)
/// @desc KURG graph editor box selection, undoable like the keyframe rows' drag selection.

function action_tl_graph_select(kfs = [], mode = 0)
{
	if (history_undo)
	{
		with (history_data)
			history_restore_tl_select()
	}
	else if (history_redo)
	{
		with (history_data)
			history_restore_tl_select_new()
	}
	else
	{
		var hobj = history_set(action_tl_graph_select);
		with (hobj)
			history_save_tl_select()

		if (mode == 0)
			tl_keyframes_deselect_all()

		for (var i = 0; i < array_length(kfs); i++)
		{
			var kf = kfs[i];
			if (!instance_exists(kf))
				continue
			kf.highlight_until = 0
			if (mode == 2)
			{
				if (kf.selected)
					tl_keyframe_deselect(kf)
			}
			else if (!kf.selected)
				tl_keyframe_select(kf)
		}

		with (hobj)
			history_save_tl_select_new()
	}

	app_update_tl_edit()
}
