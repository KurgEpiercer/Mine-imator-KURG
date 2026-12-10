function view_onion_clear()
{
	view_onion_free_pose(onion_previous)
	view_onion_free_pose(onion_next)
	onion_previous = []
	onion_next = []
	onion_marker = -1
	onion_root = null
	onion_dirty = true
}
