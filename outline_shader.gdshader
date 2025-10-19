shader_type spatial;
render_mode cull_front; // 裏面だけ描く（inverted hull）

// ===== マテリアルで調整可能なパラメータ =====
uniform vec4 albedo_color : source_color = vec4(0.9,0.6,0.3,1.0);
uniform float outline_width : hint_range(0.0, 0.5, 0.001) = 0.02;         // 押し出し量（m）
uniform float outline_opacity : hint_range(0.0, 1.0, 0.01) = 1.0;         // アウトラインの不透明度
uniform float outline_shadow_amount : hint_range(0.0, 1.0, 0.01) = 0.8;   // 0=ライト無視（常に albedo）, 1=完全にライト反映
uniform float spec_strength : hint_range(0.0, 1.0, 0.01) = 0.15;
uniform float spec_size : hint_range(0.05, 2.0, 0.01) = 0.6;

void vertex() {
    // モデルの法線方向に押し出す
    VERTEX += NORMAL * outline_width;
}

void fragment() {
    // ベース色（ここは light() 側でも使うが、fallbackとして fragment でも設定）
    ALBEDO = albedo_color.rgb;
    ALPHA  = albedo_color.a * outline_opacity;
}

// ライティングを自前で計算して、albedo とライトベースの色を mix する
void light() {
    vec3 N = normalize(NORMAL);   // 法線（モデル法線を使う）
    vec3 L = normalize(LIGHT);    // ライト方向（Godot 組み込み）
    vec3 V = normalize(VIEW);
    vec3 H = normalize(L + V);

    // 拡散係数
    float ndl = max(dot(N, L), 0.0);

    // スペキュラ（控えめ）
    float spec = pow(max(dot(N, H), 0.0), max(1e-3, 1.0 / max(0.001, spec_size)));
    spec *= spec_strength;

    float att = ATTENUATION; // 距離減衰（影の有無や距離を含む）
    vec3 lc = LIGHT_COLOR.rgb;

    // ライトに依存した色（ライト色・距離で減衰する）
    vec3 lit = albedo_color.rgb * ndl * lc * att;

    // outline_shadow_amount によって "モデル色" と "ライトで計算した色" を補間
    // 0 -> 常に albedo_color、1 -> 常に lit
    vec3 final_outline_col = mix(albedo_color.rgb, lit, outline_shadow_amount);

    // 出力（DIFFUSE_LIGHT / SPECULAR_LIGHT に加算）
    DIFFUSE_LIGHT  += final_outline_col * att;
    SPECULAR_LIGHT += lc * spec * att;
}
