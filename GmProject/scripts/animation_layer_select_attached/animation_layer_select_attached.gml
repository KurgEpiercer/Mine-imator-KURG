/// @desc Selects the layer rows of the selected timelines, so they are deleted or duplicated together.

function animation_layer_select_attached()
{
	with (obj_timeline)
	{
		if (selected || !animation_layer_root || animation_layer_target = "")
			continue
		
		var target = animation_layer_get_target(id);
		if (instance_exists(target) && target.selected && target.part_of = null)
			selected = true
	}
}

/// @desc Whether the selection is animation layers and nothing else, not even keyframes.

function animation_layer_only_selected()
{
	var found = false;
	with (obj_timeline)
	{
		if (!selected)
			continue
		if (keyframe_select_amount > 0 || (!animation_layer_root && animation_layer_target = ""))
			return false
		found = true
	}
	return found
}
