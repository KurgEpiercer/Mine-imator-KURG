function smear_defaults()
{
	return [false, false, 0, 60, 2, 1, 0.8, c_black, 1]
}

function smear_validate(config)
{
	var result = smear_defaults();
	if (!is_array(config) || (array_length(config) != 8 && array_length(config) != 9))
		return result
	if (array_length(config) = 8)
		result[8] = 0 // Preserve the original Classic style in existing smear projects.
	var lo = [0, 0, 0, 0, 0.25, 0.1, 0, 0, 0];
	var hi = [1, 1, 1000000, 1000000, 8, 3, 1, 16777215, 3];
	for (var i = 0; i < array_length(config); i++)
	{
		var val = value_get_real(config[i], result[i]);
		if (val = null || val != val)
			val = result[i]
		result[i] = clamp(val, lo[i], hi[i])
		if (i < 4 || i >= 7)
			result[i] = round(result[i])
	}
	result[3] = max(result[2], result[3])
	return result
}

function smear_load(list)
{
	var config = [];
	if (ds_list_valid(list))
		for (var i = 0; i < min(9, ds_list_size(list)); i++)
			array_add(config, list[|i])
	return smear_validate(config)
}

function smear_custom(config)
{
	var defaults = smear_defaults();
	for (var i = 0; i < 9; i++)
		if (config[i] != defaults[i])
			return true
	return false
}

function smear_available(track)
{
	return instance_exists(track) && track.type = e_tl_type.BODYPART && track.model_part != null && track.animation_layer_target = "" && track.ik_pose_owner = ""
}

function action_smear_set(index, val, add = false)
{
	var track;
	if (app.history_undo || app.history_redo)
	{
		track = save_id_find(history_data.smear_track_id)
		if (!instance_exists(track))
			return 0
		track.smear_config = array_copy_1d(app.history_undo ? history_data.smear_old : history_data.smear_new)
	}
	else
	{
		track = app.tl_edit
		if (!smear_available(track) || app.timeline_playing || index < 0 || index > 8)
			return 0
		var config = array_copy_1d(track.smear_config);
		config[index] = config[index] * add + val
		config = smear_validate(config)
		if (config[index] = track.smear_config[index] && config[3] = track.smear_config[3])
			return 0
		var h = history_set(action_smear_set);
		h.smear_track_id = track.save_id
		h.smear_old = array_copy_1d(track.smear_config)
		h.smear_new = array_copy_1d(config)
		track.smear_config = config
	}
	app.smear_dirty = true
	app.history_resource_update = true
	render_samples = -1
}
function action_smear_enabled(val)
{
	action_smear_set(0, val)
	if (val)
		collapse_map[?"smearframes"] = true
}
function action_smear_range(val) { action_smear_set(1, val) }
function action_smear_start(val, add) { action_smear_set(2, val, add) }
function action_smear_end(val, add) { action_smear_set(3, val, add) }
function action_smear_amount(val, add) { action_smear_set(4, val, add) }
function action_smear_width(val, add) { action_smear_set(5, val, add) }
function action_smear_opacity(val, add) { action_smear_set(6, val / 100, add) }
function action_smear_color(val) { action_smear_set(7, val) }
function action_smear_style(val) { action_smear_set(8, val) }

function action_smear_key(enable)
{
	tl_value_set_start(action_smear_key, false)
	tl_value_set(e_value.SMEAR_ACTIVE, enable, false)
	tl_value_set_done()
	app.smear_dirty = true
}

function smear_style_names()
{
	return ["smearclassic", "smearbrush", "smearslashes", "smearcrescent"]
}

function tab_smear_frames()
{
	if (!smear_available(app.tl_edit))
		return 0
	var config = app.tl_edit.smear_config;
	tab_control_switch()
	draw_button_collapse("smearframes", collapse_map[?"smearframes"], action_smear_enabled, config[0], "smearframeslabel")
	tab_next()
	if (!config[0] || !collapse_map[?"smearframes"])
		return 0
	tab_collapse_start()
	tab_control_switch()
	draw_switch("smearkeyactive", dx, dy, app.tl_edit.value[e_value.SMEAR_ACTIVE], action_smear_key)
	tab_next()
	tab_control_menu()
	var styles = smear_style_names();
	draw_button_menu("smearstyle", e_menu.LIST, dx, dy, dw, 24, config[8], text_get(styles[config[8]]), action_smear_style)
	tab_next()
	tab_control_togglebutton()
	togglebutton_add("smearwhole", null, false, !config[1], action_smear_range)
	togglebutton_add("smearrange", null, true, config[1], action_smear_range)
	draw_togglebutton("smearscope", dx, dy, true, true)
	tab_next()
	if (config[1])
	{
		tab_control_dragger()
		draw_dragger("smearstart", dx, dy, dragger_width, config[2], 1, 0, 1000000, 0, 1, tab.transform.tbx_smear_start, action_smear_start)
		tab_next()
		tab_control_dragger()
		draw_dragger("smearend", dx, dy, dragger_width, config[3], 1, config[2], 1000000, 60, 1, tab.transform.tbx_smear_end, action_smear_end)
		tab_next()
	}
	tab_control_dragger()
	draw_dragger("smearamount", dx, dy, dragger_width, config[4], 0.05, 0.25, 8, 2, 0.01, tab.transform.tbx_smear_amount, action_smear_amount)
	tab_next()
	tab_control_dragger()
	draw_dragger("smearwidth", dx, dy, dragger_width, config[5], 0.05, 0.1, 3, 1, 0.01, tab.transform.tbx_smear_width, action_smear_width)
	tab_next()
	tab_control_meter()
	draw_meter("smearopacity", dx, dy, dw, round(config[6] * 100), 0, 100, 80, 1, tab.transform.tbx_smear_opacity, action_smear_opacity)
	tab_next()
	tab_control_color()
	draw_button_color("smearcolor", dx, dy, dw, config[7], c_black, false, action_smear_color)
	tab_next()
	tab_collapse_end()
}

function smear_clear()
{
	for (var i = 0; i < array_length(app.smear_buffers); i++)
		vbuffer_destroy(app.smear_buffers[i][1])
	app.smear_buffers = []
	app.smear_frame = null
	app.smear_dirty = true
}

function smear_matrix(pose, track)
{
	for (var i = 0; i < array_length(pose); i++)
		if (pose[i][0] = track)
		{
			if (array_length(pose[i]) > 3 && !pose[i][3])
				return null
			return pose[i][1]
		}
	return null
}

// Two crossing swept strips remain visible for motion along or across the limb.
function smear_vertices(matrices, bounds_start, bounds_end, width, opacity, style = 0)
{
	if (style > 0)
		return smear_strokes(matrices, bounds_start, bounds_end, width, opacity, style)
	var result = [];
	if (array_length(matrices) < 2)
		return result
	var span = vec3_sub(bounds_end, bounds_start);
	var center = vec3_mul(vec3_add(bounds_start, bounds_end), 0.5);
	var axis = 0;
	for (var i = 1; i < 3; i++)
		if (abs(span[i]) > abs(span[axis]))
			axis = i
	var other_axis = (axis + 1) mod 3;
	var remaining_axis = (axis + 2) mod 3;
	if (abs(span[remaining_axis]) > abs(span[other_axis]))
		other_axis = remaining_axis
	for (var ribbon = 0; ribbon < 2; ribbon++)
	{
		var ribbon_axis = (ribbon = 0 ? axis : other_axis);
		var start = array_copy_1d(center), finish = array_copy_1d(center);
		start[ribbon_axis] = bounds_start[ribbon_axis]
		finish[ribbon_axis] = bounds_end[ribbon_axis]
		for (var s = 0; s < array_length(matrices) - 1; s++)
		{
			if (!is_array(matrices[s]) || !is_array(matrices[s + 1]))
				continue
			var mat1 = matrices[s], mat2 = matrices[s + 1];
			// Test untapered points so taper alone never leaves a stationary trail.
			if (max(point3D_distance(point3D_mul_matrix(start, mat1), point3D_mul_matrix(start, mat2)), point3D_distance(point3D_mul_matrix(finish, mat1), point3D_mul_matrix(finish, mat2))) < 0.02)
				continue
			var t1 = s / (array_length(matrices) - 1), t2 = (s + 1) / (array_length(matrices) - 1);
			var half = span[ribbon_axis] * 0.5 * width;
			var a = array_copy_1d(center), b = array_copy_1d(center), c = array_copy_1d(center), d = array_copy_1d(center);
			a[ribbon_axis] -= half * (1 - 0.85 * t1)
			b[ribbon_axis] += half * (1 - 0.85 * t1)
			c[ribbon_axis] -= half * (1 - 0.85 * t2)
			d[ribbon_axis] += half * (1 - 0.85 * t2)
			a = point3D_mul_matrix(a, mat1)
			b = point3D_mul_matrix(b, mat1)
			c = point3D_mul_matrix(c, mat2)
			d = point3D_mul_matrix(d, mat2)
			var normal = vec3_cross(vec3_sub(b, a), vec3_sub(c, a));
			if (vec3_length(normal) < 0.000001)
				continue
			normal = vec3_normalize(normal)
			var alpha1 = opacity * power(1 - t1, 2), alpha2 = opacity * power(1 - t2, 2);
			array_add(result, [a, normal, alpha1], false)
			array_add(result, [b, normal, alpha1], false)
			array_add(result, [c, normal, alpha2], false)
			array_add(result, [c, normal, alpha2], false)
			array_add(result, [b, normal, alpha1], false)
			array_add(result, [d, normal, alpha2], false)
		}
	}
	return result
}

function smear_prepare()
{
	if (app.editor_pose_sampling || (!app.smear_dirty && app.smear_frame = app.timeline_marker))
		return 0
	smear_clear()
	var times = [], requests = [];
	for (var i = 0; i < ds_list_size(app.project_timeline_list); i++)
	{
		var track = app.project_timeline_list[|i];
		if (!smear_available(track) || !track.smear_config[0] || !track.value[e_value.SMEAR_ACTIVE] || track.hide || !track.value_inherit[e_value.VISIBLE])
			continue
		var config = track.smear_config;
		if (config[6] <= 0 || (config[1] && (app.timeline_marker < config[2] || app.timeline_marker > config[3])))
			continue
		var steps = clamp(ceil(config[4]), 1, 4);
		var slots = [];
		for (var sample = 1; sample <= steps; sample++)
		{
			var frame = max(config[1] ? config[2] : 0, app.timeline_marker - config[4] * sample / steps);
			var slot = -1;
			for (var p = 0; p < array_length(times); p++)
				if (abs(times[p] - frame) < 0.000001)
					slot = p
			if (slot < 0)
			{
				slot = array_length(times)
				array_add(times, frame)
			}
			array_add(slots, slot)
		}
		array_add(requests, [track, slots], false)
	}
	// Create the shared texture before scene passes can have multiple render targets attached.
	if (array_length(requests) > 0 && !surface_exists(app.smear_white_surface))
	{
		app.smear_white_surface = surface_create(1, 1)
		surface_set_target(app.smear_white_surface)
		draw_clear_alpha(c_white, 1)
		surface_reset_target()
	}
	var poses = editor_pose_capture_batch(times, app);
	for (var i = 0; i < array_length(requests); i++)
	{
		var track = requests[i][0];
		var config = track.smear_config;
		// The live pose is already evaluated; do not snapshot and evaluate it again.
		var matrices = [array_copy_1d(track.matrix_render)];
		for (var sample = 0; sample < array_length(requests[i][1]); sample++)
		{
			var previous_matrix = smear_matrix(poses[requests[i][1][sample]], track);
			if (previous_matrix = null)
				break
			array_add(matrices, previous_matrix, false)
		}
		var mesh = smear_vertices(matrices, track.model_part.bounds_start, track.model_part.bounds_end, config[5], config[6] * track.value_inherit[e_value.ALPHA], config[8]);
		if (array_length(mesh) = 0)
			continue
		var saved = [vbuffer_current, vertex_rgb, vertex_alpha, vertex_wave, vertex_emissive, vertex_subsurface];
		vertex_wave = e_vertex_wave.NONE
		vertex_emissive = 1
		vertex_subsurface = 0
		vertex_rgb = config[7]
		vbuffer_start()
		for (var v = 0; v < array_length(mesh); v++)
		{
			vertex_alpha = mesh[v][2]
			vertex_add(mesh[v][0], mesh[v][1], vec2(0))
		}
		var buffer = vbuffer_done();
		array_add(app.smear_buffers, [track, buffer], false)
		vbuffer_current = saved[0]
		vertex_rgb = saved[1]
		vertex_alpha = saved[2]
		vertex_wave = saved[3]
		vertex_emissive = saved[4]
		vertex_subsurface = saved[5]
	}
	app.smear_frame = app.timeline_marker
	app.smear_dirty = false
}

function smear_render()
{
	if (array_length(app.smear_buffers) = 0 || !surface_exists(app.smear_white_surface))
		return 0
	// Smears are scene geometry, excluded from picking, outlines and shadow casting.
	if (render_mode != e_render_mode.COLOR && render_mode != e_render_mode.COLOR_FOG && render_mode != e_render_mode.COLOR_FOG_LIGHTS && render_mode != e_render_mode.MATERIAL && render_mode != e_render_mode.HIGH_DEPTH_NORMAL && render_mode != e_render_mode.SCENE_TEST && render_mode != e_render_mode.ALPHA_FIX && render_mode != e_render_mode.WOLVIZA && render_mode != e_render_mode.WOLVIZA_GM)
		return 0
	render_world_tl_reset()
	render_set_culling(false)
	// texture_set_stage(0) is a native no-op; bind an actual opaque white texture.
	shader_texture_surface = true
	render_set_texture(app.smear_white_surface)
	shader_texture_surface = false
	render_set_texture(spr_default_material, "Material")
	render_set_texture(spr_default_normal, "Normal")
	render_set_uniform("uEmissive", 1)
	render_set_uniform_int("uAlphaHash", render_alpha_hash)
	for (var i = 0; i < array_length(app.smear_buffers); i++)
	{
		var track = app.smear_buffers[i][0];
		if (instance_exists(track) && track.render_visible && !track.hide && track.value_inherit[e_value.VISIBLE])
			vbuffer_render(app.smear_buffers[i][1])
	}
	render_world_tl_reset()
}
