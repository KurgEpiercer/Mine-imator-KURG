/// tl_keyframe_highlight(keyframe, undo)
/// @desc Mark a keyframe temporarily; editor feedback is not saved with the pose.
function tl_keyframe_highlight(kf, undo = false)
{
	kf.highlight_until = current_time + app.setting_keyframe_highlight_seconds * 1000
	kf.highlight_color = undo ? make_color_rgb(255, 183, 77) : make_color_rgb(80, 220, 150)
	if (app.setting_keyframe_highlight_seconds <= 0)
		kf.highlight_until = 0
}
