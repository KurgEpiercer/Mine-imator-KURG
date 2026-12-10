/// kurg_update_label()
/// @desc KURG updater: button text, or "" when there is nothing to show.

function kurg_update_label()
{
	if (kurg_update_state = "available")
		return text_get("kurgupdateavailable", kurg_update_version)
	if (kurg_update_state = "downloading")
		return text_get("kurgupdatedownloading", string(round(kurg_update_progress * 100)))
	if (kurg_update_state = "ready")
		return text_get("kurgupdateinstall")
	return ""
}
