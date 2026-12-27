// Stars, and the End's sky, which only the picture passes can paint.
override stars: f32 = 1.0;

// Where `d` is on the turning star sphere.
fn celestial(d: vec3<f32>) -> vec3<f32> {
    let a = SUN_TILT * PI / 180.0;
    let axis = vec3<f32>(0.0, sin(a), cos(a));
    let s = normalize(frame.sun_direction - axis * dot(frame.sun_direction, axis));
    return vec3<f32>(dot(d, s), dot(d, axis), dot(d, cross(axis, s)));
}

// Small square and diamond stars, a few of them bright, slowly twinkling.
fn star_field(d: vec3<f32>) -> vec3<f32> {
    let q = celestial(d);
    let a = abs(q);
    var uv = q.xy / a.z;
    var side = select(1.0, 2.0, q.z > 0.0);
    if a.x > a.y && a.x > a.z { uv = q.yz / a.x; side = select(3.0, 4.0, q.x > 0.0); }
    else if a.y > a.z { uv = q.xz / a.y; side = select(5.0, 6.0, q.y > 0.0); }
    let g = uv * 46.0;
    let cell = floor(g);
    let h = hash22(cell + side * 97.0);
    let k = hash22(cell * 1.7 + side * 31.0);
    if k.x > 0.62 { return vec3<f32>(0.0); }
    let o = abs(fract(g) - (0.2 + 0.6 * h));
    let size = 0.075 + 0.070 * pow(k.y, 5.0);
    let shape = select(max(o.x, o.y), (o.x + o.y) * 0.72, k.y > 0.5);
    if shape > size { return vec3<f32>(0.0); }
    let twinkle = 0.72 + 0.28 * sin(frame.time * (0.8 + 2.4 * h.x) + h.y * 40.0);
    return mix(rgb(74.0, 126.0, 246.0), rgb(178.0, 206.0, 255.0), pow(k.y, 3.0)) * (0.30 + 0.75 * pow(k.y, 5.0)) * twinkle;
}

fn end_sky(d: vec3<f32>) -> vec3<f32> {
    let swirl = vol(vec3<f32>(d.x * 0.7, d.y * 0.9 + frame.time / 3600.0 * 4.0, d.z * 0.7)).b;
    var c = mix(rgb(54.0, 36.0, 88.0), rgb(112.0, 66.0, 172.0), pow(swirl, 2.0) * smoothstep(-0.3, 0.6, d.y));
    c += rgb(150.0, 90.0, 220.0) * pow(vol(d * 0.45 + 0.3).r, 5.0) * 0.45;
    return c + star_field(d) * 0.7 * stars;
}

