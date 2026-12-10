function smear_curve_point(points, t)
{
	var position = clamp(t, 0, 1) * (array_length(points) - 1);
	var index = min(floor(position), array_length(points) - 2);
	var p0 = points[max(0, index - 1)], p1 = points[index];
	var p2 = points[index + 1], p3 = points[min(array_length(points) - 1, index + 2)];
	var result = vec3(0);
	for (var axis = 0; axis < 3; axis++)
		result[axis] = spline_curve(p0[axis], p1[axis], p2[axis], p3[axis], position - index)
	return result
}

function smear_curve_side(points, axes, t)
{
	var tangent = vec3_sub(smear_curve_point(points, min(1, t + 0.005)), smear_curve_point(points, max(0, t - 0.005)));
	if (vec3_length(tangent) < 0.000001)
		return vec3_normalize(axes[0])
	tangent = vec3_normalize(tangent)
	var position = clamp(t, 0, 1) * (array_length(axes) - 1);
	var index = min(floor(position), array_length(axes) - 2);
	var basis = point_lerp(axes[index], axes[index + 1], position - index);
	var side = vec3_sub(basis, vec3_mul(tangent, vec3_dot(basis, tangent)));
	if (vec3_length(side) < 0.000001)
		side = vec3_cross(tangent, vec3(0, 0, 1))
	if (vec3_length(side) < 0.000001)
		side = vec3_cross(tangent, vec3(0, 1, 0))
	return vec3_normalize(side)
}

// Ink strokes follow a smoothed sampled path; extra detail adds geometry, not pose evaluations.
function smear_strokes(matrices, bounds_start, bounds_end, width, opacity, style)
{
	var result = [], points = [], axes = [];
	var span = vec3_sub(bounds_end, bounds_start);
	var center = vec3_mul(vec3_add(bounds_start, bounds_end), 0.5);
	var axis = 0;
	for (var i = 1; i < 3; i++)
		if (abs(span[i]) > abs(span[axis]))
			axis = i
	if (abs(span[axis]) < 0.00001)
		return result
	var tip = array_copy_1d(center);
	var end = (abs(bounds_start[axis]) > abs(bounds_end[axis]) ? bounds_start[axis] : bounds_end[axis]);
	tip[axis] = center[axis] * 0.3 + end * 0.7
	var direction = vec3(0);
	direction[axis] = 1
	for (var i = 0; i < array_length(matrices); i++)
	{
		if (!is_array(matrices[i]))
			break
		array_add(points, point3D_mul_matrix(tip, matrices[i]), false)
		var basis = vec3_mul_matrix(direction, matrices[i]);
		if (vec3_length(basis) < 0.000001)
			basis = vec3(0, 0, 1)
		array_add(axes, vec3_normalize(basis), false)
	}
	if (array_length(points) < 2)
		return result
	var movement = 0;
	for (var i = 1; i < array_length(points); i++)
		movement += point3D_distance(points[i - 1], points[i])
	if (movement < 0.02)
		return result
	var base_width = abs(span[axis]) * 0.12 * width;
	var strands = (style = 1 ? 5 : (style = 2 ? 4 : 3));
	var segments = (style = 3 ? 18 : 12);
	for (var strand = 0; strand < strands; strand++)
	{
		var from = 0, to = 1, offset = 0, thickness = 1;
		if (style = 1)
		{
			to = 1 - strand * 0.055
			from = strand * 0.012
			offset = (strand - 2) * 0.4
			thickness = (strand = 2 ? 0.36 : 0.13)
		}
		else if (style = 2)
		{
			from = 0.04 + strand * 0.22
			to = min(1, from + 0.16)
			offset = (strand mod 2 = 0 ? -0.45 : 0.45)
			thickness = 0.22
		}
		else if (strand > 0)
		{
			from = strand * 0.045
			to = 0.96 - strand * 0.035
			offset = (strand = 1 ? -1.65 : 0.95)
			thickness = 0.06
		}
		for (var step = 0; step < segments; step++)
		{
			var quad = [], alphas = [];
			for (var edge = 0; edge < 2; edge++)
			{
				var u = (step + edge) / segments;
				var t = from + (to - from) * u;
				var position = smear_curve_point(points, t);
				var side = smear_curve_side(points, axes, t);
				var profile = power(max(0, sin(pi * u)), style = 3 ? 0.7 : 0.5);
				var jagged = 1;
				if (style = 1)
					jagged = 0.8 + 0.2 * sin((step + edge) * 2.7 + strand * 4.1)
				var radius = base_width * thickness * profile * jagged;
				var shift = base_width * offset * profile;
				if (style = 3 && strand = 0)
					shift -= base_width * profile * 0.35
				array_add(quad, vec3_add(position, vec3_mul(side, shift - radius)), false)
				array_add(quad, vec3_add(position, vec3_mul(side, shift + radius)), false)
				array_add(alphas, opacity * power(1 - t, 0.35))
			}
			var normal = vec3_cross(vec3_sub(quad[1], quad[0]), vec3_sub(quad[2], quad[0]));
			if (vec3_length(normal) < 0.000001)
				normal = vec3_cross(vec3_sub(quad[3], quad[2]), vec3_sub(quad[0], quad[2]))
			if (vec3_length(normal) < 0.000001)
				continue
			normal = vec3_normalize(normal)
			array_add(result, [quad[0], normal, alphas[0]], false)
			array_add(result, [quad[1], normal, alphas[0]], false)
			array_add(result, [quad[2], normal, alphas[1]], false)
			array_add(result, [quad[2], normal, alphas[1]], false)
			array_add(result, [quad[1], normal, alphas[0]], false)
			array_add(result, [quad[3], normal, alphas[1]], false)
		}
	}
	return result
}
