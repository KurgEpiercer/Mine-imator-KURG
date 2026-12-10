/// Additive scale uses identity 1; all other additive channels use identity 0.
function animation_layer_blend(base, adjustment, weight, mode, scale)
{
	weight = clamp(weight, 0, 1)
	if (mode = "override")
		return base + (adjustment - base) * weight
	if (scale)
		return base * (1 + (adjustment - 1) * weight)
	return base + adjustment * weight
}
