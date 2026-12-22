# Mewcid

A place you walk into, where a cat lives and slowly builds a world of its own. Things in it are
seen through a filter that turns them into soft, slowly shifting blocks of color. The full idea is
in [docs/PLAN.md](docs/PLAN.md). **Step 1 is built:** you can walk around, the cat strolls about and
looks at you, and every thing can be anywhere from dull to bright.

![The test scene](docs/look_test.png)

## Try it

1. Download **Godot 4.8** or newer 4.x (standard version, not .NET) from https://godotengine.org/download. It's one
   file, with nothing to install.
2. Download this project. On GitHub, pick the branch, then **Code > Download ZIP**, and unzip it.
3. Open Godot, click **Import**, choose `project.godot` in the unzipped folder, and open it.
4. Press **F5**.

| Control | Action |
|---|---|
| WASD or arrows | Walk |
| Shift | Run |
| Mouse | Look around |
| H or Esc | Menu with the look sliders; click the world to go back |
| F | Filter on/off, to see the plain models |

**Copy settings** in the menu puts the current slider values on the clipboard.

## How it works

**Things** (the cat, sculptures) are plain white models turned into soft blocks:

1. Hidden cameras see them painted with overlapping patches whose colors were sampled from the
   reference picture and slowly drift.
2. Each thing gets its own block grid, sized by its distance, and that picture is averaged into it.
   Blocks fade in and out as things move and never pop.
3. The blocks are drawn over the scene with soft edges, a pale light on the left, a dark one on the
   right, and glow. The floor gets a mirrored copy.

Each thing has a `vivid` value: 1 is full glowing color, 0 is faded and grayish.
Only the cat uses every color; other things each use one color family.

**Furniture** has a quieter look: clean edges, one muted color, faint squares, no glow.
The **environment** (floor, walls, podiums) has no squares at all.

| File | What it does |
|---|---|
| `scenes/main.tscn` | The room and where everything stands |
| `scripts/soft_thing.gd` | Base for every thing: model parts, paint, `vivid` |
| `scripts/cat.gd` | The cat's model, walk, and **patch colors for each body part** |
| `scripts/cat_stroll.gd` | Placeholder behavior until the cat gets its mind |
| `scripts/sculpture.gd` | A few test sculptures |
| `scripts/furniture.gd` | Rug, bed, lamp, bench, shelf, stool, easel, blocks |
| `shaders/solid.gdshader` | The quiet look of furniture and environment |
| `scripts/solid.gd` | A plain environment box with collision |
| `scripts/player.gd`, `player_body.gd` | You, and your reflection |
| `scripts/block_filter.gd` | Runs the filter for all things |
| `scripts/main.gd` | Connects everything; default look settings |
| `shaders/look.gdshaderinc` | Shared shader code, with a map of the steps |

## Checks

```bash
godot --headless --path . --fixed-fps 30 --script tools/check.gd
```

It tests the controls, collisions, and 20 minutes of the cat strolling. `tools/capture.gd` saves pictures.

## Known limits

- It needs a graphics card with Vulkan, Direct3D 12, or Metal support.
- At most 62 soft things can be visible at once.
- Nothing is saved yet, and the ground is flat.
