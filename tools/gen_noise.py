"""Makes pixel_dusk/noise.png: a tileable 64x64x64 noise volume, slices stacked top to bottom.
R: billowy Perlin-Worley (cloud bodies), G: Worley fBm (cloud edges), B: smooth value fBm (water, wind), A: 255."""
import math, random, sys
from multiprocessing import Pool
from PIL import Image
N = 64
def lattice(f, seed):
    r = random.Random(seed); return [[(r.gauss(0, 1), r.gauss(0, 1), r.gauss(0, 1)) for _ in range(1)][0] for _ in range(f ** 3)]
def points(f, seed):
    r = random.Random(seed); return [(r.random(), r.random(), r.random()) for _ in range(f ** 3)]
GR = {f: [tuple(c / (math.sqrt(sum(v * v for v in g)) or 1) for c in g) for g in lattice(f, 11 * f)] for f in (4, 8, 16)}
GB = {f: [tuple(c / (math.sqrt(sum(v * v for v in g)) or 1) for c in g) for g in lattice(f, 7 * f + 3)] for f in (4, 8, 16)}
WP = {f: points(f, 5 * f + 1) for f in (4, 8, 16)}
def fade(t): return t * t * t * (t * (t * 6 - 15) + 10)
def perlin(p, f, G):
    x, y, z = (c * f for c in p); X, Y, Z = int(x), int(y), int(z); x -= X; y -= Y; z -= Z; u, v, w = fade(x), fade(y), fade(z)
    def g(i, j, k):
        a, b, c = G[((X + i) % f) + f * ((Y + j) % f) + f * f * ((Z + k) % f)]; return a * (x - i) + b * (y - j) + c * (z - k)
    def l(a, b, t): return a + (b - a) * t
    return l(l(l(g(0, 0, 0), g(1, 0, 0), u), l(g(0, 1, 0), g(1, 1, 0), u), v), l(l(g(0, 0, 1), g(1, 0, 1), u), l(g(0, 1, 1), g(1, 1, 1), u), v), w)
def worley(p, f):
    x, y, z = (c * f for c in p); X, Y, Z = int(x), int(y), int(z); P = WP[f]; best = 9.
    for k in (-1, 0, 1):
        for j in (-1, 0, 1):
            for i in (-1, 0, 1):
                a, b, c = P[((X + i) % f) + f * ((Y + j) % f) + f * f * ((Z + k) % f)]
                d = (X + i + a - x) ** 2 + (Y + j + b - y) ** 2 + (Z + k + c - z) ** 2
                if d < best: best = d
    return 1 - min(math.sqrt(best), 1)
def sl(k):
    out = []
    for j in range(N):
        for i in range(N):
            p = ((i + .5) / N, (j + .5) / N, (k + .5) / N)
            pf = perlin(p, 4, GR[4]) + .5 * perlin(p, 8, GR[8]) + .25 * perlin(p, 16, GR[16]); w4, w8, w16 = worley(p, 4), worley(p, 8), worley(p, 16)
            wf = w4 * .625 + w8 * .25 + w16 * .125; base = pf * .75 + .5
            r = (base - (wf - 1)) / (2 - wf + 1e-6) if False else base * .6 + wf * .45
            b = perlin(p, 4, GB[4]) + .5 * perlin(p, 8, GB[8]) + .25 * perlin(p, 16, GB[16])
            out.append((r, w8 * .625 + w16 * .375, b))
    return out
if __name__ == "__main__":
    with Pool() as pool: s = pool.map(sl, range(N))
    v = [t for q in s for t in q]
    lim = [(min(t[c] for t in v), max(t[c] for t in v)) for c in range(3)]; srt = [sorted(t[c] for t in v) for c in range(3)]
    # equalise each channel to a flat 0..1 spread, so a threshold means a share of the volume
    import bisect
    px = [tuple(round(255 * bisect.bisect_left(srt[c], t[c]) / len(v)) for c in range(3)) for t in v]
    im = Image.new("RGB", (N, N * N)); im.putdata(px); im.save(sys.argv[1], optimize=True); print(lim, len(px))
