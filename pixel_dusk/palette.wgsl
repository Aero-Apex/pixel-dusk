// The sky's colours, and what far things fade into. For stages that read `mood`.

// Cold biomes have a paler sky; `mood` eases from one biome to the next.
fn cold() -> f32 { return textureLoad(mood, vec2<i32>(0, 0), 0).x; }

// ---------------------------------------------------------------- the sky's gradient

// Colours measured by height (0 the horizon, 1 straight up) and blended smoothly.
fn ramp(y: f32, c0: vec3<f32>, c1: vec3<f32>, c2: vec3<f32>, c3: vec3<f32>, c4: vec3<f32>, h: vec3<f32>) -> vec3<f32> {
    var c = mix(c0, c1, smoothstep(0.0, h.x, y));
    c = mix(c, c2, smoothstep(h.x, h.y, y));
    c = mix(c, c3, smoothstep(h.y, h.z, y));
    return mix(c, c4, smoothstep(h.z, 1.0, y));
}

fn sun_side(d: vec3<f32>) -> f32 {
    let a = normalize(d.xz + vec2<f32>(1e-4, 0.0));
    let b = normalize(frame.sun_direction.xz + vec2<f32>(1e-4, 0.0));
    return 0.5 + 0.5 * dot(a, b);
}

// Below the horizon the colour deepens a little.
fn under(d: vec3<f32>) -> vec3<f32> { return mix(vec3<f32>(1.0), mix(vec3<f32>(0.46, 0.66, 0.84), vec3<f32>(0.60, 0.46, 0.66), tod().y), smoothstep(-0.02, -0.55, d.y)); }

// The clear or rainy sky along `d`, without sun, stars, aurora or clouds: also what
// the distance fades into.
fn sky_gradient(d: vec3<f32>) -> vec3<f32> {
    let y = sat(d.y);
    let t = tod();
    var c = vec3<f32>(0.0);
    if t.x > 0.0 {
        let warm = ramp(y, rgb(134.0, 234.0, 250.0), rgb(92.0, 217.0, 254.0), rgb(60.0, 190.0, 252.0), rgb(38.0, 140.0, 225.0), rgb(14.0, 82.0, 176.0), vec3<f32>(0.08, 0.28, 0.54));
        let pale = ramp(y, rgb(190.0, 236.0, 253.0), rgb(172.0, 229.0, 253.0), rgb(143.0, 203.0, 249.0), rgb(106.0, 170.0, 241.0), rgb(62.0, 126.0, 214.0), vec3<f32>(0.10, 0.32, 0.60));
        c += mix(warm, pale, cold()) * t.x;
    }
    if t.y > 0.0 {
        let away = ramp(y, rgb(244.0, 184.0, 166.0), rgb(245.0, 173.0, 170.0), rgb(196.0, 140.0, 200.0), rgb(116.0, 102.0, 196.0), rgb(48.0, 66.0, 166.0), vec3<f32>(0.13, 0.28, 0.46));
        let near = ramp(y, rgb(255.0, 224.0, 132.0), rgb(253.0, 208.0, 140.0), rgb(238.0, 160.0, 194.0), rgb(200.0, 142.0, 204.0), rgb(92.0, 84.0, 184.0), vec3<f32>(0.16, 0.32, 0.53));
        // After sunset the gold sinks and the violet comes down.
        let dusk = smoothstep(0.02, -0.16, frame.sun_direction.y);
        let gold = mix(away, near, pow(sun_side(d), 9.0));
        let late = ramp(y, rgb(226.0, 142.0, 150.0), rgb(168.0, 110.0, 172.0), rgb(92.0, 84.0, 172.0), rgb(44.0, 58.0, 150.0), rgb(20.0, 36.0, 116.0), vec3<f32>(0.10, 0.26, 0.50));
        c += mix(gold, mix(late, gold, 0.25 * sun_side(d)), dusk) * t.y;
    }
    if t.z > 0.0 {
        c += ramp(y, rgb(20.0, 30.0, 122.0), rgb(18.0, 30.0, 140.0), rgb(12.0, 32.0, 140.0), rgb(8.0, 31.0, 124.0), rgb(5.0, 22.0, 96.0), vec3<f32>(0.10, 0.34, 0.62)) * t.z;
    }
    let w = wet();
    if w > 0.0 {
        let day = ramp(y, rgb(160.0, 190.0, 214.0), rgb(152.0, 184.0, 210.0), rgb(138.0, 168.0, 198.0), rgb(118.0, 146.0, 176.0), rgb(98.0, 124.0, 154.0), vec3<f32>(0.10, 0.34, 0.62));
        let dusk = ramp(y, rgb(140.0, 176.0, 206.0), rgb(136.0, 170.0, 204.0), rgb(128.0, 158.0, 194.0), rgb(110.0, 136.0, 166.0), rgb(88.0, 108.0, 138.0), vec3<f32>(0.10, 0.34, 0.62));
        let night = ramp(y, rgb(38.0, 58.0, 108.0), rgb(36.0, 56.0, 106.0), rgb(30.0, 48.0, 96.0), rgb(24.0, 40.0, 82.0), rgb(18.0, 30.0, 66.0), vec3<f32>(0.10, 0.34, 0.62));
        c = mix(c, (day * t.x + dusk * t.y + night * t.z) * (1.0 - 0.45 * frame.thunder), w);
    }
    return c * under(d);
}

// The soft light round the sun and the moon, without their discs.
fn halo(d: vec3<f32>) -> vec3<f32> {
    let t = tod();
    let s = max(dot(d, frame.sun_direction), 0.0);
    let m = max(dot(d, frame.moon_direction), 0.0);
    let up = smoothstep(-0.16, 0.02, frame.sun_direction.y);
    var c = ((rgb(255.0, 186.0, 112.0) * pow(s, 24.0) * 0.26 + rgb(255.0, 226.0, 130.0) * pow(s, 180.0) * 1.1) * t.y + vec3<f32>(1.0, 0.95, 0.8) * (pow(s, 32.0) * 0.10 + pow(s, 400.0) * 0.8) * t.x) * up;
    c += rgb(90.0, 130.0, 230.0) * (pow(m, 40.0) * 0.10 + pow(m, 400.0) * 0.25) * t.z;
    return c * (1.0 - 0.92 * wet());
}
