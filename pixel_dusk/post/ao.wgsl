// Corner shading at half size: how much of the open air round each point is taken up by blocks.
override corner_shading: f32 = 1.0;
override quality: u32 = 2u;

fn post(input: PostInput) -> vec4<f32> {
    let d = depth_at(input.uv);
    if corner_shading <= 0.0 || d <= 0.0 { return vec4<f32>(1.0); }
    let s = surface_at(vec2<i32>(input.uv * vec2<f32>(textureDimensions(scene_depth))));
    let p = view_position(input.uv, d);
    let dist = length(p);
    if !s.present || dist > 72.0 { return vec4<f32>(1.0, dist, 0.0, 1.0); }
    let n = s.normal;
    let up = select(vec3<f32>(0.0, 1.0, 0.0), vec3<f32>(1.0, 0.0, 0.0), abs(n.y) > 0.9);
    let t = normalize(cross(up, n));
    let b = cross(n, t);
    let turn = grain(input.pixel) * 2.0 * PI;
    let taps = select(select(select(4, 6, quality >= 1u), 9, quality >= 2u), 14, quality >= 3u);
    let radius = 1.15 + dist * 0.012;
    var hidden = 0.0;
    for (var i = 0; i < taps; i++) {
        // Points spread evenly over the half ball above the surface.
        let k = (f32(i) + 0.5) / f32(taps);
        let a = f32(i) * 2.399963 + turn;
        let h = sqrt(1.0 - k * 0.92);
        let r = sqrt(max(1.0 - h * h, 0.0));
        let reach = radius * mix(0.18, 1.0, fract(k * 5.0 + turn * 0.7));
        let q = p + (t * cos(a) * r + b * sin(a) * r + n * h) * reach + n * 0.03;
        let c = frame.projection * frame.view * vec4<f32>(q, 1.0);
        if c.w <= 0.0 { continue; }
        let uv = vec2<f32>(c.x / c.w * 0.5 + 0.5, 0.5 - c.y / c.w * 0.5);
        if any(uv < vec2<f32>(0.0)) || any(uv > vec2<f32>(1.0)) { continue; }
        let sd = depth_at(uv);
        if sd > c.z / c.w {
            let gap = length(q) - length(view_position(uv, sd));
            hidden += smoothstep(0.0, 0.06, gap) * (1.0 - smoothstep(radius, radius * 2.2, gap));
        }
    }
    let ao = 1.0 - hidden / f32(taps) * 0.95 * corner_shading * (1.0 - smoothstep(48.0, 72.0, dist));
    return vec4<f32>(sat(ao), dist, 0.0, 1.0);
}
