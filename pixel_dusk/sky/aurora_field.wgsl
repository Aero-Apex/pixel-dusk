// Curtains of light: thin wavy sheets standing high up, brightest along their lower edge.
override aurora: f32 = 1.0;

fn aurora_ray(d: vec3<f32>, start: f32, steps: i32) -> vec3<f32> {
    let n = tod().z * (1.0 - wet()) * aurora;
    if n <= 0.0 || d.y < 0.03 || !overworld() { return vec3<f32>(0.0); }
    var sum = vec3<f32>(0.0);
    let time = frame.time / 3600.0;
    var before = 0.0;
    for (var i = 0; i < steps; i++) {
        let k = (f32(i) + start) / f32(steps);
        // A point on the ray, seen from above: straight up-and-down light keeps its place here.
        let p = d.xz / (d.y + 0.04) * (1.0 + k * k * 2.4);
        let bend = vol(vec3<f32>(p * 0.050, time * 9.0)).b * 1.7 + vol(vec3<f32>(p * 0.17, time * 17.0 + 0.6)).b * 0.24;
        let line = abs(fract(p.x * 0.07 + p.y * 0.15 + bend) - 0.5);
        let sheet = exp(-pow(line * 20.0, 2.0));
        // Most of the sky holds no curtain.
        if sheet < 0.01 { continue; }
        let folds = vol(vec3<f32>(p * 2.1, time * 40.0 + 0.4)).b;
        let rays = 0.05 + 2.3 * folds * folds * folds;
        let edge = exp(-pow(k * 9.0, 2.0)) * 0.75;
        let body = exp(-k * 1.7) * 1.7;
        let tint = mix(vec3<f32>(0.004, 0.17, 0.70), vec3<f32>(0.05, 0.045, 0.62), smoothstep(0.05, 0.8, k));
        // Parts of each curtain are out altogether, so the sky between them stays dark.
        let alive = smoothstep(0.30, 0.62, dot(vol(vec3<f32>(p * 0.035 + 0.3, time * 5.0)).gb, vec2<f32>(0.5)));
        let far = length(p);
        sum += tint * sheet * (rays * body + edge * (0.35 + 0.65 * folds)) * alive * (1.0 - smoothstep(4.0, 9.0, far)) * (0.35 + 0.30 * far);
    }
    return sum / f32(steps) * n * 2.0 * smoothstep(0.03, 0.14, d.y);
}
