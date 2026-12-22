# Mewcid

A 3D game where glowing white models are seen through a filter that turns them
into soft, slowly shifting blocks of color. Right now this is a **look test**: one cat, one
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

The cat is a plain, glowing white model (press **F** to see it). The look is a filter:

1. Hidden cameras see the cat painted with overlapping rectangular patches. Their colors
   were sampled from the reference picture, and they slowly drift, a bit faster when walking.
2. That picture is shrunk to one pixel per block. Each block averages what it covers, so
   blocks fade in and out as the cat moves and never pop.
3. The blocks are drawn over the scene with soft edges, a pale light on left-hand edges,
   a dark one on the right, and glow.

- `scripts/cat.gd`: the model, its walk, and the **patch colors for each body part**.
- `shaders/cat.gdshader`: paints the patches and moves them (step 1).
- `shaders/blocks.gdshader`: makes the blocks (step 2).
- `shaders/filter.gdshader`: draws them, plus the background lines (step 3).
- `shaders/eye.gdshader`: the eyes, kept crisp on top of the filter.
- `shaders/floor.gdshader`: the checkered floor and its reflection.
- `shaders/screen_finish.gdshader`: color fringing, glitches, and vignette.
- `shaders/look.gdshaderinc`: code shared by all of them.
- `scripts/main.gd`: movement, camera, and default settings.

## Known limits

- It needs a graphics card with Vulkan, Direct3D 12, or Metal support.
- Block size is worked out from one cat's distance. Several filtered characters at
  very different distances would share that size until this is extended.
- The floor reflects the cat only, not the pillar or crate.
- Nothing has collision yet.
