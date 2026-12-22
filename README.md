# Mewcid

A 3D game where glowing white models are seen through a filter that turns them
into shifting, blocky color. Right now this is a **look test**: one cat, one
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

- `shaders/cat.gdshader`: the material for anything that gets the look. The normal
  camera sees glowing white. A hidden camera sees color-patch data.
- `shaders/filter_overlay.gdshader`: snaps that data to blocks, colors it, and adds smears and bars.
- `shaders/floor.gdshader`: the checkered floor, with a reflection run through the same filter.
- `shaders/screen_finish.gdshader`: color fringing, glitches, and vignette.
- `shaders/cat_filter.gdshaderinc`: shared palette and patch code. **Change colors here.**
- `scripts/cat.gd`: the placeholder cat. `scripts/main.gd`: movement, camera, and default settings.

## Known limits

- It needs a graphics card with Vulkan, Direct3D 12, or Metal support.
- Block size is worked out from one cat's distance. Several filtered characters at
  very different distances would share that size until this is extended.
- The floor reflects filtered objects only, not the pillar or crate.
- A rigged model that bends will need its resting position stored in the mesh so
  color patches stay attached to it.
