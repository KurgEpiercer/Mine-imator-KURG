/// tl_keyframes_paste(position)
/// @arg position

function tl_keyframes_paste(pos, mirrored = false, validate = false)
{
	var pastemode, tllast, tlpaste;
	pastemode = "free"
	tlpaste = tl_edit
	
	if (copy_kf_amount = 0)
		return false
	
	tllast = null
	for (var k = 0; k < copy_kf_amount; k++) // All keyframes belong to same timeline?
	{
		if (tllast != null && copy_kf_tl_save_id[k] != tllast)
		{
			pastemode = "fixed"
			break
		}
		tllast = copy_kf_tl_save_id[k]
	}
	
	if (pastemode = "fixed")
	{
		// All keyframes belong to same model?
		pastemode = "model"
		tllast = null
		for (var k = 0; k < copy_kf_amount; k++)
		{
			if (tllast != null && copy_kf_tl_part_of_save_id[k] != tllast)
			{
				pastemode = "fixed"
				break
			}
			tllast = copy_kf_tl_part_of_save_id[k]
		}
	}
	
	if (pastemode = "free")
	{
		if (tl_edit_amount != 1) // 1 timeline must be selected for free moving
			pastemode = "fixed"
	}
	
	// Find character to paste into (first selected found)
	else if (pastemode = "model")
	{
		pastemode = "fixed"
		with (obj_timeline)
		{
			if (!selected)
				continue
			
			if (part_of != null)
			{
				tlpaste = part_of
				pastemode = "model"
				break
			}
			
			if (part_list != null)
			{
				tlpaste = id
				pastemode = "model"
				break
			}
		}
	}
	
	// A single copied limb still targets its named part in the selected character when mirrored.
	if (mirrored && pastemode = "free" && tlpaste != null && copy_kf_tl_model_part_name[0] != "")
	{
		if (tlpaste.part_of != null)
			tlpaste = tlpaste.part_of
		if (tlpaste.part_list != null)
			pastemode = "model"
	}
	var targets = [];
	// Resolve and validate the whole paste before inserting any frames.

	for (var k = 0; k < copy_kf_amount; k++)
	{
		var tladd;
		targets[k] = null
		
		if (pastemode = "fixed")
			tladd = save_id_find(copy_kf_tl_part_of_save_id[k])
		else
			tladd = tlpaste
		
		if (tladd = null)
		{
			if (mirrored)
			{
				show_message(text_get("frameeditormirrormissing"))
				return false
			}
			continue
		}
		
		if (pastemode != "free" && tladd.part_list != null && copy_kf_tl_model_part_name[k] != "") // Add to body part
		{
			var part;
			with (tladd)
				part = tl_part_find(app.copy_kf_tl_model_part_name[k])
			
			if (part != null)
				tladd = part
			else
			{
				if (mirrored)
				{
					show_message(text_get("frameeditormirrormissing"))
					return false
				}
				continue
			}
		}
		
		if (mirrored)
		{
			tladd = tl_mirror_timeline(tladd)
			if (tladd = null)
			{
				show_message(text_get("frameeditormirrormissing"))
				return false
			}
		}
		targets[k] = tladd
	}
	if (validate)
		return true
	tl_keyframes_deselect_all()
	// Snapshot occupied destinations before replacing them, so undo restores their full values.
	for (var k = 0; k < copy_kf_amount; k++)
	{
		var target = targets[k];
		if (target = null)
			continue
		for (var j = 0; j < ds_list_size(target.keyframe_list); j++)
			if (target.keyframe_list[|j].position = pos + copy_kf_pos[k])
				tl_keyframe_select(target.keyframe_list[|j])
	}
	if (!history_redo)
		with (history[0])
			history_save_keyframes()
	tl_keyframes_remove()
	tl_keyframes_deselect_all()
	for (var k = 0; k < copy_kf_amount; k++)
	{
		var tladd = targets[k];
		if (tladd = null)
			continue
		var newkf;
		
		with (tladd)
			newkf = tl_keyframe_add(pos + app.copy_kf_pos[k])
		
		for (var v = 0; v < e_value.amount; v++)
			newkf.value[v] = tl_value_find_save_id(v, null, copy_kf_value[k, v])
		
		if (mirrored)
			newkf.value = tl_keyframe_mirror_values(newkf.value, save_id_find(copy_kf_tl_save_id[k]), tladd)
		tl_keyframe_select(newkf)
	}
}
