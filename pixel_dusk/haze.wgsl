// Haze, and the water's own murk. For stages that read `haze_map`.

// What far things fade into along `d`.
fn haze_color(d: vec3<f32>) -> vec3<f32> { return textureSampleLevel(haze_map, noise_sampler, dome_uv(d), 0.0).rgb; }

// ---------------------------------------------------------------- haze

override haze: f32 = 1.0;

// How much of what lies at the camera-relative `p` the air has swallowed, 0..1.
fn haze_amount(p: vec3<f32>) -> f32 {
    let dist = length(p);
    if frame.eye_in == 2u || frame.eye_in == 3u || nether() || the_end() { return vanilla_fog(p); }
    let t = tod();
    let w = wet();
    // The distance at which the haze is about two thirds full.
    var reach = mix(560.0 * t.x + 400.0 * t.y + 480.0 * t.z, 105.0 - 25.0 * frame.thunder, w);
    // Thicker in valleys, thin on peaks.
    let middle = max(frame.camera_position.y + p.y * 0.5 - 62.0, 0.0);
    reach /= mix(0.42, 1.25, exp(-middle / 70.0)) * max(haze, 0.001);
    // Under a roof the outdoor air stays outside.
    let open = smoothstep(0.02, 0.5, max(frame.eye_light_smooth.y, sat((dist - 24.0) / 60.0)));
    // Clear air leaves what is near alone; rain and snow take it too.
    let air = (1.0 - exp(-pow(dist / reach, mix(1.65, 1.25, w)))) * open;
    // The edge of the loaded world always melts away.
    let flat_ = max(length(p.xz), abs(p.y));
    let edge = smoothstep(frame.fog_render.y * 0.72, frame.fog_render.y * 0.985, flat_);
    let special = select(0.0, vanilla_fog(p), frame.blindness + frame.darkness_factor > 0.0);
    return max(max(air, edge), special);
}
fn hazed(c: vec3<f32>, p: vec3<f32>) -> vec3<f32> {
    if frame.eye_in == 1u { return drowned(c, length(p)); }
    let a = haze_amount(p);
    if a <= 0.0 { return c; }
    let special = sat(frame.blindness + frame.darkness_factor);
    let to = mix(haze_color(normalize(p)), frame.fog_color, special);
    return mix(c, to, a);
}

// ---------------------------------------------------------------- in the water

// The colour deep water takes from the light above it.
fn water_deep() -> vec3<f32> {
    let t = tod();
    let c = rgb(8.0, 116.0, 196.0) * 0.72 * t.x + rgb(52.0, 58.0, 150.0) * 0.55 * t.y + rgb(8.0, 60.0, 150.0) * 0.55 * t.z;
    return mix(c, rgb(40.0, 84.0, 124.0) * 0.8, wet());
}

fn water_light() -> vec3<f32> {
    return (ambient_color() * 0.8 + sun_color() * 0.5) * smoothstep(0.05, 0.8, frame.eye_light_smooth.y) + 0.012;
}
// `c` seen through `dist` blocks of water.
fn drowned(c: vec3<f32>, dist: f32) -> vec3<f32> {
    let through = exp(-dist * vec3<f32>(0.120, 0.034, 0.020));
    return c * through + water_deep() * water_light() * (1.0 - exp(-dist * 0.040));
}
