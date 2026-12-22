# Mewcid

A place you walk into, where a cat lives and slowly builds a world of its own. Things in it are
seen through a filter that turns them into soft, slowly shifting blocks of color. The full idea is
in [docs/PLAN.md](docs/PLAN.md). **Steps 1 to 4 are built.** The cat does things:

- **Sculpts** from cubes, one at a time, at a marked-out work site
- **Draws** freehand at its easel, in a style that belongs to that one cat
- **Experiments** with physics: towers, dominoes, ramps, dropping things, changing gravity. It guesses first, and
  remembers what it learned
- **Acts** like things it has made, such as a whale or a snail
- **Furnishes** its place, wanders, rests, and looks at its old work

And it **feels**. Joy, calm, interest, energy, pride, company and safety move on sliding scales, always for a reason, and they
decide what it does next:

- Its **colors and posture** show its mood: blue and drooping when sad, red and glitchy when frustrated, gray when bored
- A **cloud of pixels** above its head settles into a rough icon when it decides on something
- It **seldom speaks**: only when a feeling is strong, when it needs something, or about what it loves. The words float up in
  pixel letters whose color and movement show the emotion
- It judges its own work, gives up on things, gets tired, sleeps and dreams
- It lives **in its own world**. It notices you when it can see you, briefly: sit quietly nearby and it slowly trusts you;
  run at it and it bolts
- Every world's cat has its own personality and taste
- It keeps a **notebook** on a stand near the easel

And it is **organized**, in its own way. It decides what belongs together (by subject, color, kind or feeling, each cat differently),
gives every place a name, a sign, a fence and a stone path to the middle, wants to complete its collections, and now and then steps
back and carries something to a better spot. What it likes to look at slowly changes its taste. The world has no edge, but it fills
up from the middle; only what is near you is drawn in full. When your computer is working hard (above 85%), the cat stops adding
and changes, moves and takes apart old things instead.

In the middle stands a **big computer** with a terminal and a giant screen on every side, and a beam of light you can find it by.
It shows the time, the date and a map. The cat likes to get up on the keyboard and tap nonsense; it learns to really use it in step 5.

Nothing uses the internet yet. Everything is saved when you quit.

![The cat pushing a tower over](docs/look_test.png)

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
| E | Read the notebook, or what the cat thinks of the thing in front of you |
| F3 | Show every feeling, and why |
| H or Esc | Menu with the look sliders; click the world to go back |
| F | Filter on/off, to see the plain models |

A sculpture takes the cat a few minutes. **Cat's pace** in the menu speeds it up if you want to see more, and
**Start a new world** begins again (the old world is kept as a file). **Copy settings** puts the current slider values on the clipboard.

## How it works

**Things** (the cat, sculptures) are plain white models turned into soft blocks:

1. Hidden cameras see them painted with overlapping patches whose colors were sampled from the
   reference picture and slowly drift.
2. Each thing gets its own block grid, sized by its distance, and that picture is averaged into it.
   Blocks fade in and out as things move and never pop.
3. The blocks are drawn over the scene with soft edges, a pale light on the left, a dark one on the
   right, and glow. The floor gets a mirrored copy.

Each thing has a `vivid` value: 1 is full glowing color, 0 is faded and grayish. Things fade slowly as the cat
moves on to newer ones. Only the cat uses every color.

**Furniture** has a quieter look: clean edges, one muted color, faint squares, no glow.
The **environment** (floor, walls, podiums) has no squares at all.

| File | What it does |
|---|---|
| `scenes/main.tscn` | The room and where everything stands |
| `scripts/soft_thing.gd` | Base for every thing: model parts, paint, `vivid` |
| `scripts/cat.gd` | The cat's model, walk, and **patch colors for each body part** |
| `scripts/cat_mind.gd` | What the cat does and when: choosing, walking, working, playing, acting |
| `scripts/feelings.gd` | Everything it feels, why, and how that shows and decides |
| `scripts/senses.gd` | What it notices about you |
| `scripts/thought.gd` | The thought above its head |
| `scripts/computer.gd`, `scripts/computer_screen.gd`, `scripts/computer_lights.gd` | The big computer in the middle, and what its screens show |
| `scripts/words.gd`, `shaders/words.gdshader` | Its floating words, and a style for each emotion |
| `scripts/journal.gd` | Notebook, stories, and the F3 screen |
| `scripts/ground.gd` | Who stands where: free plots, open paths, finding a way |
| `scripts/order.gd` | What belongs together, the places in its world, and where things look right |
| `scripts/world.gd` | Everything it has made, and saving |
| `scripts/tiles.gd` | Shows only what is near, and simpler shapes further away |
| `scripts/strain.gd` | How hard the computer is working |
| `scripts/design.gd`, `starter_designs.gd` | Turns a short recipe into cubes and checks that it can stand; the 14 starters |
| `scripts/voxel_piece.gd`, `work_site.gd` | A cube sculpture, whole or part-way; the outline, ghost and pile |
| `scripts/sketch.gd`, `canvas_board.gd` | Turns a picture into the cat's own pen strokes; the canvas |
| `scripts/play.gd` | Physics toys, and what the cat learns from them |
| `scripts/acting.gd` | How it moves when it pretends to be something |
| `scripts/furniture.gd` | Rug, bed, lamp, bench, shelf, stool, easel, blocks, notebook |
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

It tests the controls, designs, physics, feelings, a few hours of the cat's life at high speed, and saving. Add `-- 50 3` for 50
things made and random seed 3. `tools/capture.gd` saves pictures.

## Known limits

- It needs a graphics card with Vulkan, Direct3D 12, or Metal support.
- The nearest 62 things get the soft blocks; any beyond that are drawn plainly.
- The ground is flat, and the world is 60 by 60 metres.
