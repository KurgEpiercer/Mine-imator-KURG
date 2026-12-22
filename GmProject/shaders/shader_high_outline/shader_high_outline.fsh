// KURG: edge outline from scene depth and normals

#define OUTLINE_SAMPLES 16
#define INVERSE_STEPS 16
#define HDR_LIMIT 16.0

varying vec2 vTexCoord;

uniform sampler2D uDepthBuffer;
uniform sampler2D uNormalBuffer;

uniform float uNear;
uniform float uFar;
uniform vec2 uScreenSize;

uniform int uTonemapper;
uniform float uExposure;
uniform float uGamma;

uniform float uRadius;
uniform float uPower;
uniform vec4 uColor;
uniform vec2 uOutlineDepth; // Threshold, fade
uniform vec2 uOutlineNormal; // Threshold, fade
uniform int uOutlineNormalEnabled;
uniform int uOutlineBlendMode;

#pragma shady: inline(common_util.DEPTH_BUFFER_LIB)
#pragma shady: inline(common_util.NORMAL_BUFFER_LIB)
#pragma shady: inline(common_color.TONEMAP_LIB)

// Transform linear depth to exponential depth
float transformDepth(float depth)
{
	return (uFar - (uNear * uFar) / (depth * (uFar - uNear) + uNear)) / (uFar - uNear);
}

float getEdge()
{
	float centerDepth = readDepth(vTexCoord);
	float centerDepthExp = transformDepth(centerDepth);
	vec4 centerNormalData = texture2D(uNormalBuffer, vTexCoord);
	vec3 centerNormal = unpackNormal(centerNormalData);
	
	// Radius is relative to the image height
	vec2 radius = vec2(uScreenSize.y / uScreenSize.x, 1.0) * uRadius * 0.001;
	
	float edgeDepth = 0.0;
	float edgeNormal = 0.0;
	
	for (int i = 0; i < OUTLINE_SAMPLES; i++)
	{
		float angle = float(i) * 6.28318531 / float(OUTLINE_SAMPLES);
		vec2 coord = vTexCoord + vec2(cos(angle), sin(angle)) * radius;
		
		float depthDiff = abs(transformDepth(readDepth(coord)) - centerDepthExp);
		edgeDepth += smoothstep(uOutlineDepth.x, uOutlineDepth.x + max(uOutlineDepth.y, 0.000001), depthDiff);
		
		if (uOutlineNormalEnabled > 0)
		{
			float normalDiff = 1.0 - dot(unpackNormal(texture2D(uNormalBuffer, coord)), centerNormal);
			edgeNormal += smoothstep(uOutlineNormal.x, uOutlineNormal.x + max(uOutlineNormal.y, 0.000001), normalDiff);
		}
	}
	
	float edge = clamp((edgeDepth + edgeNormal) / float(OUTLINE_SAMPLES) * uPower, 0.0, 1.0);
	
	// Hide on emissive surfaces and close to the camera
	edge *= 1.0 - clamp(centerNormalData.a, 0.0, 1.0);
	edge *= smoothstep(0.5, 1.0, transformDepth(centerDepth * 0.225));
	
	return edge;
}

vec3 getDisplayColor(vec3 color)
{
	return clamp(applyToneMapper(color, uTonemapper, uExposure, uGamma), 0.0, 1.0);
}

// Exact inverse of mapACES. Negative channels are kept, they are colors outside the scene gamut which map back correctly
vec3 inverseACES(vec3 color)
{
	color = vec3(
		color.r * 0.643038 + color.g * 0.311187 + color.b * 0.045775,
		color.r * 0.059269 + color.g * 0.931436 + color.b * 0.009295,
		color.r * 0.005962 + color.g * 0.063929 + color.b * 0.930118
	);

	vec3 a = 1.0 - 0.983729 * color;
	vec3 b = 0.0245786 - 0.4329510 * color;
	vec3 c = -(0.000090537 + 0.238081 * color);
	color = (-b + sqrt(b * b - 4.0 * a * c)) / (2.0 * a);

	return vec3(
		color.r *  1.764741 + color.g * -0.675778 + color.b * -0.088963,
		color.r * -0.147028 + color.g *  1.160252 + color.b * -0.013224,
		color.r * -0.036337 + color.g * -0.162436 + color.b *  1.198773
	);
}

// Find the scene color which the tonemapper turns into the display color
vec3 getSceneColor(vec3 display, vec3 baseColor)
{
	vec3 goal = pow(display, vec3(uGamma));

	if (uTonemapper == 0)
		return goal / max(uExposure, 0.0001);

	if (uTonemapper == 2)
		return inverseACES(goal) / max(uExposure, 0.0001);

	// shortcut: a search per channel, up to a few shades off in PBR Neutral and AgX which mix channels, add exact inverses if it shows
	vec3 limit = max(baseColor, vec3(HDR_LIMIT));
	vec3 color = max(baseColor, vec3(0.00001));

	for (int i = 0; i < INVERSE_STEPS; i++)
	{
		vec3 current = pow(getDisplayColor(color), vec3(uGamma));
		color = clamp(color * pow((goal + 0.0001) / (current + 0.0001), vec3(0.6)), vec3(0.000001), limit);
	}

	return color;
}

void main()
{
	vec4 baseColor = texture2D(gm_BaseTexture, vTexCoord);
	float edge = getEdge();
	
	if (edge <= 0.0)
	{
		gl_FragColor = baseColor;
		return;
	}
	
	// Blend in display colors, like when the outline was applied after tonemapping
	vec3 display = getDisplayColor(baseColor.rgb);
	vec3 blend = uColor.rgb;
	vec3 result = blend;
	
	if (uOutlineBlendMode == 1) // Add
		result = display + blend * edge;
	else if (uOutlineBlendMode == 2) // Screen
		result = 1.0 - (1.0 - display) * (1.0 - blend);
	else if (uOutlineBlendMode == 3) // Multiply
		result = display * blend;
	else if (uOutlineBlendMode == 4) // Overlay
		result = mix(2.0 * display * blend, 1.0 - 2.0 * (1.0 - display) * (1.0 - blend), step(0.5, display));
	
	result = mix(display, result, edge);
	
	// Near-white is capped, no scene color reaches it in some tonemappers
	result = clamp(result, vec3(0.0), max(display, vec3(0.97)));

	gl_FragColor = vec4(getSceneColor(result, baseColor.rgb), baseColor.a);
}
