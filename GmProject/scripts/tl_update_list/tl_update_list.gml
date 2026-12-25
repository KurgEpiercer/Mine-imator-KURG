/// @arg [root]
/// @arg [timelinelevel]
/// @arg [collapsed]

function tl_update_list(root = true, tllevel = -1, collapsed = false)
{
	var rowparent, rowextend, rowcolor, rowclose;
	rowparent = app.tree_update_parent_filter
	rowextend = app.tree_update_extend
	rowcolor = app.tree_update_color
	rowclose = app.tree_close_parent
	
	if (root)
	{
		animation_layer_rows_update()
		
		for (var t = 0; t < ds_list_size(tree_list); t++)
			with (tree_list[|t])
				tl_update_child_is_animated()

		app.tree_update_parent_filter = app
		app.tree_update_extend = true
		app.tree_update_color = null
		app.tree_close_parent = null
		
		ds_list_clear(tree_visible_list)
		ds_list_clear(tree_list_filter)
		ds_list_clear(project_timeline_list)
		
		render_list_default_update = true
		render_world_changed()

		level = -1
		indent_level = -1
		
		tl_camera_effects_reset()
	}
	else
	{
		// Clear
		level = tllevel
		level_display = []
		tree_contents = array_create(e_tl_type.amount)
		
		ds_list_clear(tree_list_filter)
		
		// Set parent in "filtered" timeline
		parent_filter = app.tree_update_parent_filter
		
		if (color_tag != null)
			app.tree_update_color = color_tag
		
		color_tag_inherit = app.tree_update_color
		
		// Only add visible timelines
		if (tl_update_list_filter(id))
		{
			// Add timeline to visible list and update tree extend
			if (app.tree_update_extend)
			{
				ds_list_add(app.tree_visible_list, id)
				app.tree_update_extend = tree_extend
			}
			
			if (!tree_extend && app.tree_close_parent = null)
				app.tree_close_parent = id
			
			// Add to parent's "filtered" tree
			ds_list_add(parent_filter.tree_list_filter, id)
			
			if (id != app.tree_close_parent && app.tree_close_parent != null)
				app.tree_close_parent.tree_contents[type]++
			
			// Update "filtered" parent ID
			app.tree_update_parent_filter = id
		}
		
		// Add to list of timelines
		ds_list_add(app.project_timeline_list, id)
	}
	
	var update, extend, color;
	update = app.tree_update_parent_filter
	extend = app.tree_update_extend
	color = app.tree_update_color
	
	// Layer rows go directly below their target, above its children and at the same level
	if (!root && array_length(animation_layer_rows) > 0)
	{
		var close = app.tree_close_parent;
		for (var r = 0; r < array_length(animation_layer_rows); r++)
		{
			app.tree_update_parent_filter = rowparent
			app.tree_update_extend = rowextend
			app.tree_update_color = rowcolor
			app.tree_close_parent = rowclose
			
			with (animation_layer_rows[r])
				tl_update_list(false, other.level, collapsed)
		}
		app.tree_close_parent = close
	}
	
	for (var t = 0; t < ds_list_size(tree_list); t++)
	{
		if (tree_list[|t].animation_layer_attached)
			continue
		
		app.tree_update_parent_filter = update
		app.tree_update_extend = extend
		app.tree_update_color = color
		
		with (tree_list[|t])
			tl_update_list(false, other.level + 1, app.tree_close_parent != null)
	}
	
	if (!collapsed)
		app.tree_close_parent = null
	
	// Connect hierarchy and indent of visible timelines
	if (root && app.timeline_search = "")
	{
		for (var t = 0; t < ds_list_size(app.tree_list_filter); t++)
		{
			with (app.tree_list_filter[|t])
				tl_update_list_indent(0)
		}
	}
}
