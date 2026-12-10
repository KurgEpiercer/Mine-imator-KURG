/// Render a silhouette with isolated bend meshes; restore borrowed timeline fields immediately.
function view_onion_render_pose(pose, surf)
{
	surf = surface_require(surf, render_width, render_height)
	surface_set_target(surf)
	draw_clear_alpha(c_black, 0)
	render_world_start()
	render_mode = e_render_mode.SELECT
	render_shader_obj = shader_map[?render_mode_shader_map[?render_mode]]
	with (render_shader_obj)
		shader_use()
	render_world_tl_reset()
	render_set_uniform_color("uReplaceColor", c_white, 1)
	for (var i = 0; i < array_length(pose); i++)
	{
		var entry = pose[i];
		var tl = entry[0];
		if (!instance_exists(tl))
			continue
		if (tl.type = e_tl_type.CHARACTER || tl.type = e_tl_type.SPECIAL_BLOCK || tl.type = e_tl_type.FOLDER || tl.type = e_tl_type.BACKGROUND || tl.type = e_tl_type.AUDIO || tl.type = e_tl_type.PATH_POINT || tl.type = e_tl_type.PARTICLE_SPAWNER || tl.type = e_tl_type.SPOT_LIGHT || tl.type = e_tl_type.POINT_LIGHT || tl.type = e_tl_type.CAMERA)
			continue
		if (tl.type = e_tl_type.MODEL && (tl.temp.model = null || tl.temp.model.model_format = e_model_format.MIMODEL))
			continue
		var oldmatrix = tl.matrix_render;
		var oldmap = tl.model_shape_vbuffer_map;
		tl.matrix_render = entry[1]
		if (entry[3] != null)
			tl.model_shape_vbuffer_map = entry[3]
		with (tl)
			render_world_tl_obj()
		tl.matrix_render = oldmatrix
		tl.model_shape_vbuffer_map = oldmap
	}
	render_world_tl_reset()
	with (render_shader_obj)
		shader_clear()
	render_world_done()
	surface_reset_target()
	return surf
}
