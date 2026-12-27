// Rain and snow, lit by the sky above and the lamps beside them.
fn weather(input: WeatherInput) -> vec4<f32> {
    let sky = input.light.y;
    let lamp = vec3<f32>(1.0, 0.52, 0.22) * pow(input.light.x, 3.0) * 1.1;
    let light = (ambient_color() * 1.5 + sun_color() * 0.5) * sky + lamp + 0.02;
    // Flakes and drops right before the eye fade out.
    let near = smoothstep(0.6, 4.5, length(input.position));
    let far = 1.0 - smoothstep(16.0, 44.0, length(input.position)) * 0.6;
    if input.snow {
        return vec4<f32>(min(light * 1.35, vec3<f32>(1.0)), input.color.a * 0.90 * near * far);
    }
    return vec4<f32>(vec3<f32>(0.72, 0.86, 1.0) * light, input.color.a * 0.42 * near * far);
}
