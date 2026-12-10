/// tl_axis_trans_vid(valueid)
/// @arg valueid
/// @desc KURG per-axis transitions: the override value for a position/rotation/scale channel, or -1.

function tl_axis_trans_vid(vid)
{
	if (vid >= e_value.POS_X && vid <= e_value.POS_Z)
		return e_value.AXIS_TRANS_POS_X + (vid - e_value.POS_X)
	if (vid >= e_value.ROT_X && vid <= e_value.ROT_Z)
		return e_value.AXIS_TRANS_ROT_X + (vid - e_value.ROT_X)
	if (vid >= e_value.SCA_X && vid <= e_value.SCA_Z)
		return e_value.AXIS_TRANS_SCA_X + (vid - e_value.SCA_X)
	return -1
}
