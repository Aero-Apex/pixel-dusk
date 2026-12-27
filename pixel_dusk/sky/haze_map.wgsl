// The colour far things fade into, for every direction, once a frame: the blocks, the water
// and the clouds then look it up instead of working it out at every point.

// What far things fade into along `d`.
fn haze_direct(d: vec3<f32>) -> vec3<f32> {
    if nether() { return mix(frame.fog_color * 1.25, vec3<f32>(lum(frame.fog_color)) * 1.4, 0.18) + rgb(26.0, 10.0, 8.0); }
    if the_end() { return rgb(58.0, 40.0, 92.0); }
    let e = normalize(vec3<f32>(d.x, max(d.y, 0.012), d.z));
    return (sky_gradient(e) + halo(e) * 0.3) * under(d);
}

fn compute(input: ComputeInput) {
    if !input.in_bounds { return; }
    let d = dome_dir((vec2<f32>(input.cell.xy) + 0.5) / 128.0);
    textureStore(haze_map, vec2<i32>(input.cell.xy), vec4<f32>(haze_direct(d), 1.0));
}
