# Mewcid

A 3D game where glowing white models are seen through a filter that turns them
into soft, overlapping squares of color. Right now this is a **look test**: one cat, one
room, and sliders for tuning the filter.

![The test scene](docs/look_test.png)

## Try it

1. Download **Godot 4.8** or newer 4.x (standard version, not .NET) from https://godotengine.org/download. It's one
   file, with nothing to install.
2. Download this project. On GitHub, pick the branch, then **Code > Download ZIP**, and unzip it.
3. Open Godot, click **Import**, choose `project.godot` in the unzipped folder, and open it.
4. Press **F5**.

| Control | Action |
|---|---|
| F | Filter on/off, to see the plain white cat |
| WASD or arrows | Walk |
| E | Auto-walk |
| Drag / wheel | Look around / zoom |
| H | Hide the slider panel |

**Copy settings** puts the current slider values on the clipboard.

## How it works

The cat is a smooth white model. With the filter on, hundreds of flat rectangles are
pinned to its surface, always facing the camera. They overlap, blend, fade in and out,
and poke slightly past the outline. A few "strays" follow with a delay, so the cat
slides away from them when it moves.

- `scripts/squares.gd`: scatters squares over a model and moves them each frame.
- `shaders/squares.gdshader`: each square's size, color, softness, fading and sliding.
- `shaders/cat.gdshader`: the white model, and the hidden color/distance picture made from it.
- `shaders/under_squares.gdshader`: color fill beneath the squares, background lines, and smears.
- `shaders/floor.gdshader`: the checkered floor and its reflection.
- `shaders/screen_finish.gdshader`: color fringing, glitches, and vignette.
- `shaders/look.gdshaderinc`: shared palette. **Change colors here.**
- `scripts/cat.gd`: the placeholder cat. `scripts/main.gd`: movement, camera, and default settings.

## Known limits

- It needs a graphics card with Vulkan, Direct3D 12, or Metal support.
- The floor reflects the cat only, not the pillar or crate.
- Nothing has collision yet.
- Squares follow rigid parts. A rigged model that bends will need its squares pinned to bones.
