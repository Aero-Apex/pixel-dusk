// What glows, at quarter size: lamps, and anything brighter than paper.
fn bright(uv: vec2<f32>) -> vec3<f32> {
    let c = min(textureSampleLevel(picture, linear_sampler, uv, 0.0).rgb, vec3<f32>(12.0));
    let peak = max(c.r, max(c.g, c.b));
    let s = surface_at(vec2<i32>(uv * frame.resolution));
    // A lamp behind the hand must not make the hand glow.
    let hand = textureLoad(hand_mask, vec2<i32>(uv * vec2<f32>(textureDimensions(hand_mask))), 0).r > 0.5;
    let lamp = select(0.0, s.data, s.present && !hand) * smoothstep(0.16, 0.5, peak);
    let over = max(peak - 0.96, 0.0) / max(peak, 0.001);
    return c * max(lamp, over);
}
fn post(input: PostInput) -> vec4<f32> {
    let e = 1.0 / frame.resolution;
    var c = bright(input.uv + e * vec2<f32>(-1.0, -1.0)) + bright(input.uv + e * vec2<f32>(1.0, -1.0));
    c += bright(input.uv + e * vec2<f32>(-1.0, 1.0)) + bright(input.uv + e * vec2<f32>(1.0, 1.0));
    return vec4<f32>(c * 0.25, 1.0);
}
