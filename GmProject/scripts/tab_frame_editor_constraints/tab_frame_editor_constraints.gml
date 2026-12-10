/// tab_frame_editor_constraints()

function tab_frame_editor_constraints()
{
	if (tl_edit.ik_pose_owner != "")
	{
		tab_rigid_body()
		return 0
	}
	// Follow path
	tab_frame_editor_path()
	
	tab_rigid_target()
	tab_smear_frames()
	
	// Look at
	tab_frame_editor_look_at()
	
	// Copy Position, rotation, scale
	tab_control_switch()
	draw_button_collapse("copyconstraint", collapse_map[?"copyconstraint"], null, true, "frameeditorcopyconstraint")
	tab_next()
	if (collapse_map[?"copyconstraint"])
	{
		tab_collapse_start()
		
		tab_frame_editor_copy_pos()
		tab_frame_editor_copy_rot()
		tab_frame_editor_copy_scale()
		
		tab_collapse_end()
	}
	
	// Inverse kinematics
	tab_frame_editor_ik()
	
	// Modifier
	tab_frame_editor_modifier()
}
