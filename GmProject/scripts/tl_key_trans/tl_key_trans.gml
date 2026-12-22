/// tl_key_trans(values, overridevid)
/// @arg values
/// @arg overridevid
/// @desc KURG per-axis transitions: [transition, ease in x, ease in y, ease out x, ease out y, tension, bias]
/// from the key's override (overridevid >= 0 and set), else from its main transition.

function tl_key_trans(values, tv)
{
	if (tv >= 0 && values[tv] != "")
	{
		var p = string_split_escaped(values[tv], "|");
		if (array_length(p) == 7)
			return [p[0], real(p[1]), real(p[2]), real(p[3]), real(p[4]), real(p[5]), real(p[6])]
	}
	return [values[e_value.TRANSITION], values[e_value.EASE_IN_X], values[e_value.EASE_IN_Y], values[e_value.EASE_OUT_X], values[e_value.EASE_OUT_Y], values[e_value.SMOOTH_TENSION], values[e_value.SMOOTH_BIAS]]
}
