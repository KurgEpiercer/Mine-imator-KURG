function tab_animation_layers()
{
	if (instance_exists(tl_edit) && tl_edit.ik_pose_owner != "")
		return 0
	if (tl_edit = null)
		return 0
	var layer = tl_edit;
	if (!layer.animation_layer_root && layer.animation_layer_target != "")
		layer = layer.parent
	if (layer.animation_layer_root)
	{
		tab_control(32)
		draw_button_label("layeradditive", dx, dy, (dw - 8) / 2, null, layer.animation_layer_mode = "additive" ? e_button.FILLED : e_button.NORMAL, action_animation_layer_additive)
		draw_button_label("layeroverride", dx + (dw + 8) / 2, dy, (dw - 8) / 2, null, layer.animation_layer_mode = "override" ? e_button.FILLED : e_button.NORMAL, action_animation_layer_override)
		tab_next()
		if (tl_edit.animation_layer_root)
		{
			tab_control_meter()
			draw_meter("layerweight", dx, dy, dw, round(layer.value[e_value.ALPHA] * 100), 0, 100, 100, 1, tab.keyframe.tbx_layer_weight, action_tl_frame_alpha)
			tab_next()
		}
	}
	if (layer.animation_layer_root && layer.animation_layer_target = "")
	{
		var convertible = animation_layer_convertible(layer);
		tab_control(32)
		tip_set(text_get(convertible ? "layerconverttip" : "layerconvertnotip"), dx, dy, dw, 32)
		// Converting deletes the layer these panels are drawing, so app_event_step does it before the next frame
		if (draw_button_label("layerconvert", dx, dy, dw, null, e_button.NORMAL, null, e_anchor.LEFT, timeline_playing || !convertible))
			animation_layer_convert_request = true
		tab_next()
	}
	if (!layer.animation_layer_root || layer.animation_layer_target != "")
	{
		tab_control(32)
		draw_button_label("layernew", dx, dy, dw, icons.FOLDER_ADD, e_button.NORMAL, action_animation_layer_add, e_anchor.LEFT, timeline_playing)
		tab_next()
	}
	if (tl_edit.animation_layer_target != "")
	{
		var target = animation_layer_get_target(tl_edit);
		if (!instance_exists(target) || !target.value_type[e_value_type.TRANSFORM_BEND])
			return 0
		for (var axis = 0; axis < 3; axis++)
		{
			axis_edit = axis
			var labels = ["x", "y", "z"];
			textfield_group_add("frame_editor/bend/" + labels[axis], tl_edit.value[e_value.BEND_ANGLE_X + axis], 0, action_tl_frame_bend_angle, axis, tab.transform.tbx_bend[axis], null, 0.1, -180, 180)
		}
		tab_control_textfield_group()
		draw_textfield_group("layerbend", dx, dy, dw, 0.1, -180, 180, 0.1)
		tab_next()
	}
}
