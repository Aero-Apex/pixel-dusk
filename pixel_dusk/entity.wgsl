// Mobs, items, the hand and particles, in the same light as the blocks round them.
fn entity(input: EntityInput) -> Surface {
    var base = input.albedo.rgb * input.tint.rgb;
    base = mix(base, input.overlay.rgb, input.overlay.a);
    let particle = input.kind == 4u;
    let hand = input.kind == 3u;
    var n = input.normal;
    if particle { n = vec3<f32>(0.0, 1.0, 0.0); }
    let sky = input.light.y;
    var face = max(dot(n, frame.light_direction), 0.0);
    face = mix(face, sqrt(face), 0.35);
    if particle { face = 0.7; }
    var at = input.position;
    if hand { at = vec3<f32>(0.0); }
    let sun = direct_light(at, n, sky, input.screen);
    var light = sun_color() * sun * face * sun_strength + soft_light(n, sky, mix(1.0, input.shade, 0.35));
    light += block_glow(at, input.light.x) + input.colored_light * 1.4;
    var c = paper(base * light);
    // Eyes, glowing layers and lit particles keep their full colour in the dark.
    if input.full_light && !hand {
        let own = 1.0 - sat(lum(sun) * 1.2 + tod().x * sky * 0.8);
        c = max(c, base * 1.05 * max(own, f32(particle)));
    }
    if input.kind < 2u && !input.translucent { set_surface(input.normal, 0.0, 0.0); }
    if !hand { c = hazed(c, input.position); }
    return Surface(vec4<f32>(max(c, vec3<f32>(0.0)), input.albedo.a * input.tint.a));
}
