// Edge smoothing over time: the world shifts by a fraction of a pixel each frame, and the
// frames are laid over each other where the picture still agrees.
override smoothing: bool = true;

fn to_ycc(c: vec3<f32>) -> vec3<f32> {
    let k = c / (1.0 + max(c.r, max(c.g, c.b)));
    return vec3<f32>(dot(k, vec3<f32>(0.25, 0.5, 0.25)), dot(k, vec3<f32>(0.5, 0.0, -0.5)), dot(k, vec3<f32>(-0.25, 0.5, -0.25)));
}
fn from_ycc(y: vec3<f32>) -> vec3<f32> {
    let k = max(vec3<f32>(y.x + y.y - y.z, y.x + y.z, y.x - y.y - y.z), vec3<f32>(0.0));
    return k / max(1.0 - max(k.r, max(k.g, k.b)), 0.002);
}
// Last frame's picture, sharper than plain bilinear: Catmull-Rom weights after Matt Pettineo's
// SampleTextureCatmullRom, Copyright (c) 2019 MJP, MIT License (see LICENSE).
fn history_at(uv: vec2<f32>) -> vec3<f32> {
    let size = vec2<f32>(textureDimensions(picture_previous));
    let p = uv * size;
    let mid = floor(p - 0.5) + 0.5;
    let f = p - mid;
    let w0 = f * (-0.5 + f * (1.0 - 0.5 * f));
    let w1 = 1.0 + f * f * (-2.5 + 1.5 * f);
    let w2 = f * (0.5 + f * (2.0 - 1.5 * f));
    let w3 = f * f * (-0.5 + 0.5 * f);
    let w12 = w1 + w2;
    let at0 = (mid - 1.0) / size;
    let at3 = (mid + 2.0) / size;
    let at12 = (mid + w2 / w12) / size;
    var c = textureSampleLevel(picture_previous, linear_sampler, at12, 0.0).rgb * w12.x * w12.y;
    c += textureSampleLevel(picture_previous, linear_sampler, vec2<f32>(at12.x, at0.y), 0.0).rgb * w12.x * w0.y;
    c += textureSampleLevel(picture_previous, linear_sampler, vec2<f32>(at0.x, at12.y), 0.0).rgb * w0.x * w12.y;
    c += textureSampleLevel(picture_previous, linear_sampler, vec2<f32>(at3.x, at12.y), 0.0).rgb * w3.x * w12.y;
    c += textureSampleLevel(picture_previous, linear_sampler, vec2<f32>(at12.x, at3.y), 0.0).rgb * w12.x * w3.y;
    let w = w12.x * w12.y + w12.x * w0.y + w0.x * w12.y + w3.x * w12.y + w12.x * w3.y;
    return max(c / w, vec3<f32>(0.0));
}

fn post(input: PostInput) -> vec4<f32> {
    let now = max(input.color.rgb, vec3<f32>(0.0));
    if !smoothing { return vec4<f32>(now, 1.0); }
    let texel = vec2<i32>(input.pixel);
    let most = vec2<i32>(frame.resolution) - 1;
    var mean = vec3<f32>(0.0);
    var square = vec3<f32>(0.0);
    var near = texel;
    var nearest = -1.0;
    // The pixel and its four neighbours.
    var around = array<vec2<i32>, 5>(vec2<i32>(0, 0), vec2<i32>(1, 0), vec2<i32>(-1, 0), vec2<i32>(0, 1), vec2<i32>(0, -1));
    for (var i = 0; i < 5; i++) {
        let q = clamp(texel + around[i], vec2<i32>(0), most);
        let k = to_ycc(max(textureLoad(previous, q, 0).rgb, vec3<f32>(0.0)));
        mean += k;
        square += k * k;
        let d = textureLoad(scene_depth, q, 0);
        if d > nearest { nearest = d; near = q; }
    }
    mean /= 5.0;
    let m = motion_at(near);
    let from_ = input.uv + m.delta;
    let hand = textureLoad(hand_mask, texel, 0).r;
    let lost = m.kind >= 2u || any(from_ < vec2<f32>(0.0)) || any(from_ > vec2<f32>(1.0)) || frame.delta_time <= 0.0 && false;
    if lost || hand > 0.5 { return vec4<f32>(now, 1.0); }
    let spread = sqrt(max(square / 5.0 - mean * mean, vec3<f32>(0.0))) * 1.25 + 0.0008;
    let old = to_ycc(history_at(from_));
    // Pull the old colour to the edge of what this frame holds nearby.
    let off = old - mean;
    let over = max(abs(off.x / spread.x), max(abs(off.y / spread.y), abs(off.z / spread.z)));
    let kept = select(mean + off / over, old, over <= 1.0);
    let moved = length(m.delta * frame.resolution);
    // The clouds' pixels stay on the screen's grid, so a turning view must not smear them.
    let sky = f32(nearest <= 0.0);
    let k = mix(0.085, mix(0.16, 0.65, sky), sat(moved * 0.25));
    return vec4<f32>(from_ycc(mix(kept, to_ycc(now), k)), 1.0);
}
