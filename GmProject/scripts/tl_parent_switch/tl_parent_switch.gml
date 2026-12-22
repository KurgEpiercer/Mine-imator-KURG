/// KURG keyframed parent switch helpers.
/// A key's PARENT_TARGET makes the object follow that object's world transform (instead of its timeline-hierarchy
/// parent) from that key on. tl_update_matrix uses tl_parent_switch_target_matrix; action_tl_parent_switch uses the
/// rest to switch at the playhead without the object jumping.

/// tl_parent_switch_target_matrix(target)
/// @desc World matrix an attached object follows. Body parts with a bendable half (arms, legs) include the bend,
/// so a prop attached to an arm follows the forearm/hand.
function tl_parent_switch_target_matrix(target)
{
	var m = array_copy_1d(target.matrix);
	if (target.type = e_tl_type.MODEL_PART && target.model_part != null && target.model_part.bend_part != null)
	{
		var bend = vec3(target.value_inherit[e_value.BEND_ANGLE_X], target.value_inherit[e_value.BEND_ANGLE_Y], target.value_inherit[e_value.BEND_ANGLE_Z]);
		m = matrix_multiply(model_part_get_bend_matrix(target.model_part, bend, point3D(0, 0, 0)), m)
	}
	return m
}

/// tl_parent_switch_parent_matrix(timeline, target)
/// @desc The parent matrix the timeline uses with the given parent target (null = its normal hierarchy parent),
/// matching tl_update_matrix.
function tl_parent_switch_parent_matrix(tl, target)
{
	if (target != null && instance_exists(target) && target != tl)
		return tl_parent_switch_target_matrix(target)

	var par = tl.parent;
	if (par = app)
		return MAT_IDENTITY

	var m;
	if (tl.inherit_rot_point)
		m = array_copy_1d(par.matrix_render)
	else
		m = array_copy_1d(par.matrix)

	if (par.type = e_tl_type.MODEL_PART && tl.lock_bend && par.model_part != null && par.model_part.bend_part != null)
	{
		var bend = vec3(par.value_inherit[e_value.BEND_ANGLE_X], par.value_inherit[e_value.BEND_ANGLE_Y], par.value_inherit[e_value.BEND_ANGLE_Z]);
		m = matrix_multiply(model_part_get_bend_matrix(par.model_part, bend, point3D(0, 0, 0)), m)
	}
	return m
}

/// tl_parent_switch_allowed(timeline)
/// @desc Objects with their own position (props, items, blocks, characters, cameras...). Rig body parts stay on their rig.
function tl_parent_switch_allowed(tl)
{
	return (tl != null && instance_exists(tl) && tl.value_type[e_value_type.TRANSFORM_POS] &&
			tl.type != e_tl_type.MODEL_PART && tl.type != e_tl_type.PATH_POINT && tl.part_of = null)
}

/// tl_parent_switch_valid_target(timeline, target)
/// @desc A target must not be the object itself, one of its children, or something that already follows it.
function tl_parent_switch_valid_target(tl, target)
{
	if (target = null)
		return true
	if (!instance_exists(target) || target = tl || target.type = e_tl_type.FOLDER)
		return false

	var t = target;
	for (var depth = 0; depth < 256; depth++)
	{
		if (t = tl)
			return false
		var next;
		if (t.value[e_value.PARENT_TARGET] != null && instance_exists(t.value[e_value.PARENT_TARGET]))
			next = t.value[e_value.PARENT_TARGET]
		else
			next = t.parent
		if (next = app || next = null)
			return true
		t = next
	}
	return false
}

/// tl_parent_switch_local(world, parentmatrix)
/// @desc Position, rotation and scale that put an object at the given world matrix under a parent matrix.
/// Returns [px, py, pz, rx, ry, rz, sx, sy, sz].
function tl_parent_switch_local(world, parentmat)
{
	var local = matrix_multiply(world, matrix_inverse(parentmat));
	// matrix_build applies scale along the columns ((S * R)^T * T), so read and remove it per column
	var sx = point3D_distance(point3D(0, 0, 0), point3D(local[0], local[4], local[8]));
	var sy = point3D_distance(point3D(0, 0, 0), point3D(local[1], local[5], local[9]));
	var sz = point3D_distance(point3D(0, 0, 0), point3D(local[2], local[6], local[10]));
	var unscaled = array_copy_1d(local);
	for (var i = 0; i < 3; i++)
	{
		unscaled[4 * i] /= max(sx, 0.000001)
		unscaled[4 * i + 1] /= max(sy, 0.000001)
		unscaled[4 * i + 2] /= max(sz, 0.000001)
	}
	var rot = matrix_rotation_global(unscaled);
	return [local[MAT_X], local[MAT_Y], local[MAT_Z], rot[X], rot[Y], rot[Z], sx, sy, sz]
}
