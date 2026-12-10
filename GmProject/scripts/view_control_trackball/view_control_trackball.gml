/// view_control_trackball(view, len)
/// @arg view
/// @arg len
/// @desc Drag inside the rotate rings to roll the object freely, like Blender's trackball.

function view_control_trackball(view, len)
{
	var scale = ((render_quality = e_view_mode.RENDER && render_view_scaling) ? setting_view_scaling_value : 1);
	var center = tl_edit.world_pos;
	var pos2D = view_shape_project(center);
	if (point3D_project_error)
		return 0
	
	// Screen right/up in world space, checked against the projection so handedness can't flip them
	var front = vec3_normalize(point3D_sub(cam_from, center));
	var right = vec3_normalize(vec3_cross(front, cam_up));
	var up = vec3_cross(right, front);
	var r2D = view_shape_project(point3D_add(center, vec3_mul(right, len)));
	if (point3D_project_error)
		return 0
	if (r2D[X] < pos2D[X])
		right = vec3_mul(right, -1)
	var u2D = view_shape_project(point3D_add(center, vec3_mul(up, len)));
	if (!point3D_project_error && u2D[Y] > pos2D[Y])
		up = vec3_mul(up, -1)
	var radius = point_distance(pos2D[X], pos2D[Y], r2D[X], r2D[Y]);
	
	var mx = (mouse_x - content_x) * scale, my = (mouse_y - content_y) * scale;
	var dragging = (window_busy = "rendertrackball" && view_control_edit_view = view);
	var hover = (!dragging && window_busy = "" && place_tl = null && content_mouseon && view.control_mouseon = null && view.control_mouseon_last = null && point_distance(mx, my, pos2D[X], pos2D[Y]) < radius * 0.9);
	
	// Faint sphere outline, brighter when usable
	draw_set_color(c_white)
	draw_set_alpha(dragging || hover ? 0.6 : 0.15)
	var prev = [pos2D[X] + radius, pos2D[Y]];
	for (var i = 1; i <= 48; i++)
	{
		var nxt = [pos2D[X] + cos(pi * 2 * i / 48) * radius, pos2D[Y] + sin(pi * 2 * i / 48) * radius];
		view_shape_line_draw(prev, nxt)
		prev = nxt
	}
	draw_set_alpha(1)
	
	if (hover && mouse_left_pressed)
	{
		window_busy = "rendertrackball"
		view_control_edit_view = view
		view_control_length = len
		view_transform_rotation_begin()
		view_control_trackball_mat = array_copy_1d(MAT_IDENTITY)
		return 0
	}
	
	if (!dragging)
		return 0
	
	mouse_cursor = cr_handpoint
	if (!mouse_still)
	{
		var dx = mouse_x - mouse_previous_x, dy = mouse_y - mouse_previous_y;
		var move = vec3_add(vec3_mul(right, dx), vec3_mul(up, -dy));
		var step = view_trackball_matrix(front, move, point_distance(0, 0, dx, dy) * 0.5 * dragger_multiplier);
		view_control_trackball_mat = matrix_multiply(view_control_trackball_mat, step)
		view_transform_rotate_world(view_control_trackball_mat)
	}
	
	if (!mouse_left)
	{
		window_busy = ""
		view_control_length = null
		view_control_transform_start = []
	}
}
