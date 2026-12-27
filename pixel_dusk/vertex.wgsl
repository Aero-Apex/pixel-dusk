// Leaves rustle, plants bend in gusts that travel over the meadow, water rolls gently.
// The shadow map moves with them. This is part of the material stage's module.

override waving: bool = true;

fn gust(world: vec3<f32>) -> f32 {
    let t = frame.time;
    return (0.55 + 0.45 * sin(dot(world.xz, vec2<f32>(0.11, 0.07)) - t * 0.9) * sin(dot(world.xz, vec2<f32>(-0.05, 0.13)) + t * 0.37)) * (1.0 + 1.3 * wet());
}

fn vertex(input: VertexInput) -> vec3<f32> {
    var p = input.position;
    if !waving { return p; }
    let world = p + frame.camera_position;
    let open = smoothstep(0.3, 0.9, input.light.y);
    let t = frame.time;
    if input.material == 1u {
        let a = dot(world, vec3<f32>(0.9, 1.3, 0.7));
        p += vec3<f32>(sin(t * 1.5 + a), 0.6 * sin(t * 1.1 + a * 1.7), cos(t * 1.3 + a * 1.2)) * 0.022 * open * gust(world);
    } else if input.material == 2u {
        // The sprite's top has the smaller v: tops move, roots stay.
        let top = 1.0 - fract(input.uv.y);
        let a = dot(world.xz, vec2<f32>(0.8, 0.6));
        let lean = vec2<f32>(0.75 + 0.5 * sin(t * 2.1 + a), 0.3 + 0.5 * cos(t * 1.7 + a * 1.3));
        p += vec3<f32>(lean.x, 0.0, lean.y) * 0.085 * top * open * gust(world);
    } else if input.fluid == 1u && input.face == 1u {
        let a = dot(world.xz, vec2<f32>(0.55, 0.35));
        p.y += (sin(a + t * 1.1) * 0.6 + sin(dot(world.xz, vec2<f32>(-0.4, 0.8)) + t * 0.8) * 0.4 - 1.0) * 0.022 * open;
    }
    return p;
}
