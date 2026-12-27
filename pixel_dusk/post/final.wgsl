// The finished picture: glow, sharpness, colour and the darker rim.
override glow: f32 = 1.0;
override saturation: f32 = 1.0;
override sharpness: f32 = 0.5;
override vignette: f32 = 0.5;

// Smooth enlarging, so a small glow shows no squares.
fn soft(t: texture_2d<f32>, uv: vec2<f32>) -> vec3<f32> {
    let e = 0.75 / vec2<f32>(textureDimensions(t));
    var c = textureSampleLevel(t, linear_sampler, uv + vec2<f32>(e.x, e.y), 0.0).rgb + textureSampleLevel(t, linear_sampler, uv + vec2<f32>(-e.x, e.y), 0.0).rgb;
    c += textureSampleLevel(t, linear_sampler, uv + vec2<f32>(e.x, -e.y), 0.0).rgb + textureSampleLevel(t, linear_sampler, uv - e, 0.0).rgb;
    return c * 0.25;
}

fn post(input: PostInput) -> vec4<f32> {
    let texel = vec2<i32>(input.uv * vec2<f32>(textureDimensions(picture)));
    let most = vec2<i32>(textureDimensions(picture)) - 1;
    var c = textureLoad(picture, texel, 0).rgb;
    if sharpness > 0.0 {
        let a = textureLoad(picture, clamp(texel + vec2<i32>(1, 0), vec2<i32>(0), most), 0).rgb;
        let b = textureLoad(picture, clamp(texel - vec2<i32>(1, 0), vec2<i32>(0), most), 0).rgb;
        let d = textureLoad(picture, clamp(texel + vec2<i32>(0, 1), vec2<i32>(0), most), 0).rgb;
        let e = textureLoad(picture, clamp(texel - vec2<i32>(0, 1), vec2<i32>(0), most), 0).rgb;
        let low = min(c, min(min(a, b), min(d, e)));
        let high = max(c, max(max(a, b), max(d, e)));
        c = clamp(c + (c - (a + b + d + e) * 0.25) * sharpness, low, high);
    }
    let g = soft(t_glow1, input.uv) * 0.045 + soft(glow2, input.uv) * 0.13 + soft(glow3, input.uv) * 0.21 + soft(glow4, input.uv) * 0.22;
    c += g * glow * mix(0.75, 1.5, sat(tod().z + 0.6 * tod().y + f32(!overworld())));
    c = max(mix(vec3<f32>(lum(c)), c, (1.05 + 0.07 * tod().y * f32(overworld())) * saturation), vec3<f32>(0.0));
    let q = (input.uv - 0.5) * vec2<f32>(1.15, 1.0);
    c *= 1.0 - vignette * 0.50 * smoothstep(0.32, 0.86, length(q));
    return vec4<f32>(c, 1.0);
}
