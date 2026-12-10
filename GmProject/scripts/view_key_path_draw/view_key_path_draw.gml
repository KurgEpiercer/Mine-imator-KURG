/// view_key_path_draw(view, camera)
/// @arg view
/// @arg camera
/// @desc KURG key path: draws the selected object's position path through all its keys in the viewport.
/// Key dots drag in the plane facing the camera (hold X/Y/Z to lock to an axis); dragging the line adds a key there.
/// shortcut: assumes the parent is not animated (the path is placed with the parent's current transform);
/// body parts are skipped (their path comes from the rotation chain, they keep the live motion trail).

function view_key_path_draw(view, cam)
{
	var tl = tl_edit;
	var dragging = (window_busy == "viewkeypath" || window_busy == "viewkeypathline");
	
	if (dragging && key_path_view != view)
		return 0
	
	if (window_state == "export_movie" || setting_overlay_key_path == 0 || !view.gizmos || tl == null || !instance_exists(tl) || tl == cam || (setting_overlay_key_path == 1 && tl.type != e_tl_type.CAMERA) ||
		tl.hide || !tl.render_visible || !tl.value_type[e_value_type.TRANSFORM_POS] || tl.type == e_tl_type.BODYPART || tl.value[e_value.POS_TARGET] != null)
	{
		if (dragging)
			window_busy = ""
		return 0
	}
	
	var list = tl.keyframe_list;
	var n = ds_list_size(list);
	if (n < 2)
		return 0
	
	var f0 = list[|0].position;
	var f1 = list[|n - 1].position;
	if (f1 <= f0)
		return 0
	
	// Local position -> world: the current world position plus the parent's rotation/scale of the offset
	if (!dragging)
	{
		key_path_base_w = array_copy_1d(tl.world_pos)
		key_path_base_l = point3D(tl.value[e_value.POS_X], tl.value[e_value.POS_Y], tl.value[e_value.POS_Z])
		key_path_rmat = array_copy_1d(tl.matrix_parent)
		key_path_rmat[MAT_X] = 0
		key_path_rmat[MAT_Y] = 0
		key_path_rmat[MAT_Z] = 0
	}
	
	var step = max(1, ceil((f1 - f0) / 600));
	var count = floor((f1 - f0) / step) + 1;
	var sx = tl_graph_sample(tl, e_value.POS_X, f0, step, count);
	var sy = tl_graph_sample(tl, e_value.POS_Y, f0, step, count);
	var sz = tl_graph_sample(tl, e_value.POS_Z, f0, step, count);
	
	var mx = mouse_x - content_x;
	var my = mouse_y - content_y;
	var canhover = (content_mouseon && window_busy == "" && view.control_mouseon_last == null);
	
	var oldcolor = draw_get_color();
	var oldalpha = draw_get_alpha();
	
	// Line
	var linehover = -1;
	var linebest = 6;
	var prev = vec2(0);
	var prevok = false;
	for (var i = 0; i < count; i++)
	{
		var t = f0 + i * step;
		var wp = point3D_add(key_path_base_w, vec3_mul_matrix(point3D_sub(point3D(sx[i], sy[i], sz[i]), key_path_base_l), key_path_rmat));
		var c = view_shape_project(wp);
		var ok = !point3D_project_error;
		if (ok && prevok)
		{
			draw_set_color(t <= timeline_marker ? make_color_rgb(80, 185, 255) : make_color_rgb(255, 183, 77))
			draw_set_alpha(oldalpha * 0.9)
			view_shape_line_draw(prev, c)
			
			// Distance from the mouse to this segment
			if (canhover)
			{
				var dx = c[X] - prev[X];
				var dy = c[Y] - prev[Y];
				var l2 = dx * dx + dy * dy;
				var p = (l2 > 0 ? clamp(((mx - prev[X]) * dx + (my - prev[Y]) * dy) / l2, 0, 1) : 0);
				var d = point_distance(mx, my, prev[X] + dx * p, prev[Y] + dy * p);
				if (d < linebest)
				{
					linebest = d
					linehover = round(t - step + p * step)
				}
			}
		}
		prev = c
		prevok = ok
	}
	
	// Key dots
	var hoverkf = null;
	var hoverbest = 9;
	for (var k = 0; k < n; k++)
	{
		var kf = list[|k];
		var wp = point3D_add(key_path_base_w, vec3_mul_matrix(point3D_sub(point3D(kf.value[e_value.POS_X], kf.value[e_value.POS_Y], kf.value[e_value.POS_Z]), key_path_base_l), key_path_rmat));
		var c = view_shape_project(wp);
		if (point3D_project_error)
			continue
		var d = point_distance(mx, my, c[X], c[Y]);
		if (canhover && d < hoverbest)
		{
			hoverbest = d
			hoverkf = kf
		}
		var active = (kf == key_path_kf && window_busy == "viewkeypath") || kf.selected;
		draw_image(spr_icons, icons.CIRCLE, c[X], c[Y], 0.5, 0.5, active ? c_accent : c_white, 1)
	}
	
	draw_set_color(oldcolor)
	draw_set_alpha(oldalpha)
	
	// Press a key dot: drag it. Press the line: add a key there once the mouse moves.
	if (hoverkf != null)
	{
		mouse_cursor = cr_size_all
		if (mouse_left_pressed)
			view_key_path_drag_start(view, tl, hoverkf)
	}
	else if (linehover >= 0)
	{
		mouse_cursor = cr_handpoint
		if (mouse_left_pressed)
		{
			window_busy = "viewkeypathline"
			window_focus = string(view)
			key_path_view = view
			key_path_frame = linehover
			key_path_press_x = mouse_x
			key_path_press_y = mouse_y
		}
	}
	
	if (window_busy == "viewkeypathline")
	{
		if (!mouse_left)
			window_busy = "" // a click without dragging changes nothing
		else if (point_distance(mouse_x, mouse_y, key_path_press_x, key_path_press_y) > 4)
		{
			window_busy = ""
			var newkf = null;
			for (var k = 0; k < n; k++)
				if (list[|k].position == key_path_frame)
					newkf = list[|k]
			if (newkf == null)
			{
				action_tl_play_break()
				timeline_marker = key_path_frame
				with (tl)
					tl_update_values()
				action_tl_keyframe_create(tl, key_path_frame)
				for (var k = 0; k < ds_list_size(list); k++)
					if (list[|k].position == key_path_frame)
						newkf = list[|k]
			}
			if (newkf != null)
				view_key_path_drag_start(view, tl, newkf)
		}
	}
	
	// Dragging a key
	if (window_busy == "viewkeypath")
	{
		var dkf = key_path_kf;
		if (dkf == null || !instance_exists(dkf) || ds_list_find_index(list, dkf) < 0)
		{
			window_busy = ""
			return 0
		}
		
		mouse_cursor = cr_size_all
		view_control_plane_update()
		var hit = point3D_plane_intersect(view_control_plane_origin, view_control_plane_normal, cam_from, view_control_ray_dir);
		var move = point3D_sub(hit, view_control_plane_origin);
		
		// Hold X/Y/Z to move along that axis only (Y and Z follow the editor's labels)
		var ax = -1;
		if (keyboard_check(ord("X")))
			ax = X
		else if (keyboard_check(ord("Y")))
			ax = (setting_z_is_up ? Y : Z)
		else if (keyboard_check(ord("Z")))
			ax = (setting_z_is_up ? Z : Y)
		if (ax >= 0)
		{
			var only = vec3(0);
			only[ax] = move[ax]
			move = only
		}
		
		var local = vec3_mul_matrix(move, matrix_inverse(key_path_rmat));
		for (var i = X; i <= Z; i++)
			dkf.value[e_value.POS_X + i] = tl_value_clamp(e_value.POS_X + i, key_path_old[i] + local[i])
		
		tl.update_matrix = true
		with (tl)
			tl_update_values()
		tl_update_matrix()
		
		if (!mouse_left)
		{
			window_busy = ""
			action_tl_path_key(tl, dkf, key_path_old, point3D(dkf.value[e_value.POS_X], dkf.value[e_value.POS_Y], dkf.value[e_value.POS_Z]))
		}
	}
}
