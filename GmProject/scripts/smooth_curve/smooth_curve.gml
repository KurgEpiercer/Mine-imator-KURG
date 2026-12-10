/// Time-aware monotone cubic interpolation. Zero endpoint tangents ease into/out of a track.
/// KURG Tension/Bias per key: t1/b1 shape the tangent leaving v1, t2/b2 the tangent arriving at v2.
/// Tension -1..1 scales the tangent (positive = tighter, down to 0; negative = looser, up to 3x within the monotone limit); Bias -1..1 weights it toward the
/// incoming (positive) or outgoing (negative) motion. Tangents stay within the monotone limit, so Smooth never overshoots.
/// All zero gives the original curve.
function smooth_curve(v0, v1, v2, v3, h0, h1, h2, p, t1 = 0, b1 = 0, t2 = 0, b2 = 0)
{
	if (h1 <= 0)
		return v1
	p = clamp(p, 0, 1)
	var slope = (v2 - v1) / h1;
	var m1 = 0;
	var m2 = 0;
	// Weighted harmonic tangents stay continuous without overshooting the keyed values.
	if (h0 > 0)
	{
		var left = (v1 - v0) / h0;
		if (left * slope > 0)
		{
			var wl = (2 * h1 + h0) * (1 + b1);
			var ws = (h1 + 2 * h0) * (1 - b1);
			m1 = (t1 >= 0 ? 1 - t1 : 1 - 2 * t1) * (wl + ws) / (wl / left + ws / slope)
			var lim1 = 3 * min(abs(left), abs(slope));
			if (abs(m1) > lim1)
				m1 = sign(m1) * lim1
		}
	}
	if (h2 > 0)
	{
		var right = (v3 - v2) / h2;
		if (slope * right > 0)
		{
			var ws2 = (2 * h2 + h1) * (1 + b2);
			var wr = (h2 + 2 * h1) * (1 - b2);
			m2 = (t2 >= 0 ? 1 - t2 : 1 - 2 * t2) * (ws2 + wr) / (ws2 / slope + wr / right)
			var lim2 = 3 * min(abs(slope), abs(right));
			if (abs(m2) > lim2)
				m2 = sign(m2) * lim2
		}
	}
	var p2 = p * p;
	var p3 = p2 * p;
	return clamp((2 * p3 - 3 * p2 + 1) * v1 + (p3 - 2 * p2 + p) * h1 * m1 + (-2 * p3 + 3 * p2) * v2 + (p3 - p2) * h1 * m2, min(v1, v2), max(v1, v2))
}
