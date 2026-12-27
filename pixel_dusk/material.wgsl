// Blocks.
override leaf_glow: bool = true;
override use_pbr: bool = true;
override wet_ground: bool = true;
override vivid: f32 = 1.0;

fn glint(n: vec3<f32>, v: vec3<f32>, l: vec3<f32>, rough: f32) -> f32 {
    let h = normalize(v + l);
    let a = max(rough * rough, 0.003);
    let nh = max(dot(n, h), 0.0);
    let d = nh * nh * (a * a - 1.0) + 1.0;
    return min(a * a / (PI * d * d) * max(dot(n, l), 0.0) * 0.25, 12.0);
}

fn lava(input: MaterialInput) -> vec3<f32> {
    let world = input.position + frame.camera_position;
    let q = floor(world * 16.0) / 16.0;
    let slow = vol(vec3<f32>(q.xz * 0.045 + frame.time * 0.003, frame.time / 80.0 + q.y * 0.05)).b;
    let base = input.albedo.rgb;
    let hot = mix(base * vec3<f32>(0.75, 0.42, 0.25), base * vec3<f32>(1.35, 1.05, 0.75), smoothstep(0.25, 0.8, slow));
    return hot * 1.5 * mix(1.0, min(frame.headroom, 3.0), 0.5);
}

fn material(input: MaterialInput) -> Surface {
    if input.fluid == 1u { return Surface(vec4<f32>(hazed(shade_water(input).rgb, input.position), 1.0)); }
    if input.fluid == 2u { return Surface(vec4<f32>(hazed(lava(input), input.position), 1.0)); }
    var base = input.albedo.rgb * input.tint.rgb;
    // Grass and leaves in the biome's green: fresher and warmer than the plain textures.
    let green = sat((input.tint.g - max(input.tint.r, input.tint.b)) * 9.0);
    base *= mix(vec3<f32>(1.0), vec3<f32>(1.72, 1.44, 1.10), green * vivid);
    let view = normalize(input.position);
    let sky = input.light.y;
    let leaf = input.material == 1u;
    let plant = input.material == 2u;

    var n = input.normal;
    var gloss = 0.0;
    var metal = 0.04;
    var own = 0.0;
    var ao = input.ao;
    if use_pbr && block_pbr_maps() {
        let nm = block_normal_map(input.uv);
        let sm = block_specular_map(input.uv);
        let t = nm.xy * 2.0 - 1.0;
        let across = cross(input.normal, input.tangent.xyz) * input.tangent.w;
        n = normalize(input.tangent.xyz * t.x + across * t.y + input.normal * sqrt(sat(1.0 - dot(t, t))));
        gloss = sm.r;
        metal = select(sm.g, 0.9, sm.g > 0.9);
        own = select(sm.a, 0.0, sm.a >= 0.999);
        ao *= mix(1.0, nm.b, 0.7);
    }
    if input.material == 3u { gloss = max(gloss, 0.80); }

    // Plants take the ground's light, so a meadow reads as one soft surface.
    var face = dot(n, frame.light_direction);
    var facing = n;
    if plant {
        facing = vec3<f32>(0.0, 1.0, 0.0);
        face = frame.light_direction.y * 0.92 + 0.08;
    } else if leaf {
        face = max(face, 0.0) * 0.80 + 0.20;
    }
    face = max(face, 0.0);
    // A low sun would leave the ground black: it gets a little more than its angle gives.
    face = mix(face, sqrt(face), 0.35);

    let sun = direct_light(input.position, input.normal, sky, input.screen);
    var direct = sun_color() * sun * face * sun_strength;
    if leaf_glow && (leaf || plant) && overworld() {
        let s = pow(max(dot(view, frame.light_direction), 0.0), 5.0);
        direct += sun_color() * sun * s * select(0.55, 0.95, leaf) * sun_strength;
        base = mix(base, base * vec3<f32>(1.10, 1.12, 0.80), s * lum(sun) * (1.0 - tod().z));
    }
    if frame.eye_in == 1u && caustics && input.normal.y > -0.5 {
        direct *= 0.75 + 1.6 * caustic(input.position + frame.camera_position);
    }
    let light = direct + soft_light(facing, sky, ao) + block_glow(input.position, input.light.x) * mix(1.0, ao, 0.6) + input.colored_light * 1.4;

    // Rain: open ground turns dark and glossy.
    let soaked = select(0.0, frame.wetness * smoothstep(0.86, 0.97, sky) * f32(frame.precipitation == 1u), wet_ground && overworld() && !plant);
    var puddle = 0.0;
    if soaked > 0.0 {
        let world = input.position + frame.camera_position;
        let shape = vol(vec3<f32>(world.x * 0.040, world.z * 0.040, 0.31)).b;
        puddle = smoothstep(0.52, 0.66, shape) * smoothstep(0.7, 0.95, input.normal.y) * soaked * f32(!leaf);
        base *= 1.0 - 0.34 * soaked;
        gloss = max(gloss, mix(0.45 * soaked, 0.97, puddle));
        n = normalize(mix(n, input.normal, puddle));
    }
    var c = paper(base * light) + shine(base, max(input.emission, own));

    if gloss > 0.05 {
        let cos_v = sat(dot(n, -view));
        let f = (metal + (1.0 - metal) * pow(1.0 - cos_v, 5.0)) * gloss;
        let r = reflect(view, n);
        var mirror_ = haze_color(r);
        if puddle > 0.05 || input.material == 3u { mirror_ = dome_color(vec3<f32>(r.x, abs(r.y), r.z)); }
        c = mix(c, mirror_ * smoothstep(0.3, 0.95, sky) * select(vec3<f32>(1.0), base, metal > 0.5), f * 0.85);
        c += sun_color() * sun * glint(n, -view, frame.light_direction, 1.0 - gloss) * gloss * sun_strength;
    }
    if !input.translucent { set_surface(n, gloss, max(input.emission, own)); }
    var a = input.albedo.a;
    if input.translucent { a = mix(a, 1.0, 0.25 * pow(1.0 - sat(abs(dot(input.normal, view))), 3.0)); }
    return Surface(vec4<f32>(hazed(max(c, vec3<f32>(0.0)), input.position), a));
}
