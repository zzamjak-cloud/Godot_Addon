shader_type canvas_item;
// 텍스처(또는 아틀라스 영역)를 회전·타일링·오프셋한 좌표로 반복 샘플링한다.
// 값은 노드별 instance uniform으로 받아 머티리얼 하나를 모두가 공유한다.

instance uniform vec4 flow_matrix = vec4(1.0, 0.0, 0.0, 1.0);
instance uniform vec4 flow_st = vec4(1.0, 1.0, 0.0, 0.0);
instance uniform vec4 gradient_a = vec4(1.0);
instance uniform vec4 gradient_b = vec4(1.0);
// xy = 방향, z = 무늬 밝기 차, w = 그라데이션 사용 여부
instance uniform vec4 gradient_param = vec4(0.0);
// xy = 물결 폭(UV), zw = 영역 안의 물결 수
instance uniform vec4 wave_param = vec4(0.0, 0.0, 1.0, 1.0);
// x = 물결 위상, y = 가운데를 비트는 각도, z = 영역의 가로/세로
instance uniform vec4 warp_param = vec4(0.0, 0.0, 1.0, 0.0);
// xy = 무늬 한 장 + 간격
instance uniform vec4 tile_param = vec4(1.0, 1.0, 0.0, 0.0);

// fragment의 COLOR에는 원래 UV로 읽은 텍스처가 이미 곱해져 있어 정점 색을 따로 넘긴다.
varying vec4 vertex_color;

void vertex() {
	vertex_color = COLOR;
}

void fragment() {
	// 좌우·상하 반전은 크기의 부호로만 표시되고 정점에서 처리되므로 절댓값을 쓴다.
	vec4 region = vec4(REGION_RECT.xy, abs(REGION_RECT.zw));
	vec2 p = (UV - region.xy) / region.zw - 0.5;
	float along = clamp(dot(p, gradient_param.xy) + 0.5, 0.0, 1.0);
	if (wave_param.x > 0.0) {
		p += wave_param.xy * sin(p.yx * wave_param.wz * TAU + warp_param.x);
	}
	if (warp_param.y != 0.0) {
		vec2 v = p * vec2(warp_param.z, 1.0);
		float angle = warp_param.y * (1.0 - smoothstep(0.0, 0.5 * max(warp_param.z, 1.0), length(v)));
		float s = sin(angle);
		float c = cos(angle);
		p = vec2(c * v.x + s * v.y, c * v.y - s * v.x) / vec2(warp_param.z, 1.0);
	}
	p = vec2(dot(flow_matrix.xy, p), dot(flow_matrix.zw, p)) + 0.5;
	vec2 pattern = p * flow_st.xy + flow_st.zw;

	vec2 tile = fract(pattern / tile_param.xy) * tile_param.xy;
	vec2 uv = region.xy + min(tile, vec2(1.0)) * region.zw;
	// 아틀라스 영역이면 선형 필터가 이웃 스프라이트를 섞지 않게 반 텍셀 안쪽으로 제한한다.
	vec2 half_texel = min(TEXTURE_PIXEL_SIZE, region.zw) * 0.5 * step(region.zw, vec2(0.9999));
	uv = clamp(uv, region.xy + half_texel, region.xy + region.zw - half_texel);

	// fract의 불연속이 밉맵 경계선을 만들지 않게 연속 좌표의 미분을 쓴다.
	vec2 continuous = pattern * region.zw;
	vec4 color = textureGrad(TEXTURE, uv, dFdx(continuous), dFdy(continuous));
	// 간격이 있는 축만 무늬 가장자리를 1픽셀 폭으로 부드럽게 자른다.
	vec2 edge = clamp((0.5 - abs(tile - 0.5)) / max(fwidth(pattern), vec2(0.00001)), 0.0, 1.0);
	edge = mix(vec2(1.0), edge, step(1.0001, tile_param.xy));
	color.a *= edge.x * edge.y;
	if (gradient_param.w > 0.5) {
		// 투명 배경 무늬와 불투명 흑백 무늬를 모두 받도록 알파와 밝기를 곱해 모양으로 쓴다.
		float mask = color.a * dot(color.rgb, vec3(0.299, 0.587, 0.114));
		color = mix(gradient_a, gradient_b, along);
		float shade = gradient_param.z * mask;
		color.rgb = mix(color.rgb, vec3(step(0.0, shade)), abs(shade));
	}
	COLOR = color * vertex_color;
}
