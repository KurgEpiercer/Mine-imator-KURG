/// tl_keyframes_remove()
/// @desc Remove all selected keyframes.

function tl_keyframes_remove()
{
	with (obj_keyframe) 
		if (selected)
			instance_destroy()
	
	with (obj_timeline)
	{
		if (!selected || keyframe_select = null)
			continue
		
		// KURG: keep the track (part) selected, only its key selection is gone
		keyframe_select = null
		keyframe_select_amount = 0
		update_matrix = true
	}
}
