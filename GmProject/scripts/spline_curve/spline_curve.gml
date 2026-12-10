// Uniform Catmull-Rom, with repeated endpoint values when a neighbor is absent.
// KURG Tension/Bias per key: t1/b1 shape the tangent leaving v1, t2/b2 the tangent arriving at v2 (see spline_tangent).
// All zero gives the original Catmull-Rom curve.
function spline_curve(v0, v1, v2, v3, p, t1 = 0, b1 = 0, t2 = 0, b2 = 0)
{
	p = clamp(p, 0, 1)
	var m1 = spline_tangent(v0, v1, v2, t1, b1);
	var m2 = spline_tangent(v1, v2, v3, t2, b2);
	var p2 = p * p;
	var p3 = p2 * p;
	return (2 * p3 - 3 * p2 + 1) * v1 + (p3 - 2 * p2 + p) * m1 + (-2 * p3 + 3 * p2) * v2 + (p3 - p2) * m2
}

// Tangent at key vk (between vprev and vnext).
// Bias -1..1 weights the incoming (positive, follow-through) or outgoing (negative, anticipation) motion (Kochanek-Bartels).
// Tension 0..1 tightens: the tangent shrinks to zero, so motion stops on the key at 1.
// Tension -1..0 loosens: the tangent grows and carries the incoming momentum through the key (or the outgoing one when
// biased toward anticipation), so the motion overshoots the pose and settles back, even at a peak or into a hold.
function spline_tangent(vprev, vk, vnext, t, b)
{
	var inc = vk - vprev;
	var out = vnext - vk;
	var m = ((1 + b) * inc + (1 - b) * out) * 0.5;
	if (t >= 0)
		return (1 - t) * m
	var loose = -t;
	var carry = inc;
	if (b < 0)
		carry = lerp(inc, out, -b)
	return (1 + loose) * m + 2 * loose * carry
}
