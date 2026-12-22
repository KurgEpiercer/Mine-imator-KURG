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
	
	// Inverse kinematics
	tab_frame_editor_ik()
	tab_frame_editor_bend_ik()
	
	// Extra Contraints
	tab_frame_editor_look_at()
	tab_frame_editor_copy_constraints()
}
