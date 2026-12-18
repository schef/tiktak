shader_type canvas_item;

#include "res://source/levels/glasses_lens.gdshaderinc"

void fragment() {
	vec2 viewport_size = vec2(1.0) / SCREEN_PIXEL_SIZE;
	vec2 pixel = glasses_pixel_coordinates(SCREEN_UV, viewport_size);
	vec2 half_size = viewport_size * 0.5;
	float edge_distance = rounded_lens_distance(pixel - half_size, half_size - vec2(2.5), corner_radius);
	COLOR.a *= 1.0 - smoothstep(-0.5, 0.75, edge_distance);
}
