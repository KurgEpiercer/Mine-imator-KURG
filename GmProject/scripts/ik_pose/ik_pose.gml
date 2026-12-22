function ik_pose_handle(limb)
{
	if (!instance_exists(limb))
		return null
	for (var i = 0; i < ds_list_size(app.project_timeline_list); i++)
	{
		var handle = app.project_timeline_list[|i];
		if (handle.ik_pose_owner = limb.save_id)
			return handle
	}
	return null
}

function ik_pose_available(limb)
{
	if (!rigid_target_available(limb) || !instance_exists(limb.part_of) || !rigid_chain_supported(limb, limb.part_of))
		return false
	for (var i = 0; i < ds_list_size(app.project_timeline_list); i++)
	{
		var other_limb = app.project_timeline_list[|i];
		if (other_limb.part_of = limb.part_of && other_limb.rigid_body_mode > 0 && other_limb.value[e_value.LOOK_AT_TARGET] != null)
			return false
	}
	var joint = limb;
	for (var i = 0; i <= ds_list_size(app.project_timeline_list); i++)
	{
		var pose = view_transform_pose(joint);
		if (abs(pose[1]) < 0.000001)
			return false
		if (joint = limb.part_of)
			return true
		joint = joint.parent
	}
	return false
}

function ik_pose_position(handle, world)
{
	var parent = (handle.inherit_position ? array_copy_1d(handle.matrix_parent) : array_copy_1d(MAT_IDENTITY));
	var local = point3D_mul_matrix(world, matrix_inverse(parent));
	for (var axis = 0; axis < 3; axis++)
		handle.value[e_value.POS_X + axis] = local[axis]
	handle.world_pos = array_copy_1d(world)
	handle.matrix = matrix_multiply(matrix_create(local, vec3(0), vec3(1)), parent)
	handle.matrix_render = array_copy_1d(handle.matrix)
}

function ik_pose_tick()
{
	if (app.ik_pose_session = null)
		return 0
	if (!mouse_left || !instance_exists(app.ik_pose_session) || app.ik_pose_session.pose_position != round(timeline_marker))
		app.ik_pose_session = null
}

function ik_pose_sync()
{
	if (app.ik_pose_editing)
		return 0
	for (var i = 0; i < ds_list_size(app.project_timeline_list); i++)
	{
		var handle = app.project_timeline_list[|i];
		if (handle.ik_pose_owner = "")
			continue
		var limb = save_id_find(handle.ik_pose_owner);
		if (!instance_exists(limb) || limb.type != e_tl_type.MODEL_PART || limb.model_part = null)
			continue
		var hold = false;
		if (mouse_left && instance_exists(limb.part_of) && instance_exists(app.ik_pose_session) && app.ik_pose_session.pose_position = round(timeline_marker))
			hold = (handle.save_id = app.ik_pose_session.pose_handle_id || (limb.part_of.save_id = app.ik_pose_session.pose_root_id && limb.rigid_body_mode = 2))
		if (hold)
		{
			var goal = app.ik_pose_session.pose_active_goal;
			if (handle.save_id != app.ik_pose_session.pose_handle_id)
				for (var p = 0; p < array_length(app.ik_pose_session.pose_handles); p++)
					if (app.ik_pose_session.pose_handles[p] = handle.save_id)
						goal = app.ik_pose_session.pose_goals[p]
			ik_pose_position(handle, goal)
		}
		else
			ik_pose_position(handle, rigid_target_endpoint(limb))
	}
}

function action_ik_pose_create()
{
	var handle;
	if (history_undo)
	{
		handle = save_id_find(history_data.pose_created_id)
		if (instance_exists(handle))
			with (handle)
				tl_remove_clean()
		with (obj_timeline)
			if (delete_ready)
				instance_destroy()
		with (history_data)
			history_restore_tl_select()
	}
	else if (history_redo)
	{
		handle = history_restore_tl(history_data.pose_created_saved)
		with (handle)
			tl_select_single()
	}
	else
	{
		if (!ik_pose_available(tl_edit) || timeline_playing || ik_pose_handle(tl_edit) != null)
			return 0
		var limb = tl_edit;
		var endpoint = rigid_target_endpoint(limb);
		var h = history_set(action_ik_pose_create);
		with (h)
			history_save_tl_select()
		handle = new_tl(e_tl_type.FOLDER)
		handle.ik_pose_owner = limb.save_id
		handle.name = limb.display_name + " pose handle"
		for (var axis = 0; axis < 3; axis++)
		{
			handle.value[e_value.POS_X + axis] = endpoint[axis]
			handle.value_default[e_value.POS_X + axis] = endpoint[axis]
		}
		with (handle)
		{
			tl_update()
			tl_select_single()
		}
		h.pose_created_id = handle.save_id
		with (h)
			pose_created_saved = history_save_tl(handle)
	}
	tl_update_list()
	tl_update_matrix()
	app_update_tl_edit()
}

function action_ik_pose_select()
{
	var handle = ik_pose_handle(tl_edit);
	if (instance_exists(handle))
		with (handle)
			tl_select_single()
	app_update_tl_edit()
}

function ik_pose_session_begin(handle, limb)
{
	var h = history_set(action_ik_pose_keys);
	h.pose_handle_id = handle.save_id
	h.pose_root_id = limb.part_of.save_id
	h.pose_position = round(timeline_marker)
	h.pose_active_goal = array_copy_1d(handle.world_pos)
	h.pose_base_ids = []
	h.pose_base_values = []
	h.pose_base_effective = []
	h.pose_base_influence = []
	h.pose_handles = []
	h.pose_owners = []
	h.pose_goals = []
	h.pose_offsets = []
	h.pose_key_ids = []
	h.pose_key_old = []
	h.pose_key_new = []
	h.pose_key_created = []
	h.pose_key_active = []
	with (h)
		history_save_tl_select()
	for (var i = 0; i < ds_list_size(app.project_timeline_list); i++)
	{
		var track = app.project_timeline_list[|i];
		if (!rigid_body_descendant(track, limb.part_of))
			continue
		var pose = view_transform_pose(track);
		array_add(h.pose_base_ids, track.save_id)
		array_add(h.pose_base_values, array_copy_1d(track.value), false)
		array_add(h.pose_base_effective, pose[0], false)
		array_add(h.pose_base_influence, pose[1])
	}
	// Add the active handle first so duplicate helper folders cannot override its goal.
	for (var i = -1; i < ds_list_size(app.project_timeline_list); i++)
	{
		var control = (i < 0 ? handle : app.project_timeline_list[|i]);
		if (control.ik_pose_owner = "" || array_contains(h.pose_owners, control.ik_pose_owner))
			continue
		var owner = save_id_find(control.ik_pose_owner);
		if (!instance_exists(owner) || owner.part_of != limb.part_of)
			continue
		array_add(h.pose_handles, control.save_id)
		array_add(h.pose_owners, owner.save_id)
		array_add(h.pose_goals, array_copy_1d(control.world_pos), false)
		array_add(h.pose_offsets, rigid_target_offset(owner.matrix, owner.world_pos, control.world_pos), false)
	}
	app.ik_pose_session = h
	return h
}

function ik_pose_edit_start(script)
{
	if (history_undo || history_redo || !instance_exists(tl_edit) || tl_edit.ik_pose_owner = "")
		return false
	action_tl_play_break()
	timeline_marker = round(timeline_marker)
	app.ik_pose_editing = true
	app.ik_pose_changed = false
	app.ik_pose_allow = (script = action_tl_frame_pos || script = action_tl_frame_pos_xyz)
	app.ik_pose_active_handle = tl_edit
	return true
}

function ik_pose_edit_value(vid, val, add, multiply)
{
	if (!app.ik_pose_allow || vid < e_value.POS_X || vid > e_value.POS_Z)
		return 0
	var handle = app.ik_pose_active_handle;
	var before = handle.value[vid];
	var after = tl_value_clamp(vid, multiply ? before * val : before * add + val);
	handle.value[vid] = after
	if (abs(after - before) > 0.000001)
		app.ik_pose_changed = true
}

function ik_pose_record(h, track, rotation)
{
	var base = -1, record = -1;
	for (var i = 0; i < array_length(h.pose_base_ids); i++)
		if (h.pose_base_ids[i] = track.save_id)
			base = i
	if (base < 0 || abs(h.pose_base_influence[base]) < 0.000001)
		return 0
	var desired = vec3(0);
	var changed = false;
	// Shake is an extra rotation applied before the keyed one
	if (!vec3_equals(track.modifier_shake_rot, vec3(0)))
		rotation = view_transform_rotation_near(matrix_multiply(matrix_inverse(matrix_create(vec3(0), track.modifier_shake_rot, vec3(1))), matrix_create(vec3(0), rotation, vec3(1))), h.pose_base_effective[base])
	for (var axis = 0; axis < 3; axis++)
	{
		var raw = h.pose_base_values[base][e_value.ROT_X + axis];
		desired[axis] = raw + (rotation[axis] - h.pose_base_effective[base][axis]) / h.pose_base_influence[base]
		if (abs(desired[axis] - raw) > 0.0001)
			changed = true
	}
	for (var i = 0; i < array_length(h.pose_key_ids); i++)
		if (h.pose_key_ids[i] = track.save_id)
			record = i
	if (record < 0)
	{
		if (!changed)
			return 0
		record = array_length(h.pose_key_ids)
		var key = rigid_target_keyframe(track, h.pose_position);
		var old_rotation = vec3(0);
		for (var axis = 0; axis < 3; axis++)
			old_rotation[axis] = (key = null ? h.pose_base_values[base][e_value.ROT_X + axis] : key.value[e_value.ROT_X + axis])
		array_add(h.pose_key_ids, track.save_id)
		array_add(h.pose_key_old, old_rotation, false)
		array_add(h.pose_key_new, desired, false)
		array_add(h.pose_key_created, key = null)
		array_add(h.pose_key_active, true)
	}
	h.pose_key_new[record] = desired
	h.pose_key_active[record] = changed
	if (!changed && h.pose_key_created[record])
	{
		var key = rigid_target_keyframe(track, h.pose_position);
		if (instance_exists(key))
			with (key)
				instance_destroy()
	}
	else
		rigid_target_write_key(track, h.pose_position, [e_value.ROT_X, e_value.ROT_Y, e_value.ROT_Z], desired)
}

function ik_pose_edit_done()
{
	var handle = app.ik_pose_active_handle;
	var limb = (instance_exists(handle) ? save_id_find(handle.ik_pose_owner) : null);
	if (!app.ik_pose_changed || !ik_pose_available(limb))
	{
		app.ik_pose_editing = false
		return 0
	}
	timeline_marker = round(timeline_marker)
	var h = app.ik_pose_session;
	if (!instance_exists(h) || history_amount = 0 || history[0] != h || h.pose_handle_id != handle.save_id || h.pose_position != timeline_marker)
		h = ik_pose_session_begin(handle, limb)
	var goal = point3D_mul_matrix(vec3(handle.value[e_value.POS_X], handle.value[e_value.POS_Y], handle.value[e_value.POS_Z]), handle.inherit_position ? handle.matrix_parent : MAT_IDENTITY);
	h.pose_active_goal = array_copy_1d(goal)
	var tracks = [], saved_values = [], saved_modes = [], controls = [], control_values = [];
	for (var i = 0; i < array_length(h.pose_base_ids); i++)
	{
		var track = save_id_find(h.pose_base_ids[i]);
		array_add(tracks, track)
		array_add(saved_values, array_copy_1d(track.value), false)
		array_add(saved_modes, track.rigid_body_mode)
		track.value = array_copy_1d(h.pose_base_values[i])
		track.update_matrix = true
	}
	app.ik_pose_limb = limb
	app.ik_pose_single = (limb.rigid_body_mode = 0)
	app.ik_pose_capture_ids = []
	app.ik_pose_capture_rotations = []
	for (var i = 0; i < array_length(h.pose_handles); i++)
	{
		var control = save_id_find(h.pose_handles[i]);
		var owner = save_id_find(h.pose_owners[i]);
		array_add(controls, control)
		array_add(control_values, array_copy_1d(control.value), false)
		if (control != handle && owner.rigid_body_mode != 2)
			continue
		ik_pose_position(control, control = handle ? goal : h.pose_goals[i])
		owner.value[e_value.LOOK_AT_TARGET] = control
		owner.value[e_value.LOOK_AT_BLEND] = 1
		for (var axis = 0; axis < 3; axis++)
			owner.value[e_value.LOOK_AT_OFFSET_X + axis] = h.pose_offsets[i][axis]
		owner.rigid_body_mode = (control = handle ? 1 : 2)
		control.update_matrix = true
	}
	with (app)
		tl_update_matrix()
	for (var i = 0; i < array_length(tracks); i++)
	{
		tracks[i].value = saved_values[i]
		tracks[i].rigid_body_mode = saved_modes[i]
		tracks[i].update_matrix = true
	}
	for (var i = 0; i < array_length(controls); i++)
		controls[i].value = control_values[i]
	app.ik_pose_editing = false
	app.ik_pose_single = false
	for (var i = 0; i < array_length(app.ik_pose_capture_ids); i++)
	{
		var track = save_id_find(app.ik_pose_capture_ids[i]);
		ik_pose_record(h, track, app.ik_pose_capture_rotations[i])
	}
	history_resource_update = true
	render_samples = -1
	with (obj_timeline)
		tl_update_values()
	with (app)
	{
		tl_update_matrix()
		tl_update_length()
	}
}

function action_ik_pose_keys()
{
	if (!history_undo && !history_redo)
		return 0
	app.ik_pose_session = null
	var h = history_data;
	for (var i = 0; i < array_length(h.pose_key_ids); i++)
	{
		var track = save_id_find(h.pose_key_ids[i]);
		if (!instance_exists(track))
			continue
		if ((history_undo && h.pose_key_created[i]) || (!history_undo && !h.pose_key_active[i]))
		{
			if (!h.pose_key_created[i])
				rigid_target_write_key(track, h.pose_position, [e_value.ROT_X, e_value.ROT_Y, e_value.ROT_Z], h.pose_key_old[i])
			else
			{
				var key = rigid_target_keyframe(track, h.pose_position);
				if (instance_exists(key))
					with (key)
						instance_destroy()
			}
		}
		else
			rigid_target_write_key(track, h.pose_position, [e_value.ROT_X, e_value.ROT_Y, e_value.ROT_Z], history_undo ? h.pose_key_old[i] : h.pose_key_new[i])
	}
	with (h)
		history_restore_tl_select()
	with (obj_timeline)
	{
		tl_update_values()
		update_matrix = true
	}
	with (app)
	{
		tl_update_matrix()
		tl_update_length()
	}
	app_update_tl_edit()
}
