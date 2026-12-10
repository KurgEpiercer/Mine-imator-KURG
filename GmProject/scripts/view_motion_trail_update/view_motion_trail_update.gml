/// Observe the evaluated pose without sampling or modifying animation state.
function view_motion_trail_update()
{
	if (!setting_overlay_motion_trails || window_state = "export_movie")
		return 0
	if (tl_edit = null || !instance_exists(tl_edit))
	{
		action_motion_trail_clear()
		return 0
	}
	if (history_resource_update || motion_trail_tl != tl_edit)
		action_motion_trail_clear()
	if (!tl_edit.value_type[e_value_type.TRANSFORM_POS] || !tl_edit.render_visible || tl_edit.hide)
		return 0
	motion_trail_tl = tl_edit
	var frame = floor(timeline_marker);
	if (frame < 0)
		return 0
	var slot = frame mod 241;
	// shortcut: live capture has no unsampled future poses; add isolated pose evaluation for look-ahead.
	motion_trail_frames[slot] = frame
	motion_trail_times[slot] = timeline_marker
	motion_trail_points[slot] = view_motion_trail_point(tl_edit)
}
