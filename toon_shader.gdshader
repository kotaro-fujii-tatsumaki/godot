shader_type spatial;
render_mode cull_back;

uniform vec4  albedo_color : source_color = vec4(0.95, 0.95, 0.95, 1.0);
uniform int   shade_steps  : hint_range(2, 8, 1) = 4;
uniform float light_softness : hint_range(0.0, 1.0, 0.01) = 0.15;
uniform float rim_strength : hint_range(0.0, 1.0, 0.01) = 0.35;
uniform float rim_width    : hint_range(0.05, 1.0, 0.01) = 0.45;
uniform float spec_strength : hint_range(0.0, 3.0, 0.01) = 0.8;
uniform float spec_sharpness: hint_range(1.0, 256.0, 1.0) = 64.0;
uniform vec3  spec_color   : source_color = vec3(1.0, 0.9, 0.7); // ★ 指定色ハイライト
uniform float shadow_depth  : hint_range(0.0, 2.0, 0.01) = 0.65;
uniform bool  use_shadow = true;

uniform float ambient_floor : hint_range(0.0, 1.0, 0.01) = 0.12;
uniform float shadow_floor  : hint_range(0.0, 1.0, 0.01) = 0.15;
uniform float wrap          : hint_range(0.0, 1.0, 0.01) = 0.3;
uniform vec3  ambient_tint  : source_color = vec3(0.9, 0.95, 1.0);

void fragment() {
    ALBEDO = albedo_color.rgb;
}

void light() {
    vec3 N = normalize(NORMAL);
    vec3 L = normalize(LIGHT);
    vec3 V = normalize(VIEW);
    vec3 H = normalize(L + V);

    // 包み込み拡散
    float ndotl = dot(N, L);
    float wrapped = clamp((ndotl + wrap) / (1.0 + wrap), 0.0, 1.0);

    // 影
    float shadow = 1.0;
    if (use_shadow) {
        //shadow = max(SHADOW_ATTENUATION, shadow_floor);
    }
    float lit = wrapped * shadow;

    // トゥーン段階化
    float toon = floor(lit * float(shade_steps)) / float(shade_steps);
    toon = mix(toon, lit, light_softness);
    toon = max(toon, ambient_floor);

    // --------------------------
    //   スペキュラ：置き換え式
    // --------------------------
    float NdotH = max(dot(N, H), 0.0);
    float spec_mask = pow(NdotH, spec_sharpness) * spec_strength;
    spec_mask *= smoothstep(0.3, 1.0, dot(V, H));
    spec_mask *= shadow; // 影の中では弱く

    // spec_maskを明確にトゥーン化（輪郭をくっきり）
    spec_mask = step(0.5, spec_mask); // 0.5以上なら完全にspec領域

    // --------------------------
    //   リムライト
    // --------------------------
    float rim = pow(1.0 - max(dot(V, N), 0.0), 1.0 / rim_width) * rim_strength;

    // ベースカラー
    vec3 base = albedo_color.rgb * toon;
    base = mix(ambient_tint * ambient_floor, base, toon);
    base = mix(base * shadow_depth, base, toon);

    // --------------------------
    //   合成：spec領域は色を置き換え
    // --------------------------
    vec3 final_color = mix(base, spec_color, spec_mask); // ★ ←置き換え！
    //final_color += rim;

    final_color *= LIGHT_COLOR * 0.8 * ATTENUATION;
    DIFFUSE_LIGHT += final_color;
}
