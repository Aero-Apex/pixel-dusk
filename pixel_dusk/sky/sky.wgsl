// The sky as the camera sees it: gradient, stars, aurora, moon, sun, then the clouds.

// A pixel-drawn moon with its phase.
fn moon_disc(d: vec3<f32>) -> vec4<f32> {
    let m = frame.moon_direction;
    if dot(d, m) < 0.97 { return vec4<f32>(0.0); }
    let a = SUN_TILT * PI / 180.0;
    let axis = vec3<f32>(0.0, sin(a), cos(a));
    let u = normalize(axis - m * dot(axis, m));
    let v = cross(m, u);
    let p = floor(vec2<f32>(dot(d, u), dot(d, v)) / 0.060 * 9.0) + 0.5;
    let r = length(p) / 9.0;
    if r > 0.94 { return vec4<f32>(0.0); }
    let q = p / 9.0;
    // Lit where the turned sun would light a ball.
    let phase = f32(frame.moon_phase) / 8.0 * 2.0 * PI;
    let bulge = sqrt(max(1.0 - dot(q, q), 0.0));
    let light = smoothstep(-0.08, 0.10, q.y * sin(phase) + bulge * cos(phase));
    let crater = step(0.68, hash12(floor(p * 0.5) + 9.0)) * 0.24;
    let c = mix(rgb(24.0, 40.0, 112.0), rgb(226.0, 234.0, 255.0) * (1.25 - crater), light);
    return vec4<f32>(c, 1.0);
}

fn sun_disc(d: vec3<f32>) -> vec3<f32> {
    let s = frame.sun_direction;
    if dot(d, s) < 0.98 { return vec3<f32>(0.0); }
    let a = SUN_TILT * PI / 180.0;
    let axis = vec3<f32>(0.0, sin(a), cos(a));
    let u = normalize(axis - s * dot(axis, s));
    let v = cross(s, u);
    let p = abs(floor(vec2<f32>(dot(d, u), dot(d, v)) / 0.070 * 8.0) + 0.5) / 8.0;
    // A square with its corners cut, as pixel art draws a round sun.
    let inside = step(max(p.x, p.y), 0.82) * step(p.x + p.y, 1.30);
    return mix(rgb(255.0, 238.0, 150.0) * 5.0, vec3<f32>(7.0, 6.6, 5.6), tod().x) * inside;
}

fn sky(input: SkyInput) -> vec4<f32> {
    let d = input.direction;
    if the_end() { return vec4<f32>(end_sky(d), 1.0); }
    if !overworld() || frame.eye_in == 2u || frame.eye_in == 3u { return input.color; }
    if frame.eye_in == 1u { return vec4<f32>(water_deep() * water_light(), 1.0); }
    let clear = 1.0 - wet();
    let t = tod();
    let s = screen_of(d);
    // Where a cloud covers the sky nothing else needs drawing.
    if s.z > 0.0 {
        let grid = cloud_grid();
        let cell = clamp(vec2<i32>(s.xy * grid), vec2<i32>(0), vec2<i32>(grid) - 1);
        let cloud = textureLoad(clouds, cell, 0);
        if cloud.a > 0.0 { return vec4<f32>(cloud.rgb, 1.0); }
    }
    var c = sky_gradient(d);
    if t.z > 0.0 || t.y > 0.4 {
        let dark = sat(t.z + t.y * 0.35 * smoothstep(0.25, 0.7, d.y));
        c += star_field(d) * stars * dark * clear * smoothstep(0.0, 0.16, d.y);
    }
    if t.z > 0.0 { c += textureSampleLevel(aurora_view, noise_sampler, clamp(s.xy, vec2<f32>(0.002), vec2<f32>(0.998)), 0.0).rgb; }
    c += halo(d);
    if frame.moon_direction.y > -0.08 {
        let m = moon_disc(d);
        c = mix(c, m.rgb, m.a * clear * sat(t.z + 0.35 * t.y));
    }
    if frame.sun_direction.y > -0.10 { c += sun_disc(d) * clear; }
    return vec4<f32>(max(c, vec3<f32>(0.0)), 1.0);
}
