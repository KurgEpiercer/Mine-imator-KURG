/// KURG: camera outline effect, brought over from the 2.0 version of the mod.

/// @arg basesurface
/// Applied to the HDR image in the Standard and Realistic renderers, before depth of field and glow.
function render_fx_outline(prevsurf)
{
	var resultsurf = render_high_get_apply_surface(true);
	
	gpu_set_texrepeat(false)
	surface_set_target(resultsurf)
	{
		draw_clear_alpha(c_black, 0)
		
		render_shader_obj = shader_map[?shader_high_outline]
		with (render_shader_obj)
		{
			shader_use()
			shader_high_outline_set()
		}
		draw_surface_exists(prevsurf, 0, 0)
		with (render_shader_obj)
			shader_clear()
	}
	surface_reset_target()
	gpu_set_texrepeat(true)
	
	return resultsurf
}

function shader_high_outline_set()
{
	texture_set_stage(sampler_handle[e_sampler.DEPTH_BUFFER], surface_get_texture(render_surface_depth))
	texture_set_stage(sampler_handle[e_sampler.NORMAL_BUFFER], surface_get_texture(render_surface_normal))
	gpu_set_texrepeat_ext(sampler_handle[e_sampler.DEPTH_BUFFER], false)
	gpu_set_texrepeat_ext(sampler_handle[e_sampler.NORMAL_BUFFER], false)
	
	render_set_uniform(e_uniform.NEAR, depth_near)
	render_set_uniform(e_uniform.FAR, depth_far)
	render_set_uniform_vec2(e_uniform.SCREEN_SIZE, render_width, render_height)
	shader_tonemap_set()
	
	render_set_uniform(e_uniform.RADIUS, render_camera_effects[e_value.CAM_FX_OUTLINE_RADIUS])
	render_set_uniform(e_uniform.POWER, render_camera_effects[e_value.CAM_FX_OUTLINE_STRENGTH] * 2)
	render_set_uniform_color(e_uniform.COLOR, render_camera_effects[e_value.CAM_FX_OUTLINE_COLOR], 1)
	render_set_uniform_vec2(e_uniform.OUTLINE_DEPTH, render_camera_effects[e_value.CAM_FX_OUTLINE_DEPTH_THRESHOLD] / 10, render_camera_effects[e_value.CAM_FX_OUTLINE_DEPTH_THRESHOLD_FADE])
	render_set_uniform_vec2(e_uniform.OUTLINE_NORMAL, render_camera_effects[e_value.CAM_FX_OUTLINE_NORMAL_THRESHOLD], render_camera_effects[e_value.CAM_FX_OUTLINE_NORMAL_THRESHOLD_FADE])
	render_set_uniform_int(e_uniform.OUTLINE_NORMAL_ENABLED, render_camera_effects[e_value.CAM_FX_OUTLINE_NORMAL])
	render_set_uniform_int(e_uniform.OUTLINE_BLEND_MODE, max(0, ds_list_find_index(outline_blend_mode_list, render_camera_effects[e_value.CAM_FX_OUTLINE_BLEND_MODE])))
}

function action_tl_frame_cam_fx_outline_color(color)
{
	tl_value_set_start(action_tl_frame_cam_fx_outline_color, true)
	tl_value_set(e_value.CAM_FX_OUTLINE_COLOR, color, false)
	tl_value_set_done()
}

function action_tl_frame_cam_fx_outline_radius(val, add)
{
	tl_value_set_start(action_tl_frame_cam_fx_outline_radius, true)
	tl_value_set(e_value.CAM_FX_OUTLINE_RADIUS, val, add)
	tl_value_set_done()
}

function action_tl_frame_cam_fx_outline_strength(val, add)
{
	tl_value_set_start(action_tl_frame_cam_fx_outline_strength, true)
	tl_value_set(e_value.CAM_FX_OUTLINE_STRENGTH, val / 100, add)
	tl_value_set_done()
}

function action_tl_frame_cam_fx_outline_depth_threshold(val, add)
{
	tl_value_set_start(action_tl_frame_cam_fx_outline_depth_threshold, true)
	tl_value_set(e_value.CAM_FX_OUTLINE_DEPTH_THRESHOLD, val / 100, add)
	tl_value_set_done()
}

function action_tl_frame_cam_fx_outline_depth_threshold_fade(val, add)
{
	tl_value_set_start(action_tl_frame_cam_fx_outline_depth_threshold_fade, true)
	tl_value_set(e_value.CAM_FX_OUTLINE_DEPTH_THRESHOLD_FADE, val / 10000, add)
	tl_value_set_done()
}

function action_tl_frame_cam_fx_outline_normal(enable)
{
	tl_value_set_start(action_tl_frame_cam_fx_outline_normal, false)
	tl_value_set(e_value.CAM_FX_OUTLINE_NORMAL, enable, false)
	tl_value_set_done()
}

function action_tl_frame_cam_fx_outline_normal_threshold(val, add)
{
	tl_value_set_start(action_tl_frame_cam_fx_outline_normal_threshold, true)
	tl_value_set(e_value.CAM_FX_OUTLINE_NORMAL_THRESHOLD, val / 100, add)
	tl_value_set_done()
}

function action_tl_frame_cam_fx_outline_normal_threshold_fade(val, add)
{
	tl_value_set_start(action_tl_frame_cam_fx_outline_normal_threshold_fade, true)
	tl_value_set(e_value.CAM_FX_OUTLINE_NORMAL_THRESHOLD_FADE, val / 100, add)
	tl_value_set_done()
}

function action_tl_frame_cam_fx_outline_blend_mode(mode)
{
	tl_value_set_start(action_tl_frame_cam_fx_outline_blend_mode, false)
	tl_value_set(e_value.CAM_FX_OUTLINE_BLEND_MODE, mode, false)
	tl_value_set_done()
}
