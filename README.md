# Mewcid

A place you walk into, where a cat lives and slowly builds a world of its own. Things in it are
seen through a filter that turns them into soft, slowly shifting blocks of color. The full idea is
in [docs/PLAN.md](docs/PLAN.md). **Steps 1 to 5 are built.** The cat does things:

- **Sculpts** from cubes, one at a time, at a marked-out work site
- **Draws** freehand at its easel, in a style that belongs to that one cat
- **Experiments** with physics: towers, dominoes, ramps, dropping things, changing gravity. It guesses first, and
  remembers what it learned
- **Acts** like things it has made, such as a whale or a snail
- **Furnishes** its place: rooms with walls and a way in, wide carpets along the ways it walks most. It wanders, rests, and looks at its old work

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
- The raccoon is an **architect**: he puts houses with roofs, windows, stairs and second floors around the places here, in a style he learns from pages and pictures. Say "build me a brick house for owls" in the chat and he does.
  He plans the whole city: an open square around the computer, four main roads out of it and side streets to the smaller places, each paved in a manner of
  its own, with gardens, plants that need water, big buildings and a small model of it all. You can watch every step
- They **really read**: they understand what people do in a text, with what and how, get curious, look it up, and sometimes ask the creator for it
- Small **nets in their heads learn** from what happens to them: what feels good when, what comes after what, which places are dear, where you go next, how to talk to you. Look at *Mind* in their app on the computer
- After a while a **raccoon** moves in: a second mind with its own likes, places and moods. They meet, help, show each other
  things, swipe, give presents and make up again
- **Anything can sprout.** When one of them reads about something people do (gardening, baking, kites, pottery), it takes the
  steps, the waiting times and the things from that page, makes a place for it and does it, again and again. No pastime is built in
- **It imagines.** It puts together what never was: a snail with a lighthouse on its back, an owl growing out of a teapot, a whale on
  wheels. Dreams become things. It tests small copies of what it made (does it roll? does it land on its feet?), and when it reads a
  story, it plays everyone in it
- **It is an artist.** It sees *how* a picture is made and tries to draw like that, and its own lines slowly change. Stories become scenes or
  rows of little pictures, lists of numbers become towers, and what falls, glows or bursts on a page can do so over its own things
- It keeps a **notebook** on a stand near the easel

And it is **organized**, in its own way. It decides what belongs together (by subject, color, kind or feeling, each cat differently),
gives every place a name, a sign, a fence and a stone path to the middle, wants to complete its collections, and now and then steps
back and carries something to a better spot. What it likes to look at slowly changes its taste. The world has no edge, but it fills
up from the middle; only what is near you is drawn in full. When your computer is working hard (above 85%), the cat stops adding
and changes, moves and takes apart old things instead.

In the middle stands a **big computer**, with a beam of light you can find it by. It shows the time and the date, until someone uses it. Then
it shows **the web, for real**: there is a full browser inside. The cat surfs with a mouse and a keyboard, reads, follows links, looks at pictures,
plays the daily Wordle, sudoku and Connections on their real pages, and brings home what it can't stop thinking about. A small thinking model on your own
computer decides where it clicks. You can sit down and use the browser too.

And **what isn't possible yet, they can ask for.** They read what people do with a thing, want to try it, and find that they can't. If you allow it,
a Claude Code session on your computer writes that one missing piece, and it comes into the running game. The animal notices, and tries it. To link it:
menu (H), **Settings, Link an AI**. How it works is in [the plan](docs/PLAN.md#asking-the-creator-what-isnt-possible-yet-built-claude-code-on-windows-still-has-to-be-tried-on-a-real-pc).

Everything is saved when you quit, in the folder `world` next to the game. Copy the whole game folder to another computer, and your world comes along.

![The cat pushing a tower over](docs/look_test.png)

## Try it on Windows

1. Download [Mewcid-Windows.zip](https://github.com/RayLx117/Mewcid/releases/download/newest/Mewcid-Windows.zip). You need this only once: from then on the game updates itself.
2. Unpack the whole folder and read `READ_ME_FIRST.txt`. Then start `Mewcid.exe`.

**Or with Godot:** get [Godot 4.8](https://godotengine.org/download) (standard version), download this project, run `tools/get_addons.sh` once for the
browser and the thinking model, open `project.godot`, and press **F5**. Without the add-ons everything else still works.

| Control | Action |
|---|---|
| WASD or arrows | Walk |
| Shift | Run |
| Space | Jump, higher if you hold it. In some corners you jump much higher |
| Mouse | Look around |
| E | Does what the small E box is on: pick up a thing, a drawing or small furniture, open the wheel in front of an animal (pet, give, talk, and whatever they learn), read the notebook, or use the computer (Esc gets you up again; the house brings you back to the search, the ribbon or Ctrl+D keeps a page, = shows what all three of you kept, and shows your page to the cat and the raccoon) |
| E, held | Build what a blue plan shows, block by block. Let go, and it waits for you |
| Left click | Place what you hold, where the green shape stands, also on top of other things. Red means something is in the way. R turns it |
| Right button, held | Throw it. The longer, the further |
| 1 to 5, mouse wheel | What is in your hand |
| Enter | Say something. If they understand it, they answer. Begin with "creator, " to ask for something this world can't do yet: "creator, i want a swing". "creator, yes" and "creator, no" answer what the animals wish for |
| R, empty hand | Read what the cat thinks of the thing in front of you |
| T | Touch a thing that reacts to it, or give it what it needs |
| B | Build with blocks. Click puts one, right click takes one, the wheel changes the color, B again when it's finished |
| C | Draw on a canvas. Hold to draw, right button rubs out, C again when it's finished |
| G | Do with a thing what they learned to do with it |
| X | Take away something you made yourself, or take a plan back that isn't finished |
| Y, N, 1 to 3, or typing and Enter | Answer when one of them asks you something. You never have to |
| H, Your look | Change what you look like: pieces, colors, sizes, something from the internet, or say it in your own words. You choose it for the first time while a new world is made |
| F5 | See yourself from behind, then from the front, then through your own eyes again. Ctrl and the wheel: how far away |
| F2 | Leave your body and be a camera that follows the cat or the raccoon, and keeps both it and what it is doing in the picture. The arrow keys switch between them, 1 to 5 change the view (follow, close, from above, its eyes, free), the mouse turns it, the wheel zooms. Walls and roofs in between fade away (not in the free one). Free: fly with WASD, Space up, Ctrl down, Shift faster. They can't see you meanwhile. F2 again and you are back |
| F3 | Show every feeling of the cat, and why. Again: the raccoon's |
| H or Esc | Menu: settings, back to the main menu, leaving. Click the world to go back |
| F11 | Full screen |
| F | Filter on/off, to see the plain models |

**Build anything you find.** Sit down at the computer and open **Printer** (or press the small printer in the browser's bar and click a picture
on the page). A picture, a 3D file (glb, stl, obj; also dropped onto the game), a word, or something that stands in your world already: say
whether it should be a picture on paper, a thing, something huge or a house, and print it. The sheet comes out at the corner of the computer.
Take it with E, click where it should stand, and hold E. You can also hand a plan to the raccoon or the cat, and they build it.

The game starts with the **main menu**: the world already goes on behind it, and you walk in from there. Under **Worlds** you can start a new one
and go back to earlier ones.

A sculpture takes the cat a few minutes. **Their pace** in the menu speeds it up if you want to see more, and
**Start a new world** begins again (the old world is kept as a file). Under **The look**, **Copy settings** puts the current slider values on the clipboard.

**Life goes on while the game is closed.** If you were gone for more than half an hour, they first live through some of the time you
missed. It takes a few seconds, you can read along, and any key lets you in right away.

What they believe about you comes only from what you do and answer in the game. It stays in the world file on your computer, you can read
it in the notebook, and the number keys rub it out again.

Drop a picture, a sound, some words or a 3D model on the window and it's a **present** for the cat. In the menu you can also open a
**mailbox**, so your own programs can tell the cat things. Where everything comes from is in [data/CREDITS.md](data/CREDITS.md).
How to test what the animals do on the internet: [docs/TEST_BROWSING.md](docs/TEST_BROWSING.md).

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
| `scripts/computer.gd`, `scripts/computer_screen.gd`, `scripts/computer_lights.gd` | The big computer in the middle, and its clock |
| `scripts/updates.gd` | New versions come in while the game runs: fetch, save, swap, start again, go back if it doesn't work. `tools/check_update.sh` tries it |
| `scripts/luck.gd` | How rare something is, from a page, becomes the real odds of a thing here. Every touch is a try, and somebody counts |
| `scripts/stuff.gd` | What a page says something is made of becomes its weight, bounce, grip and sound, and whether it breaks |
| `scripts/shelf.gd`, `shelf_list.gd` | Kept pages and history, shared by all three |
| `scripts/side_by_side.gd` | "Look at this", comparing the puzzle of the day, pages all three know |
| `scripts/web.gd` | The browser: who uses it, where animals may go, eyes and hands |
| `web/eyes.js`, `scripts/page.gd` | What can be seen on a page |
| `scripts/surf_log.gd`, `surf_test.gd` | What they did on the web, line by line (`surf_log.txt` next to the settings, it never leaves the computer), and a practice run in a world of its own, where both do nothing but surf: `Mewcid.exe -- --surf-test` |
| `scripts/surfing.gd` | One visit to the web: reading, deciding, clicking, and what it takes home |
| `scripts/brain.gd` | The small thinking model |
| `scripts/guesser.gd` | How it guesses words |
| `scripts/order.gd`, `halls.gd` | What belongs together, places and rooms, the way in, wide carpets between them |
| `scripts/sound_shape.gd` | What a sound looks like |
| `scripts/hand.gd` | How somebody else draws, seen in a picture |
| `scripts/air.gd`, `chart.gd` | What falls and flies over things; numbers as towers |
| `scripts/pixels.gd` | Turns a picture it saw into its own squares |
| `scripts/gate.gd` | What may come in |
| `scripts/reader.gd`, `cards.gd`, `body_plans.gd` | Understands what a page is about, and what that looks like in cubes |
| `scripts/pastime.gd`, `practice.gd` | Reads out of a page how people do something; how an animal takes that up |
| `scripts/imagining.gd`, `vision.gd`, `show.gd` | Its own ideas, things nobody has ever seen, and plays |
| `scripts/architect.gd` | How the raccoon builds: measuring, drawing, asking, building, knocking, opening; and the cat asking him for rooms |
| `scripts/manner.gd` | A way of building, and how a page or a picture changes it |
| `scripts/blueprint.gd` | Turns a plan into the blocks of a building |
| `scripts/buildings.gd` | All buildings and building sites |
| `scripts/company.gd` | What the cat and the raccoon do with each other |
| `scripts/your_hands.gd` | What you do yourself: building, drawing, answering |
| `scripts/with_you.gd` | How they take you: watching, guessing, asking, what they believe about you, presents |
| `scripts/petting.gd` | Your hand on its fur: what it likes, what it doesn't, and when it's enough |
| `scripts/sounds.gd`, `ambience.gd` | Every sound, made in the game: voices, purring, steps, and slow notes from the tunes they found online |
| `scripts/settling.gd`, `flooring.gd` | How a world gets lived in: floors, faraway places, old things taken up again |
| `scripts/away.gd` | Life while the game is closed |
| `scripts/guess.gd` | Compares what you make with the outlines of things it knows |
| `scripts/days.gd` | Days, habits and hobbies |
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
- The ground is flat.
- The browser and the thinking model have only been tried in parts so far, not yet together on a real PC.
