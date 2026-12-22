/// tab_timeline_graph(x, y, width, height)
/// @arg x
/// @arg y
/// @arg width
/// @arg height
/// @desc KURG per-axis graph editor. Draws the selected track's keyed X/Y/Z curves in the timeline's
/// keyframe area, using the timeline's own zoom/scroll, and lets each axis of a key be dragged vertically.
/// Returns true while the mouse is over the graph so the caller can suppress normal keyframe clicks.

function tab_timeline_graph(gx, gy, gw, gh)
{
	// Deleting keys deselects their track; keep showing the last track instead of going blank
	if (tl_edit != null && instance_exists(tl_edit))
		timeline_graph_tl = tl_edit
	else if (timeline_graph_tl != null && !instance_exists(timeline_graph_tl))
		timeline_graph_tl = null
	var tl = timeline_graph_tl;
	var mouseon = (app_mouse_box(gx, gy, gw, gh, "place") && !popup_mouseon && !toast_mouseon && !context_menu_mouseon);

	draw_box(gx, gy, gw, gh, false, c_level_bottom, 1)

	if (tl == null || !instance_exists(tl))
	{
		timeline_graph_drag_kf = null
		timeline_graph_ease_kf = null
		if (string_pos("timelinegraph", window_busy) == 1)
			window_busy = ""
		draw_label(text_get("timelinegraphnoselection"), floor(gx + gw / 2), floor(gy + gh / 2), fa_center, fa_middle, c_text_secondary, a_text_secondary, font_label)
		return mouseon
	}

	// Channel groups the track supports
	// Group 4 is KURG "All": every position/rotation/scale curve scaled to fit, changes go to the main transition
	var groupnames = ["frame_editor/position", "frame_editor/rotation", "frame_editor/scale", "frame_editor/bend", "timelinegraphall"];
	var grouptypes = [e_value_type.TRANSFORM_POS, e_value_type.TRANSFORM_ROT, e_value_type.TRANSFORM_SCA, e_value_type.TRANSFORM_BEND, e_value_type.TRANSFORM_POS];
	var groupfirst = [e_value.POS_X, e_value.ROT_X, e_value.SCA_X, e_value.BEND_ANGLE_X, e_value.POS_X];
	var allok = (tl.value_type[e_value_type.TRANSFORM_POS] || tl.value_type[e_value_type.TRANSFORM_ROT] || tl.value_type[e_value_type.TRANSFORM_SCA]);

	if (timeline_graph_group == 4 ? !allok : !tl.value_type[grouptypes[timeline_graph_group]])
	{
		for (var g = 0; g < 4; g++)
		{
			if (tl.value_type[grouptypes[g]])
			{
				timeline_graph_group = g
				break
			}
		}
	}

	if (timeline_graph_group == 4 ? !allok : !tl.value_type[grouptypes[timeline_graph_group]])
	{
		draw_label(text_get("timelinegraphnochannels"), floor(gx + gw / 2), floor(gy + gh / 2), fa_center, fa_middle, c_text_secondary, a_text_secondary, font_label)
		return mouseon
	}

	// Displayed X/Y/Z follow the editor's labels and colors (Y and Z swap when Z is not up)
	var axisoff = [0, (setting_z_is_up ? 1 : 2), (setting_z_is_up ? 2 : 1)];
	var axiscolor = [c_axisred, c_axisgreen, c_axisblue];
	var axisname = ["X", "Y", "Z"];
	var vidfirst = groupfirst[timeline_graph_group];

	// Toolbar
	var bx = gx + 8;
	var by = gy + 4;
	var bh = 20;
	draw_set_font(font_label)
	var grouporder = [4, 0, 1, 2, 3];
	for (var go = 0; go < 5; go++)
	{
		var g = grouporder[go];
		if (g == 4 ? !allok : !tl.value_type[grouptypes[g]])
			continue
		var label = text_get(groupnames[g]);
		var bw = string_width(label) + 16;
		var hover = (mouseon && window_busy == "" && app_mouse_box(bx, by, bw, bh));
		var active = (g == timeline_graph_group);
		if (active)
			draw_box(bx, by, bw, bh, false, c_accent_overlay, a_accent_overlay * 2)
		else if (hover)
			draw_box(bx, by, bw, bh, false, c_accent_overlay, a_accent_overlay)
		draw_label(label, bx + floor(bw / 2), by + floor(bh / 2), fa_center, fa_middle, active ? c_accent : c_text_secondary, active ? 1 : a_text_secondary, font_label)
		if (hover && mouse_left_pressed)
		{
			timeline_graph_group = g
			app_mouse_clear()
		}
		bx += bw + 4
	}

	bx += 8
	for (var a = 0; a < 3; a++)
	{
		var hover = (mouseon && window_busy == "" && app_mouse_box(bx, by, bh, bh));
		var on = timeline_graph_axis[a];
		if (on)
			draw_box(bx, by, bh, bh, false, axiscolor[a], 0.25)
		else if (hover)
			draw_box(bx, by, bh, bh, false, c_accent_overlay, a_accent_overlay)
		draw_label(axisname[a], bx + floor(bh / 2), by + floor(bh / 2), fa_center, fa_middle, on ? axiscolor[a] : c_text_tertiary, on ? 1 : a_text_tertiary, font_label)
		if (hover && mouse_left_pressed)
		{
			timeline_graph_axis[a] = !timeline_graph_axis[a]
			app_mouse_clear()
		}
		bx += bh + 4
	}

	// KURG loops: Cycle / Ping-pong turn the selected keys into a loop section (again on a looping section removes it)
	bx += 8
	var selfirst = null;
	var sellast = null;
	for (var k = 0; k < ds_list_size(tl.keyframe_list); k++)
	{
		if (!tl.keyframe_list[|k].selected)
			continue
		if (selfirst == null)
			selfirst = tl.keyframe_list[|k]
		sellast = tl.keyframe_list[|k]
	}
	var loopok = (selfirst != null && selfirst != sellast);
	var loopnames = ["timelinegraphcycle", "timelinegraphpingpong"];
	for (var m = 1; m <= 2; m++)
	{
		var looplabel = text_get(loopnames[m - 1]);
		var loopw = string_width(looplabel) + 16;
		var loophover = (mouseon && window_busy == "" && app_mouse_box(bx, by, loopw, bh));
		var loopon = (loopok && selfirst.value[e_value.LOOP_START] == m && sellast.value[e_value.LOOP_END]);
		if (loopon)
			draw_box(bx, by, loopw, bh, false, c_accent_overlay, a_accent_overlay * 2)
		else if (loophover && loopok)
			draw_box(bx, by, loopw, bh, false, c_accent_overlay, a_accent_overlay)
		draw_label(looplabel, bx + floor(loopw / 2), by + floor(bh / 2), fa_center, fa_middle, loopon ? c_accent : (loopok ? c_text_secondary : c_text_tertiary), loopon ? 1 : (loopok ? a_text_secondary : a_text_tertiary), font_label)
		if (loophover)
			tip_set(text_get(loopnames[m - 1] + "tip"), bx, by, loopw, bh)
		if (loophover && loopok && mouse_left_pressed)
		{
			action_tl_loop(m)
			app_mouse_clear()
		}
		bx += loopw + 4
	}

	// KURG per-axis transitions: All (and Bend) set the main transition, Position/Rotation/Scale only the shown axes
	bx += 8
	var targetvids = [];
	if (timeline_graph_group <= 2)
		for (var a = 0; a < 3; a++)
			if (timeline_graph_axis[a])
				array_add(targetvids, tl_axis_trans_vid(vidfirst + axisoff[a]))
	var curtr = "";
	if (selfirst != null)
	{
		var selp = tl_key_trans(selfirst.value, array_length(targetvids) > 0 ? targetvids[0] : -1);
		curtr = selp[0]
	}
	var trnames = ["instant", "linear", timeline.transition_easein, timeline.transition_easeout, timeline.transition_easeinout];
	var tricons = [icons.EASE_INSTANT, icons.EASE_LINEAR, icons.EASE_IN, icons.EASE_OUT, icons.EASE_IN_OUT];
	var trtips = ["transition/instant", "transition/linear", "transition/quick_ease/in", "transition/quick_ease/out", "transition/quick_ease/in_out"];
	for (var b = 0; b < 5; b++)
	{
		if (draw_button_icon("timelinegraphtransition" + string(b), bx, by, bh, bh, curtr == trnames[b], tricons[b], null, selfirst == null || tl.lock, trtips[b]))
		{
			if (array_length(targetvids) > 0)
				action_tl_axis_transition(trnames[b], targetvids)
			else
				action_tl_frame_transition(trnames[b])
		}
		bx += bh + 2
	}

	// Plot area
	var px = gx;
	var py = gy + 30;
	var pw = gw;
	var ph = gh - 36;
	if (ph < 24)
		return mouseon

	var startpos = timeline.hor_scroll.value / timeline_zoom;
	var endpos = (timeline.hor_scroll.value + pw) / timeline_zoom;
	var list = tl.keyframe_list;
	var n = ds_list_size(list);

	if (timeline_graph_group == 4)
	{
		tl_graph_draw_all(tl, px, py, pw, ph, startpos, axisoff, axiscolor)
		return mouseon
	}

	// Sample each shown curve once per frame (one pass over the keys); reused for range, drawing,
	// segment highlight and line hover. Sample i is at x = px + i * 2.
	var scount = floor(pw / 2) + 1;
	var samples = [0, 0, 0];
	for (var a = 0; a < 3; a++)
		if (timeline_graph_axis[a])
			samples[a] = tl_graph_sample(tl, vidfirst + axisoff[a], startpos, 2 / timeline_zoom, scount)

	// Vertical range: fit visible curves and keys, frozen while dragging so the point follows the mouse
	var vmin, vmax;
	if (string_pos("timelinegraph", window_busy) == 1 || window_busy == "timeline/move_keyframes")
	{
		vmin = timeline_graph_lock_min
		vmax = timeline_graph_lock_max
	}
	else
	{
		vmin = no_limit
		vmax = -no_limit
		for (var a = 0; a < 3; a++)
		{
			if (!timeline_graph_axis[a])
				continue
			var vid = vidfirst + axisoff[a];
			var arr = samples[a];
			for (var i = 0; i < scount; i++)
			{
				vmin = min(vmin, arr[i])
				vmax = max(vmax, arr[i])
			}
			for (var k = 0; k < n; k++)
			{
				var kfv = list[|k].value[vid];
				vmin = min(vmin, kfv)
				vmax = max(vmax, kfv)
			}
		}
		if (vmin > vmax)
		{
			vmin = 0
			vmax = 1
		}
		var pad = max((vmax - vmin) * 0.12, (timeline_graph_group == 2 ? 0.05 : 1));
		vmin -= pad
		vmax += pad
		timeline_graph_lock_min = vmin
		timeline_graph_lock_max = vmax
	}
	var vrange = max(vmax - vmin, 0.000001);

	tl_loop_draw(tl, px, py, pw, ph)

	// Horizontal value grid
	var raw = vrange / max(1, ph / 40);
	var mag = power(10, floor(log2(raw) * 0.30102999566)); // log10 via log2 (no native log10)
	var norm = raw / mag;
	var step = mag * 10;
	if (norm < 1.5)
		step = mag
	else if (norm < 3.5)
		step = mag * 2
	else if (norm < 7.5)
		step = mag * 5

	for (var gv = ceil(vmin / step) * step; gv <= vmax; gv += step)
	{
		var gyy = floor(py + ph - ((gv - vmin) / vrange) * ph);
		var iszero = (abs(gv) < step * 0.001);
		draw_box(px, gyy, pw, 1, false, iszero ? c_text_secondary : c_border, iszero ? a_text_tertiary : a_border)
		draw_label(string_decimals(round(gv / step) * step), px + 4, gyy - 2, fa_left, fa_bottom, c_text_tertiary, a_text_tertiary, font_caption)
	}

	// Curves: one line strip per axis instead of one draw call per segment
	var yscale = ph / vrange;
	var ybase = py + ph + vmin * yscale;
	var linealpha = 0.9 * draw_get_alpha();
	for (var a = 0; a < 3; a++)
	{
		if (!timeline_graph_axis[a])
			continue
		var arr = samples[a];
		var col = axiscolor[a];
		draw_primitive_begin(pr_linestrip)
		for (var i = 0; i < scount; i++)
			draw_vertex_color(px + i * 2, clamp(ybase - arr[i] * yscale, py, py + ph), col, linealpha)
		draw_primitive_end()
	}

	// Keys: find the point under the mouse
	var hoverkf = null;
	var hoveraxis = -1;
	var hoverdist = 7;
	for (var k = 0; k < n; k++)
	{
		var kf = list[|k];
		if (kf.position < startpos - 1 || kf.position > endpos + 1)
			continue
		var kx = px + kf.position * timeline_zoom - timeline.hor_scroll.value;
		for (var a = 0; a < 3; a++)
		{
			if (!timeline_graph_axis[a])
				continue
			var vid = vidfirst + axisoff[a];
			var ky = clamp(py + ph - ((kf.value[vid] - vmin) / vrange) * ph, py, py + ph);
			var d = point_distance(mouse_x, mouse_y, kx, ky);
			if (mouseon && window_busy == "" && d < hoverdist)
			{
				hoverdist = d
				hoverkf = kf
				hoveraxis = a
			}
		}
	}

	// Curve segments: the line under the mouse (key points take priority)
	var mt = startpos + (mouse_x - px) / timeline_zoom;
	var hoverseg = -1;
	var hoversegaxis = -1;
	if (hoverkf == null && mouseon && window_busy == "" && mouse_y >= py && mouse_y <= py + ph && n > 1)
	{
		var si = -1;
		for (var k = 0; k < n - 1; k++)
		{
			if (list[|k].position <= mt && list[|k + 1].position > mt)
			{
				si = k
				break
			}
		}
		if (si >= 0)
		{
			var best = 6;
			for (var a = 0; a < 3; a++)
			{
				if (!timeline_graph_axis[a])
					continue
				var vid = vidfirst + axisoff[a];
				if (list[|si].value[vid] == list[|si + 1].value[vid])
					continue
				var arr = samples[a];
				var cy = clamp(ybase - arr[clamp(round((mouse_x - px) / 2), 0, scount - 1)] * yscale, py, py + ph);
				if (abs(mouse_y - cy) < best)
				{
					best = abs(mouse_y - cy)
					hoverseg = si
					hoversegaxis = a
				}
			}
		}
	}

	// Highlight the hovered or dragged segment
	var segi = hoverseg;
	var sega = hoversegaxis;
	if (window_busy == "timelinegraphease")
	{
		segi = timeline_graph_ease_index
		sega = timeline_graph_ease_axis
	}
	if (segi >= 0 && segi < n - 1 && sega >= 0 && timeline_graph_axis[sega])
	{
		var arr = samples[sega];
		var col = axiscolor[sega];
		var halpha = draw_get_alpha();
		var i0 = max(0, floor((list[|segi].position * timeline_zoom - timeline.hor_scroll.value) / 2));
		var i1 = min(scount - 1, ceil((list[|segi + 1].position * timeline_zoom - timeline.hor_scroll.value) / 2));
		if (i1 > i0)
		{
			for (var off = -1; off <= 1; off += 2)
			{
				draw_primitive_begin(pr_linestrip)
				for (var i = i0; i <= i1; i++)
					draw_vertex_color(px + i * 2, clamp(ybase - arr[i] * yscale, py, py + ph) + off, col, halpha)
				draw_primitive_end()
			}
		}
		if (window_busy == "timelinegraphease" || hoverseg >= 0)
			draw_label(text_get("timelinegrapheasebezier"), mouse_x + 12, mouse_y - 8, fa_left, fa_bottom, axiscolor[sega], 1, font_label)
	}

	// Keys: draw
	for (var k = 0; k < n; k++)
	{
		var kf = list[|k];
		if (kf.position < startpos - 1 || kf.position > endpos + 1)
			continue
		var kx = px + kf.position * timeline_zoom - timeline.hor_scroll.value;
		for (var a = 0; a < 3; a++)
		{
			if (!timeline_graph_axis[a])
				continue
			var vid = vidfirst + axisoff[a];
			var ky = clamp(py + ph - ((kf.value[vid] - vmin) / vrange) * ph, py, py + ph);
			var dragging = (window_busy == "timelinegraphdrag" && timeline_graph_drag_kf == kf && timeline_graph_drag_axis == a);
			var big = (dragging || (hoverkf == kf && hoveraxis == a));
			var r = (big ? 5 : 3.5);
			if (kf.selected || dragging)
			{
				draw_circle_ext(kx, ky, r + 1, false, 16, c_text_main, 1)
				draw_circle_ext(kx, ky, r, false, 16, axiscolor[a], 1)
			}
			else
			{
				draw_circle_ext(kx, ky, r, false, 16, c_level_bottom, 1)
				draw_circle_ext(kx, ky, r, true, 16, axiscolor[a], 1)
			}
			if (big)
				draw_label(axisname[a] + " " + string_decimals(round(kf.value[vid] * 1000) / 1000), kx + 8, ky - 8, fa_left, fa_bottom, axiscolor[a], 1, font_label)
		}
	}

	// Double-click off the keys: add a key at that frame holding the curve's value there
	if (hoverkf == null && mouseon && window_busy == "" && mouse_y >= py && mouse_left_double_pressed && !tl.lock)
	{
		window_focus = "timeline"
		action_tl_play_break()
		var newpos = max(0, round(mt));
		var existing = null;
		for (var k = 0; k < n; k++)
			if (list[|k].position == newpos)
				existing = list[|k]
		timeline_marker = newpos
		if (existing != null)
			action_tl_keyframe_select_single(tl, existing)
		else
		{
			with (tl)
				tl_update_values()
			action_tl_keyframe_create(tl, newpos)
		}
		app_mouse_clear()
		return mouseon
	}

	// Start dragging a key's axis
	if (hoverkf != null)
	{
		mouse_cursor = (tl.lock ? cr_default : cr_size_all)
		if (mouse_left_pressed && !tl.lock)
		{
			window_focus = "timeline"
			action_tl_play_break()
			hoverkf.highlight_until = 0
			if (!hoverkf.selected)
			{
				if (keyboard_check(vk_shift))
					action_tl_keyframe_select(tl, hoverkf)
				else
					action_tl_keyframe_select_single(tl, hoverkf)
			}
			timeline_marker = hoverkf.position
			timeline_graph_drag_kf = hoverkf
			timeline_graph_drag_axis = hoveraxis
			timeline_graph_drag_vid = vidfirst + axisoff[hoveraxis]
			timeline_graph_drag_start = hoverkf.value[timeline_graph_drag_vid]
			timeline_graph_drag_value = timeline_graph_drag_start
			// Up/down moves every selected key on every shown axis by the same amount; Alt moves only the grabbed point
			timeline_graph_drag_kfs = [hoverkf]
			timeline_graph_drag_vids = [timeline_graph_drag_vid]
			timeline_graph_drag_starts = [timeline_graph_drag_start]
			if (!keyboard_check(vk_alt))
			{
				for (var k = 0; k < n; k++)
				{
					var skf = list[|k];
					if (!skf.selected)
						continue
					for (var a = 0; a < 3; a++)
					{
						if (!timeline_graph_axis[a] || (skf == hoverkf && a == hoveraxis))
							continue
						array_add(timeline_graph_drag_kfs, skf)
						array_add(timeline_graph_drag_vids, vidfirst + axisoff[a])
						array_add(timeline_graph_drag_starts, skf.value[vidfirst + axisoff[a]])
					}
				}
			}
			timeline_graph_drag_mouse_y = mouse_y
			timeline_graph_drag_mouse_x = mouse_x
			timeline_graph_drag_mouse_pos = timeline_mouse_pos
			timeline_graph_drag_mode = 0
			window_busy = "timelinegraphdrag"
		}
	}

	// Start reshaping a segment's ease (the outgoing Bezier of its first key)
	if (hoverseg >= 0)
	{
		mouse_cursor = (tl.lock ? cr_default : cr_size_ns)
		if (mouse_left_pressed && !tl.lock)
		{
			window_focus = "timeline"
			action_tl_play_break()
			var cur = list[|hoverseg];
			var nxt = list[|hoverseg + 1];
			var vid = vidfirst + axisoff[hoversegaxis];
			if (!cur.selected)
				action_tl_keyframe_select_single(tl, cur)

			// KURG per-axis transitions: on Position/Rotation/Scale the shown axes get their own ease
			var tv = (timeline_graph_group <= 2 ? tl_axis_trans_vid(vid) : -1);
			var ep = tl_key_trans(cur.value, tv);
			// Every shown axis takes the grabbed curve's shape; Alt shapes only the grabbed one
			timeline_graph_ease_tvs = []
			if (tv >= 0)
			{
				if (keyboard_check(vk_alt))
					timeline_graph_ease_tvs = [tv]
				else
					for (var a = 0; a < 3; a++)
						if (timeline_graph_axis[a])
							array_add(timeline_graph_ease_tvs, tl_axis_trans_vid(vidfirst + axisoff[a]))
			}
			if (array_length(timeline_graph_ease_tvs) > 0)
			{
				timeline_graph_ease_old = []
				for (var i = 0; i < array_length(timeline_graph_ease_tvs); i++)
					timeline_graph_ease_old[i] = cur.value[timeline_graph_ease_tvs[i]]
			}
			else
				timeline_graph_ease_old = [ep[0], ep[1], ep[2], ep[3], ep[4]]
			if (ep[0] != "bezier")
			{
				// Start from a Bezier matching the current shape so the curve does not jump
				var fit = tl_graph_ease_fit(tl, hoverseg, vid);
				ep[0] = "bezier"
				ep[1] = 1 / 3
				ep[2] = fit[0]
				ep[3] = 2 / 3
				ep[4] = fit[1]
			}
			timeline_graph_ease_p = ep
			tl_graph_ease_apply(cur)

			// Bezier parameter at the grabbed progress (control X values stay fixed during the drag)
			var u = clamp((mt - cur.position) / (nxt.position - cur.position), 0.02, 0.98);
			var bx1 = ep[1];
			var bx2 = ep[3];
			var lo = 0;
			var hi = 1;
			var s = 0.5;
			for (var i = 0; i < 30; i++)
			{
				s = (lo + hi) / 2
				var xs = 3 * (1 - s) * (1 - s) * s * bx1 + 3 * (1 - s) * s * s * bx2 + s * s * s;
				if (xs < u)
					lo = s
				else
					hi = s
			}
			timeline_graph_ease_c1 = 3 * (1 - s) * (1 - s) * s
			timeline_graph_ease_c2 = 3 * (1 - s) * s * s
			timeline_graph_ease_y1 = ep[2]
			timeline_graph_ease_y2 = ep[4]
			timeline_graph_ease_e0 = timeline_graph_ease_c1 * timeline_graph_ease_y1 + timeline_graph_ease_c2 * timeline_graph_ease_y2 + s * s * s
			timeline_graph_ease_kf = cur
			timeline_graph_ease_index = hoverseg
			timeline_graph_ease_axis = hoversegaxis
			timeline_graph_ease_v1 = cur.value[vid]
			timeline_graph_ease_dv = nxt.value[vid] - cur.value[vid]
			timeline_graph_drag_value = timeline_graph_ease_v1 + timeline_graph_ease_e0 * timeline_graph_ease_dv
			timeline_graph_drag_mouse_y = mouse_y
			window_busy = "timelinegraphease"

			tl.update_matrix = true
			with (tl)
				tl_update_values()
			tl_update_matrix()
		}
	}

	// Start a box selection on empty graph space (like the keyframe rows)
	if (hoverkf == null && hoverseg < 0 && mouseon && window_busy == "" && mouse_y >= py && mouse_left_pressed)
	{
		window_focus = "timeline"
		action_tl_play_break()
		timeline_graph_sel_t = mt
		timeline_graph_sel_v = vmin + (py + ph - mouse_y) / yscale
		timeline_graph_sel_x = mouse_x
		timeline_graph_sel_y = mouse_y
		window_busy = "timelinegraphselect"
	}

	// Box selection
	if (window_busy == "timelinegraphselect")
	{
		mouse_cursor = cr_handpoint
		var sx0 = clamp(px + timeline_graph_sel_t * timeline_zoom - timeline.hor_scroll.value, px, px + pw);
		var sy0 = clamp(ybase - timeline_graph_sel_v * yscale, py, py + ph);
		var sx1 = clamp(mouse_x, px, px + pw);
		var sy1 = clamp(mouse_y, py, py + ph);
		draw_box_selection(min(sx0, sx1), min(sy0, sy1), abs(sx1 - sx0), abs(sy1 - sy0))

		if (!mouse_left)
		{
			var mode = (keyboard_check(vk_control) ? 2 : (keyboard_check(vk_shift) ? 1 : 0));
			var picked = [];
			// A click without dragging only clears the selection (unless adding/removing)
			if (abs(mouse_x - timeline_graph_sel_x) > 3 || abs(mouse_y - timeline_graph_sel_y) > 3)
			{
				var t0 = min(timeline_graph_sel_t, mt);
				var t1 = max(timeline_graph_sel_t, mt);
				var mv = vmin + (py + ph - clamp(mouse_y, py, py + ph)) / yscale;
				var v0 = min(timeline_graph_sel_v, mv);
				var v1 = max(timeline_graph_sel_v, mv);
				for (var k = 0; k < n; k++)
				{
					var kf = list[|k];
					if (kf.position < t0 || kf.position > t1)
						continue
					for (var a = 0; a < 3; a++)
					{
						if (!timeline_graph_axis[a])
							continue
						var kv = kf.value[vidfirst + axisoff[a]];
						if (kv >= v0 && kv <= v1)
						{
							array_add(picked, kf)
							break
						}
					}
				}
			}
			if (!tl.lock && (array_length(picked) > 0 || mode == 0))
				action_tl_graph_select(picked, mode)
			window_busy = ""
			var clicks = mouse_click_count; // keep it so a second click still counts as a double-click
			app_mouse_clear()
			mouse_click_count = clicks
		}
	}

	// Reshaping a segment's ease
	if (window_busy == "timelinegraphease")
	{
		var kf = timeline_graph_ease_kf;
		if (kf == null || !instance_exists(kf) || kf.timeline != tl || timeline_graph_ease_dv == 0)
		{
			window_busy = ""
			timeline_graph_ease_kf = null
		}
		else
		{
			mouse_cursor = cr_size_ns
			var fine = (keyboard_check(vk_control) ? 0.1 : 1);
			timeline_graph_drag_value += (timeline_graph_drag_mouse_y - mouse_y) * (vrange / ph) * fine
			timeline_graph_drag_mouse_y = mouse_y

			// Smallest change to the two control heights that puts the grabbed point on the mouse
			var d = (timeline_graph_drag_value - timeline_graph_ease_v1) / timeline_graph_ease_dv - timeline_graph_ease_e0;
			var nn = timeline_graph_ease_c1 * timeline_graph_ease_c1 + timeline_graph_ease_c2 * timeline_graph_ease_c2;
			var ny1 = clamp(timeline_graph_ease_y1 + d * timeline_graph_ease_c1 / nn, -3, 4);
			var ny2 = clamp(timeline_graph_ease_y2 + d * timeline_graph_ease_c2 / nn, -3, 4);
			if (timeline_graph_ease_p[2] != ny1 || timeline_graph_ease_p[4] != ny2)
			{
				timeline_graph_ease_p[2] = ny1
				timeline_graph_ease_p[4] = ny2
				tl_graph_ease_apply(kf)
				tl.update_matrix = true
				with (tl)
					tl_update_values()
				tl_update_matrix()
			}

			if (!mouse_left)
			{
				var easevids = (array_length(timeline_graph_ease_tvs) > 0 ? timeline_graph_ease_tvs : [e_value.TRANSITION, e_value.EASE_IN_X, e_value.EASE_IN_Y, e_value.EASE_OUT_X, e_value.EASE_OUT_Y]);
				if (timeline_graph_ease_p[2] == timeline_graph_ease_y1 && timeline_graph_ease_p[4] == timeline_graph_ease_y2)
				{
					// Clicked without dragging: undo the Bezier conversion done on press
					for (var i = 0; i < array_length(easevids); i++)
						kf.value[easevids[i]] = timeline_graph_ease_old[i]
					tl.update_matrix = true
					with (tl)
						tl_update_values()
					tl_update_matrix()
				}
				else
				{
					var newvals = [];
					for (var i = 0; i < array_length(easevids); i++)
						newvals[i] = kf.value[easevids[i]]
					action_tl_graph_key_ease(tl, kf, timeline_graph_ease_old, newvals, easevids)
				}
				window_busy = ""
				timeline_graph_ease_kf = null
				var clicks = mouse_click_count; // keep it so a second click still counts as a double-click
				app_mouse_clear()
				mouse_click_count = clicks
			}
		}
	}

	// Dragging
	if (window_busy == "timelinegraphdrag")
	{
		var kf = timeline_graph_drag_kf;
		if (kf == null || !instance_exists(kf) || kf.timeline != tl)
		{
			window_busy = ""
			timeline_graph_drag_kf = null
		}
		else
		{
			// The first few pixels pick the direction: up/down edits the value, left/right moves the keys in time
			if (timeline_graph_drag_mode == 0 && mouse_left)
			{
				var mdx = abs(mouse_x - timeline_graph_drag_mouse_x);
				var mdy = abs(mouse_y - timeline_graph_drag_mouse_y);
				if (max(mdx, mdy) >= 4)
				{
					if (mdx > mdy)
					{
						// Hand over to the timeline's own key moving (snapping, multi-key, undo)
						timeline_graph_drag_kf = null
						action_tl_keyframes_move_start(kf)
						timeline_move_kf_mouse_pos = timeline_graph_drag_mouse_pos
						return mouseon
					}
					timeline_graph_drag_mode = 1
				}
			}
			
			mouse_cursor = (timeline_graph_drag_mode == 1 ? cr_size_ns : cr_size_all)
			if (timeline_graph_drag_mode == 1)
			{
				var fine = (keyboard_check(vk_control) ? 0.1 : 1);
				timeline_graph_drag_value += (timeline_graph_drag_mouse_y - mouse_y) * (vrange / ph) * fine
				timeline_graph_drag_mouse_y = mouse_y
				var delta = timeline_graph_drag_value - timeline_graph_drag_start;
				var moved = false;
				for (var i = 0; i < array_length(timeline_graph_drag_kfs); i++)
				{
					var dkf = timeline_graph_drag_kfs[i];
					var nv = tl_value_clamp(timeline_graph_drag_vids[i], timeline_graph_drag_starts[i] + delta);
					if (instance_exists(dkf) && dkf.value[timeline_graph_drag_vids[i]] != nv)
					{
						dkf.value[timeline_graph_drag_vids[i]] = nv
						moved = true
					}
				}
				if (moved)
				{
					tl.update_matrix = true
					with (tl)
						tl_update_values()
					tl_update_matrix()
				}
			}

			if (!mouse_left)
			{
				var dnew = [];
				for (var i = 0; i < array_length(timeline_graph_drag_kfs); i++)
					dnew[i] = timeline_graph_drag_kfs[i].value[timeline_graph_drag_vids[i]]
				action_tl_graph_key_value(tl, timeline_graph_drag_kfs, timeline_graph_drag_vids, timeline_graph_drag_starts, dnew)
				window_busy = ""
				timeline_graph_drag_kf = null
				app_mouse_clear()
			}
		}
	}

	return mouseon
}
