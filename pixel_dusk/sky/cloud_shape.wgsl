// Where the clouds are: solid shapes cut from the noise volume.

override cloud_amount: f32 = 0.5;
override cloud_height: f32 = 192.0;
override cloud_thickness: f32 = 58.0;
override cloud_speed: f32 = 1.0;

// Above 0 inside a cloud; `p` in world blocks, h its height in the layer (0..1).
fn cloud_density(p: vec3<f32>, fine: bool) -> f32 {
    let h = (p.y - cloud_height) / cloud_thickness;
    if h <= 0.0 || h >= 1.0 { return -1.0; }
    // Each drift covers whole tiles of the noise in an hour, when `frame.time` starts over.
    let t = frame.time * cloud_speed;
    let q = vec3<f32>(p.x + t * 2.0, p.y, p.z + t * 1.0);
    let body = vol(vec3<f32>(q.x / 600.0, q.y / 330.0 + 0.13, q.z / 600.0)).r;
    let spread = vol(vec3<f32>(q.x / 1800.0, 0.37, q.z / 1800.0)).b;
    // Flat below, rounded above; taller where the cloud is thick.
    let base = body * 0.70 + spread * 0.30;
    let shape = base - h * h * 0.30 - (1.0 - smoothstep(0.0, 0.14, h)) * 0.12;
    let cover = mix(cloud_amount, 1.0, wet() * 0.55);
    var d = shape - mix(0.86, 0.34, cover);
    if fine && d > -0.12 {
        d -= (1.0 - vol(q / vec3<f32>(120.0, 100.0, 120.0)).g) * 0.10;
    }
    return d;
}
