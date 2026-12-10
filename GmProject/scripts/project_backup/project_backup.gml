/// project_backup()

function project_backup()
{
	var fn = project_folder + "/" + filename_name(project_folder);
	
	log("Backup", fn)
	
	for (var b = setting_backup_amount - 1; b > 0; b--)
		if (file_exists_lib(fn + ".backup" + string(b)))
			file_rename_lib(fn + ".backup" + string(b), fn + ".backup" + string(b + 1))
	
	project_save(fn + ".backup" + ((setting_backup_amount > 1) ? "1" : ""))
	
	// KURG: remember the newest backup; cleared on save, close and normal exit, so it is left only after a crash
	var f = file_text_open_write(temp_file);
	if (f > -1)
	{
		file_text_write_string(f, fn + ".backup" + ((setting_backup_amount > 1) ? "1" : ""))
		file_text_close(f)
		file_copy_lib(temp_file, recover_file)
	}
	project_reset_backup()
	
	log("Backup saved")
}
