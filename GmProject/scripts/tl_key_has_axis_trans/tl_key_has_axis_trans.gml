/// tl_key_has_axis_trans(keyframe)
/// @arg keyframe
/// @desc KURG per-axis transitions: true if any channel of the key overrides its main transition.

function tl_key_has_axis_trans(kf)
{
	for (var v = e_value.AXIS_TRANS_POS_X; v <= e_value.AXIS_TRANS_SCA_Z; v++)
		if (kf.value[v] != "")
			return true
	return false
}
