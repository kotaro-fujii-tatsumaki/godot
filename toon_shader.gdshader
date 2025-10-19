shader_type spatial;

uniform vec4  albedo_color : source_color = vec4(0.95, 0.95, 0.95, 1.0);
uniform int   shade_steps  : hint_range(2, 8, 1) = 4;
uniform float light_softness : hint_range(0.0, 1.0, 0.01) = 0.15;
uniform float rim_strength : hint_range(0.0, 1.0, 0.01) = 0.35;
uniform float rim_width    : hint_range(0.05, 1.0, 0.01) = 0.45;
uniform float spec_strength : hint_range(0.0, 1.0, 0.01) = 0.25;
uniform float spec_sharpness: hint_range(1.0, 128.0, 1.0) = 64.0;
uniform float shadow_depth  : hint_range(0.0, 2.0, 0.01) = 0.65;
uniform bool  use_shadow = true;

// ★ 追加パラメータ
uniform float ambient_floor : hint_range(0.0, 1.0, 0.01) = 0.12;  // 暗部の下限（0=無し）
uniform float shadow_floor  : hint_range(0.0, 1.0, 0.01) = 0.15;  // 影の最小透過
uniform float wrap          : hint_range(0.0, 1.0, 0.01) = 0.3;   // 包み込み拡散の量
uniform vec3  ambient_tint  : source_color = vec3(0.9, 0.95, 1.0); // 暗部の色味(ほんのり空色など)

void fragment() {
    ALBEDO = albedo_color.rgb;
    //ALPHA  = albedo_color.a;
}

void light() {
    vec3 N = normalize(NORMAL);
    vec3 L = normalize(LIGHT);
    vec3 V = normalize(VIEW);
    vec3 H = normalize(L + V);

    // --- 包み込み拡散（Half-Lambert / Wrapped Diffuse）---
    // 0..1に再マップして背面にも少しだけ光を回す
    float ndotl = dot(N, L);
    float wrapped = clamp((ndotl + wrap) / (1.0 + wrap), 0.0, 1.0);

    // --- 影 ---
    float shadow = 1.0;
    if (use_shadow) {
        // Godot 4.x の影減衰
        // shadow = max(SHADOW_ATTENUATION, shadow_floor);
    }

    float lit = wrapped * shadow;

    // --- トゥーン段階化 + なめらかさ ---
    float toon = floor(lit * float(shade_steps)) / float(shade_steps);
    toon = mix(toon, lit, light_softness);

    // ★ 暗部下限（ambient_floor）を適用
    toon = max(toon, ambient_floor);

    // --- スペキュラ ---
    float spec = pow(max(dot(N, H), 0.0), spec_sharpness) * spec_strength;

    // --- リムライト ---
    float rim  = pow(1.0 - max(dot(V, N), 0.0), 1.0 / rim_width) * rim_strength;

    // --- ベース色：暗部の色味を少し混ぜる（ambient_tint）
    vec3 base = albedo_color.rgb * toon;
    // 暗いほど ambient_tint が強く混ざる
    base = mix(ambient_tint * ambient_floor, base, toon);

    // 影側の沈みを微調整（既存パラメータ）
    base = mix(base * shadow_depth, base, toon);

    vec3 color = (base + spec + rim) * LIGHT_COLOR * ATTENUATION;
    DIFFUSE_LIGHT += color;
}
