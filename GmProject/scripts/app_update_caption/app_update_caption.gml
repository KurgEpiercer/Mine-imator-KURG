/// app_update_caption()

function app_update_caption()
{
	if (project_name != "")
		window_set_caption(project_name + string_repeat(" * ", project_changed) + " - " + kurg_build_title)
	else
		window_set_caption(kurg_build_title)
}
