function view_onion_draw(view)
{
	if (window_state = "export_movie" || timeline_playing || tl_edit = null || !instance_exists(tl_edit))
		return 0
	var root = tl_edit;
	if (root.animation_layer_target != "")
		root = animation_layer_get_target(root)
	if (!instance_exists(root))
		return 0
	if (root.part_of != null)
		root = root.part_of
	if (onion_dirty || onion_root != root || onion_marker != timeline_marker)
	{
		view_onion_clear()
		if (timeline_marker >= 5)
			onion_previous = view_onion_prepare_pose(editor_pose_capture(timeline_marker - 5, root))
		if (timeline_marker + 5 <= timeline_length)
			onion_next = view_onion_prepare_pose(editor_pose_capture(timeline_marker + 5, root))
		onion_root = root
		onion_marker = timeline_marker
		onion_dirty = false
	}
	var oldmode = render_mode;
	var oldshader = render_shader_obj;
	// Surfaces are reused per viewport, since each camera has a different projection.
	view.surface_onion_previous = view_onion_render_pose(onion_previous, view.surface_onion_previous)
	view.surface_onion_next = view_onion_render_pose(onion_next, view.surface_onion_next)
	render_mode = oldmode
	render_shader_obj = oldshader
	if (surface_exists(render_target))
	{
		surface_set_target(render_target)
		draw_surface_ext(view.surface_onion_previous, 0, 0, 1, 1, 0, make_color_rgb(80, 185, 255), 0.25)
		draw_surface_ext(view.surface_onion_next, 0, 0, 1, 1, 0, make_color_rgb(255, 183, 77), 0.25)
		surface_reset_target()
	}
}
