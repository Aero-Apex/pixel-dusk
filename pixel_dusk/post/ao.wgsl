// Corner shading at half size: how much of the open air round each point is taken up by blocks (x).
// And the sun's shadows past the shadow map's end (z), looked up in the picture's own depth, so that
// distant land has both as the land nearby does.
override corner_shading: f32 = 1.0;
override quality: u32 = 2u;
override shadows: bool = true;

const FAR: f32 = 1400.0;                 // blocks; the haze has taken everything by then

// The depth picture at the camera-relative `q`: its place there (xy), and how far `q` lies behind what is seen (z).
fn behind(q: vec3<f32>) -> vec3<f32> {
    let c = frame.projection * frame.view * vec4<f32>(q, 1.0);
    if c.w <= 0.0 { return vec3<f32>(-1.0, -1.0, 0.0); }
    let uv = vec2<f32>(c.x / c.w * 0.5 + 0.5, 0.5 - c.y / c.w * 0.5);
    if any(uv < vec2<f32>(0.0)) || any(uv > vec2<f32>(1.0)) { return vec3<f32>(-1.0, -1.0, 0.0); }
    let sd = depth_at(uv);
    if sd <= c.z / c.w { return vec3<f32>(uv, 0.0); }
    return vec3<f32>(uv, length(q) - length(view_position(uv, sd)));
}

// Sunlight on far land, 0..1: a walk toward the sun, in steps that grow.
fn far_sun(p: vec3<f32>, n: vec3<f32>, dist: f32, turn: f32) -> f32 {
    if !shadows || frame.has_shadow == 0u || !overworld() { return 1.0; }
    // Takes over where light.wgsl's shadow map fades out.
    let span = max(length(p.xz), abs(p.y));
    let share = smoothstep(frame.shadow_distance * 0.78, frame.shadow_distance * 0.98, span) * (1.0 - smoothstep(FAR * 0.6, FAR, dist));
    let facing = dot(n, frame.light_direction);
    if share <= 0.0 || facing <= 0.0 { return 1.0; }
    let steps = select(select(select(6, 9, quality >= 1u), 14, quality >= 2u), 20, quality >= 3u);
    let reach = 14.0 + dist * 0.16;
    let start = p + n * (0.10 + dist * 0.004);
    var hidden = 0.0;
    for (var i = 0; i < steps; i++) {
        let k = (f32(i) + 0.25 + 0.75 * turn) / f32(steps);
        let go = reach * k * k + 0.3;
        let b = behind(start + frame.light_direction * go);
        if b.x < 0.0 { break; }
        // What is seen in front counts as this thick, or a tree close by would shade the hills behind it.
        let thick = 3.0 + go * 0.8;
        hidden = max(hidden, smoothstep(0.05 + dist * 0.0015, 0.15 + dist * 0.004, b.z) * (1.0 - smoothstep(thick, thick * 1.6, b.z)) * (1.0 - k * k * 0.5));
    }
    return 1.0 - hidden * share;
}

fn post(input: PostInput) -> vec4<f32> {
    let d = depth_at(input.uv);
    if d <= 0.0 { return vec4<f32>(1.0); }
    let s = surface_at(vec2<i32>(input.uv * vec2<f32>(textureDimensions(scene_depth))));
    let p = view_position(input.uv, d);
    let dist = length(p);
    if !s.present || dist > FAR { return vec4<f32>(1.0, dist, 1.0, 1.0); }
    let n = s.normal;
    let noise_ = grain(input.pixel);
    let sun = far_sun(p, n, dist, noise_);
    if corner_shading <= 0.0 { return vec4<f32>(1.0, dist, sun, 1.0); }
    let up = select(vec3<f32>(0.0, 1.0, 0.0), vec3<f32>(1.0, 0.0, 0.0), abs(n.y) > 0.9);
    let t = normalize(cross(up, n));
    let b = cross(n, t);
    let turn = noise_ * 2.0 * PI;
    let taps = select(select(select(4, 6, quality >= 1u), 9, quality >= 2u), 14, quality >= 3u);
    // Wider with distance, so it stays a few pixels across: single corners nearby, trees and terraces far off.
    let off = max(dist - 48.0, 0.0);
    let radius = 1.15 + dist * 0.012 + off * 0.002;
    let lift = 0.03 + off * 0.0015;
    var hidden = 0.0;
    for (var i = 0; i < taps; i++) {
        // Points spread evenly over the half ball above the surface.
        let k = (f32(i) + 0.5) / f32(taps);
        let a = f32(i) * 2.399963 + turn;
        let h = sqrt(1.0 - k * 0.92);
        let r = sqrt(max(1.0 - h * h, 0.0));
        let reach = radius * mix(0.18, 1.0, fract(k * 5.0 + turn * 0.7));
        let gap = behind(p + (t * cos(a) * r + b * sin(a) * r + n * h) * reach + n * lift).z;
        if gap > 0.0 { hidden += smoothstep(0.0, 0.06 + off * 0.002, gap) * (1.0 - smoothstep(radius, radius * 2.2, gap)); }
    }
    let ao = 1.0 - hidden / f32(taps) * 0.95 * corner_shading * (1.0 - smoothstep(FAR * 0.6, FAR, dist));
    return vec4<f32>(sat(ao), dist, sun, 1.0);
}
