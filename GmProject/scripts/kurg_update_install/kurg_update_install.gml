/// kurg_update_install()
/// @desc KURG updater: save, close, and let Data/kurg-updater.ps1 swap the files and reopen the app.

function kurg_update_install()
{
	kurg_update_state = "ready"
	
	if (project_changed)
	{
		var res = show_message_ext("Mine-imator", text_get("question/confirm_exit", project_name), text_get("question/save"), text_get("question/dont_save"), text_get("question/cancel"));
		if (res == 0)
			project_save()
		else if (res != 1)
			return 0 // Cancelled: the button now says "Install update"
		project_changed = false
	}
	
	var script = data_directory + "kurg-updater.ps1";
	if (!file_exists_lib(script) || !file_exists_lib(kurg_update_file))
	{
		error("kurgupdatefailed")
		kurg_update_state = "available"
		return 0
	}
	
	execute("powershell.exe", "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File \"" + script + "\" -Zip \"" + kurg_update_file + "\" -Dir \"" + working_directory + "\"", false)
	log("Closing for update", kurg_update_version)
	game_end()
}
