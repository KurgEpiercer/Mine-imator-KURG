/// tl_value_set_same_keys(history)
/// @arg history
/// @desc Returns whether the keyframes marked for editing are the ones the given history step edited.

function tl_value_set_same_keys(hobj)
{
	var n = 0;
	var same = true;
	with (obj_keyframe)
	{
		if (!edit || !same)
			continue
		
		if (n >= hobj.kf_set_amount || hobj.kf_set_tl_save_id[n] != save_id_get(timeline) || hobj.kf_set_index[n] != ds_list_find_index(timeline.keyframe_list, id))
			same = false
		n++
	}
	return (same && n = hobj.kf_set_amount)
}
