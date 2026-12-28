// How far the walls on a spot have been let down, 0 whole to 1 (Field._sink_walls): whole pieces of wall go down to their
// foot where they stand between the player and a fight. One texel a hex, r = how far, g = 1 where a landmark stands,
// which is too big to go down and opens over the men behind it instead (men_behind).
uniform sampler2D sink_tex : filter_linear, repeat_disable;
uniform vec2 sink_map = vec2(0.0);       // columns and rows; 0 = nothing here ever goes down

const float SINK_R = 2.6;                // HexMap.HR

// the hexes are laid in staggered rows, so the two rows a spot lies between are read each at its own stagger
vec2 sunk(vec2 p) {
	if (sink_map.x < 0.5) return vec2(0.0);
	float hw = 1.7320508 * SINK_R;
	float r = p.y / (1.5 * SINK_R);
	float r0 = floor(r);
	float a = p.x / hw - 0.5 * mod(r0, 2.0);
	float b = p.x / hw - 0.5 * mod(r0 + 1.0, 2.0);
	return mix(textureLod(sink_tex, vec2(a + 0.5, r0 + 0.5) / sink_map, 0.0).rg,
		textureLod(sink_tex, vec2(b + 0.5, r0 + 1.5) / sink_map, 0.0).rg, r - r0);
}
