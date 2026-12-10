/// tl_axis_trans_encode(params)
/// @arg params [transition, ease in x, ease in y, ease out x, ease out y, tension, bias]
/// @desc KURG per-axis transitions: the saved override string.

function tl_axis_trans_encode(p)
{
	var s = p[0];
	for (var i = 1; i < 7; i++)
		s += "|" + string_format(p[i], 1, 6)
	return s
}
