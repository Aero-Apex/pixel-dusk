// The clouds' light, in two tones, and the search along a ray.

override quality: u32 = 2u;              // Performance, Balanced, High, Ultra

const CLOUD_FAR: f32 = 3600.0;

fn cloud_light_side() -> vec3<f32> {
    let l = frame.light_direction;
    return normalize(vec3<f32>(l.x, max(l.y, 0.16), l.z));
}

// Colours of the lit and the shaded side.
fn cloud_lit(d: vec3<f32>) -> vec3<f32> {
    let t = tod();
    let gold = mix(rgb(246.0, 176.0, 166.0), rgb(252.0, 206.0, 134.0), 0.35 + 0.65 * pow(sun_side(d), 2.0));
    let late = smoothstep(0.02, -0.14, frame.sun_direction.y);
    let c = mix(rgb(244.0, 250.0, 248.0), rgb(255.0, 255.0, 255.0), cold()) * 1.04 * t.x + mix(gold, rgb(206.0, 118.0, 140.0), late) * t.y + rgb(60.0, 76.0, 124.0) * t.z;
    return mix(c, grey(c, 0.8) * 0.16 + sky_gradient(d) * 0.80, wet());
}
fn cloud_shade(d: vec3<f32>) -> vec3<f32> {
    let t = tod();
    let late = smoothstep(0.02, -0.14, frame.sun_direction.y);
    let day = mix(rgb(104.0, 196.0, 240.0), rgb(174.0, 220.0, 245.0), cold());
    let c = day * t.x + mix(rgb(172.0, 124.0, 190.0), rgb(84.0, 66.0, 132.0), late) * t.y + rgb(19.0, 22.0, 50.0) * t.z;
    return mix(c, grey(sky_gradient(d), 0.15) * 0.72, wet());
}

// The first cloud along `d` from the camera: rgb its colour, a its distance (0: none).
fn cloud_ray(d: vec3<f32>, cell: vec2<u32>, coarse: bool) -> vec4<f32> {
    if cloud_amount <= 0.0 || !overworld() { return vec4<f32>(0.0); }
    let eye = frame.camera_position;
    let lo = cloud_height - eye.y;
    let hi = lo + cloud_thickness;
    var t0 = 0.0;
    var t1 = CLOUD_FAR;
    if abs(d.y) > 1e-4 {
        let a = lo / d.y;
        let b = hi / d.y;
        t0 = max(min(a, b), 0.0);
        t1 = min(max(a, b), CLOUD_FAR);
    } else if lo > 0.0 || hi < 0.0 { return vec4<f32>(0.0); }
    if t1 <= t0 { return vec4<f32>(0.0); }
    let level = cloud_level();
    let base = select(select(select(40, 56, quality >= 1u), 84, quality >= 2u), 128, quality >= 3u) / select(1, 2, coarse);
    let most = base + i32(f32(base) * 0.6 * level);
    // Steps grow with distance: close clouds are cut finely, far ones roughly.
    let span = t1 - t0;
    // Neighbours start a little apart, or a cloud close by shows the steps as bands.
    var t = t0 + 0.5 + select(hash12(vec2<f32>(cell) + 7.0) * 3.0 * (1.0 - 0.85 * level), 0.0, coarse);
    var before = t;
    var hit = -1.0;
    let fit = span / f32(most);
    // From among the clouds every ray takes the same steps, or neighbouring rows find different clouds.
    let grow = 4.6 / f32(most);
    for (var i = 0; i < most; i++) {
        if t > t1 { break; }
        // Clouds open up round the camera, so flying through one is a haze and not a wall.
        let v = cloud_density(eye + d * t, true) - (1.0 - smoothstep(12.0, 90.0, t)) * 0.30;
        if v > 0.0 { hit = t; break; }
        before = t;
        // Empty air far from any cloud is crossed faster.
        t += mix(max(fit * 0.55, 2.0 + t * 0.012), 2.0 + t * grow, level) * (1.0 + sat(-v * 3.0) * mix(1.6, 0.8, level));
    }
    if hit < 0.0 { return vec4<f32>(0.0); }
    for (var i = 0; i < 5; i++) {
        let mid = (before + hit) * 0.5;
        if cloud_density(eye + d * mid, true) > 0.0 { hit = mid; } else { before = mid; }
    }
    // How much cloud lies between a point just inside and the light: thin edges glow.
    let l = cloud_light_side();
    let p = eye + d * (hit + 5.0);
    var deep = 0.0;
    var s = 5.0;
    var at = 0.0;
    for (var i = 0; i < 6; i++) {
        at += s;
        deep += max(cloud_density(p + l * at, false) + 0.03, 0.0) * s;
        s *= 1.45;
    }
    let through = exp(-deep * 0.50);
    // Which way the surface faces: gives the inside of the shade its folds.
    let here = cloud_density(p, true);
    let near = cloud_density(p + l * 9.0, true);
    let wide = cloud_density(p + l * 26.0, false);
    let facing = (here - near) * 5.0 + (here - wide) * 1.6;
    let speckle = select((hash12(vec2<f32>(cell)) - 0.5) * 0.09, 0.0, coarse);
    // By day most of a cloud lies in its own pale blue shade, with a white rim.
    let more = 0.17 * tod().x * (1.0 - wet());
    let lit = smoothstep(0.10 + more, 0.86 + more, through * 0.62 + sat(facing + 0.42) * 0.42 + speckle);
    var c = mix(cloud_shade(d), cloud_lit(d), lit);
    // The light shines through what is near it.
    let toward = pow(max(dot(d, frame.sun_direction), 0.0), 10.0) * (1.0 - wet());
    c += rgb(255.0, 226.0, 140.0) * toward * (0.25 + 0.75 * lit) * (0.45 * tod().y + 0.12 * tod().x);
    let away = 1.0 - exp(-pow(hit / 1900.0, 1.7));
    c = mix(c, haze_color(d), away);
    return vec4<f32>(c, hit);
}
