# Pixel Dusk

A shader pack for [Horizon](https://github.com/horizon-rust/horizon), written for shader API 0.2: pixel-art
clouds, violet and gold sunsets, deep blue nights with an aurora, mirror-like water and warm lantern light.

![Cherry grove at sunset](pictures/cherry-grove-sunset.jpg)

| | |
|---|---|
| ![Aurora over a snowy cabin](pictures/aurora-over-the-cabin.jpg) | ![Sunrise in the torii gate](pictures/sunrise-in-the-gate.jpg) |
| ![Autumn valley](pictures/autumn-valley.jpg) | ![Savanna sunset](pictures/savanna-sunset.jpg) |
| ![Badlands coast](pictures/badlands-coast.jpg) | ![Lightning storm](pictures/lightning-storm.jpg) |

<details>
<summary>More pictures</summary>

| | |
|---|---|
| ![Sunset](pictures/sunset.jpg) | ![River by day](pictures/river.jpg) |
| ![Snowy evening](pictures/snowy-evening.jpg) | ![Night](pictures/night.jpg) |
| ![Snowy mountains](pictures/mountains.jpg) | ![The End](pictures/the-end.jpg) |

</details>

All pictures were taken in the game with plain Minecraft textures: the ones at the top on Ultra quality, those under
"More pictures" on High.

## Install

1. Use Horizon nightly 2026-12-24 (ee172b7) or 2026-12-25 (0342a42).
2. Download [`pixel_dusk-1.0.2.hshader`](https://github.com/Aero-Apex/pixel-dusk/raw/main/pixel_dusk-1.0.2.hshader).
3. In the game, open Options > Video Settings > Shaders > Shader Packs... and click **Open Pack Folder**.
4. Put the file there and tick **Pixel Dusk**. Its settings are listed on the left of the same page.

## What's in it

- 3D clouds on a pixel grid, which can drift in front of mountains and can be flown through
- Sky for day, sunset, night, rain and snow, with stars and an aurora; its own sky in the End
- Water that mirrors the world and the sky, with a visible bottom, foam and light ripples
- Sun and moon shadows (soft or pixelated), sunbeams, corner shading, haze and glow
- Waving plants, light through leaves, wet ground with puddles, LabPBR maps from resource packs
- 37 settings, with four quality levels

## Speed

Measured on a MacBook with an M4 Pro at 3024x1964, render distance 16, in four places:

| Setting | FPS |
|---|---|
| High (default) | 58-68 |
| Performance, Shadow Detail 1024, Shadow Distance 96 | 71-83 |
| High, Horizon's Resolution Scale at 75% | 84-101 |
| Performance as above, Resolution Scale at 75% | 103-122 |

## Good to know

- Tested on Mac, not on Windows or Linux yet.
- Block textures, buildings and falling leaves come from worlds, resource packs and mods, not from a shader.
- Distant hills can reflect a little redder than they look at sunset, and the Nether is quite dark; Sky Light in the
  settings brightens it.

## Changing it

The sources are in `pixel_dusk/`. `python3 tools/build.py` writes `build/pixel_dusk`, and also checks and packs it when
Horizon's `horizon-shader` tool is on the PATH. `python3 tools/gen_noise.py pixel_dusk/noise.png` makes the
noise picture (it needs Pillow).

## Licence

[MIT](LICENSE). Includes small MIT-licensed pieces by David Hoskins ("Hash without Sine") and Matt Pettineo (Catmull-Rom
filter weights), and a noise formula by Jorge Jimenez; the notices are in the licence file.

An unofficial fan-made pack: not affiliated with or endorsed by Horizon, Mojang or Microsoft.
