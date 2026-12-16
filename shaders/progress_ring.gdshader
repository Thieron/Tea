// Camera-facing progress ring. progress = 0..1, fills clockwise from the top.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 fill_color : source_color = vec4(0.65, 0.83, 0.85, 1.0);
uniform vec4 track_color : source_color = vec4(0.12, 0.08, 0.05, 0.45);
uniform float thickness : hint_range(0.05, 0.9) = 0.3;

void vertex() {
	// Billboard: keep the quad's position but always face the camera.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float edge = fwidth(r);
	float inner = 1.0 - thickness;
	float ring = smoothstep(inner - edge, inner, r) * (1.0 - smoothstep(1.0 - edge, 1.0, r));
	// 0 at the top, increasing clockwise (UV.y grows downwards).
	float angle = fract(atan(p.x, -p.y) / TAU + 1.0);
	float filled = step(angle, progress);
	vec4 color = mix(track_color, fill_color, filled);
	ALBEDO = color.rgb;
	ALPHA = color.a * ring;
}
