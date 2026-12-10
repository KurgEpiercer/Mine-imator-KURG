function rigid_body_descendant(track, ancestor)
{
	for (var i = 0; i <= ds_list_size(app.project_timeline_list); i++)
	{
		if (!instance_exists(track) || track = app)
			return false
		if (track = ancestor)
			return true
		track = track.parent
	}
	return true
}

function rigid_body_root(limb)
{
	if (!instance_exists(limb) || limb.type != e_tl_type.BODYPART || limb.model_part = null)
		return null
	var root = limb.part_of;
	var target = limb.value[e_value.LOOK_AT_TARGET];
	if (!instance_exists(root) || !instance_exists(target) || root = target || rigid_body_descendant(target, root))
		return null
	if (root.value[e_value.POS_TARGET] != null || root.value[e_value.PATH_OBJ] != null || limb.value[e_value.IK_TARGET] != null || limb.value[e_value.LOOK_AT_BLEND] < 0.9999)
		return null
	if (!rigid_chain_supported(limb, root))
		return null
	return root
}

function rigid_body_enabled()
{
	for (var i = 0; i < ds_list_size(app.project_timeline_list); i++)
	{
		var limb = app.project_timeline_list[|i];
		if (limb.rigid_body_mode > 0 && rigid_body_root(limb) != null)
			return true
	}
	return false
}

function rigid_body_follower(limb, roots)
{
	if (app.ik_pose_editing && limb.part_of = app.ik_pose_limb.part_of)
		return null
	if (limb.type != e_tl_type.BODYPART || limb.rigid_body_mode != 0 || !array_contains(roots, limb.part_of) || !rigid_chain_supported(limb, limb.part_of))
		return null
	var target = limb.value[e_value.LOOK_AT_TARGET];
	if (!instance_exists(target) || target.type != e_tl_type.FOLDER)
		return null
	for (var r = 0; r < array_length(roots); r++)
		if (rigid_body_descendant(target, roots[r]))
			return null
	for (var i = 0; i < ds_list_size(app.project_timeline_list); i++)
	{
		var other_limb = app.project_timeline_list[|i];
		if (other_limb.value[e_value.LOOK_AT_TARGET] = target && (other_limb.part_of != limb.part_of || other_limb.rigid_body_mode > 0))
			return null
	}
	return target
}

function rigid_body_update()
{
	var roots = [], active = [], following = [];
	for (var i = 0; i < ds_list_size(app.project_timeline_list); i++)
	{
		var limb = app.project_timeline_list[|i];
		if (limb.rigid_body_mode = 0)
			continue
		var root = rigid_body_root(limb);
		if (root = null)
			continue
		array_add(active, limb)
		if (!array_contains(roots, root))
			array_add(roots, root)
	}
	if (array_length(active) = 0)
		return 0
	for (var i = 0; i < ds_list_size(app.project_timeline_list); i++)
	{
		var limb = app.project_timeline_list[|i];
		if (rigid_body_follower(limb, roots) != null)
			array_add(following, limb)
	}
	var wanted = [];
	for (var pass = 0; pass < 2; pass++)
	{
		var limbs = (pass = 0 ? active : following);
		for (var i = 0; i < array_length(limbs); i++)
		{
			var joint = limbs[i];
			var root = joint.part_of;
			for (var depth = 0; depth <= ds_list_size(app.project_timeline_list); depth++)
			{
				if (!array_contains(wanted, joint))
					array_add(wanted, joint)
				if (joint = root)
					break
				joint = joint.parent
			}
		}
	}
	var nodes = [], parents = [], worlds = [], movable = [];
	for (var i = 0; i < ds_list_size(app.project_timeline_list); i++)
	{
		var track = app.project_timeline_list[|i];
		if (array_contains(wanted, track))
		{
			array_add(nodes, track)
			array_add(worlds, array_copy_1d(track.matrix), false)
			array_add(movable, false)
		}
	}
	for (var i = 0; i < array_length(nodes); i++)
		array_add(parents, rigid_chain_index(nodes, nodes[i].parent))
	var effectors = [], offsets = [], goals = [], weights = [];
	for (var i = 0; i < array_length(active); i++)
	{
		var limb = active[i];
		var target = limb.value[e_value.LOOK_AT_TARGET];
		var cyclic = false;
		for (var r = 0; r < array_length(roots); r++)
			if (rigid_body_descendant(target, roots[r]))
				cyclic = true
		if (cyclic)
			continue
		array_add(effectors, rigid_chain_index(nodes, limb))
		array_add(offsets, rigid_target_local_endpoint(limb), false)
		array_add(goals, array_copy_1d(target.world_pos), false)
		array_add(weights, limb.rigid_body_mode = 2 ? 64 : 1)
		var joint = limb;
		for (var depth = 0; depth <= array_length(nodes); depth++)
		{
			movable[rigid_chain_index(nodes, joint)] = true
			if (joint = limb.part_of || (app.ik_pose_editing && app.ik_pose_single && limb.part_of = app.ik_pose_limb.part_of))
				break
			joint = joint.parent
		}
	}
	if (array_length(effectors) = 0)
		return 0
	var solved = rigid_chain_solve(worlds, parents, movable, effectors, offsets, goals, weights);
	var overridden = [], moved_targets = [], saved_values = [];
	app.rigid_body_busy = true
	for (var i = 0; i < array_length(nodes); i++)
	{
		var track = nodes[i];
		if (!movable[i] && !array_contains(following, track))
			continue
		var parent_before = (track.parent = app ? array_copy_1d(MAT_IDENTITY) : array_copy_1d(track.parent.matrix));
		var parent_after = (parents[i] < 0 ? array_copy_1d(parent_before) : array_copy_1d(solved[parents[i]]));
		var reference = vec3(track.value[e_value.ROT_X], track.value[e_value.ROT_Y], track.value[e_value.ROT_Z]);
		track.rigid_body_rotation = rigid_chain_local(solved[i], track.matrix_parent, parent_before, parent_after, reference)
		if (app.ik_pose_editing && rigid_body_descendant(track, app.ik_pose_limb.part_of))
		{
			array_add(app.ik_pose_capture_ids, track.save_id)
			array_add(app.ik_pose_capture_rotations, array_copy_1d(track.rigid_body_rotation), false)
		}
		track.update_matrix = true
		array_add(overridden, track)
	}
	for (var i = 0; i < array_length(following); i++)
	{
		var limb = following[i];
		var target = limb.value[e_value.LOOK_AT_TARGET];
		if (array_contains(moved_targets, target))
			continue
		var parent_index = rigid_chain_index(nodes, limb.parent);
		var carry = matrix_multiply(matrix_inverse(limb.parent.matrix), solved[parent_index]);
		var destination = point3D_mul_matrix(target.world_pos, carry);
		var target_parent = (target.inherit_position ? array_copy_1d(target.matrix_parent) : array_copy_1d(MAT_IDENTITY));
		var local = point3D_mul_matrix(destination, matrix_inverse(target_parent));
		array_add(moved_targets, target)
		array_add(saved_values, array_copy_1d(target.value), false)
		for (var axis = 0; axis < 3; axis++)
			target.value[e_value.POS_X + axis] = local[axis]
		target.update_matrix = true
	}
	with (app)
		tl_update_matrix(false, true, false, false, false)
	for (var i = 0; i < array_length(overridden); i++)
	{
		overridden[i].rigid_body_rotation = []
		overridden[i].update_matrix = true
	}
	for (var i = 0; i < array_length(moved_targets); i++)
	{
		moved_targets[i].value = saved_values[i]
		moved_targets[i].update_matrix = true
	}
	app.rigid_body_busy = false
}

function rigid_body_owner(track)
{
	if (track.ik_pose_owner != "")
		return save_id_find(track.ik_pose_owner)
	if (track.type = e_tl_type.BODYPART)
		return track
	var found = null;
	for (var i = 0; i < ds_list_size(app.project_timeline_list); i++)
	{
		var limb = app.project_timeline_list[|i];
		if (limb.type = e_tl_type.BODYPART && limb.value[e_value.LOOK_AT_TARGET] = track)
		{
			if (found != null)
				return null
			found = limb
		}
	}
	return found
}

function action_rigid_body_mode(mode)
{
	var limb;
	if (history_undo || history_redo)
	{
		limb = save_id_find(history_data.body_limb_id)
		if (instance_exists(limb))
			limb.rigid_body_mode = (history_undo ? history_data.body_old_mode : history_data.body_new_mode)
	}
	else
	{
		limb = rigid_body_owner(tl_edit)
		if (!instance_exists(limb) || (rigid_body_root(limb) = null && !ik_pose_available(limb)) || timeline_playing)
			return 0
		mode = clamp(round(mode), 0, 2)
		if (mode = limb.rigid_body_mode)
			return 0
		var h = history_set(action_rigid_body_mode);
		h.body_limb_id = limb.save_id
		h.body_old_mode = limb.rigid_body_mode
		h.body_new_mode = mode
		limb.rigid_body_mode = mode
	}
	history_resource_update = true
	render_samples = -1
	with (obj_timeline)
		update_matrix = true
	with (app)
		tl_update_matrix()
}

function tab_rigid_body()
{
	var limb = rigid_body_owner(tl_edit);
	if (!instance_exists(limb) || (rigid_body_root(limb) = null && !ik_pose_available(limb)))
		return 0
	tab_control(20)
	draw_label(text_get("rigidbodylabel"), dx, dy + 10, fa_left, fa_middle, c_text_secondary, a_text_secondary, font_label)
	tab_next()
	tab_control(32)
	var names = [ik_pose_handle(limb) != null ? "ikposelimb" : "rigidbodyfollow", "rigidbodypull", "rigidbodypin"];
	for (var mode = 0; mode < 3; mode++)
		if (draw_button_label(names[mode], dx + mode * (dw + 6) / 3, dy, (dw - 12) / 3, null, limb.rigid_body_mode = mode ? e_button.PRIMARY : e_button.SECONDARY, null, e_anchor.LEFT, timeline_playing || window_busy != ""))
			action_rigid_body_mode(mode)
	tab_next()
}
