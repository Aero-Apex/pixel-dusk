// The whole upper sky as a small map, for water and wet ground to reflect. A quarter of
// it is drawn anew each frame; clouds drift slowly enough for that.
fn compute(input: ComputeInput) {
    if !input.in_bounds { return; }
    let cell = vec2<i32>(input.cell.xy);
    let old = textureLoad(dome_previous, cell, 0);
    let turn = (input.cell.x % 2u) + (input.cell.y % 2u) * 2u;
    // After a jump in time or place every texel is new.
    let place = 2.0 + frame.day_time + frame.camera_position.y / 600.0 + (frame.camera_position.x + frame.camera_position.z) / 6000.0;
    let steady = frame.delta_time > 0.0 && abs(old.a - 1.0 - fract(place)) < 0.004;
    if steady && turn != frame.frame_index % 4u { textureStore(dome, cell, old); return; }
    let uv = (vec2<f32>(cell) + 0.5) / DOME_SIZE;
    let d = dome_dir(uv);
    var c = sky_gradient(d) + halo(d) + aurora_ray(d, 0.5, 28);
    let cloud = cloud_ray(d, input.cell.xy, true);
    if cloud.a > 0.0 { c = cloud.rgb; }
    textureStore(dome, cell, vec4<f32>(c, 1.0 + fract(place)));
}
