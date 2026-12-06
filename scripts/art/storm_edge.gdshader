shader_type canvas_item;
// 똥폭풍 화면 가장자리 (2026-12-06 주인님 "1·2·3단계 이미지로"):
// level 1 = 옅은 갈색 얼룩·방울, 2 = 짙은 흐르는 똥물+파리, 3 = 두껍게 차오름.
// level 은 코드에서 부드럽게 올려요. 가운데는 비워 조작·적·HUD를 안 가려요.
uniform float level = 0.0;
uniform float aspect = 0.5625;   // 가로/세로

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return vnoise(p) * 0.6 + vnoise(p * 2.1) * 0.3 + vnoise(p * 4.3) * 0.1; }

vec4 storm(vec2 uv0, float tm) {
	vec4 COL = vec4(0.0);
	if (level <= 0.001) { return COL; }
	// 가로 폭을 1로 본 좌표 (세로는 1/aspect)
	vec2 uv = uv0;
	vec2 q = vec2(uv.x, uv.y / aspect);
	float h = 1.0 / aspect;
	float d = min(min(q.x, 1.0 - q.x), min(q.y, h - q.y));
	float l1 = clamp(level, 0.0, 1.0);
	float l2 = clamp(level - 1.0, 0.0, 1.0);
	float l3 = clamp(level - 2.0, 0.0, 1.0);
	float thick = 0.028 * l1 + 0.024 * l2 + 0.05 * l3;
	float breathe = 1.0 + 0.06 * sin(tm * 0.9);
	float n = fbm(q * 7.0 + vec2(0.0, tm * 0.05));
	float edge = thick * breathe * (0.55 + 0.9 * n);
	float m = 1.0 - smoothstep(edge * 0.55, edge, d);
	// 방울: 가장자리 근처 둥근 점들
	vec2 g = q * 11.0;
	vec2 gi = floor(g);
	float dots = 0.0;
	for (int ox = -1; ox <= 1; ox++) {
		for (int oy = -1; oy <= 1; oy++) {
			vec2 c = gi + vec2(float(ox), float(oy));
			vec2 pos = c + vec2(hash(c), hash(c + 7.7));
			float r = 0.14 + 0.2 * hash(c + 3.1);
			float dd = length(g - pos);
			dots = max(dots, 1.0 - smoothstep(r * 0.7, r, dd));
		}
	}
	float band = 1.0 - smoothstep(thick * 1.1, thick * 2.6 + 0.02, d);
	m = max(m, dots * band * l1 * 0.85);
	// 흐르는 똥물: 위 끝에서 아래로 길게 (2단계부터)
	float drip = 0.0;
	if (l2 > 0.0) {
		float cols = 14.0;
		float cx = floor(q.x * cols);
		float rnd = hash(vec2(cx, 1.3));
		float len = (0.03 + 0.12 * rnd) * (0.6 + 0.4 * sin(tm * 0.35 + rnd * 20.0));
		float fx = fract(q.x * cols) - 0.5;
		float wob = 0.12 * sin(q.y * 20.0 + rnd * 9.0);
		float wdt = 0.12 + 0.1 * rnd;
		float body = 1.0 - smoothstep(wdt * 0.8, wdt, abs(fx + wob));
		float yy = q.y - edge * 0.6;
		float tipc = length(vec2(fx / 0.9, (yy - len) / (cols * 0.1))) ;
		float tip = 1.0 - smoothstep(wdt * 0.9, wdt * 1.15, tipc * 0.9);
		drip = max(body * step(0.0, yy) * step(yy, len), tip) * step(0.3, rnd + 0.3) * l2;
		// 아래 끝에서는 차오르는 거품
		float cb = floor(q.x * 9.0 + 3.0);
		float rb = hash(vec2(cb, 5.5));
		float fb = fract(q.x * 9.0 + 3.0) - 0.5;
		float yb = (h - q.y);
		float hb = (0.02 + 0.03 * rb) * (0.7 + 0.3 * sin(tm * 0.5 + rb * 11.0));
		drip = max(drip, (1.0 - smoothstep(0.3, 0.45, length(vec2(fb, (yb - hb) * 8.0)))) * l2 * 0.9);
	}
	m = max(m, drip);
	float a = clamp(m, 0.0, 1.0);
	// 색: 1단계 옅은 갈색 → 2단계 짙은 갈색 → 3단계 거의 검은 갈색
	vec3 c1 = vec3(0.62, 0.42, 0.20);
	vec3 c2 = vec3(0.40, 0.23, 0.09);
	vec3 c3 = vec3(0.22, 0.12, 0.05);
	vec3 col = mix(mix(c1, c2, l2), c3, l3);
	// 반짝이는 윤기(가장자리 바로 안쪽 밝은 테)
	float rim = smoothstep(0.35, 0.0, abs(m - 0.5)) * 0.25;
	col += vec3(rim) * (0.6 + 0.4 * n);
	float alpha = a * (0.62 + 0.18 * l2 + 0.15 * l3);
	COL = vec4(col, alpha);
	// 파리 (2단계부터): 가장자리를 도는 작은 점 + 날개
	if (l2 > 0.0) {
		for (int i = 0; i < 5; i++) {
			float fi = float(i);
			float t = tm * (0.5 + 0.12 * fi) + fi * 1.9;
			vec2 p = vec2(0.5 + (0.46 - 0.06 * sin(t * 1.7 + fi)) * cos(t), h * 0.5 + (h * 0.5 - 0.06 - 0.03 * sin(t * 2.3)) * sin(t * 0.9 + fi));
			vec2 r = q - p;
			float body2 = 1.0 - smoothstep(0.008, 0.012, length(r));
			float flap = 0.6 + 0.4 * sin(tm * 40.0 + fi);
			float wing = 1.0 - smoothstep(0.010, 0.014, length(vec2(abs(r.x) - 0.011, r.y + 0.008) * vec2(1.0, 1.8) / flap));
			vec4 fly = vec4(0.08, 0.05, 0.04, body2 * l2);
			COL = mix(COL, fly, fly.a);
			COL.rgb = mix(COL.rgb, vec3(0.9, 0.92, 0.95), wing * 0.6 * l2);
			COL.a = max(COL.a, wing * 0.5 * l2);
		}
	}
	return COL;
}

void fragment() {
	COLOR = storm(UV, TIME);
}
