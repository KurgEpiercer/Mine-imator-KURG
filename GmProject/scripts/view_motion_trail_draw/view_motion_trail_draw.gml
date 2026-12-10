/// Draw only in the viewport's gizmo surface, never in movie/image render passes.
function view_motion_trail_draw()
{
	if (window_state = "export_movie" || tl_edit = null || motion_trail_tl != tl_edit)
		return 0
	if (!instance_exists(tl_edit) || !tl_edit.render_visible || tl_edit.hide)
		return 0
	var first = max(0, floor(timeline_marker) - 120);
	var last = floor(timeline_marker) + 120;
	var previous = vec2(0);
	var previous_valid = false;
	var previous_time = -1;
	var oldcolor = draw_get_color();
	var oldalpha = draw_get_alpha();
	draw_set_alpha(oldalpha * 0.8)
	for (var frame = first; frame <= last; frame++)
	{
		var slot = frame mod 241;
		if (motion_trail_frames[slot] != frame)
		{
			previous_valid = false
			continue
		}
		var sample_time = motion_trail_times[slot];
		var color = sample_time <= timeline_marker ? make_color_rgb(80, 185, 255) : make_color_rgb(255, 183, 77);
		var coord = view_shape_project(motion_trail_points[slot]);
		var valid = !point3D_project_error;
		draw_set_color(color)
		if (valid && previous_valid && sample_time > previous_time && sample_time - previous_time <= 1.5)
			view_shape_line_draw(previous, coord)
		if (valid)
			draw_image(spr_icons, icons.CIRCLE, coord[X], coord[Y], 0.25, 0.25, color, 1)
		previous = coord
		previous_valid = valid
		previous_time = sample_time
	}
	draw_set_color(oldcolor)
	draw_set_alpha(oldalpha)
}
