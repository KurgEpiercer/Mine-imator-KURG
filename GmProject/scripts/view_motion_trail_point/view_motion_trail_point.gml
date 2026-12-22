/// Follow the bent limb's endpoint; ordinary objects use their world origin.
function view_motion_trail_point(tl)
{
	if (tl.animation_layer_target != "")
	{
		var target = animation_layer_get_target(tl);
		if (instance_exists(target))
			return view_motion_trail_point(target)
	}
	if (tl.type != e_tl_type.MODEL_PART || tl.model_part = null)
		return array_copy_1d(tl.world_pos)
	var part = tl.model_part;
	if (part.bend_part = null || part.bend_end_offset <= 0)
		return array_copy_1d(tl.world_pos)
	var offset = vec3(0);
	switch (part.bend_part)
	{
		case e_part.UPPER: offset[Z] = part.bend_end_offset; break;
		case e_part.LOWER: offset[Z] = -part.bend_end_offset; break;
		case e_part.RIGHT: offset[X] = part.bend_end_offset; break;
		case e_part.LEFT: offset[X] = -part.bend_end_offset; break;
		case e_part.FRONT: offset[Y] = part.bend_end_offset; break;
		case e_part.BACK: offset[Y] = -part.bend_end_offset; break;
	}
	var bend = vec3(tl.value_inherit[e_value.BEND_ANGLE_X], tl.value_inherit[e_value.BEND_ANGLE_Y], tl.value_inherit[e_value.BEND_ANGLE_Z]);
	var mat = matrix_multiply(model_part_get_bend_matrix(part, bend, vec3(0)), tl.matrix);
	return point3D_mul_matrix(offset, mat)
}
