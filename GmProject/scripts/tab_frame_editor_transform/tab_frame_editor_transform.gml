/// tab_frame_editor_transform()

function tab_frame_editor_transform()
{
	dy -= 8
	tab_transform_space()
	tab_animation_layers()
	tab_followthrough()
	
	// KURG keyframed parent switch: choose what this object follows from the playhead on
	if (tl_parent_switch_allowed(tl_edit))
	{
		var ptarget = tl_edit.value[e_value.PARENT_TARGET];
		var ptext = text_get("frameeditorparentswitchnone");
		if (ptarget != null && instance_exists(ptarget))
			ptext = ptarget.display_name
		tab_control_menu()
		draw_button_menu("frameeditorparentswitch", e_menu.TIMELINE, dx, dy, dw, 24, ptarget, ptext, action_tl_parent_switch, timeline_playing || tl_edit.lock)
		tab_next()
	}
	
	var taby;
	
	// Position
	taby = dy
	microani_set("tabposition", null, false, false, false)
	tab_frame_editor_position()
	microani_set("tabposition", null, false, false, false)
	microani_update(app_mouse_box(dx, taby, dw, dy - taby) && content_mouseon, false, false)
	
	// Rotation
	taby = dy
	microani_set("tabrotation", null, false, false, false)
	tab_frame_editor_rotation()
	microani_set("tabrotation", null, false, false, false)
	microani_update(app_mouse_box(dx, taby, dw, dy - taby) && content_mouseon, false, false)
	
	// Scale
	taby = dy
	microani_set("tabscale", null, false, false, false)
	tab_frame_editor_scale()
	microani_set("tabscale", null, false, false, false)
	microani_update(app_mouse_box(dx, taby, dw, dy - taby) && content_mouseon, false, false)
	
	// Bend
	taby = dy
	microani_set("tabbend", null, false, false, false)
	tab_frame_editor_bend()
	microani_set("tabbend", null, false, false, false)
	microani_update(app_mouse_box(dx, taby, dw, dy - taby) && content_mouseon, false, false)
	
	tab_control(32)
	draw_button_label("frameeditormirror", dx, dy, dw, icons.MIRROR_HORIZONTALLY, e_button.SECONDARY, action_tl_keyframes_mirror, e_anchor.LEFT, tl_edit.keyframe_select = null || timeline_playing)
	tab_next()

	// Path point settings
	tab_frame_editor_path_point()
}
