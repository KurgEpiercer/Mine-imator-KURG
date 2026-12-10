/// menu_overlay_settings()

function menu_overlay_settings()
{
	draw_set_font(font_label)
	var switchwid;
	switchwid = text_max_width("viewoverlayslight", "viewoverlaysparticle", "viewoverlayspath", "viewoverlaysonionskin", "viewoverlaysmotiontrails", "viewoverlaysmotiontrailclear") + 28 + 16 + 24
	
	tab_control_switch()
	draw_switch("viewoverlayslight", dx, dy, setting_overlay_show_light, action_setting_overlay_show_light)
	tab_next()
	
	tab_control_switch()
	draw_switch("viewoverlaysparticle", dx, dy, setting_overlay_show_particle, action_setting_overlay_show_particle)
	tab_next()
	
	tab_control_switch()
	draw_switch("viewoverlayspath", dx, dy, setting_overlay_show_path, action_setting_overlay_show_path)
	tab_next()
	
	tab_control_switch()
	draw_switch("viewoverlaysguides", dx, dy, setting_overlay_show_guides, action_setting_overlay_show_guides)
	tab_next()
	
	tab_control_switch()
	draw_switch("viewoverlaysmotiontrails", dx, dy, setting_overlay_motion_trails, action_setting_overlay_motion_trails)
	tab_next()
	if (setting_overlay_motion_trails)
	{
		tab_control(32)
		draw_button_label("viewoverlaysmotiontrailclear", dx, dy, dw, icons.RESET, e_button.SECONDARY, action_motion_trail_clear)
		tab_next()
	}

	tab_control_switch()
	draw_switch("viewoverlaysonionskin", dx, dy, setting_overlay_onion_skin, action_setting_overlay_onion_skin)
	tab_next()

	settings_menu_w = (max(switchwid) + 24)
}
