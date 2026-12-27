// One texel of facts for the whole frame: x how cold the biome is, eased over a few seconds;
// y how far inside a cloud the camera is.
fn compute(input: ComputeInput) {
    if any(input.cell != vec3<u32>(0u)) { return; }
    let now = 1.0 - smoothstep(0.0, 0.35, frame.temperature);
    let old = textureLoad(mood_previous, vec2<i32>(0, 0), 0);
    let k = select(1.0 - exp(-frame.delta_time * 0.7), 1.0, old.a < 0.5);
    var inside = 0.0;
    if overworld() && cloud_amount > 0.0 { inside = smoothstep(-0.02, 0.10, cloud_density(frame.camera_position, false)); }
    textureStore(mood, vec2<i32>(0, 0), vec4<f32>(mix(old.x, now, k), inside, 0.0, 1.0));
}
