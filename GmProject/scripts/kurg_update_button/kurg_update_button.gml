/// kurg_update_button(value)
/// @arg value
/// @desc KURG updater: what happens when "Update available" is clicked.

function kurg_update_button(value)
{
	if (kurg_update_state = "available")
	{
		var changes = (kurg_update_changes != "" ? "\n\n" + kurg_update_changes : "");
		if (!question(text_get("kurgupdatequestion", kurg_update_version) + changes))
			return 0
		
		kurg_update_state = "downloading"
		kurg_update_progress = 0
		file_delete_lib(kurg_update_file)
		http_kurg_update_zip = http_get_file(kurg_update_zip, kurg_update_file)
	}
	else if (kurg_update_state = "ready")
		kurg_update_install()
}
