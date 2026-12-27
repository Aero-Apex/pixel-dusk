// Sunbeams at half size: the lit air between the eye and each point, from the shadow map.
override beams: f32 = 1.0;
override quality: u32 = 2u;

fn post(input: PostInput) -> vec4<f32> {
    if beams <= 0.0 || frame.has_shadow == 0u || !overworld() || frame.eye_in > 1u { return vec4<f32>(0.0); }
    let d = depth_at(input.uv);
    let dir = horizon_view_direction(input.uv);
    let reach = min(frame.shadow_distance * 0.95, 120.0);
    var len = reach;
    if d > 0.0 { len = min(length(view_position(input.uv, d)), reach); }
    let steps = select(select(select(5, 8, quality >= 1u), 14, quality >= 2u), 22, quality >= 3u);
    let start = grain(input.pixel);
    var lit = 0.0;
    for (var i = 0; i < steps; i++) {
        let k = (f32(i) + start) / f32(steps);
        let q = dir * len * k;
        let s = shadow_position(q);
        var open = 1.0;
        if all(s.xy > vec2<f32>(0.0)) && all(s.xy < vec2<f32>(1.0)) { open = textureSampleCompareLevel(shadow_map, shadow_sampler, s.xy, s.z); }
        // Thicker near the water and the valley floors.
        lit += open * exp(-max(frame.camera_position.y + q.y - 62.0, 0.0) / 60.0);
    }
    lit = lit / f32(steps) * len / 120.0;
    let mu = dot(dir, frame.light_direction);
    let g = 0.76;
    let phase = (1.0 - g * g) / pow(1.0 + g * g - 2.0 * g * mu, 1.5) * 0.060 + 0.022;
    let t = tod();
    let air = 0.34 * t.x + 1.0 * t.y + 0.55 * t.z;
    let under = select(1.0, 3.2, frame.eye_in == 1u);
    return vec4<f32>(sun_color() * lit * phase * air * under * beams * mix(0.4, 1.0, frame.eye_light_smooth.y), 1.0);
}
