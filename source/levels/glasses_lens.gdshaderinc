// Shared by the lens effect and the artwork that is visible through it.
// Lens geometry uses logical game coordinates even when rendering at window resolution.
const vec2 GLASSES_DESIGN_SIZE = vec2(320.0, 200.0);

uniform float corner_radius : hint_range(8.0, 40.0) = 24.0;
uniform float wear_progress : hint_range(0.0, 1.0) = 0.0;

vec2 glasses_pixel_coordinates(vec2 screen_uv, vec2 viewport_size) {
	vec2 pixel = screen_uv * viewport_size;
	pixel.y -= (1.0 - wear_progress) * (viewport_size.y + 8.0);
	// Keep the moving frame and reveal masks on the same logical pixel grid.
	return floor(pixel) + vec2(0.5);
}

float rounded_lens_distance(vec2 point, vec2 half_size, float radius) {
	vec2 corner = abs(point) - half_size + vec2(radius);
	return length(max(corner, vec2(0.0))) + min(max(corner.x, corner.y), 0.0) - radius;
}
