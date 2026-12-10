/// view_key_path_drag_start(view, timeline, keyframe)
function view_key_path_drag_start(view, tl, kf)
{
	key_path_kf = kf
	key_path_view = view
	key_path_old = point3D(kf.value[e_value.POS_X], kf.value[e_value.POS_Y], kf.value[e_value.POS_Z])
	var wp = point3D_add(key_path_base_w, vec3_mul_matrix(point3D_sub(key_path_old, key_path_base_l), key_path_rmat));
	view_control_plane_start(wp, point3D_sub(cam_from, wp))
	window_busy = "viewkeypath"
	window_focus = string(view)
}
