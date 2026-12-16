// Camera-facing rounded speech bubble. `size` is the quad size in metres, so the corner radius
// and border stay the same however long the text is.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 fill_color : source_color = vec4(1.0, 0.973, 0.925, 0.96);
uniform vec4 border_color : source_color = vec4(0.83, 0.59, 0.25, 1.0);
uniform vec2 size = vec2(1.0, 0.3);
uniform float radius = 0.06;
uniform float border = 0.012;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

float rounded_box(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 p = (UV - 0.5) * size;
	float d = rounded_box(p, size * 0.5, radius);
	float aa = fwidth(d);
	float inside = 1.0 - smoothstep(-aa, aa, d);
	float edge = smoothstep(-border - aa, -border + aa, d);
	vec4 color = mix(fill_color, border_color, edge);
	ALBEDO = color.rgb;
	ALPHA = color.a * inside;
}
