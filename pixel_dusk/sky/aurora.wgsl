// The aurora at a small size: it is soft, so the sky stretches it smoothly.
fn compute(input: ComputeInput) {
    if !input.in_bounds { return; }
    let d = ray_through((vec2<f32>(input.cell.xy) + 0.5) / vec2<f32>(input.size.xy));
    textureStore(aurora_view, vec2<i32>(input.cell.xy), vec4<f32>(aurora_ray(d, hash12(vec2<f32>(input.cell.xy)), 64), 1.0));
}
