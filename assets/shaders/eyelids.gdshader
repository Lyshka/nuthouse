shader_type canvas_item;
// Эффект «взгляд глазами героя»: веки, размытие, двоение, виньетка.
// open_amount: 0 — глаза закрыты, 1 — открыты (углы ещё прикрыты), ~1.4 — полностью открыты.
// blur_amount: 0 — чёткая картинка, 1 — сильно размыто (только проснулся).

uniform float open_amount : hint_range(0.0, 1.5) = 0.0;
uniform float blur_amount : hint_range(0.0, 1.0) = 1.0;
uniform float lid_softness : hint_range(0.001, 0.3) = 0.09;
// Цвет век: свет сквозь закрытые веки — почти чёрный с красным оттенком.
uniform vec3 lid_color : source_color = vec3(0.05, 0.0, 0.0);

void fragment() {
	vec2 uv = UV;
	// Размытие: среднее 5x5 соседних точек (TEXTURE нельзя передать в функцию — считаем здесь).
	float radius = blur_amount * 0.012;
	vec3 sum = vec3(0.0);
	float total = 0.0;
	for (int x = -2; x <= 2; x++) {
		for (int y = -2; y <= 2; y++) {
			float w = 1.0 / (1.0 + float(x * x + y * y));
			sum += texture(TEXTURE, uv + vec2(float(x), float(y)) * radius).rgb * w;
			total += w;
		}
	}
	vec3 col = sum / total;
	// Двоение в глазах, пока картинка размыта.
	vec3 ghost = texture(TEXTURE, uv + vec2(blur_amount * 0.025, 0.0)).rgb;
	col = mix(col, ghost, 0.35 * blur_amount);

	// Веки: щель в форме глаза — посередине шире, к краям уже.
	float x = uv.x * 2.0 - 1.0;
	float curve = 1.0 - x * x * 0.55;
	float half_open = open_amount * 0.62 * curve;
	float lid = smoothstep(half_open, half_open + lid_softness, abs(uv.y - 0.5));
	if (open_amount <= 0.001) {
		lid = 1.0;
	}

	// Виньетка и общая темнота спросонья.
	float vignette = 1.0 - smoothstep(0.35, 0.95, length((uv - 0.5) * vec2(1.0, 0.9)));
	col *= mix(0.5, 1.0, vignette);
	col *= mix(0.55, 1.0, clamp(open_amount, 0.0, 1.0));

	COLOR = vec4(mix(col, lid_color, lid), 1.0);
}
