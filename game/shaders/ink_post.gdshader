// Full-screen comic-ink pass. It draws outlines from the depth buffer, paints
// the sky, and restyles the image per Patch: Sunbleach gets heavy black ink
// and halftone shadows; Frostwood gets blue-pencil lines, paper white and
// hatching. The style is chosen per pixel from its world position, so when
// the camera looks across a Seam the art style changes across the screen.
shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;

#include "res://game/shaders/seam.gdshaderinc"

uniform float squall_power = 0.;
uniform float camp_dusk = 0.;
uniform float ice_rim = 0.;
uniform float pale = 0.;
uniform bool far_shore = false;
uniform bool enclosed = false;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

uniform float edge_threshold = 0.035;
uniform vec3 tear_colour : source_color = vec3(0.55, 0.05, 0.28);
uniform float sky_distance = 2500.0;
uniform vec3 sun_dir = vec3(0.4, 0.55, 0.7);

uniform vec3 ink_a : source_color = vec3(0.07, 0.04, 0.05);
uniform vec3 shade_a : source_color = vec3(0.13, 0.155, 0.17);
uniform vec3 sky_top_a : source_color = vec3(0.16, 0.253, 0.283);
uniform vec3 sky_hor_a : source_color = vec3(0.934, 0.671, 0.431);

uniform vec3 ink_b : source_color = vec3(0.16, 0.26, 0.55);
uniform vec3 paper_b : source_color = vec3(0.86, 0.89, 0.95);

// Old Marge's cabin, in her body's local space. Seen from inside, the cabin
// keeps her own warm ink whatever Patch is outside the windows.
uniform mat4 home_inv = mat4(1.0);
uniform vec3 home_min = vec3(-1.305, 1.33, -4.77);
uniform vec3 home_max = vec3(1.305, 4.11, 6.815);
uniform float home_on = 0.0;

// Pixel size of the ink, halftone and hatching. 1 at 1080p; the capsule
// renders raise it so every image size gets the same look.
uniform float px_scale = 1.0;
uniform vec3 sky_top_b : source_color = vec3(0.38, 0.44, 0.58);
uniform vec3 sky_hor_b : source_color = vec3(0.78, 0.82, 0.89);

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

vec3 view_pos(vec2 uv, mat4 inv_proj) {
	float d = texture(depth_tex, uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(uv * 2.0 - 1.0, d * 2.0 - 1.0);
#else
	vec3 ndc = vec3(uv * 2.0 - 1.0, d);
#endif
	vec4 v = inv_proj * vec4(ndc, 1.0);
	return v.xyz / v.w;
}

float inv_depth(vec2 uv, mat4 inv_proj) {
	return 1.0 / max(-view_pos(uv, inv_proj).z, 0.001);
}

// Second difference of 1/z. It is zero across any flat surface (1/z is affine
// in screen space for planes) and large at creases and silhouettes.
float edge_at(vec2 uv, vec2 off, mat4 inv_proj) {
	float c = inv_depth(uv, inv_proj);
	float l = inv_depth(uv - vec2(off.x, 0.0), inv_proj);
	float r = inv_depth(uv + vec2(off.x, 0.0), inv_proj);
	float d = inv_depth(uv - vec2(0.0, off.y), inv_proj);
	float u = inv_depth(uv + vec2(0.0, off.y), inv_proj);
	return (abs(l + r - 2.0 * c) + abs(d + u - 2.0 * c)) / c;
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += seam_noise(p) * a;
		p = p * 2.03 + vec2(17.1, 3.7);
		a *= 0.5;
	}
	return v;
}

// Comic sky: gradient, inked cumulus, sun disc. Returns colour; `line` is ink coverage.
uniform float dusk = 0.0;

vec3 sky(vec3 dir, vec3 cam, float t, out float line) {
	float h = clamp(dir.y, 0.0, 1.0);
	vec3 top = mix(sky_top_a, sky_top_b, t);
	vec3 hor = mix(sky_hor_a, sky_hor_b, t);
	vec3 col = mix(hor, top, smoothstep(0.0, 0.38, h));
	line = 0.0;
	if (dir.y > 0.015) {
		vec2 p = cam.xz + dir.xz * (900.0 / dir.y);
		float n = fbm(p * 0.0011 + vec2(0.0, 3.0));
		float fade = smoothstep(0.015, 0.12, dir.y);
		float th = mix(0.39, 0.47, t);
		float cloud = smoothstep(th - 0.067, th + 0.104, n) * fade;
		float belly = smoothstep(th, th + 0.22, n) * cloud;
		vec3 cloud_col = mix(vec3(0.74, 0.575, 0.423), vec3(0.7, 0.74, 0.82), t);
		vec3 belly_col = mix(vec3(0.222, 0.222, 0.241), vec3(0.42, 0.47, 0.6), t);
		cloud_col = mix(cloud_col, vec3(.11,.17,.29), t*dusk);
		belly_col = mix(belly_col, vec3(.045,.065,.14), t*dusk);
		col = mix(col, mix(cloud_col, belly_col, belly * 0.95), cloud);
		line = (1.0 - smoothstep(0.0, 0.012, abs(n - th))) * fade * .07;
	}
	float evening = camp_dusk * (1.0-t);
	vec3 dusk_sky = mix(vec3(.95,.296,.106), vec3(.103,.083,.215),smoothstep(.0,.48,h));
	col = mix(col,dusk_sky+.19*col,evening*.81);
	vec3 setting = vec3(sun_dir.x,mix(sun_dir.y,.041,evening),sun_dir.z);
	float s = dot(dir, normalize(setting));
	col += mix(vec3(.42,.235,.074),vec3(.036,.066,.12),t*dusk)*pow(max(s,0.0),18.0);
	float disc = smoothstep(0.9975, 0.9978, s);
	col = mix(col, mix(vec3(1.0, 0.97, 0.8), vec3(1.0), t), disc);
	line = max(line, 1.0 - smoothstep(0.0, 0.00025, abs(s - 0.99765)));
	return col;
}

uniform float lamps = 0.0;


void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	vec2 fc = FRAGCOORD.xy / px_scale;
	vec3 vp = view_pos(SCREEN_UV, INV_PROJECTION_MATRIX);
	float dist = -vp.z;
	bool is_sky = dist > sky_distance;
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	vec3 dir = normalize(mat3(INV_VIEW_MATRIX) * normalize(vp));
	// The sky takes its style from just ahead of the camera, so it flips as you cross.
	vec3 wp = is_sky ? cam + dir * 25.0 : (INV_VIEW_MATRIX * vec4(vp, 1.0)).xyz;
	float t = seam_t(wp);
	float air = seam_t(cam + dir*22.);
	vec3 hp = (home_inv * vec4(wp, 1.0)).xyz;
	vec3 hq = max(home_min - hp, hp - home_max);
	float home = home_on * float(!is_sky) * (1.0 - step(0.0, max(max(hq.x, hq.y), hq.z)));
	t *= 1.0 - home;
	float sd = seam_d(wp);

	// Sunbleach heat refraction stays below the horizon and clear of the cab.
	vec2 sample_uv = SCREEN_UV;
	if (!is_sky && t < .2 && dist>44. && abs(dir.y)<.073) {
		float shimmer = sin(wp.x*.43+TIME*2.7+fc.y*.08)*sin(TIME*1.9+fc.y*.163);
		sample_uv.y += px.y*shimmer*.94*smoothstep(44.,149.,dist)*(1.-smoothstep(.024,.073,abs(dir.y)));
	}
	vec3 col = texture(screen_tex, sample_uv).rgb;
	float sky_line = 0.0;
	if (is_sky) {
		col = sky(dir, cam, t, sky_line);
	}
	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	float grain = seam_noise(fc * 0.35);

	// Sunbleach: punchy colour, halftone dots in the shadows.
	vec3 a = mix(vec3(lum), col, 0.78);
	vec2 hr = mat2(vec2(0.7071, -0.7071), vec2(0.7071, 0.7071)) * fc;
	vec2 cell = fract(hr / 7.0) - 0.5;
	float dark_a = clamp((0.4 - lum) / 0.28, 0.0, 1.0);
	float dots = 1.0 - smoothstep(sqrt(dark_a) * 0.5 - 0.06, sqrt(dark_a) * 0.5 + 0.06, length(cell));
	a = mix(a, shade_a, dots * mix(0.06, 0.19, smoothstep(1.0, 12.0, dist)) * float(!is_sky));

	// Broad shadows and low sheets of blowing dust move across the dry lake.
	if (!is_sky && t < 1.0 && dist > 3.0) {
		vec2 wind = vec2(TIME * 1.85, TIME * .24);
		float shadow = smoothstep(.32,.72,seam_noise((wp.xz-wind)*.024));
		float outside = smoothstep(3.,10.,dist)*(1.0-home);
		a *= mix(vec3(1.),vec3(.70,.76,.83),outside*shadow);
		float veil = seam_noise((wp.xz-wind*2.)*vec2(.071,.21));
		float low = 1.0-smoothstep(.1,2.3,wp.y);
		a = mix(a,vec3(.77,.51,.32),outside*low*smoothstep(.43,.82,veil)*.29);
	}

	// Frostwood: paper white, cool washed-out colour, blue-pencil hatching.
	vec3 cool = mix(vec3(lum), col, 0.72) * vec3(0.92, 0.98, 1.07);
	vec3 b = is_sky ? col : mix(paper_b, cool, 0.8);
	float lw = 0.7 + grain * 0.6;
	float h1 = 1.0 - step(lw, abs(fract((fc.x + fc.y) / 6.0) - 0.5) * 6.0);
	float h2 = 1.0 - step(lw, abs(fract((fc.x - fc.y) / 6.0) - 0.5) * 6.0);
	float hatch = clamp(h1 * step(lum, 0.6) + h2 * step(lum, 0.36), 0.0, 1.0);
	b = mix(b, ink_b, hatch * 0.32 * float(!is_sky));

	// Preserve the warm pool of lamplight against cold, dense blue shadows.
	float beam = (1.0 - smoothstep(0.24, 0.56, abs(hp.x) / max(-hp.z, 0.01))) *
		smoothstep(3.0, 7.0, -hp.z) * (1.0 - smoothstep(24.0, 64.0, -hp.z));
	beam *= lamps * float(!is_sky);
	float unlit = smoothstep(0.0, 0.8, dusk) * (1.0 - beam);
	b *= mix(vec3(1.0), vec3(0.28, 0.38, 0.59), unlit);
	b += vec3(0.20, 0.14, 0.065) * beam * dusk;
	vec3 res = mix(a, b, t);
	if (enclosed) res = mix(res, col, .79);

	// Atmospheric fade toward the horizon colour.
	if (!is_sky) {
		vec3 hor = mix(sky_hor_a, sky_hor_b, air);
		res = mix(res, hor, smoothstep(mix(12.0, 70.0, t), mix(388.0, 520.0, t), dist) * mix(0.88, 0.8, air));
	}

	// Wind drives a shallow cross-road curtain of silt through the inspection post.
	// Sample a vertical slice ahead of the camera so sky and terrain share the same veil.
	float squall = 1.0-smoothstep(12.,75.,abs(cam.z-323.));
	if (squall > 0.0 && dist > 5.0) {
		vec3 hit = cam + dir*min(dist,42.);
		float streak = seam_noise(vec2(hit.x*.07-TIME*.65, hit.y*.63+hit.z*.047));
		float gust = .46+.34*sin(TIME*1.48)+.20*sin(TIME*.76);
		float veil = smoothstep(5.,58.,dist)*(1.-smoothstep(1.,16.,hit.y));
		res = mix(res,vec3(.74,.475,.302),squall*veil*(.18+.54*gust)*(.54+.46*streak));
	}

	// Wind shear and scattered headlight light outside the vehicle.
	if (dist > 4. && squall_power > .01) {
		vec3 drift = cam + dir * min(dist, 58.);
		float plume = seam_noise(vec2(drift.z*.071+drift.y*.31,drift.x*.048-TIME*.77));
		float squall_depth = smoothstep(4.,73.,dist)*squall_power;
		vec3 dust_colour = mix(vec3(.77,.45,.24),vec3(.45,.61,.76),air);
		res = mix(res,dust_colour,squall_depth*(.29+.41*plume));
		res += vec3(.16,.116,.055)*beam*plume*squall_power;
	}

	// Ink lines: thick and steady in Sunbleach, thin and wobbly in Frostwood.
	float w = mix(0.84, 0.86, t) * px_scale;
	vec2 jitter = (vec2(seam_noise(fc * 0.06), seam_noise(fc * 0.06 + 17.0)) - 0.5) * px * 2.0 * t * px_scale;
	float e = edge_at(SCREEN_UV + jitter, px * w, INV_PROJECTION_MATRIX);
	float fade = clamp(1.4 - dist / 900.0, 0.3, 1.0);
	float ink = smoothstep(edge_threshold, edge_threshold * 2.5, e) * fade;
	ink = max(ink, sky_line * 0.85);
	res = mix(res, mix(ink_a, ink_b, t), ink * .62 * (1.0-smoothstep(40.,290.,dist)));

	// The torn edge itself gets a line, so the Seam reads at any distance.
	if (!is_sky) {
		float tear = 1.0 - smoothstep(1.0 * px_scale, 2.2 * px_scale, abs(sd) / max(fwidth(sd), 0.0001));
		res = mix(res, tear_colour, tear * (1.0 - smoothstep(4.0, 10.0, abs(sd))) * fade * (1.0 - home));
	}

	// A thin rim crystallises at the edge of the windshield as the cold hits.
	if (ice_rim > 0.001 && home < .5 && dist>2.) {
		vec2 uv = abs(SCREEN_UV-.5)*2.;
		float edge = max(uv.x,uv.y);
		float lace = seam_noise(fc*.023)+.42*seam_noise(fc*.112);
		float crystals = smoothstep(.98,1.15,edge+ice_rim*(.17*lace-.035));
		res = mix(res,vec3(.74,.88,.96),crystals*ice_rim*.66);
	}
	// Raking pencil strokes catch the far banks. Keep the cone of light legible.
	if (!is_sky && t>.5 && home<.5 && dist>8.) {
		float strokes = sin(dot(fc,vec2(.64,.29))+grain*1.38);
		float weave = smoothstep(.73,.99,strokes)*smoothstep(10.,53.,dist);
		res = mix(res,vec3(.34,.55,.69),weave*.09*(1.-beam));
	}
	// Paper grain everywhere.
	res *= 0.982 + 0.018 * grain;
	vec2 corner = SCREEN_UV - .5;
	res = max(vec3(.0),res*1.075-.041) + vec3(.018,.028,.033);
	res *= 1.-.37*dot(corner,corner);
	if (pale > .0 && dist > 7.) {
		float fracture = seam_noise(dir.xy*vec2(12.,3.)+vec2(.0,TIME*.24));
		float wash = smoothstep(.0,.28,pale*1.5-abs(dir.x)*.65-abs(dir.y)*1.25-.43*fracture);
		res = mix(res,vec3(.99,.984,.93),wash*smoothstep(7.,76.,dist));
	}
	if (far_shore && !is_sky && dist > 12.) {
		float amber = smoothstep(.27,.62,col.r-col.b) * smoothstep(.62,.94,col.r);
		res = mix(res,vec3(1.,.56+.31*col.g,.23),amber);
	}
	ALBEDO = res;
}
