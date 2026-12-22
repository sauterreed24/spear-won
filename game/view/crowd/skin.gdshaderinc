// GPU skinning from a baked animation table, shared by the crowd shaders.
// Each row of anim_tex is one frame: three texels (a 3x4 matrix) per bone.
// state_tex holds one texel per soldier (by INSTANCE_ID), in full float precision:
//   x = current clip (row * 256 + frames) * 2 + loop, y = its start time,
//   z = previous clip (same packing, 0 when none), w = its start time.
// A second row holds playback rates: x = current clip's, y = previous clip's.
uniform sampler2D anim_tex : filter_nearest, repeat_disable;
uniform sampler2D state_tex : filter_nearest, repeat_disable;
uniform float anim_fps = 24.0;
uniform float fade = 0.18;
global uniform float crowd_time;

mat4 bone_mat(int row, int b) {
	vec4 r0 = texelFetch(anim_tex, ivec2(b * 3, row), 0);
	vec4 r1 = texelFetch(anim_tex, ivec2(b * 3 + 1, row), 0);
	vec4 r2 = texelFetch(anim_tex, ivec2(b * 3 + 2, row), 0);
	return mat4(vec4(r0.x, r1.x, r2.x, 0.0), vec4(r0.y, r1.y, r2.y, 0.0), vec4(r0.z, r1.z, r2.z, 0.0), vec4(r0.w, r1.w, r2.w, 1.0));
}

mat4 clip_mat(float packed, float start, float rate, vec4 bones, vec4 weights) {
	float loop = mod(packed, 2.0);
	float rf = floor(packed / 2.0);
	float frames = mod(rf, 256.0);
	float row = floor(rf / 256.0);
	float f = max(0.0, (crowd_time - start) * anim_fps * rate);
	if (loop > 0.5) f = mod(f, frames - 1.0); else f = min(f, frames - 1.0);
	int f0 = int(f);
	int f1 = min(f0 + 1, int(frames) - 1);
	float a = f - float(f0);
	int r0 = int(row) + f0;
	int r1 = int(row) + f1;
	mat4 m = mat4(0.0);
#ifdef FAR
	// from afar the nearest frame will do, and no point hangs on more than two bones (Crowd.mesh sees to it)
	int near = a < 0.5 ? r0 : r1;
	m = bone_mat(near, int(bones.x + 0.5)) * weights.x;
	if (weights.y > 0.0) m += bone_mat(near, int(bones.y + 0.5)) * weights.y;
	return m;
#else
	for (int i = 0; i < 4; i++) {
		float w = weights[i];
		if (w > 0.0) {
			int b = int(bones[i] + 0.5);
			m += w * (bone_mat(r0, b) * (1.0 - a) + bone_mat(r1, b) * a);
		}
	}
	return m;
#endif
}

mat4 crowd_matrix(int id, vec4 bones, vec4 weights) {
	vec4 cd = texelFetch(state_tex, ivec2(id, 0), 0);
	vec4 rt = texelFetch(state_tex, ivec2(id, 1), 0);
	mat4 m = clip_mat(cd.x, cd.y, max(rt.x, 0.05), bones, weights);
	float k = clamp((crowd_time - cd.y) / fade, 0.0, 1.0);
	if (k < 1.0 && cd.z > 0.5) {
		mat4 p = clip_mat(cd.z, cd.w, max(rt.y, 0.05), bones, weights);
		m = p * (1.0 - k) + m * k;
	}
	return m;
}
