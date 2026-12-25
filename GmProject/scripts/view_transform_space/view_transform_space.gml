// KURG rotation maths shared by IK poses, follow-through and rigid bodies.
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
		var layer = item.animation_layer_root ? item : item.parent;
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
