shader_type canvas_item;

#include "res://source/levels/glasses_lens.gdshaderinc"

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec4 lens_tint : source_color = vec4(0.90, 0.75, 1.0, 1.0);
uniform vec4 rim_color : source_color = vec4(0.65, 0.48, 1.0, 1.0);
float reflection_stroke(vec2 point, vec2 start, vec2 end, float width) {
	vec2 direction = end - start;
	float along = clamp(dot(point - start, direction) / dot(direction, direction), 0.0, 1.0);
	float distance_to_stroke = length(point - start - along * direction);
	return 1.0 - smoothstep(width, width + 0.75, distance_to_stroke);
}

void fragment() {
	vec4 scene_color = texture(screen_texture, SCREEN_UV);
	vec3 color = scene_color.rgb * lens_tint.rgb;
	vec2 viewport_size = vec2(1.0) / SCREEN_PIXEL_SIZE;
	// Move the lens, not the room: uncovered pixels retain their original color.
	vec2 pixel = glasses_pixel_coordinates(SCREEN_UV, viewport_size);
	vec2 half_size = viewport_size * 0.5;
	float edge_distance = rounded_lens_distance(pixel - half_size, half_size - vec2(2.5), corner_radius);

	// Shade only the lens edge, leaving the central artwork crisp and unobstructed.
	float inner_shadow = 1.0 - smoothstep(2.0, 14.0, -edge_distance);
	color *= 1.0 - 0.4 * inner_shadow;
	float outside_lens = smoothstep(-0.5, 0.75, edge_distance);
	color = mix(color, vec3(0.015, 0.018, 0.03), outside_lens);

	// A purple outer rim, a faint inner bevel, and a narrow reflected highlight.
	float rim_glow = exp(-abs(edge_distance) * 0.4);
	color += rim_color.rgb * rim_glow * 0.12;
	float rim = 1.0 - smoothstep(0.5, 1.4, abs(edge_distance));
	float lens_height = clamp(pixel.y / viewport_size.y, 0.0, 1.0);
	float edge_light = 0.65 + 0.35 * abs(lens_height * 2.0 - 1.0);
	color = mix(color, rim_color.rgb * edge_light, rim * 0.9);
	float inner_bevel = 1.0 - smoothstep(0.25, 0.9, abs(edge_distance + 3.0));
	color = mix(color, vec3(0.55, 0.65, 1.0), inner_bevel * 0.4);

	// Corner reflections sit away from the buttons, table, and door.
	float left_glint = reflection_stroke(pixel, vec2(9.0, 41.0), vec2(34.0, 9.0), 2.4);
	float left_line = reflection_stroke(pixel, vec2(12.0, 48.0), vec2(24.0, 32.0), 0.65);
	vec2 right_pixel = vec2(viewport_size.x - pixel.x, pixel.y);
	float right_glint = reflection_stroke(right_pixel, vec2(9.0, 35.0), vec2(24.0, 15.0), 1.8);
	float right_line = reflection_stroke(right_pixel, vec2(22.0, 17.0), vec2(28.0, 9.0), 0.5);
	float reflection = max(max(left_glint * 0.65, left_line * 0.55), max(right_glint * 0.6, right_line * 0.5));
	float inside_lens = 1.0 - smoothstep(-3.0, -1.0, edge_distance);
	color = mix(color, vec3(0.75, 0.92, 1.0), reflection * inside_lens);
	float glasses_mask = 1.0 - smoothstep(2.0, 4.0, edge_distance);
	COLOR = vec4(mix(scene_color.rgb, color, glasses_mask), scene_color.a);
}
