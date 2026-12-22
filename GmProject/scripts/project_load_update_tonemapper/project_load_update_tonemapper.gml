/// @desc Converts tonemapper numbers from before 2.1, where they had another order.

function project_load_update_tonemapper(tonemapper)
{
	if (load_format >= e_project.FORMAT_210)
		return tonemapper
	
	switch (tonemapper)
	{
		case 3: return e_tonemapper.HABLE // Filmic
		case 4: return e_tonemapper.ACES // ACES approximation
		case 5: return e_tonemapper.AGX
	}
	
	return tonemapper
}
