"""python3 tools/build.py : writes build/pixel_dusk, the folder the .hshader is packed from.

The sources name colours as rgb(r, g, b) in 0-255 display values. Here each becomes its linear numbers, so the
graphics card never works out a power for a colour that doesn't change. If Horizon's `horizon-shader` tool is on
the PATH (or named in HORIZON_SHADER), the result is checked and packed too."""
import os, pathlib, re, shutil, subprocess, sys
W = pathlib.Path(__file__).resolve().parent.parent
S, O = W / "pixel_dusk", W / "build/pixel_dusk"
RGB = re.compile(r"(?<![\w])rgb\(\s*([\d.]+)\s*,\s*([\d.]+)\s*,\s*([\d.]+)\s*\)")
def lin(m): return "vec3<f32>(%s)" % ", ".join("%.5f" % ((float(v) / 255) ** 2.2) for v in m.groups())
files = [p for p in sorted(S.rglob("*")) if p.is_file() and p.name != ".DS_Store"]
want = {p.relative_to(S) for p in files}
O.mkdir(parents=True, exist_ok=True)
for p in list(O.rglob("*")):
    if p.is_file() and p.relative_to(O) not in want: p.unlink()   # only this folder's own old output
for p in sorted(files, key=lambda p: p.suffix == ".toml"):        # the manifest last: the game reloads on it
    q = O / p.relative_to(S); q.parent.mkdir(parents=True, exist_ok=True)
    data = p.read_bytes()
    if p.suffix == ".wgsl": data = RGB.sub(lin, data.decode()).encode()
    if not q.exists() or q.read_bytes() != data: q.write_bytes(data)
print("wrote", O.relative_to(W))
tool = os.environ.get("HORIZON_SHADER") or shutil.which("horizon-shader")
if tool: sys.exit(subprocess.run([tool, "check", O]).returncode or subprocess.run([tool, "pack", O]).returncode)
