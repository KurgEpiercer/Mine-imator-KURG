function rigid_chain_descendant(node, ancestor, parents)
{
	for (var i = 0; i < array_length(parents); i++)
	{
		if (node < 0)
			return false
		if (node = ancestor)
			return true
		node = parents[node]
	}
	return false
}

// Fit a world-space joint rotation to all affected hand/foot goals.
function rigid_chain_turn(pivot, points, goals, weights, max_angle)
{
	var turn_axis = vec3(0);
	for (var i = 0; i < array_length(points); i++)
		turn_axis = vec3_add(turn_axis, vec3_mul(vec3_cross(vec3_sub(points[i], pivot), vec3_sub(goals[i], pivot)), weights[i]))
	if (vec3_length(turn_axis) < 0.00000001)
	{
		if (array_length(points) != 1)
			return array_copy_1d(MAT_IDENTITY)
		var from = vec3_sub(points[0], pivot);
		var toward = vec3_sub(goals[0], pivot);
		if (vec3_length(from) < 0.000001 || vec3_dot(from, toward) >= 0)
			return array_copy_1d(MAT_IDENTITY)
		var basis = (abs(from[0]) < abs(from[1]) ? vec3(1, 0, 0) : vec3(0, 1, 0));
		turn_axis = vec3_cross(from, basis)
		if (vec3_length(turn_axis) < 0.00000001)
			turn_axis = vec3_cross(from, vec3(0, 0, 1))
	}
	turn_axis = vec3_normalize(turn_axis)
	var sine_sum = 0, cosine_sum = 0;
	for (var i = 0; i < array_length(points); i++)
	{
		var from = vec3_sub(points[i], pivot);
		var toward = vec3_sub(goals[i], pivot);
		sine_sum += weights[i] * vec3_dot(turn_axis, vec3_cross(from, toward))
		cosine_sum += weights[i] * (vec3_dot(from, toward) - vec3_dot(from, turn_axis) * vec3_dot(toward, turn_axis))
	}
	var angle = min(max_angle, abs(arctan2(sine_sum, cosine_sum)));
	var c = cos(angle), s = sin(angle), t = 1 - c;
	var ax = turn_axis[0], ay = turn_axis[1], az = turn_axis[2];
	return [c + ax*ax*t, ax*ay*t + az*s, ax*az*t - ay*s, 0,
		ax*ay*t - az*s, c + ay*ay*t, ay*az*t + ax*s, 0,
		ax*az*t + ay*s, ay*az*t - ax*s, c + az*az*t, 0, 0, 0, 0, 1]
}

function rigid_chain_solve(worlds, parents, movable, effectors, offsets, goals, weights)
{
	var result = [];
	for (var i = 0; i < array_length(worlds); i++)
		array_add(result, array_copy_1d(worlds[i]), false)
	for (var sweep = 0; sweep < 32; sweep++)
	{
		var improvement = 0;
		for (var joint = array_length(result) - 1; joint >= 0; joint--)
		{
			if (!movable[joint])
				continue
			var pivot = matrix_position(result[joint]);
			var points = [], targets = [], importance = [];
			var previous_fit = 0;
			for (var e = 0; e < array_length(effectors); e++)
			{
				if (!rigid_chain_descendant(effectors[e], joint, parents))
					continue
				var point = point3D_mul_matrix(offsets[e], result[effectors[e]]);
				array_add(points, point, false)
				array_add(targets, goals[e], false)
				array_add(importance, weights[e])
				previous_fit += weights[e] * power(point3D_distance(point, goals[e]), 2)
			}
			if (previous_fit < 0.00000001)
				continue
			for (var attempt = 0; attempt < 8; attempt++)
			{
				var delta = rigid_chain_turn(pivot, points, targets, importance, degtorad(15) / power(2, attempt));
				var around = matrix_multiply(matrix_multiply(matrix_build(-pivot[0], -pivot[1], -pivot[2], 0, 0, 0, 1, 1, 1), delta), matrix_build(pivot[0], pivot[1], pivot[2], 0, 0, 0, 1, 1, 1));
				var next_fit = 0;
				for (var e = 0; e < array_length(points); e++)
					next_fit += importance[e] * power(point3D_distance(point3D_mul_matrix(points[e], around), targets[e]), 2)
				if (next_fit + 0.000000001 >= previous_fit)
					continue
				for (var node = 0; node < array_length(result); node++)
					if (rigid_chain_descendant(node, joint, parents))
						result[node] = matrix_multiply(result[node], around)
				improvement += previous_fit - next_fit
				break
			}
		}
		if (improvement < 0.00000001)
			break
	}
	return result
}

function rigid_chain_index(nodes, track)
{
	for (var i = 0; i < array_length(nodes); i++)
		if (nodes[i] = track)
			return i
	return -1
}

function rigid_chain_local(world, old_parent_frame, old_parent_world, new_parent_world, reference)
{
	var parent_frame = matrix_multiply(matrix_multiply(old_parent_frame, matrix_inverse(old_parent_world)), new_parent_world);
	return view_transform_rotation_near(matrix_multiply(view_transform_basis(world), matrix_inverse(view_transform_basis(parent_frame))), reference)
}

function rigid_chain_uniform(mat)
{
	var vx = vec3(mat[0], mat[1], mat[2]);
	var vy = vec3(mat[4], mat[5], mat[6]);
	var vz = vec3(mat[8], mat[9], mat[10]);
	var size = vec3_length(vx);
	if (size < 0.000001)
		return false
	return (abs(vec3_length(vy) - size) < size * 0.0001 && abs(vec3_length(vz) - size) < size * 0.0001 &&
		abs(vec3_dot(vx, vy)) < size * size * 0.0001 && abs(vec3_dot(vx, vz)) < size * size * 0.0001 &&
		abs(vec3_dot(vy, vz)) < size * size * 0.0001 && vec3_dot(vec3_cross(vx, vy), vz) > 0)
}

function rigid_chain_supported(limb, root)
{
	var joint = limb;
	for (var i = 0; i <= ds_list_size(app.project_timeline_list); i++)
	{
		if (!instance_exists(joint) || joint = app || !joint.inherit_position || !joint.inherit_rotation || !rigid_chain_uniform(joint.matrix) || !rigid_chain_uniform(joint.matrix_parent))
			return false
		if (joint.inherit_pose || (joint.part_of != null && joint.part_of.inherit_pose))
			return false
		if (joint.value[e_value.ROT_TARGET] != null || joint.value[e_value.POS_TARGET] != null || joint.value[e_value.IK_TARGET] != null || joint.value[e_value.PATH_OBJ] != null)
			return false
		if (joint != limb && joint.value[e_value.LOOK_AT_TARGET] != null && !(app.ik_pose_editing && joint.value[e_value.LOOK_AT_TARGET].ik_pose_owner = joint.save_id))
			return false
		if (joint = root)
			return true
		joint = joint.parent
	}
	return false
}
