/// tl_mirror_timeline(timeline)
/// @desc Return the opposite body part, the center object itself, or null for a missing pair.
function tl_mirror_timeline(tl)
{
	if (tl = null || tl.part_of = null || tl.model_part_name = "")
		return tl
	var name = tl_mirror_part_name(tl.model_part_name);
	if (name = string_lower(tl.model_part_name))
		return tl
	var parts = tl.part_of.part_list;
	if (parts != null)
		for (var p = 0; p < ds_list_size(parts); p++)
			if (string_lower(parts[|p].model_part_name) = name)
				return parts[|p]
	return null
}
