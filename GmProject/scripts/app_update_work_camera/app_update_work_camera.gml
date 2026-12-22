function app_update_work_camera()
{
	if (cam_work_jump)
	{
		cam_work_jump = false
		return 0
	}
	
	if (window_busy = "")
	{
		if (tl_focus != null && !instance_exists(tl_focus))
			tl_focus = (tl_edit != null && instance_exists(tl_edit)) ? tl_edit : null

		if (tl_focus != null && tl_focus.value_type[e_value_type.TRANSFORM_POS])
		{
			cam_work_focus_tl = tl_focus
			
			if (cam_work_focus_2d_error)
				cam_work_focus_tl = null
			
			if (cam_work_focus_tl)
			{
				// Ignore NaN positions, they would stick to the camera
				var pos, bounds;
				pos = cam_work_focus_tl.world_pos
				bounds = null
				with (cam_work_focus_tl)
					bounds = tl_get_bounds(true)
				
				// Focus on center of object bounds
				if (bounds != null)
					pos = vec3_mul(vec3_add(bounds[0], bounds[1]), 0.5)
				
				if ((pos[X] + pos[Y] + pos[Z]) * 0 = 0)
				{
					cam_work_focus = point3D_copy(pos)
					cam_work_nan_logged = false
				}
				else if (!cam_work_nan_logged)
				{
					cam_work_nan_logged = true
					log("KURG: selected object has an invalid position", cam_work_focus_tl.display_name, "type", cam_work_focus_tl.type, "frame", timeline_marker)
				}
			}
		}
		else
			cam_work_focus_tl = null
	}
	
	cam_work_zoom += (cam_work_zoom_goal - cam_work_zoom) / max(1, 3 / delta)
	if (abs(cam_work_zoom_goal - cam_work_zoom) < 0.001)
		cam_work_zoom = cam_work_zoom_goal

	//cam_work_zoom = clamp(cam_work_zoom, 1, project_render_distance)
	
	if (cam_work_focus_last[X] != cam_work_focus[X] || 
		cam_work_focus_last[Y] != cam_work_focus[Y] || 
		cam_work_focus_last[Z] != cam_work_focus[Z])
		camera_work_set_angle()
	
	cam_work_focus_last = point3D_copy(cam_work_focus)
	camera_work_set_from()
	
	if (!((cam_work_from[X] + cam_work_from[Y] + cam_work_from[Z] + cam_work_zoom) * 0 = 0))
	{
		log("KURG: work camera became invalid, resetting it", "busy", window_busy, "selected", (tl_edit != null ? tl_edit.display_name : "nothing"), "frame", timeline_marker, "focus", cam_work_focus, "angle", cam_work_angle_xy, cam_work_angle_z, "zoom", cam_work_zoom, cam_work_zoom_goal)
		camera_work_reset()
	}
}
