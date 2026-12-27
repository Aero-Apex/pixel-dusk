// The light on blocks, mobs, items and particles: one set of rules for all of them.

override shadows: bool = true;
override shadow_style: u32 = 0u;         // Soft, Pixelated
override sun_strength: f32 = 1.0;
override sky_strength: f32 = 1.0;
override cave_light: f32 = 1.0;
override block_strength: f32 = 1.0;
override block_warmth: f32 = 0.75;
override quality: u32 = 2u;

const DISK: array<vec2<f32>, 8> = array<vec2<f32>, 8>(
    vec2<f32>(-0.613, 0.617), vec2<f32>(0.170, -0.040), vec2<f32>(-0.299, -0.791), vec2<f32>(0.645, 0.493),
    vec2<f32>(-0.651, -0.072), vec2<f32>(0.421, -0.638), vec2<f32>(-0.034, 0.941), vec2<f32>(0.954, -0.215),
);

// Sun or moon light reaching the camera-relative `at` (rgb: stained glass and water tint it).
fn direct_light(at: vec3<f32>, n: vec3<f32>, sky: f32, screen: vec2<f32>) -> vec3<f32> {
    let open = smoothstep(0.55, 0.95, sky);
    if !shadows || frame.has_shadow == 0u { return vec3<f32>(open); }
    var place = at;
    if shadow_style == 1u {
        // Whole texels of the block's face are lit or not.
        let world = (at + frame.camera_fraction) * 16.0;
        let mid = (floor(world + n * 0.01) + 0.5) / 16.0 - frame.camera_fraction;
        place = mix(mid, at, abs(n));
    }
    let dist = length(at);
    let slope = 1.0 - abs(dot(n, frame.light_direction));
    let stretch = 1.0 + dist / max(frame.shadow_distance, 1.0) * 8.0;
    place += n * frame.shadow_center_texel * (0.9 + slope * 1.4) * stretch;
    let p = shadow_position(place);
    if any(p.xy < vec2<f32>(0.002)) || any(p.xy > vec2<f32>(0.998)) || p.z > 1.0 { return vec3<f32>(open); }
    var lit = 0.0;
    if shadow_style == 1u || quality == 0u {
        lit = textureSampleCompareLevel(shadow_map, shadow_sampler, p.xy, p.z);
        if shadow_style == 1u { lit = step(0.5, lit); }
    } else {
        let a = grain(floor(screen * frame.resolution)) * 2.0 * PI;
        let turn = mat2x2<f32>(cos(a), sin(a), -sin(a), cos(a));
        let radius = 2.1 / frame.shadow_resolution;
        var disk = DISK;
        let taps = select(select(4, 6, quality >= 2u), 8, quality >= 3u);
        for (var i = 0; i < taps; i++) {
            lit += textureSampleCompareLevel(shadow_map, shadow_sampler, p.xy + turn * disk[i] * radius, p.z);
        }
        lit /= f32(taps);
    }
    var color = vec3<f32>(lit);
    if lit > 0.0 {
        let through = textureSampleCompareLevel(shadow_map_translucent, shadow_sampler, p.xy, p.z);
        if through < 0.99 {
            let size = vec2<f32>(textureDimensions(shadow_color));
            let tc = textureLoad(shadow_color, vec2<i32>(clamp(p.xy * size, vec2<f32>(0.0), size - 1.0)), 0);
            let glass = mix(vec3<f32>(1.0), tc.rgb * 1.25, sat(tc.a * 1.5));
            let water = vec3<f32>(0.50, 0.80, 0.95);
            color *= mix(select(glass, water, tc.a >= 0.999), vec3<f32>(1.0), through);
        }
    }
    let edge = smoothstep(frame.shadow_distance * 0.78, frame.shadow_distance * 0.98, max(length(at.xz), abs(at.y)));
    return mix(color, vec3<f32>(open), edge) * smoothstep(0.04, 0.25, sky);
}

// The same in one look, for where a hard edge doesn't show.
fn sun_reach(at: vec3<f32>, sky: f32) -> f32 {
    let open = smoothstep(0.55, 0.95, sky);
    if !shadows || frame.has_shadow == 0u { return open; }
    let p = shadow_position(at + vec3<f32>(0.0, 0.06, 0.0));
    if any(p.xy < vec2<f32>(0.002)) || any(p.xy > vec2<f32>(0.998)) || p.z > 1.0 { return open; }
    return textureSampleCompareLevel(shadow_map, shadow_sampler, p.xy, p.z) * smoothstep(0.04, 0.25, sky);
}

// Light from torches, lanterns and lava: bright and yellow beside them, deep orange farther off.
fn block_glow(at: vec3<f32>, level: f32) -> vec3<f32> {
    if level <= 0.0 { return vec3<f32>(0.0); }
    let near = mix(vec3<f32>(1.0, 0.80, 0.60), vec3<f32>(1.0, 0.50, 0.20), block_warmth);
    let far = mix(vec3<f32>(1.0, 0.66, 0.40), vec3<f32>(1.0, 0.26, 0.06), block_warmth);
    var c = mix(far, near, smoothstep(0.35, 0.95, level));
    let own = block_light_color(at);
    let sum = max(own.r, max(own.g, own.b));
    if sum > 0.0 { c = mix(c, own.rgb / sum, sat(own.a * 1.4) * 0.85); }
    let strength = pow(level, 4.4) * 1.60 + pow(level, 2.0) * 0.24;
    // By day the eye takes less notice of it.
    let day = tod().x * smoothstep(0.3, 1.0, frame.eye_light_smooth.y) * (1.0 - 0.5 * wet());
    return c * strength * block_strength * mix(1.0, 0.55, day);
}

// Sky and cave light on a surface facing `n`; `ao` is the corner shading.
fn soft_light(n: vec3<f32>, sky: f32, ao: f32) -> vec3<f32> {
    let amount = sky * sky * (3.0 - 2.0 * sky) * mix(1.0, 0.75 + 0.25 * sky, 1.0);
    // Brighter above; a little light comes back up from the ground.
    let side = 0.66 + 0.34 * n.y + 0.06 * abs(n.x);
    let t = tod();
    let bounce = sun_color() * max(-n.y * 0.5 + 0.5, 0.0) * 0.075 * (t.x + t.y);
    var c = (ambient_color() * side + bounce) * sky_strength * amount;
    if !overworld() { c = ambient_color() * (0.75 + 0.25 * n.y) * sky_strength; }
    let bright = 0.5 + frame.brightness;
    c += vec3<f32>(0.0068, 0.0076, 0.0118) * cave_light * bright * (0.8 + 0.2 * n.y);
    c += vec3<f32>(0.42, 0.46, 0.52) * frame.night_vision;
    return c * mix(1.0, ao, 0.92) * (1.0 - 0.92 * frame.darkness);
}

// Rolls bright surfaces off below white, so sunlit snow and sand keep their shape.
fn paper(c: vec3<f32>) -> vec3<f32> {
    let peak = max(c.r, max(c.g, c.b));
    if peak <= 0.42 { return c; }
    let x = peak - 0.42;
    return c * ((0.42 + 0.50 * x / (x + 0.50)) / peak);
}

// A lamp's bright texels shine, its frame doesn't.
fn shine(base: vec3<f32>, emission: f32) -> vec3<f32> {
    if emission <= 0.0 { return vec3<f32>(0.0); }
    let top = max(base.r, max(base.g, base.b));
    let mask = smoothstep(0.10, 0.52, top);
    let hdr = mix(1.0, min(frame.headroom, 3.0), 0.5);
    // Deeper in colour than the texture, as a lit pane is.
    let deep = max(mix(vec3<f32>(lum(base)), base, 1.22), vec3<f32>(0.0));
    return deep * vec3<f32>(1.0, 0.92, 0.74) * mask * smoothstep(0.1, 0.8, emission) * 0.66 * hdr;
}
