// Soft warm glow drawn on top of whatever the player is looking at (used as material_overlay).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;

uniform vec4 glow_color : source_color = vec4(1.0, 0.82, 0.5, 1.0);
uniform float rim_power = 2.0;
uniform float rim_strength = 0.55;
uniform float base_strength = 0.08;
uniform float pulse_speed = 3.0;

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	float pulse = 0.85 + 0.15 * sin(TIME * pulse_speed);
	ALBEDO = glow_color.rgb * (rim * rim_strength + base_strength) * pulse;
}
