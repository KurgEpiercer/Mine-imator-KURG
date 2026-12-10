/// tl_mirror_part_name(name)
/// @desc Find conventional left/right names without changing interior words (e.g. bright).
function tl_mirror_part_name(name)
{
	var lower = string_lower(name);
	if (string_copy(lower, 1, 4) = "left")
		return "right" + string_delete(lower, 1, 4)
	if (string_copy(lower, 1, 5) = "right")
		return "left" + string_delete(lower, 1, 5)
	var suffix = string_copy(lower, string_length(lower) - 1, 2);
	if (suffix = ".l" || suffix = "_l" || suffix = " l")
		return string_delete(lower, string_length(lower), 1) + "r"
	if (suffix = ".r" || suffix = "_r" || suffix = " r")
		return string_delete(lower, string_length(lower), 1) + "l"
	return lower
}
