/// app_startup_interface()

function app_startup_interface()
{
	window_main_restore(setting_main_window_rect, setting_main_window_maximized)
	
	app_startup_shortcut_bar()
	app_startup_interface_bench()
	app_startup_interface_timeline()
	app_startup_interface_export()
	app_startup_interface_menus()
	app_startup_interface_settings_menus()
	app_startup_interface_popups()
	app_startup_interface_panels()
	app_startup_interface_tabs()
	app_startup_interface_toolbar()
	app_startup_interface_views()
	app_startup_interface_world_import()
	app_startup_interface_context_menu()
	togglebutton_reset()
	
	textbox_startup()
	history_startup()
	textfield_group_reset()
	
	background_ground_startup()
	background_sky_startup()
		
	// Start server request for new assets
	http_assets = http_get(link_assets_versions)
	
	// KURG: check GitHub for a newer build
	kurg_update_file = data_directory + "kurg-update.zip"
	http_kurg_update = http_get(link_kurg_update)
	
	// Shortcut to a new project
	if (dev_mode)
	{
		popup_newproject_clear()
		
		if (dev_mode_project != "")
		{
			project_reset()
			
			if (!file_exists_lib(dev_mode_project))
			{
				setting_project_folder = filename_dir(filename_dir(dev_mode_project)) + "/"
				popup_newproject.folder = filename_name(filename_dir(dev_mode_project))
				popup_newproject.tbx_name.text = string_replace(filename_name(dev_mode_project), filename_ext(dev_mode_project), "")
				project_create()
			}
			project_load(dev_mode_project)
		}
		else
		{
			var projfile = setting_project_folder + popup_newproject.folder + "/New Project.miproject";
			if (!file_exists_lib(projfile))
				project_create()
			project_load(projfile)
		}
		
		window_state = ""
	}
	else
	{
		// KURG: a backup note left over means the last session crashed
		var recoverfn = file_text_contents(recover_file);
		project_reset()
		if (recoverfn != "" && file_exists_lib(recoverfn) && question(text_get("questionrecoverbackup", filename_name(filename_dir(recoverfn)))))
		{
			project_load(recoverfn)
			window_state = ""
		}
		
		// First start
		if (!file_exists_lib(settings_file))
			popup_show(popup_welcome)
	}
}
