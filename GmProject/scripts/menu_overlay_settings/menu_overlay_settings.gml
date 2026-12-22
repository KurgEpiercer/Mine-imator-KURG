function menu_overlay_settings()
{
	draw_set_font(font_label)
	var switchwid = text_max_width("view/snap/absolute", "viewoverlaysonionskin", "viewoverlaysmotiontrails", "viewoverlaysmotiontrailclear") + 28 + 16 + 24;
	
	tab_control_switch()
	draw_switch("view/overlay/controls", dx, dy, setting_overlay_view_controls, action_setting_overlay_view_controls)
	tab_next()
	
	tab_control_switch()
	draw_switch("view/overlay/shapes", dx, dy, setting_overlay_view_shapes, action_setting_overlay_view_shapes)
	tab_next()
	
	tab_control_switch()
	draw_switch("view/overlay/guides", dx, dy, setting_overlay_view_guides, action_setting_overlay_view_guides, "view/overlay/guides_tip")
	tab_next()
	
	tab_control_switch()
	draw_switch("viewoverlaysmotiontrails", dx, dy, setting_overlay_motion_trails, action_setting_overlay_motion_trails)
	tab_next()
	if (setting_overlay_motion_trails)
	{
		tab_control(32)
		draw_button_label("viewoverlaysmotiontrailclear", dx, dy, dw, icons.RESET, e_button.NORMAL, action_motion_trail_clear)
		tab_next()
	}

	tab_control_switch()
	draw_switch("viewoverlaysonionskin", dx, dy, setting_overlay_onion_skin, action_setting_overlay_onion_skin)
	tab_next()

	settings_menu_w = (switchwid + 24)
}
