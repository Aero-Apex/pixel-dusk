// The glow, softened and made smaller: step 2.
fn post(input: PostInput) -> vec4<f32> {
    let e = 1.0 / vec2<f32>(textureDimensions(t_glow1));
    var c = textureSampleLevel(t_glow1, linear_sampler, input.uv, 0.0).rgb * 0.16;
    for (var i = 0; i < 6; i++) {
        let a = f32(i) * PI / 3.0;
        c += textureSampleLevel(t_glow1, linear_sampler, input.uv + vec2<f32>(cos(a), sin(a)) * e * 1.6, 0.0).rgb * 0.085;
        c += textureSampleLevel(t_glow1, linear_sampler, input.uv + vec2<f32>(sin(a), cos(a)) * e * 3.1, 0.0).rgb * 0.055;
    }
    return vec4<f32>(c, 1.0);
}
