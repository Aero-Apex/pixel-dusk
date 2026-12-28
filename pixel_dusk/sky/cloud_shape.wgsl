// Where the clouds are: solid shapes cut from the noise volume.

override cloud_amount: f32 = 0.5;
override cloud_height: f32 = 192.0;
override cloud_thickness: f32 = 58.0;
override cloud_speed: f32 = 1.0;

// 1 while the camera is level with the clouds, 0 well below or above them.
fn cloud_level() -> f32 {
    let y = frame.camera_position.y - cloud_height;
    return smoothstep(-14.0, 2.0, y) * (1.0 - smoothstep(cloud_thickness, cloud_thickness + 24.0, y));
}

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
    // Flat undersides seen edge-on would line up as one hard cut along the skyline: they get round.
    let level = cloud_level();
    let shape = base - h * h * 0.30 - (1.0 - smoothstep(0.0, mix(0.14, 0.36, level), h)) * mix(0.12, 0.25, level);
    let cover = mix(cloud_amount, 1.0, wet() * 0.55);
    var d = shape - mix(0.86, 0.34, cover);
    if fine && d > -0.12 {
        d -= (1.0 - vol(q / vec3<f32>(120.0, 100.0, 120.0)).g) * 0.10;
    }
    return d;
}
