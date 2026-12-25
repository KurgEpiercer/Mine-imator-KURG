/// Temporarily compose transforms for matrix/IK evaluation; keep editable key values intact.
function animation_layers_begin()
{
	app.animation_layers_depth++
	if (app.animation_layers_depth > 1)
		return 0
	app.animation_layers_saved_tl = []
	app.animation_layers_saved_value = []
	for (var i = 0; i < ds_list_size(app.project_timeline_list); i++)
	{
		var track = app.project_timeline_list[|i];
		if (track.animation_layer_target = "" || track.hide || !track.value[e_value.VISIBLE] || ds_list_size(track.keyframe_list) = 0)
			continue
		var layer = track.animation_layer_root ? track : track.parent;
		if (!instance_exists(layer) || !layer.animation_layer_root || layer.hide || !layer.value[e_value.VISIBLE])
			continue
		var target = animation_layer_get_target(track);
		if (!instance_exists(target) || target.animation_layer_root || target.animation_layer_target != "")
			continue
		var weight = clamp(layer.value[e_value.ALPHA], 0, 1);
		if (weight = 0)
			continue
		if (!array_contains(app.animation_layers_saved_tl, target))
		{
			array_add(app.animation_layers_saved_tl, target)
			array_add(app.animation_layers_saved_value, array_copy_1d(target.value), false)
		}
		for (var axis = 0; axis < 3; axis++)
		{
			var channels = [e_value.POS_X + axis, e_value.ROT_X + axis, e_value.SCA_X + axis, e_value.BEND_ANGLE_X + axis];
			for (var c = 0; c < 4; c++)
			{
				var vid = channels[c];
				target.value[vid] = animation_layer_blend(target.value[vid], track.value[vid], weight, layer.animation_layer_mode, c = 2)
			}
		}
		target.update_matrix = true
	}
}
