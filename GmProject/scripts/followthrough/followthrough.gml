/// KURG follow-through (secondary motion) bake.
/// Simulates the selected part and its child parts (cape, hair, tail, ears...) as damped springs that lag behind
/// their animated pose, then writes the result as rotation offsets on an Additive animation layer named
/// "Follow-through". The original keys are never changed; the layer weight scales the effect and re-baking
/// replaces the previous follow-through layer of the same part.


/// followthrough_supported(timeline)
/// @desc A part can swing if it rotates freely with its parent (no IK, aim or copy constraints).
function followthrough_supported(tl)
{
	return (instance_exists(tl) && tl.value_type[e_value_type.TRANSFORM_ROT] && tl.type != e_tl_type.CAMERA &&
		!tl.animation_layer_root && tl.animation_layer_target == "" && tl.inherit_rotation &&
		tl.value[e_value.IK_TARGET] == null && tl.value[e_value.LOOK_AT_TARGET] == null && tl.value[e_value.ROT_TARGET] == null &&
		tl.value[e_value.POS_TARGET] == null && tl.value[e_value.PATH_OBJ] == null && tl.value[e_value.PARENT_TARGET] == null)
}

/// followthrough_chain(root)
/// @desc Parts to simulate, parents before children: the root itself when it hangs from another object,
/// plus every supported descendant (an unsupported part and its children stay rigid).
function followthrough_chain(root)
{
	var chain = [];
	if (!instance_exists(root))
		return chain
	if (root.parent != app && followthrough_supported(root))
		array_add(chain, root)
	
	// Walk the tree in this one function: in the C++ build an array passed to a helper is a copy,
	// so a recursive helper adding to "chain" would lose every descendant
	var queue = [root];
	for (var k = 0; k < array_length(queue); k++)
	{
		var tl = queue[k];
		for (var i = 0; i < ds_list_size(tl.tree_list); i++)
		{
			var child = tl.tree_list[|i];
			if (!followthrough_supported(child))
				continue
			array_add(chain, child)
			array_add(queue, child)
		}
	}
	return chain
}

/// followthrough_tip(node, chain)
/// @desc World point the segment swings: the average pivot of its simulated children, else the end of its geometry.
function followthrough_tip(node, chain)
{
	var sum = vec3(0);
	var count = 0;
	for (var i = 0; i < ds_list_size(node.tree_list); i++)
	{
		var child = node.tree_list[|i];
		if (!array_contains(chain, child))
			continue
		sum = point3D_add(sum, point3D(child.matrix[MAT_X], child.matrix[MAT_Y], child.matrix[MAT_Z]))
		count++
	}
	if (count > 0)
		return point3D_mul(sum, 1 / count)
	if (node.type = e_tl_type.MODEL_PART && node.model_part != null)
		return point3D_mul_matrix(rigid_target_local_endpoint(node), node.matrix)
	return point3D_mul_matrix(point3D(0, 0, -8), node.matrix)
}

/// followthrough_rotate_about(pivot, from, to)
/// @desc World matrix rotating direction "from" onto direction "to" around a pivot (point3D_mul_matrix layout).
function followthrough_rotate_about(c, from, to)
{
	var u = vec3_normalize(from);
	var w = vec3_normalize(to);
	var v = vec3_cross(u, w);
	var s2 = vec3_dot(v, v);
	var co = vec3_dot(u, w);
	var r = [1, 0, 0, 0, 1, 0, 0, 0, 1]; // row-major 3x3, p' = R p
	if (s2 > 0.0000000001)
	{
		var k = (1 - co) / s2;
		var vx = v[X];
		var vy = v[Y];
		var vz = v[Z];
		r = [1 - k * (vy * vy + vz * vz), -vz + k * vx * vy, vy + k * vx * vz,
			 vz + k * vx * vy, 1 - k * (vx * vx + vz * vz), -vx + k * vy * vz,
			 -vy + k * vx * vz, vx + k * vy * vz, 1 - k * (vx * vx + vy * vy)]
	}
	var tx = c[X] - (r[0] * c[X] + r[1] * c[Y] + r[2] * c[Z]);
	var ty = c[Y] - (r[3] * c[X] + r[4] * c[Y] + r[5] * c[Z]);
	var tz = c[Z] - (r[6] * c[X] + r[7] * c[Y] + r[8] * c[Z]);
	return [r[0], r[3], r[6], 0,
			r[1], r[4], r[7], 0,
			r[2], r[5], r[8], 0,
			tx, ty, tz, 1]
}

/// followthrough_unscaled(matrix)
/// @desc Rotation part of a local matrix (matrix_build applies scale along the columns).
function followthrough_unscaled(m)
{
	var out = array_copy_1d(m);
	for (var col = 0; col < 3; col++)
	{
		var len = sqrt(m[col] * m[col] + m[4 + col] * m[4 + col] + m[8 + col] * m[8 + col]);
		if (len < 0.000001)
			continue
		out[col] /= len
		out[4 + col] /= len
		out[8 + col] /= len
	}
	out[MAT_X] = 0
	out[MAT_Y] = 0
	out[MAT_Z] = 0
	return out
}

/// followthrough_step(tip, prevtip, pivot, target, stiffness, damping, gravity)
/// @desc One frame of the spring: keep momentum (less damping), fall with gravity, pull toward the animated tip,
/// keep the segment length. Returns the new tip.
function followthrough_step(tip, prevtip, pivot, target, stiffness, damping, gravity)
{
	var keep = 1 - damping;
	var np = point3D(tip[X] + (tip[X] - prevtip[X]) * keep,
					 tip[Y] + (tip[Y] - prevtip[Y]) * keep,
					 tip[Z] + (tip[Z] - prevtip[Z]) * keep - gravity);
	np = point3D(lerp(np[X], target[X], stiffness), lerp(np[Y], target[Y], stiffness), lerp(np[Z], target[Z], stiffness))
	var len = point3D_distance(pivot, target);
	var dir = point3D_sub(np, pivot);
	var dlen = vec3_length(dir);
	if (dlen < 0.000001)
		return target
	return point3D_add(pivot, point3D_mul(dir, len / dlen))
}

/// followthrough_simulate(chain, startframe, endframe, stiffness, damping, gravity)
/// @desc Returns offsets[node][frame - startframe] = [rx, ry, rz] (degrees, added to each part's rotation).
function followthrough_simulate(chain, f0, f1, stiffness, damping, gravity)
{
	var n = array_length(chain);
	var parentindex = array_create(n, -1);
	var tips = array_create(n, 0);
	var prev = array_create(n, 0);
	var offsets = array_create(n, 0);
	for (var i = 0; i < n; i++)
	{
		offsets[i] = []
		for (var j = 0; j < i; j++)
			if (chain[j] = chain[i].parent)
				parentindex[i] = j
	}

	for (var f = f0; f <= f1; f++)
	{
		tl_parent_switch_seek(f)
		var simworld = array_create(n, 0);
		for (var i = 0; i < n; i++)
		{
			var node = chain[i];
			var pidx = parentindex[i];
			var correction = MAT_IDENTITY;
			if (pidx >= 0)
				correction = matrix_multiply(matrix_inverse(node.parent.matrix), simworld[pidx])

			var moved = matrix_multiply(node.matrix, correction);
			var pivot = point3D(moved[MAT_X], moved[MAT_Y], moved[MAT_Z]);
			var target = point3D_mul_matrix(followthrough_tip(node, chain), correction);

			if (f = f0)
			{
				tips[i] = target
				prev[i] = target
			}
			else
			{
				var np = followthrough_step(tips[i], prev[i], pivot, target, stiffness, damping, gravity);
				prev[i] = tips[i]
				tips[i] = np
			}

			var simulated = matrix_multiply(moved, followthrough_rotate_about(pivot, point3D_sub(target, pivot), point3D_sub(tips[i], pivot)));
			simworld[i] = simulated

			// Express both poses as this part's local rotation and keep the difference
			var mpanim = node.matrix_parent;
			var mpsim = mpanim;
			if (pidx >= 0)
				mpsim = matrix_multiply(matrix_multiply(mpanim, matrix_inverse(node.parent.matrix)), simworld[pidx])
			var reference = vec3(node.value[e_value.ROT_X], node.value[e_value.ROT_Y], node.value[e_value.ROT_Z]);
			var ranim = view_transform_rotation_near(followthrough_unscaled(matrix_multiply(node.matrix, matrix_inverse(mpanim))), reference);
			var rsim = view_transform_rotation_near(followthrough_unscaled(matrix_multiply(simulated, matrix_inverse(mpsim))), ranim);
			var list = offsets[i];
			list[f - f0] = [rsim[X] - ranim[X], rsim[Y] - ranim[Y], rsim[Z] - ranim[Z]]
			offsets[i] = list
		}
	}
	return offsets
}

/// followthrough_layer_find(chain)
/// @desc An existing follow-through layer (name starts with "Follow-through") driving any part of this chain.
function followthrough_layer_find(chain)
{
	for (var i = 0; i < ds_list_size(app.project_timeline_list); i++)
	{
		var layer = app.project_timeline_list[|i];
		if (!layer.animation_layer_root || string_pos("Follow-through", layer.name) != 1)
			continue
		for (var t = 0; t < ds_list_size(layer.tree_list); t++)
		{
			var target = animation_layer_get_target(layer.tree_list[|t]);
			if (instance_exists(target) && array_contains(chain, target))
				return layer
		}
	}
	return null
}

/// followthrough_layer_remove(layer)
function followthrough_layer_remove(layer)
{
	if (layer = null || !instance_exists(layer))
		return 0
	with (layer)
		tl_remove_clean()
	with (obj_timeline)
		if (delete_ready)
			instance_destroy()
	// Destroyed timelines stay in project_timeline_list until it is rebuilt; rebuild now, before anything
	// (like the bake's frame sampling) walks that list.
	with (app)
		tl_update_list()
}

/// action_followthrough_bake()
/// @desc Bake follow-through for the selected part over the timeline region (or the whole animation). One Undo step.
function action_followthrough_bake()
{
	var h, layer;
	if (history_undo)
	{
		h = history_data
		followthrough_layer_remove(save_id_find(h.ft_new_id))
		if (h.ft_had_old)
			history_restore_tl(h.ft_old_tree)
		followthrough_refresh()
		return 0
	}
	if (history_redo)
	{
		h = history_data
		if (h.ft_had_old)
			followthrough_layer_remove(save_id_find(h.ft_old_id))
		history_restore_tl(h.ft_new_tree)
		followthrough_refresh()
		return 0
	}

	var root = tl_edit;
	var chain = followthrough_chain(root);
	if (array_length(chain) = 0 || timeline_playing)
		return 0
	var f0 = 0;
	var f1 = max(1, timeline_length);
	if (timeline_region_start != null)
	{
		f0 = round(timeline_region_start)
		f1 = round(timeline_region_end)
	}
	if (f1 <= f0)
		return 0

	action_tl_play_break()
	var marker = timeline_marker;
	h = history_set(action_followthrough_bake)
	with (h)
		history_save_tl_select()

	// Replace the previous follow-through of this part (so it is not baked on top of itself)
	var old = followthrough_layer_find(chain);
	h.ft_had_old = (old != null)
	h.ft_old_id = ""
	if (old != null)
	{
		h.ft_old_id = old.save_id
		with (h)
			ft_old_tree = history_save_tl(old)
		followthrough_layer_remove(old)
	}

	var offsets = followthrough_simulate(chain, f0, f1, followthrough_stiffness, followthrough_damping, followthrough_gravity * 0.3);

	// Write the offsets on a new Additive layer
	layer = new_tl(e_tl_type.FOLDER)
	layer.animation_layer_root = true
	layer.animation_layer_mode = "additive"
	layer.name = "Follow-through (" + root.display_name + ")"
	layer.tree_extend = false
	for (var i = 0; i < array_length(chain); i++)
	{
		var target = chain[i];
		var track = new_tl(e_tl_type.FOLDER);
		track.animation_layer_target = target.save_id
		track.name = target.display_name + " (follow-through)"
		for (var axis = 0; axis < 3; axis++)
		{
			track.value[e_value.POS_X + axis] = 0
			track.value[e_value.ROT_X + axis] = 0
			track.value[e_value.SCA_X + axis] = 1
			track.value[e_value.BEND_ANGLE_X + axis] = 0
		}
		track.value[e_value.TRANSITION] = "linear"
		for (var v = 0; v < e_value.amount; v++)
			track.value_default[v] = track.value[v]
		with (track)
		{
			tl_set_parent(layer)
			tl_update()
		}
		var list = offsets[i];
		for (var f = f0; f <= f1; f++)
		{
			var kf;
			with (track)
				kf = tl_keyframe_add(f)
			var o = list[f - f0];
			kf.value[e_value.ROT_X] = o[X]
			kf.value[e_value.ROT_Y] = o[Y]
			kf.value[e_value.ROT_Z] = o[Z]
			kf.value[e_value.TRANSITION] = "linear"
		}
	}
	with (layer)
		tl_update()
	h.ft_new_id = layer.save_id
	with (h)
		ft_new_tree = history_save_tl(layer)

	timeline_marker = marker
	followthrough_refresh()
}

function followthrough_refresh()
{
	tl_update_list()
	with (obj_timeline)
	{
		update_matrix = true
		tl_update_values()
	}
	with (app)
	{
		tl_update_matrix()
		tl_update_length()
		app_update_tl_edit()
	}
}

function action_followthrough_stiffness(val, add) { followthrough_stiffness = clamp(add ? followthrough_stiffness + val / 100 : val / 100, 0.01, 1) }
function action_followthrough_damping(val, add) { followthrough_damping = clamp(add ? followthrough_damping + val / 100 : val / 100, 0, 1) }
function action_followthrough_gravity(val, add) { followthrough_gravity = clamp(add ? followthrough_gravity + val / 100 : val / 100, 0, 1) }

/// tab_followthrough()
/// @desc Transform panel section: spring settings and the Bake button.
function tab_followthrough()
{
	if (tl_edit = null || tl_edit.animation_layer_root || tl_edit.animation_layer_target != "")
		return 0
	var chain = followthrough_chain(tl_edit);
	if (array_length(chain) = 0)
		return 0

	tab_control_switch()
	draw_button_collapse("followthrough", collapse_map[?"followthrough"], null, true, "followthroughlabel", "followthroughtip")
	tab_next()
	if (!collapse_map[?"followthrough"])
		return 0

	tab_collapse_start()
	tab_control_meter()
	draw_meter("followthroughstiffness", dx, dy, dw, round(followthrough_stiffness * 100), 1, 100, 30, 1, tab.transform.tbx_ft_stiffness, action_followthrough_stiffness)
	tab_next()
	tab_control_meter()
	draw_meter("followthroughdamping", dx, dy, dw, round(followthrough_damping * 100), 0, 100, 15, 1, tab.transform.tbx_ft_damping, action_followthrough_damping)
	tab_next()
	tab_control_meter()
	draw_meter("followthroughgravity", dx, dy, dw, round(followthrough_gravity * 100), 0, 100, 0, 1, tab.transform.tbx_ft_gravity, action_followthrough_gravity)
	tab_next()
	tab_control(32)
	draw_button_label("followthroughbake", dx, dy, dw, icons.KEYFRAME_SMALL, e_button.FILLED, action_followthrough_bake, e_anchor.LEFT, timeline_playing)
	tab_next()
	tab_collapse_end()
}
