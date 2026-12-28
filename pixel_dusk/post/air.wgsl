// Puts corner shading, far shadows, the clouds in front of mountains, and the sunbeams into the picture.

fn post(input: PostInput) -> vec4<f32> {
    var c = max(input.color.rgb, vec3<f32>(0.0));
    let half_ = vec2<f32>(textureDimensions(t_ao));
    // The hand is in the picture already, but the depth here is that of the world behind it: nothing of that belongs on the hand.
    let hand = textureLoad(hand_mask, vec2<i32>(input.pixel), 0).r > 0.5;
    let world = input.depth > 0.0 && !hand;
    let dist = select(select(100000.0, length(view_position(input.uv, input.depth)), world), 0.6, hand);
    // Smooth the half-size passes without crossing the edges of things.
    var ao = 0.0;
    var sun = 0.0;
    var beam = vec3<f32>(0.0);
    var sum = 0.0;
    var around = array<vec2<f32>, 5>(vec2<f32>(0.0, 0.0), vec2<f32>(1.4, 0.6), vec2<f32>(-1.4, -0.6), vec2<f32>(-0.6, 1.4), vec2<f32>(0.6, -1.4));
    let taps = select(3, 5, quality >= 1u);
    for (var i = 0; i < taps; i++) {
        let uv = input.uv + around[i] / half_;
        if world {
            var a = textureSampleLevel(t_ao, linear_sampler, uv, 0.0);
            // Far things are a few pixels wide: whole texels there, and only those at the same distance, or trees get dark fringes.
            if dist > 64.0 { a = textureLoad(t_ao, vec2<i32>(clamp(uv * half_, vec2<f32>(0.0), half_ - 1.0)), 0); }
            let w = exp(-abs(a.y - dist) / (0.05 + min(dist * 0.02, 1.1 + dist * 0.0012))) + 1e-4;
            ao += a.x * w;
            sun += a.z * w;
            sum += w;
        }
        beam += textureSampleLevel(t_beams, linear_sampler, uv, 0.0).rgb;
    }
    if input.depth <= 0.0 && !hand && the_end() && frame.eye_in == 0u { c = end_sky(horizon_view_direction(input.uv)) + c * 0.3; }
    if world {
        let shade = ao / sum;
        let p = view_position(input.uv, input.depth);
        let face = surface_at(vec2<i32>(input.pixel));
        let lamp = face.data;
        // Shadows in corners take a little of the sky's blue rather than turning grey.
        let dark = mix(vec3<f32>(shade), vec3<f32>(pow(shade, 1.12), shade, pow(shade, 0.90)), 0.7);
        let clear = (1.0 - haze_amount(p)) * (1.0 - sat(lamp * 1.5));
        c *= mix(vec3<f32>(1.0), dark, clear);
        // Shadows of far land: what is left there is the light of the sky.
        let lit = sun / sum;
        if lit < 0.999 && face.present {
            let direct = sun_color() * max(dot(face.normal, frame.light_direction), 0.0);
            let sky = ambient_color() * (0.66 + 0.34 * face.normal.y);
            c *= mix(vec3<f32>(1.0), (sky + direct * lit) / max(sky + direct, vec3<f32>(1e-4)), clear);
        }
        if overworld() {
            let grid = cloud_grid();
            let cell = clamp(vec2<i32>(input.uv * grid), vec2<i32>(0), vec2<i32>(grid) - 1);
            let cloud = textureLoad(clouds, cell, 0);
            if cloud.a > 0.0 && cloud.a < dist && frame.eye_in == 0u { c = cloud.rgb; }
        }
    }
    if !hand { c += beam / f32(taps); }
    // In the cloud itself: white all round, thinning toward what is near.
    if overworld() && frame.eye_in == 0u {
        let inside = textureLoad(mood, vec2<i32>(0, 0), 0).y;
        if inside > 0.0 {
            let d = horizon_view_direction(input.uv);
            c = mix(c, mix(cloud_shade(d), cloud_lit(d), 0.55), inside * (0.25 + 0.5 * (1.0 - exp(-dist / 40.0))));
        }
    }
    return vec4<f32>(c, 1.0);
}
