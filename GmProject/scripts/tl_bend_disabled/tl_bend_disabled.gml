/// tl_bend_disabled(timeline)
/// @arg timeline
/// @desc KURG disable bend: true when bend is off in Preferences, or on this part or any object it belongs to.

function tl_bend_disabled(tl)
{
	if (app.setting_disable_bend)
		return true
	
	// Stop at anything that isn't a timeline (the app, or the temporary object while dragging in the timeline)
	while (tl != null && instance_exists(tl) && tl.object_index == obj_timeline)
	{
		if (tl.disable_bend)
			return true
		tl = tl.parent
	}
	return false
}
