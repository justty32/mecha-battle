// 全場不透明物共用：機體、描邊、地面、建築。顏色在頂點色（sRGB）；COLOR.a＝自發光量；UV.x＝1＝描邊外殼的面。
// 太陽用引擎的（吃影子），陰影裡剩多少光由 shade_up／shade_down 給，環境光不用。
uniform vec3 shade_up = vec3(0.24, 0.25, 0.52);    // 朝天的面在陰影裡剩的光（線性），偏藍紫
uniform vec3 shade_down = vec3(0.27, 0.23, 0.22);  // 朝側、朝下的面收到地面彈回的光
uniform float outline_px = 2.0;                    // 描邊在螢幕上多寬
uniform float outline_max = 0.05;                  // 描邊最多幾格，拉遠才不會糊成一團
uniform float outline_back = 0.12;                 // 外殼往後退幾格：只剩整台的輪廓，內部接縫不描
uniform float fade = 1.0;
varying flat float hull;
varying flat vec3 shade;

void vertex() {
	hull = UV.x;
	shade = mix(shade_down, shade_up, normalize(mat3(MODEL_MATRIX) * NORMAL).y * 0.5 + 0.5);
	if (UV.x > 0.5) {
		if (IN_SHADOW_PASS) {
			VERTEX = vec3(0.0);                    // 描邊不投影
		} else {
			mat3 turn = transpose(mat3(MODELVIEW_MATRIX));   // 節點都不縮放，轉置就是反矩陣（逐點求反矩陣很貴）
			vec3 eye = -(turn * MODELVIEW_MATRIX[3].xyz);
			vec3 away = normalize(VERTEX - eye);
			float depth = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
			if (PROJECTION_MATRIX[3][3] > 0.5) {     // 正交鏡頭
				depth = 1.0;
				away = -turn[2];
			}
			float px = depth * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
			VERTEX += NORMAL * min(outline_px * px, outline_max) + away * outline_back;
		}
	}
}

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

void fragment() {
	vec3 c = to_linear(COLOR.rgb);
	float glow = hull > 0.5 ? 1.0 : COLOR.a;
	ALBEDO = c * (1.0 - glow);
	EMISSION = c * glow;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
#ifdef FADE
	ALPHA = fade;
#endif
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		vec3 l = shade + clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
		DIFFUSE_LIGHT += min(l * ALBEDO, vec3(0.98)) / max(ALBEDO, vec3(0.001));
	} else {                                       // 法術的點光：亮地上不加到全白，往光的顏色偏
		vec3 q = ATTENUATION * LIGHT_COLOR / PI * (dot(NORMAL, LIGHT) * 0.6 + 0.4);
		float k = max(q.r, max(q.g, q.b));
		DIFFUSE_LIGHT *= mix(vec3(1.0), q / max(k, 0.001), 0.55 * k / (k + 0.6));
		DIFFUSE_LIGHT += q * max(vec3(0.0), 1.0 - DIFFUSE_LIGHT * ALBEDO);
	}
}
