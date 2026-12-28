# Pixel Dusk

A shader pack for Horizon (shader API 0.2): pixel-art clouds, violet and gold sunsets, deep blue nights with an
aurora, mirror-like water and warm lantern light. Its code was written for Horizon; three small published helper
formulas are credited under Licence.

## Install

1. Use the Dec 24, 2026 nightly of Horizon or newer.
2. Put `pixel_dusk-1.0.4.hshader` in the `shaderpacks` folder beside `options.txt`
   (Options > Video Settings > Shaders > Shader Packs... > Open Pack Folder).
3. Tick **Pixel Dusk** on the same page. Its settings are listed on the left.

## Settings

| Page | What is there |
|---|---|
| General | Quality (Performance, Balanced, High, Ultra), Shadow Detail |
| Sky and Clouds | Cloud pixel size, amount, height, depth and speed; haze; aurora; stars |
| Light and Shadows | Shadows (soft or pixelated) and their distance, corner shading, sunlight, sky light, lamps, caves, sunbeams, plants, wet ground |
| Water | Reflections, ripples, clearness, foam, light ripples |
| Picture | Edge smoothing, sharpness, glow, colour, brightness, dark rim |

**More frames:** set Quality to Performance and Shadow Detail to 1024, then turn Edge Smoothing off. Horizon's own
Resolution Scale (Video Settings) helps most of all on a high-resolution screen.

## What a shader can't change

Block textures, buildings, butterflies and falling leaves come from the world, resource packs and mods. LabPBR
normal and specular maps are used when the resource pack has them.

## Licence

MIT. It includes small pieces by others, with thanks:

- "Hash without Sine" by David Hoskins (MIT), for random numbers
- Catmull-Rom filter weights after Matt Pettineo's SampleTextureCatmullRom (MIT), for edge smoothing
- Interleaved gradient noise, a formula published by Jorge Jimenez

The notices are in `LICENSE`.
