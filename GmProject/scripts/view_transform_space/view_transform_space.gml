// 0 = Global, 1 = Local, 2 = the original Gimbal/parent controls.
function view_transform_space(track, rotation)
{
	if (setting_transform_space = 2)
		return 2
	var target = track;
	if (track.animation_layer_target != "")
		target = animation_layer_get_target(track)
	if (!instance_exists(target))
		return 2
	// Constraint offsets and IK keep their existing editing semantics.
	if (rotation)
	{
		if (target.value[e_value.ROT_TARGET] != null || target.value[e_value.LOOK_AT_TARGET] != null || target.value[e_value.IK_TARGET] != null)
			return 2
	}
	else if (target.value[e_value.POS_TARGET] != null)
		return 2
	return setting_transform_space
}

function view_transform_basis(mat)
{
	var vx = vec3(mat[0], mat[1], mat[2]);
	var vy = vec3(mat[4], mat[5], mat[6]);
	if (vec3_length(vx) < 0.00000001)
		return array_copy_1d(MAT_IDENTITY)
	vx = vec3_normalize(vx)
	vy = vec3_sub(vy, vec3_mul(vx, vec3_dot(vx, vy)))
	if (vec3_length(vy) < 0.00000001)
		return array_copy_1d(MAT_IDENTITY)
	vy = vec3_normalize(vy)
	var vz = vec3_cross(vx, vy);
	return [vx[0], vx[1], vx[2], 0, vy[0], vy[1], vy[2], 0, vz[0], vz[1], vz[2], 0, 0, 0, 0, 1]
}

// Evaluate layer rotation and the editable track's contribution without mutating the scene.
function view_transform_pose(track)
{
	var target = track;
	if (track.animation_layer_target != "")
		target = animation_layer_get_target(track)
	if (!instance_exists(target))
		return [vec3(0), 0]
	var rot = vec3(target.value[e_value.ROT_X], target.value[e_value.ROT_Y], target.value[e_value.ROT_Z]);
	var influence = (target = track ? 1 : 0);
	for (var i = 0; i < ds_list_size(app.project_timeline_list); i++)
	{
		var item = app.project_timeline_list[|i];
		if (item.animation_layer_target != target.save_id || item.hide || !item.value[e_value.VISIBLE] || (ds_list_size(item.keyframe_list) = 0 && item != track))
			continue
		var layer = item.parent;
		if (!instance_exists(layer) || !layer.animation_layer_root || layer.hide || !layer.value[e_value.VISIBLE])
			continue
		var weight = clamp(layer.value[e_value.ALPHA], 0, 1);
		if (layer.animation_layer_mode = "override")
			influence *= 1 - weight
		if (item = track)
			influence += weight
		for (var axis = 0; axis < 3; axis++)
			rot[axis] = animation_layer_blend(rot[axis], item.value[e_value.ROT_X + axis], weight, layer.animation_layer_mode, false)
	}
	return [rot, influence]
}

// Mine-imator stores Y-X-Z Euler rotations. Choose the equivalent nearest the current keys.
function view_transform_rotation_near(mat, reference)
{
	var sx = clamp(-mat[6], -1, 1);
	// Use the engine's own degree factor so native matrix round trips do not drift.
	var radians = degtorad(1);
	var half_turn = pi / radians;
	var full_turn = 2 * half_turn;
	var rx = arcsin(sx) / radians;
	var ry, rz;
	if (abs(sx) < 0.99999999999999)
	{
		ry = arctan2(mat[2], mat[10]) / radians
		rz = arctan2(mat[4], mat[5]) / radians
	}
	else
	{
		rx = sign(sx) * half_turn / 2
		rz = reference[2]
		ry = arctan2(sign(sx) * mat[1], mat[0]) / radians + sign(sx) * rz
	}
	var first = [rx, ry, rz];
	var second = [half_turn - rx, ry + half_turn, rz + half_turn];
	var distance1 = 0, distance2 = 0;
	for (var axis = 0; axis < 3; axis++)
	{
		first[axis] += full_turn * round((reference[axis] - first[axis]) / full_turn)
		second[axis] += full_turn * round((reference[axis] - second[axis]) / full_turn)
		distance1 += power(first[axis] - reference[axis], 2)
		distance2 += power(second[axis] - reference[axis], 2)
	}
	return distance1 <= distance2 ? first : second
}

function view_transform_rotation_matrix(rotation, world, frame, axis, angle, reference)
{
	var delta = vec3(0);
	delta[axis] = angle
	var local = matrix_create(vec3(0), rotation, vec3(1));
	var parent = matrix_multiply(matrix_inverse(local), world);
	var result = matrix_multiply(matrix_multiply(matrix_multiply(world, matrix_inverse(frame)), matrix_create(vec3(0), delta, vec3(1))), frame);
	return view_transform_rotation_near(matrix_multiply(result, matrix_inverse(parent)), reference)
}

function view_transform_rotation_begin()
{
	var pose = view_transform_pose(tl_edit);
	var world = view_transform_basis(tl_edit.matrix);
	var frame = (view_transform_space(tl_edit, true) = 0 ? array_copy_1d(MAT_IDENTITY) : array_copy_1d(world));
	if (tl_edit.animation_layer_target != "" && ds_list_size(tl_edit.keyframe_list) = 0)
	{
		var target = animation_layer_get_target(tl_edit);
		if (instance_exists(target))
		{
			var previous = view_transform_pose(target);
			var parent = matrix_multiply(matrix_inverse(matrix_create(vec3(0), previous[0], vec3(1))), world);
			world = matrix_multiply(matrix_create(vec3(0), pose[0], vec3(1)), parent)
		}
	}
	view_control_transform_start = [pose[0], world, frame]
}

function view_transform_rotate(angle)
{
	if (array_length(view_control_transform_start) != 3)
		return 0
	var pose = view_transform_pose(tl_edit);
	if (abs(pose[1]) < 0.000001)
		return 0
	var result = view_transform_rotation_matrix(view_control_transform_start[0], view_control_transform_start[1], view_control_transform_start[2], axis_edit, angle, pose[0]);
	// shortcut: selection shares the active track's local delta; upgrade for per-track world transforms.
	tl_value_set_start(action_tl_frame_rot_xyz, true)
	for (var axis = 0; axis < 3; axis++)
		tl_value_set(e_value.ROT_X + axis, (result[axis] - pose[0][axis]) / pose[1], true)
	tl_value_set_done()
}

function view_transform_move(world_delta)
{
	var pose = view_transform_pose(tl_edit);
	if (abs(pose[1]) < 0.000001)
		return 0
	var target = tl_edit;
	if (target.animation_layer_target != "")
		target = animation_layer_get_target(target)
	if (!instance_exists(target))
		return 0
	var parent = (target.inherit_position ? array_copy_1d(target.matrix_parent) : array_copy_1d(MAT_IDENTITY));
	var determinant = parent[0] * (parent[5] * parent[10] - parent[6] * parent[9]) - parent[1] * (parent[4] * parent[10] - parent[6] * parent[8]) + parent[2] * (parent[4] * parent[9] - parent[5] * parent[8]);
	if (abs(determinant) < 0.00000001)
		return 0
	var move = vec3_mul_matrix(world_delta, matrix_inverse(parent));
	var difference = vec3(0);
	for (var axis = 0; axis < 3; axis++)
	{
		var value_new = view_control_value[axis] + move[axis] / pose[1];
		value_new = tl_value_clamp(e_value.POS_X + axis, value_new)
		difference[axis] = value_new - tl_edit.value[e_value.POS_X + axis]
	}
	tl_value_set_start(action_tl_frame_pos_xyz, true)
	for (var axis = 0; axis < 3; axis++)
		tl_value_set(e_value.POS_X + axis, difference[axis], true)
	tl_value_set_done()
}

function tab_transform_space()
{
	tab_control(20)
	draw_label(text_get("transformspacelabel"), dx, dy + 10, fa_left, fa_middle, c_text_secondary, a_text_secondary, font_label)
	tab_next()
	tab_control(32)
	var names = ["transformspaceglobal", "transformspacelocal", "transformspacegimbal"];
	for (var space = 0; space < 3; space++)
		if (draw_button_label(names[space], dx + space * (dw + 6) / 3, dy, (dw - 12) / 3, null, setting_transform_space = space ? e_button.PRIMARY : e_button.SECONDARY, null, e_anchor.LEFT, window_busy != ""))
			setting_transform_space = space
	tab_next()
	if (setting_transform_space != 2 && (view_transform_space(tl_edit, true) = 2 || view_transform_space(tl_edit, false) = 2))
	{
		tab_control(20)
		draw_label(text_get("transformspaceconstraint"), dx, dy + 10, fa_left, fa_middle, c_text_secondary, a_text_secondary, font_label)
		tab_next()
	}
}

// Trackball: world rotation that rolls the sphere's front (toward the camera) along the mouse move.
function view_trackball_matrix(front, move, angle)
{
	var axis = vec3_cross(front, move);
	if (angle <= 0 || vec3_length(axis) < 0.00000001)
		return array_copy_1d(MAT_IDENTITY)
	return matrix_create_axis_angle(vec3_normalize(axis), cos(degtorad(angle)))
}

// Apply a world rotation (from the drag start) to the edited track, like view_transform_rotate.
function view_transform_rotate_world(rot)
{
	if (array_length(view_control_transform_start) != 3)
		return 0
	var pose = view_transform_pose(tl_edit);
	if (abs(pose[1]) < 0.000001)
		return 0
	var start = view_control_transform_start;
	var parent = matrix_multiply(matrix_inverse(matrix_create(vec3(0), start[0], vec3(1))), start[1]);
	var result = view_transform_rotation_near(matrix_multiply(matrix_multiply(start[1], rot), matrix_inverse(parent)), pose[0]);
	tl_value_set_start(action_tl_frame_rot_xyz, true)
	for (var axis = 0; axis < 3; axis++)
		tl_value_set(e_value.ROT_X + axis, (result[axis] - pose[0][axis]) / pose[1], true)
	tl_value_set_done()
}
