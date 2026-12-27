// Runs before the world is drawn: one ray a cloud pixel. The sky stage enlarges the
// picture without smoothing, and a later pass lays the parts in front of mountains.
fn compute(input: ComputeInput) {
    let grid = cloud_grid();
    let cell = input.cell.xy;
    if !input.in_bounds || f32(cell.x) >= grid.x || f32(cell.y) >= grid.y { return; }
    let d = ray_through((vec2<f32>(cell) + 0.5) / grid);
    textureStore(clouds, vec2<i32>(cell), cloud_ray(d, cell, false));
}
