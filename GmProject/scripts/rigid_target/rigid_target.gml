function rigid_target_available(track)
{
	return (instance_exists(track) && track.type = e_tl_type.MODEL_PART && track.model_part != null &&
		track.value[e_value.LOOK_AT_TARGET] = null && track.value[e_value.ROT_TARGET] = null && track.value[e_value.IK_TARGET] = null)
}

function rigid_target_local_endpoint(track)
{
	var part = track.model_part;
	var offset = vec3_mul(vec3_add(part.bounds_start, part.bounds_end), 0.5);
	var axis = 0, distance = 0;
	for (var i = 0; i < 3; i++)
	{
		var extent = max(abs(part.bounds_start[i]), abs(part.bounds_end[i]));
		if (extent > distance)
		{
			axis = i
			distance = extent
		}
	}
	if (distance < 0.0001)
		offset = vec3(0, 0, -8)
	else
		offset[axis] = (abs(part.bounds_start[axis]) > abs(part.bounds_end[axis]) ? part.bounds_start[axis] : part.bounds_end[axis])
	return offset
}

function rigid_target_endpoint(track)
{
	var endpoint = point3D_mul_matrix(rigid_target_local_endpoint(track), track.matrix);
	if (point3D_distance(endpoint, track.world_pos) < 0.0001)
		endpoint = point3D_add(track.world_pos, vec3(0, 0, -8))
	return endpoint
}

function rigid_target_offset(world, origin, endpoint)
{
	var aim = matrix_create(vec3(0), point_direction_3d(origin, endpoint), vec3(1));
	return view_transform_rotation_near(matrix_multiply(view_transform_basis(world), matrix_inverse(aim)), vec3(0))
}

function look_at_rotation_blend(current, desired, blend)
{
	var rotation = view_transform_rotation_near(current, matrix_rotation_global(current));
	var target_rotation = view_transform_rotation_near(desired, rotation);
	return point_lerp(rotation, target_rotation, blend)
}

function rigid_target_keyframe(track, pos)
{
	for (var i = 0; i < ds_list_size(track.keyframe_list); i++)
		if (track.keyframe_list[|i].position = pos)
			return track.keyframe_list[|i]
	return null
}

function rigid_target_write_key(track, pos, vids, values)
{
	var key = rigid_target_keyframe(track, pos);
	if (key = null)
		with (track)
			key = tl_keyframe_add(pos)
	for (var i = 0; i < array_length(vids); i++)
		key.value[vids[i]] = tl_value_find_save_id(vids[i], key.value[vids[i]], values[i])
}

function action_rigid_target_add()
{
	var h, limb, target, key;
	if (history_undo || history_redo)
	{
		h = history_data
		limb = save_id_find(h.rigid_limb_id)
		if (history_undo)
		{
			if (instance_exists(limb))
			{
				key = rigid_target_keyframe(limb, h.rigid_key_position)
				if (h.rigid_key_created)
				{
					if (instance_exists(key))
						with (key)
							instance_destroy()
				}
				else
					rigid_target_write_key(limb, h.rigid_key_position, h.rigid_vids, h.rigid_old_values)
			}
			target = save_id_find(h.rigid_target_id)
			if (instance_exists(target))
				with (target)
					tl_remove_clean()
			with (obj_timeline)
				if (delete_ready)
					instance_destroy()
			with (h)
				history_restore_tl_select()
		}
		else
		{
			if (!instance_exists(limb))
				return 0
			target = history_restore_tl(h.rigid_target_saved)
			rigid_target_write_key(limb, h.rigid_key_position, h.rigid_vids, h.rigid_new_values)
			with (target)
				tl_select_single()
		}
	}
	else
	{
		if (!rigid_target_available(tl_edit) || timeline_playing)
			return 0
		action_tl_play_break()
		timeline_marker = round(timeline_marker)
		with (obj_timeline)
			tl_update_values()
		tl_update_matrix()
		limb = tl_edit
		var endpoint = rigid_target_endpoint(limb);
		var offset = rigid_target_offset(limb.matrix, limb.world_pos, endpoint);
		h = history_set(action_rigid_target_add)
		with (h)
			history_save_tl_select()
		h.rigid_limb_id = limb.save_id
		h.rigid_key_position = timeline_marker
		h.rigid_vids = [e_value.LOOK_AT_TARGET, e_value.LOOK_AT_OFFSET_X, e_value.LOOK_AT_OFFSET_Y, e_value.LOOK_AT_OFFSET_Z, e_value.LOOK_AT_BLEND]
		key = rigid_target_keyframe(limb, timeline_marker)
		h.rigid_key_created = (key = null)
		h.rigid_old_values = []
		for (var i = 0; i < array_length(h.rigid_vids); i++)
		{
			var vid = h.rigid_vids[i];
			h.rigid_old_values[i] = tl_value_get_save_id(vid, key = null ? limb.value[vid] : key.value[vid])
		}
		target = new_tl(e_tl_type.FOLDER)
		target.name = limb.display_name + " target"
		for (var axis = 0; axis < 3; axis++)
		{
			target.value[e_value.POS_X + axis] = endpoint[axis]
			target.value_default[e_value.POS_X + axis] = endpoint[axis]
		}
		with (target)
		{
			tl_keyframe_add(0)
			tl_update()
			tl_select_single()
		}
		h.rigid_target_id = target.save_id
		with (h)
			rigid_target_saved = history_save_tl(target)
		h.rigid_new_values = [target.save_id, offset[0], offset[1], offset[2], 1]
		rigid_target_write_key(limb, timeline_marker, h.rigid_vids, h.rigid_new_values)
	}
	history_resource_update = true
	render_samples = -1
	tl_update_list()
	with (obj_timeline)
	{
		update_matrix = true
		tl_update_values()
	}
	tl_update_length()
	tl_update_matrix()
	app_update_tl_edit()
}

function action_rigid_target_select()
{
	var target = tl_edit.value[e_value.LOOK_AT_TARGET];
	if (instance_exists(target))
		with (target)
			tl_select_single()
	app_update_tl_edit()
}

function tab_rigid_target()
{
	tab_rigid_body()
	if (tl_edit.type != e_tl_type.MODEL_PART || tl_edit.model_part = null)
		return 0
	tab_control(32)
	if (ik_pose_handle(tl_edit) != null)
		draw_button_label("ikposeselect", dx, dy, dw, null, e_button.NORMAL, action_ik_pose_select)
	else if (instance_exists(tl_edit.value[e_value.LOOK_AT_TARGET]))
		draw_button_label("rigidtargetselect", dx, dy, dw, null, e_button.NORMAL, action_rigid_target_select)
	else
	{
		draw_button_label("ikposecreate", dx, dy, dw, null, e_button.FILLED, action_ik_pose_create, e_anchor.LEFT, !ik_pose_available(tl_edit) || timeline_playing)
		tab_next()
		tab_control(32)
		draw_button_label("rigidtargetcreate", dx, dy, dw, null, e_button.NORMAL, action_rigid_target_add, e_anchor.LEFT, !rigid_target_available(tl_edit) || timeline_playing)
	}
	tab_next()
}
