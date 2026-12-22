function tab_frame_editor_keyframe()
{
	var animated, hidden;
	animated = tl_edit.animated
	hidden = tl_edit.hide
	
	if ((!animated || hidden) && tl_edit_amount > 1)
	{
		with (obj_timeline)
		{
			if (!selected)
				continue
			if (self.animated)
				animated = true
			if (!hide)
				hidden = false
		}
	}
	
	if (!animated)
	{
		draw_tooltip_label(tl_edit_amount > 1 ? "frame_editor/not_animated_multiple" : "frame_editor/not_animated", icons.INFO, e_toast.INFO)
		dy += 8
		
		tab_control_button_label()
		if (draw_button_label("frame_editor/animated", dx + dw / 2, dy, null, null, e_button.FILLED, null, e_anchor.CENTER))
			action_tl_animated(true)
		tab_next()
		
		return 0
	}

	// Transition
	var transition = tl_edit.value[e_value.TRANSITION];
	if (transition != "linear" && transition != "instant" && transition != "bezier" && transition != "smooth" && transition != "spline")
	{
		if (string_contains(transition, "easeinout"))
		{
			transition = string_replace(transition, "easeinout", "")
			content_text = text_get("transition/ease/inout", text_get("transition/ease/" + transition))
		}
		
		if (string_contains(transition, "easein"))
		{
			transition = string_replace(transition, "easein", "")
			content_text = text_get("transition/ease/in", text_get("transition/ease/" + transition))
		}
		
		if (string_contains(transition, "easeout"))
		{
			transition = string_replace(transition, "easeout", "")
			content_text = text_get("transition/ease/out", text_get("transition/ease/" + transition))
		}
	}
	else
		content_text = text_get("transition/" + transition)
	
	tab_control_menu(ui_large_height)
	draw_button_menu("frame_editor/transition", e_menu.TRANSITION_LIST, dx, dy, dw, ui_large_height, tl_edit.value[e_value.TRANSITION], content_text, menu_transitions, false, transition_texture_small_map[?tl_edit.value[e_value.TRANSITION]])
	tab_next()
	
	// KURG per-axis transitions: put the selected keys' axes back on the main transition
	var axisov = false;
	for (var k = 0; k < ds_list_size(tl_edit.keyframe_list) && !axisov; k++)
		if (tl_edit.keyframe_list[|k].selected)
			axisov = tl_key_has_axis_trans(tl_edit.keyframe_list[|k])
	if (axisov)
	{
		tab_control_button_label()
		if (draw_button_label("frameeditoraxisrevert", dx, dy, dw, null, e_button.NORMAL))
			action_tl_axis_transition("", [e_value.AXIS_TRANS_POS_X, e_value.AXIS_TRANS_POS_Y, e_value.AXIS_TRANS_POS_Z, e_value.AXIS_TRANS_ROT_X, e_value.AXIS_TRANS_ROT_Y, e_value.AXIS_TRANS_ROT_Z, e_value.AXIS_TRANS_SCA_X, e_value.AXIS_TRANS_SCA_Y, e_value.AXIS_TRANS_SCA_Z])
		tab_next()
	}
	
	// KURG Smooth/Spline shaping (per key: affects the curve leaving and arriving at this key)
	if (tl_edit.value[e_value.TRANSITION] = "smooth" || tl_edit.value[e_value.TRANSITION] = "spline")
	{
		tab_control_meter()
		draw_meter("frameeditorsmoothtension", dx, dy, dw, round(tl_edit.value[e_value.SMOOTH_TENSION] * 100), -100, 100, 0, 1, tab.keyframe.tbx_smooth_tension, action_tl_frame_smooth_tension, "tooltipsmoothtension")
		tab_next()
		tab_control_meter()
		draw_meter("frameeditorsmoothbias", dx, dy, dw, round(tl_edit.value[e_value.SMOOTH_BIAS] * 100), -100, 100, 0, 1, tab.keyframe.tbx_smooth_bias, action_tl_frame_smooth_bias, "tooltipsmoothbias")
		tab_next()
	}
	
	// Bezier curve (Advanced mode only)
	if (tl_edit.value[e_value.TRANSITION] = "bezier" && setting_advanced_mode)
	{
		tab_control(208)
		
		var yy = dy;
		
		context_menu_group_temp = e_context_group.EASE
		
		// Ease in
		textfield_group_add("frame_editor/ease_in_x", floor(tl_edit.value[e_value.EASE_IN_X] * 100), 100, action_tl_frame_ease_in_x, X, tab.keyframe.tbx_ease_in_x, null, 0.5, 0, 100)
		textfield_group_add("frame_editor/ease_in_y", floor(tl_edit.value[e_value.EASE_IN_Y] * 100), 0, action_tl_frame_ease_in_y, Z, tab.keyframe.tbx_ease_in_y, null, 0.5, -no_limit, no_limit)
		draw_textfield_group("frame_editor/ease_in", dx, yy, (dw/2) - 8, null, -no_limit, no_limit, 1, false, true, 3)
		yy += (40 + label_height)
		
		// Ease out
		textfield_group_add("frame_editor/ease_out_x", floor(tl_edit.value[e_value.EASE_OUT_X] * 100), 0, action_tl_frame_ease_out_x, X, tab.keyframe.tbx_ease_out_x, null, 0.5, 0, 100)
		textfield_group_add("frame_editor/ease_out_y", floor(tl_edit.value[e_value.EASE_OUT_Y] * 100), 100, action_tl_frame_ease_out_y, Z, tab.keyframe.tbx_ease_out_y, null, 0.5, -no_limit, no_limit)
		draw_textfield_group("frame_editor/ease_out", dx, yy, (dw/2) - 8, null, -no_limit, no_limit, 1, false, true, 3)
		yy += (40 + label_height)
		
		// Link ease in/out
		if (draw_button_icon("frame_editor/linkeaseinout", dx, yy, 24, 24, tab.keyframe.ease_link, icons.LINK, null, false, "tooltip/link_ease_in_out"))
			tab.keyframe.ease_link = !tab.keyframe.ease_link
		
		// Copy/paste/reset ease
		if (context_menu_name = "")
			context_menu_group = context_menu_group_temp
		
		draw_button_icon("frame_editor/easecopy", dx + 28, yy, 24, 24, false, icons.COPY, action_group_copy, false, "context_menu/group/copy")
		draw_button_icon("frame_editor/easepaste", dx + (28 * 2), yy, 24, 24, false, icons.PASTE, action_group_paste, context_group_copy_list[|context_menu_group] = null, "context_menu/group/paste")
		draw_button_icon("frame_editor/easereset", dx + (28 * 3), yy, 24, 24, false, icons.RESET, action_group_reset, false, "context_menu/group/reset")
		
		// Draw curve editor
		draw_bezier_graph(dx + dw/2, dy, dw/2, tab_control_h, [ tl_edit.value[e_value.EASE_IN_X], tl_edit.value[e_value.EASE_IN_Y], tl_edit.value[e_value.EASE_OUT_X], tl_edit.value[e_value.EASE_OUT_Y] ], tab.keyframe.ease_link)
		
		context_menu_group_temp = null
		
		tab_next()
	}
	
	// Visible/Enabled
	var visiblename = "visible";
	if (tl_edit.type = e_tl_type.CAMERA ||
		tl_edit.type = e_tl_type.CAMERA_EFFECT ||
		tl_edit.type = e_tl_type.ENVIRONMENT)
		visiblename = "enabled"
	
	tab_control_switch()
	draw_switch("frame_editor/" + visiblename, dx, dy, tl_edit.value[e_value.VISIBLE], action_tl_frame_visible)
	tab_next()
	
	// Hidden status
	if (hidden)
		draw_tooltip_label(tl_edit_amount > 1 ? "frame_editor/hidden_multiple" : "frame_editor/hidden", icons.INFO, e_toast.INFO)
}
