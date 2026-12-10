/// tl_keyframe_mirror_values(values, source, target)
/// @desc Reflect a pose across local X, preserving timing, scale, easing and appearance.
function tl_keyframe_mirror_values(values, source, target)
{
	// shortcut: assumes symmetric rest poses and parent axes; asymmetric rigs need explicit rig mapping.
	var mirrored = array_copy_1d(values);
	mirrored[e_value.POS_X] = -values[e_value.POS_X]
	mirrored[e_value.ROT_Y] = -values[e_value.ROT_Y]
	mirrored[e_value.ROT_Z] = -values[e_value.ROT_Z]
	for (var axis = X; axis <= Z; axis++)
	{
		var factor = (axis = X ? 1 : -1);
		if (source != null && target != null && source.model_part != null && target.model_part != null)
			if (source.model_part.bend_invert[axis] != target.model_part.bend_invert[axis])
				factor *= -1
		mirrored[e_value.BEND_ANGLE_X + axis] = values[e_value.BEND_ANGLE_X + axis] * factor
	}
	return mirrored
}
