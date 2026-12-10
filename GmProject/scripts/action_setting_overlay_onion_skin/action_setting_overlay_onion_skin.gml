function action_setting_overlay_onion_skin(val)
{
	setting_overlay_onion_skin = val
	view_onion_clear()
	if (!val)
	{
		with (obj_view)
		{
			if (surface_exists(surface_onion_previous))
				surface_free(surface_onion_previous)
			if (surface_exists(surface_onion_next))
				surface_free(surface_onion_next)
			surface_onion_previous = null
			surface_onion_next = null
		}
	}
}
