// Water: a mirror broken by slow ripples, over a bottom that wavers and fades to blue.

override reflections: bool = true;       // of what is on the screen
override mirror_land: bool = true;       // of land beyond it, from the game's own mirror
override ripple: f32 = 1.0;
override clarity: f32 = 1.0;
override foam: bool = true;
override caustics: bool = true;

// Camera-relative place of the solid thing seen through `uv`; w 0 at the sky.
fn solid_at(uv: vec2<f32>) -> vec4<f32> {
    let d = textureLoad(opaque_depth, vec2<i32>(uv * frame.resolution), 0);
    if d <= 0.0 { return vec4<f32>(0.0); }
    let v = frame.projection_inverse * vec4<f32>(vec2<f32>(uv.x * 2.0 - 1.0, 1.0 - uv.y * 2.0) - frame.jitter, d, 1.0);
    return vec4<f32>((frame.view_inverse * vec4<f32>(v.xyz / v.w, 0.0)).xyz, 1.0);
}

// Smooth noise with its slope: x the value, yz how it changes along x and y.
fn wave(p: vec2<f32>) -> vec3<f32> {
    let i = floor(p);
    let f = p - i;
    let u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
    let du = 30.0 * f * f * (f * (f - 2.0) + 1.0);
    let a = hash12(i);
    let b = hash12(i + vec2<f32>(1.0, 0.0));
    let c = hash12(i + vec2<f32>(0.0, 1.0));
    let d = hash12(i + vec2<f32>(1.0, 1.0));
    let k = a - b - c + d;
    return vec3<f32>(a + (b - a) * u.x + (c - a) * u.y + k * u.x * u.y, du * (vec2<f32>(b - a, c - a) + k * u.yx));
}
// The slope of the surface: long flat swells, with shorter ripples crossing them.
fn ripple_slope(xz: vec2<f32>, dist: f32) -> vec2<f32> {
    let t = frame.time;
    let s1 = vec2<f32>(0.26, 0.62);
    let s2 = vec2<f32>(0.90, 1.50);
    let s3 = vec2<f32>(2.7, 1.9);
    let a = wave(xz * s1 + vec2<f32>(t * 0.10, -t * 0.16)).yz * s1;
    let b = wave(vec2<f32>(xz.x * 0.8 + xz.y * 0.6, xz.y * 0.8 - xz.x * 0.6) * s2 + vec2<f32>(-t * 0.26, t * 0.18)).yz * s2;
    let c = wave(xz * s3 + vec2<f32>(t * 0.45, t * 0.37)).yz * s3;
    let turned = vec2<f32>(b.x * 0.8 - b.y * 0.6, b.x * 0.6 + b.y * 0.8);
    return a * 0.036 + turned * 0.027 / (1.0 + dist * 0.010) + c * 0.0090 / (1.0 + dist * 0.05);
}
fn ripple_normal(xz: vec2<f32>, dist: f32) -> vec3<f32> {
    let g = ripple_slope(xz, dist) * ripple * (1.0 + 0.8 * wet()) / (1.0 + dist * 0.006);
    return normalize(vec3<f32>(-g.x, 1.0, -g.y));
}

// The sky map in direction `r`.
fn dome_color(r: vec3<f32>) -> vec3<f32> { return textureSampleLevel(dome, reflection_sampler, dome_uv(r), 0.0).rgb; }

// How far in front of the camera's plane the solid thing at `texel` is.
fn solid_depth(texel: vec2<i32>) -> f32 {
    let d = textureLoad(opaque_depth, texel, 0);
    let m = frame.projection_inverse;
    return select(1e9, -m[3].z / (m[2].w * d + m[3].w), d > 0.0);
}

// What the ray from `at` along `r` meets on the screen: rgb, and how sure (a).
fn screen_hit(at: vec3<f32>, r: vec3<f32>, noise_: f32) -> vec4<f32> {
    let steps = select(select(select(11, 16, quality >= 1u), 24, quality >= 2u), 44, quality >= 3u);
    let grow = select(select(select(0.55, 0.36, quality >= 1u), 0.24, quality >= 2u), 0.125, quality >= 3u);
    // A point t blocks along the ray is at a + b t on the screen, before the division.
    let m = frame.projection * frame.view;
    let a4 = m * vec4<f32>(at, 1.0);
    let b4 = m * vec4<f32>(r, 0.0);
    let a = vec3<f32>(a4.x * 0.5 + a4.w * 0.5, a4.w * 0.5 - a4.y * 0.5, a4.w);
    let b = vec3<f32>(b4.x * 0.5 + b4.w * 0.5, b4.w * 0.5 - b4.y * 0.5, b4.w);
    var last = 0.0;
    var t = (0.35 + length(at) * 0.012) * (0.7 + 0.6 * noise_);
    for (var i = 0; i < steps; i++) {
        let c = a + b * t;
        if c.z <= 0.05 { break; }
        let uv = c.xy / c.z;
        if any(uv <= vec2<f32>(0.0)) || any(uv >= vec2<f32>(1.0)) { break; }
        let gap = c.z - solid_depth(vec2<i32>(uv * frame.resolution));
        if gap > 0.0 && gap < (t - last) * 1.6 + 0.6 {
            // Halve the last step until the point sits on the surface.
            var lo = last;
            var hi = t;
            var hit = uv;
            for (var k = 0; k < 5; k++) {
                let mid = (lo + hi) * 0.5;
                let e = a + b * mid;
                let u = e.xy / e.z;
                if e.z > solid_depth(vec2<i32>(u * frame.resolution)) { hi = mid; hit = u; } else { lo = mid; }
            }
            let rim = min(min(hit.x, 1.0 - hit.x) * 14.0, min(hit.y, 1.0 - hit.y) * 9.0);
            return vec4<f32>(textureLoad(opaque_color, vec2<i32>(hit * frame.resolution), 0).rgb, sat(rim));
        }
        last = t;
        t += 0.25 + t * grow;
    }
    return vec4<f32>(0.0);
}

fn mirror(input: MaterialInput, n: vec3<f32>, view: vec3<f32>, sky: f32) -> vec3<f32> {
    var r = reflect(view, n);
    if input.face == 1u { r.y = abs(r.y); }
    r = normalize(r + vec3<f32>(0.0, 0.004, 0.0));
    var h = vec4<f32>(0.0);
    if reflections {
        h = screen_hit(input.position + n * 0.02, r, grain(floor(input.screen * frame.resolution)));
        if h.a >= 0.99 { return h.rgb; }
    }
    var c = haze_color(r);
    if overworld() { c = mix(ambient_color() * 0.06, dome_color(r), smoothstep(0.15, 0.85, sky)); }
    if mirror_land && frame.has_reflection == 1u && input.face == 1u {
        // The game's own mirror has the plain game's light, so it takes this pack's.
        let uv = clamp(input.screen + vec2<f32>(n.x, n.z) * 0.10, vec2<f32>(0.002), vec2<f32>(0.998));
        let m = textureSampleLevel(reflection, reflection_sampler, uv, 0.0);
        let light = (ambient_color() * 0.75 + sun_color() * 0.35) / max(lum(frame.full_lightmap), 0.05);
        // What the mirror shows stands beyond the water, so far water mirrors far, hazy land.
        c = mix(c, hazed(m.rgb * light, r * (60.0 + length(input.position) * 2.2)), m.a * smoothstep(0.3, 0.8, sky));
    }
    return mix(c, h.rgb, h.a);
}

// Bright lines the ripples draw on the bottom.
fn caustic(p: vec3<f32>) -> f32 {
    let q = p.xz + p.y * 0.6;
    let t = frame.time;
    let a = vol(vec3<f32>(q * 0.075, t / 24.0)).b;
    let b = vol(vec3<f32>(q.yx * 0.090 + 0.3, t / 19.0 + 0.4)).b;
    return pow(1.0 - abs(a - b), 9.0);
}

fn shade_water(input: MaterialInput) -> vec4<f32> {
    let view = normalize(input.position);
    let dist = length(input.position);
    let world = input.position + frame.camera_position;
    let sky = input.light.y;
    var n = input.normal;
    let below = frame.eye_in == 1u;
    if input.face == 1u {
        n = ripple_normal(world.xz, dist);
        if below { n = -n; }
    } else if abs(n.y) < 0.5 {
        let s = wave(vec2<f32>((world.x + world.z) * 1.4, world.y * 0.7 + frame.time * 2.2)).y;
        n = normalize(n + vec3<f32>(n.z, 0.0, -n.x) * s * 0.06);
    }
    let cos_v = sat(dot(n, -view));

    // The bottom, seen through the bent surface.
    let bend = n - input.normal * sign(dot(n, input.normal));
    let side = (frame.view * vec4<f32>(bend, 0.0)).xy * vec2<f32>(1.0, -1.0);
    var uv = clamp(input.screen + side * 0.42 / (1.0 + dist * 0.10), vec2<f32>(0.001), vec2<f32>(0.999));
    var floor_ = solid_at(uv);
    if floor_.w > 0.0 && length(floor_.xyz) < dist { uv = input.screen; floor_ = solid_at(uv); }
    let behind = textureLoad(opaque_color, vec2<i32>(uv * frame.resolution), 0).rgb;
    let thick = select(64.0, max(length(floor_.xyz) - dist, 0.0), floor_.w > 0.0);

    let t = tod();
    let daylight = ambient_color() * 0.8 + sun_color() * 0.5;
    let sunlit = sun_reach(input.position, sky);
    let glow = block_glow(input.position, input.light.x);

    if below {
        // Looking up out of the water: a bright window, dark round it.
        let out = 1.0 - smoothstep(0.30, 0.62, sqrt(max(1.0 - cos_v * cos_v, 0.0)));
        let in_ = water_deep() * (daylight * smoothstep(0.2, 0.9, sky) + 0.02);
        return vec4<f32>(mix(in_ * 1.4, behind, 0.18 + 0.82 * out), 1.0);
    }

    var bottom = behind;
    if caustics && floor_.w > 0.0 && thick < 24.0 {
        let c = caustic(floor_.xyz + frame.camera_position);
        bottom *= 1.0 + (c * 0.9 - 0.12) * sunlit * exp(-thick * 0.10) * smoothstep(0.1, 0.8, thick) * (t.x + t.y * 0.6);
    }
    let clear = exp(-thick * vec3<f32>(0.34, 0.085, 0.045) / clarity);
    let tint = mix(vec3<f32>(1.0), input.tint.rgb / max(max(input.tint.r, max(input.tint.g, input.tint.b)), 0.01), 0.35);
    let body = water_deep() * tint * (daylight * smoothstep(0.1, 0.9, sky) + glow * 0.5 + 0.006);
    var c = bottom * clear + body * (1.0 - exp(-thick * 0.16 / clarity));

    // Calm evening and night water is closer to a mirror than midday water.
    let f = 0.05 + 0.95 * pow(1.0 - cos_v, mix(3.4, 2.1, max(t.y, t.z * 0.7)));
    // By day a white cloud over deep blue would read as violet: the water keeps its own hue.
    let image = mirror(input, n, view, sky) * mix(vec3<f32>(1.0), vec3<f32>(0.62, 0.93, 1.0), t.x * (1.0 - wet()));
    c = mix(c, image, f);

    // The sun and the moon glitter in flat, square sparks.
    if input.face == 1u {
        let cell = floor(world.xz * 8.0) / 8.0;
        let m = ripple_normal(cell + 0.06, dist * 0.5);
        let s = max(dot(reflect(view, normalize(m + n)), frame.light_direction), 0.0);
        c += sun_color() * sunlit * (pow(s, 1400.0) * 5.0 + pow(s, 260.0) * 0.18) * (1.0 - wet()) * mix(1.0, 0.45, t.z);
    }

    // Foam: thin pale streaks along the shore, drawn on a grid of sixteenths.
    if foam && input.face == 1u {
        let deep = max(input.position.y - floor_.y, 0.0);
        if floor_.w > 0.0 && deep < 1.6 {
            // Drifting flecks that thin out away from the shore, longer along it than across.
            let g = floor(world.xz * 16.0) / 16.0;
            let t2 = frame.time;
            let run = wave(vec2<f32>(g.x * 1.3 + t2 * 0.10, g.y * 3.4)).x;
            let run2 = wave(vec2<f32>(g.x * 3.4, g.y * 1.3 - t2 * 0.09) + 40.0).x;
            let drift = wave(g * 0.55 + vec2<f32>(t2 * 0.05, -t2 * 0.04)).x;
            let near = 1.0 - smoothstep(0.03, 1.25, deep);
            let line = max(run, run2) - 0.92 + 0.26 * near * drift;
            let fleck = smoothstep(0.0, 0.11, line) * (0.35 + 0.65 * hash12(floor(world.xz * 16.0)));
            c = mix(c, (daylight * 0.66 + sunlit * sun_color() * 0.22 + glow) * vec3<f32>(0.78, 0.95, 1.0), fleck * 0.46 * near);
        }
    }
    return vec4<f32>(c, 1.0);
}

