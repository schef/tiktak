shader_type canvas_item;

uniform sampler2D panel_mask : filter_nearest, repeat_disable;
uniform float open_progress : hint_range(0.0, 1.0) = 0.0;
uniform vec2 seam = vec2(0.5014);
uniform float travel = 0.05;
uniform vec4 interior_color : source_color = vec4(0.055, 0.08, 0.16, 1.0);

void fragment() {
	float mask = texture(panel_mask, UV).r;
	float center = mix(seam.x, seam.y, UV.y);
	bool left_panel = UV.x < center;
	vec2 sample_uv = UV;
	sample_uv.x += (left_panel ? 1.0 : -1.0) * open_progress * travel;
	bool panel_visible = left_panel ? sample_uv.x < center : sample_uv.x >= center;
	vec4 panel = texture(TEXTURE, sample_uv);
	// The panels slide behind the fixed frame. Their receding edges expose the cabin.
	vec3 opening = interior_color.rgb * (0.65 + 0.35 * UV.y);
	COLOR = vec4(panel_visible ? panel.rgb : opening, mask);
}
