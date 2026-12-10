/// Clear editor-only samples; never creates an undo entry or changes the project.
function action_motion_trail_clear()
{
	motion_trail_tl = null
	motion_trail_frames = array_create(241, -1)
	motion_trail_times = array_create(241, -1)
	motion_trail_points = array_create(241, vec3(0))
}
