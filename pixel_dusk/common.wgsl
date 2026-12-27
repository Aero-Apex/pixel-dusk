// Pixel Dusk: what every stage shares. All colours are linear light (1.0 = paper white);
// colours picked by eye as 0-255 display values go through `rgb`.

const PI: f32 = 3.14159265;
const SUN_TILT: f32 = -28.0;             // horizon-shaders.toml [sky] sun_path_rotation

fn lum(c: vec3<f32>) -> f32 { return dot(c, frame.luminance); }
fn sat(x: f32) -> f32 { return clamp(x, 0.0, 1.0); }
fn rgb(r: f32, g: f32, b: f32) -> vec3<f32> { return pow(vec3<f32>(r, g, b) / 255.0, vec3<f32>(2.2)); }
fn grey(c: vec3<f32>, amount: f32) -> vec3<f32> { return mix(c, vec3<f32>(lum(c)), amount); }

fn overworld() -> bool { return frame.dimension == 0 || frame.dimension == 2; }
fn nether() -> bool { return frame.dimension == -1; }
fn the_end() -> bool { return frame.dimension == 1; }

// ---------------------------------------------------------------- noise and dither

// hash12, hash22 and hash13 are "Hash without Sine", Copyright (c) 2014 David Hoskins, MIT License (see LICENSE).
fn hash12(p: vec2<f32>) -> f32 {
    var q = fract(vec3<f32>(p.x, p.y, p.x) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}
fn hash22(p: vec2<f32>) -> vec2<f32> {
    var q = fract(vec3<f32>(p.x, p.y, p.x) * vec3<f32>(0.1031, 0.1030, 0.0973));
    q += dot(q, q.yzx + 33.33);
    return fract((q.xx + q.yz) * q.zy);
}
fn hash13(p: vec3<f32>) -> f32 {
    var q = fract(p * 0.1031);
    q += dot(q, q.zyx + 31.32);
    return fract((q.x + q.y) * q.z);
}
// The noise volume: r billowy bodies, g fine billows, b smooth waves; each spread evenly over 0..1.
fn vol(p: vec3<f32>) -> vec3<f32> { return textureSampleLevel(noise, noise_sampler, p, 0.0).rgb; }

// 4x4 ordered dither, 0..1: the picture's own pixel-art grain.
fn bayer(p: vec2<u32>) -> f32 {
    let x = p.x ^ p.y;
    let y = p.y;
    let v = ((x & 1u) << 3u) | ((y & 1u) << 2u) | ((x & 2u) << 0u) | ((y & 2u) >> 1u);
    return (f32(v) + 0.5) / 16.0;
}
// Interleaved gradient noise, by Jorge Jimenez, moving over frames.
fn grain(pixel: vec2<f32>) -> f32 {
    return fract(52.9829189 * fract(dot(pixel, vec2<f32>(0.06711056, 0.00583715))) + f32(frame.frame_index % 64u) * 0.618034);
}

// ---------------------------------------------------------------- the time of day

// Shares of day, golden hour and night, together 1.
fn tod() -> vec3<f32> {
    let s = frame.sun_direction.y;
    let night = 1.0 - smoothstep(-0.24, -0.04, s);
    let day = smoothstep(0.17, 0.44, s);
    return vec3<f32>(day, max(1.0 - day - night, 0.0), night);
}
fn wet() -> f32 { return sat(max(frame.rain, frame.thunder)); }

// Direct light: the sun, or the moon at night. The two hand over while both are weak.
fn sun_color() -> vec3<f32> {
    if !overworld() { return vec3<f32>(0.0); }
    let s = frame.sun_direction.y;
    let gold = mix(rgb(255.0, 146.0, 84.0) * 1.25, rgb(255.0, 206.0, 150.0) * 1.5, smoothstep(0.02, 0.3, s));
    let day = mix(gold, vec3<f32>(1.62, 1.50, 1.24), smoothstep(0.22, 0.6, s)) * smoothstep(-0.03, 0.08, s);
    let moon = rgb(92.0, 124.0, 205.0) * 0.62 * smoothstep(0.02, 0.16, -s);
    return select(moon, day, s > -0.03) * (1.0 - 0.86 * wet());
}
// Light of the open sky on what the sun misses.
fn ambient_color() -> vec3<f32> {
    if nether() { return frame.fog_color * 0.8 + rgb(184.0, 126.0, 106.0) * 0.86; }
    if the_end() { return rgb(158.0, 138.0, 196.0) * 0.95; }
    let t = tod();
    let clear = vec3<f32>(0.42, 0.58, 0.78) * t.x + rgb(176.0, 140.0, 190.0) * 0.86 * t.y + rgb(36.0, 58.0, 134.0) * 0.72 * t.z;
    let rain = (vec3<f32>(0.25, 0.36, 0.55) * t.x + vec3<f32>(0.056, 0.132, 0.410) * t.y + vec3<f32>(0.016, 0.036, 0.125) * t.z) * (1.0 - 0.35 * frame.thunder);
    return mix(clear, rain, wet());
}

// ---------------------------------------------------------------- the screen

// The outward view ray through `uv` (0..1 from the top left), in world axes.
fn ray_through(uv: vec2<f32>) -> vec3<f32> {
    let ndc = vec2<f32>(uv.x * 2.0 - 1.0, 1.0 - uv.y * 2.0);
    let a = frame.projection_inverse * vec4<f32>(ndc, 1.0, 1.0);
    let b = frame.projection_inverse * vec4<f32>(ndc, 0.25, 1.0);
    return normalize((frame.view_inverse * vec4<f32>(b.xyz / b.w - a.xyz / a.w, 0.0)).xyz);
}
// Where a direction lies on the screen (z < 0: behind the camera).
fn screen_of(d: vec3<f32>) -> vec3<f32> {
    let c = frame.projection * frame.view * vec4<f32>(d * 1000.0, 1.0);
    return vec3<f32>(c.x / c.w * 0.5 + 0.5, 0.5 - c.y / c.w * 0.5, c.w);
}

// ---------------------------------------------------------------- the pixel grid of the clouds

const CLOUD_TEX: vec2<f32> = vec2<f32>(1024.0, 480.0);
override cloud_pixels: u32 = 1u;         // Fine, Normal, Chunky
fn cloud_grid() -> vec2<f32> {
    let rows = select(select(180.0, 280.0, cloud_pixels == 1u), 440.0, cloud_pixels == 0u);
    return min(vec2<f32>(ceil(rows * frame.resolution.x / frame.resolution.y), rows), CLOUD_TEX);
}

// The sky map for reflections: the upper half of the sky folded into a disc.
const DOME_SIZE: f32 = 384.0;
fn dome_uv(d: vec3<f32>) -> vec2<f32> {
    let e = normalize(vec3<f32>(d.x, max(d.y, 0.0), d.z));
    return e.xz / (1.0 + e.y) * 0.492 + 0.5;
}
fn dome_dir(uv: vec2<f32>) -> vec3<f32> {
    let p = (uv - 0.5) / 0.492;
    let r = dot(p, p);
    return normalize(vec3<f32>(2.0 * p.x, max(1.0 - r, 0.0), 2.0 * p.y));
}
