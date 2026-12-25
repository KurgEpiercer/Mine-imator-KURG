/// @desc Finds the layer rows (one row that is both layer and track) of every timeline, in tree order.
/// tl_update_list shows them directly below their target.

function animation_layer_rows_update()
{
	with (obj_timeline)
	{
		animation_layer_rows = []
		animation_layer_attached = false
	}
	
	animation_layer_rows_collect(app.tree_list)
	with (obj_timeline)
		animation_layer_rows_collect(tree_list)
}

/// @desc Soft light blue of layer rows, darker on light themes so names stay readable.
function animation_layer_color()
{
	return setting_theme.dark ? make_color_rgb(158, 197, 224) : make_color_rgb(62, 104, 134)
}

function animation_layer_rows_collect(list)
{
	for (var i = 0; i < ds_list_size(list); i++)
	{
		var row = list[|i];
		if (!row.animation_layer_root || row.animation_layer_target = "")
			continue
		
		var target = animation_layer_get_target(row);
		if (!instance_exists(target) || target.animation_layer_root || target.animation_layer_target != "")
			continue
		
		// A target shown somewhere inside its own row would hide both
		var up = target;
		while (up != row && instance_exists(up) && up.object_index = obj_timeline)
			up = up.animation_layer_attached ? animation_layer_get_target(up) : up.parent
		if (up = row)
			continue
		
		array_push(target.animation_layer_rows, row)
		row.animation_layer_attached = true
	}
}
