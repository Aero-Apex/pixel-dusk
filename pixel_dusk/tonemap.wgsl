// The tone curve: what the palette holds passes through unchanged, and only light
// brighter than that rolls off. On an HDR display it rolls off into the headroom.

override exposure: f32 = 1.0;

fn tonemap(input: TonemapInput) -> vec3<f32> {
    let c = input.color * exposure;
    let top = max(frame.headroom, 1.0);
    let knee = 0.80 * top;
    let peak = max(c.r, max(c.g, c.b));
    if peak <= knee { return c; }
    let to = knee + (top - knee) * (1.0 - exp(-(peak - knee) / (top - knee) * 0.62));
    // Mostly keep the hue; very bright light washes toward white, as film does.
    let kept = c * (to / peak);
    let washed = mix(kept, vec3<f32>(to), sat((peak - 1.6 * top) / (6.0 * top)));
    return clamp(washed, vec3<f32>(0.0), vec3<f32>(top));
}
