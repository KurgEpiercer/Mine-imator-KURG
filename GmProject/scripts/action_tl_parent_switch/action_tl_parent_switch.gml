/// action_tl_parent_switch(target)
/// @arg target  Object to follow from the playhead on, or null for the normal timeline-hierarchy parent.
/// @desc KURG keyframed parent switch for the edited object, at the playhead, without the object jumping:
/// - adds a key one frame earlier (if needed) so the motion before the switch is unchanged,
/// - keys the playhead with the new parent, converting its position/rotation/scale into the new parent's space,
/// - converts the following keys that still used the old parent, each at its own frame, so they keep their world pose.

function action_tl_parent_switch(target = null)
{
	var h, tl, pos, oldtarget;

	if (history_undo)
	{
		h = history_data
		tl = save_id_find(h.ps_tl)
		if (tl == null || !instance_exists(tl))
			return 0
		for (var k = h.ps_key_amount - 1; k >= 0; k--)
		{
			var kf = tl_parent_switch_key_at(tl, h.ps_key_pos[k]);
			if (kf == null)
				continue
			if (h.ps_key_created[k])
			{
				with (kf)
					instance_destroy()
				continue
			}
			for (var v = 0; v < 9; v++)
				kf.value[e_value.POS_X + v] = h.ps_key_old[k, v]
			kf.value[e_value.PARENT_TARGET] = tl_value_find_save_id(e_value.PARENT_TARGET, null, h.ps_key_old_target[k])
		}
		tl_parent_switch_finish(tl, h.ps_pos)
		return 0
	}

	if (history_redo)
	{
		h = history_data
		tl = save_id_find(h.ps_tl)
		target = tl_value_find_save_id(e_value.PARENT_TARGET, null, h.ps_target)
		if (tl == null || !instance_exists(tl))
			return 0
		pos = h.ps_pos
	}
	else
	{
		tl = tl_edit
		if (!tl_parent_switch_allowed(tl) || !tl_parent_switch_valid_target(tl, target) || tl.lock)
			return 0
		action_tl_play_break()
		pos = round(timeline_marker)
	}

	// Evaluate the scene at the switch frame
	tl_parent_switch_seek(pos)
	oldtarget = tl.value[e_value.PARENT_TARGET]
	if (oldtarget != null && !instance_exists(oldtarget))
		oldtarget = null
	if (oldtarget == target)
	{
		tl_parent_switch_finish(tl, pos)
		return 0
	}

	if (!history_redo)
	{
		h = history_set(action_tl_parent_switch)
		h.ps_tl = save_id_get(tl)
		h.ps_pos = pos
		h.ps_target = tl_value_get_save_id(e_value.PARENT_TARGET, target)
		h.save_default_keyframe_type = setting_default_keyframe_type
	}
	h.ps_key_amount = 0

	var world = matrix_multiply(matrix_create(point3D(tl.value[e_value.POS_X], tl.value[e_value.POS_Y], tl.value[e_value.POS_Z]),
		vec3(tl.value[e_value.ROT_X], tl.value[e_value.ROT_Y], tl.value[e_value.ROT_Z]),
		vec3(tl.value[e_value.SCA_X], tl.value[e_value.SCA_Y], tl.value[e_value.SCA_Z])), tl_parent_switch_parent_matrix(tl, oldtarget));
	var local = tl_parent_switch_local(world, tl_parent_switch_parent_matrix(tl, target));

	// Keep the motion before the switch: key the frame before (in the old parent's space) if there is earlier motion
	var haskeybefore = false;
	for (var k = 0; k < ds_list_size(tl.keyframe_list); k++)
		if (tl.keyframe_list[|k].position < pos - 1)
			haskeybefore = true
	if (pos > 0 && haskeybefore && tl_parent_switch_key_at(tl, pos - 1) == null)
	{
		tl_parent_switch_seek(pos - 1)
		var prevkf = null;
		with (tl)
			prevkf = tl_keyframe_add(pos - 1)
		tl_parent_switch_record(h, prevkf, true)
		tl_parent_switch_seek(pos)
	}

	// The switch key
	var kf = tl_parent_switch_key_at(tl, pos);
	if (kf == null)
	{
		with (tl)
			kf = tl_keyframe_add(pos)
		tl_parent_switch_record(h, kf, true)
	}
	else
		tl_parent_switch_record(h, kf, false)

	for (var v = 0; v < 9; v++)
		kf.value[e_value.POS_X + v] = local[v]
	kf.value[e_value.PARENT_TARGET] = target

	// Following keys that still used the old parent: keep each one's world pose at its own frame
	var later = [];
	for (var k = 0; k < ds_list_size(tl.keyframe_list); k++)
	{
		var lk = tl.keyframe_list[|k];
		if (lk.position <= pos)
			continue
		if (lk.value[e_value.PARENT_TARGET] != oldtarget)
			break
		array_add(later, lk)
	}
	for (var k = 0; k < array_length(later); k++)
	{
		var lk = later[k];
		tl_parent_switch_seek(lk.position)
		var lworld = matrix_multiply(matrix_create(point3D(lk.value[e_value.POS_X], lk.value[e_value.POS_Y], lk.value[e_value.POS_Z]),
			vec3(lk.value[e_value.ROT_X], lk.value[e_value.ROT_Y], lk.value[e_value.ROT_Z]),
			vec3(lk.value[e_value.SCA_X], lk.value[e_value.SCA_Y], lk.value[e_value.SCA_Z])), tl_parent_switch_parent_matrix(tl, oldtarget));
		var llocal = tl_parent_switch_local(lworld, tl_parent_switch_parent_matrix(tl, target));
		tl_parent_switch_record(h, lk, false)
		for (var v = 0; v < 9; v++)
			lk.value[e_value.POS_X + v] = llocal[v]
		lk.value[e_value.PARENT_TARGET] = target
	}

	tl_parent_switch_finish(tl, pos)
}

/// tl_parent_switch_key_at(timeline, position)
function tl_parent_switch_key_at(tl, pos)
{
	for (var k = 0; k < ds_list_size(tl.keyframe_list); k++)
	{
		var kf = tl.keyframe_list[|k];
		if (kf.position == pos)
			return kf
		if (kf.position > pos)
			break
	}
	return null
}

/// tl_parent_switch_record(history, keyframe, created)
/// @desc Remember a key's previous transform/parent (or that it was created) for Undo.
function tl_parent_switch_record(h, kf, created)
{
	var n = h.ps_key_amount;
	h.ps_key_pos[n] = kf.position
	h.ps_key_created[n] = created
	for (var v = 0; v < 9; v++)
		h.ps_key_old[n, v] = kf.value[e_value.POS_X + v]
	h.ps_key_old_target[n] = tl_value_get_save_id(e_value.PARENT_TARGET, kf.value[e_value.PARENT_TARGET])
	h.ps_key_amount = n + 1
}

/// tl_parent_switch_seek(position)
/// @desc Evaluate every track and matrix at a frame (used while converting keys between parent spaces).
function tl_parent_switch_seek(pos)
{
	app.timeline_marker = pos
	with (obj_timeline)
	{
		update_matrix = true
		tl_update_values()
	}
	with (app)
		tl_update_matrix()
}

/// tl_parent_switch_finish(timeline, position)
function tl_parent_switch_finish(tl, pos)
{
	tl_parent_switch_seek(pos)
	with (app)
	{
		tl_update_length()
		app_update_tl_edit()
	}
}
