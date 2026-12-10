/// tl_loop_time(timeline, time)
/// @arg timeline
/// @arg time
/// @desc KURG loops: a key marked LOOP_END repeats the keys back to the previous LOOP_START key
/// (1 = cycle, 2 = ping-pong) until the next key. Returns the time inside the loop to evaluate instead.

function tl_loop_time(tl, t)
{
	var list = tl.keyframe_list;
	var n = ds_list_size(list);
	
	// Last key at or before t
	var ci = -1;
	while (ci + 1 < n && list[|ci + 1].position <= t)
		ci++
	
	if (ci < 1 || !list[|ci].value[e_value.LOOP_END])
		return t
	
	var endpos = list[|ci].position;
	if (t <= endpos)
		return t
	
	// Matching start: the nearest LOOP_START before it, unless another loop ends in between
	var s = ci - 1;
	while (s >= 0 && list[|s].value[e_value.LOOP_START] == 0)
	{
		if (list[|s].value[e_value.LOOP_END])
			return t
		s--
	}
	if (s < 0)
		return t
	
	var startpos = list[|s].position;
	var len = endpos - startpos;
	if (len <= 0)
		return t
	
	var u = t - endpos;
	if (list[|s].value[e_value.LOOP_START] == 2) // ping-pong: back to the start, then forward again
	{
		var ph = u - floor(u / (len * 2)) * len * 2;
		return (ph < len ? endpos - ph : startpos + ph - len)
	}
	
	return startpos + u - floor(u / len) * len
}
