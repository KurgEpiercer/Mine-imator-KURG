/// tl_graph_bezier(inx, iny, outx, outy, t)
/// @desc Allocation-free copy of ease_bezier_curve([0,0], [inx,iny], [outx,outy], [1,1], t):
/// the same bisection steps and tolerance, using scalars instead of point arrays.

function tl_graph_bezier(x1, y1, x2, y2, t)
{
	if (t == 0 || t == 1)
		return t

	var lower = 0;
	var upper = 1;
	var perc = 0.5;
	var q = 1 - perc;
	var xx = 3 * q * q * perc * x1 + 3 * q * perc * perc * x2 + perc * perc * perc;
	for (var i = 0; i < 10 && (abs(t - xx) >= 0.001); i++)
	{
		if (t > xx)
			lower = perc
		else
			upper = perc
		perc = (upper + lower) / 2
		q = 1 - perc
		xx = 3 * q * q * perc * x1 + 3 * q * perc * perc * x2 + perc * perc * perc
	}
	q = 1 - perc
	return 3 * q * q * perc * y1 + 3 * q * perc * perc * y2 + perc * perc * perc
}
