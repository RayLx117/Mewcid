# Mewcid: the plan

A place you walk into, not a game you win. A cat lives there. It gets interested in real
things from the internet, builds and paints its own versions of them out of voxels, gets
bored, gets sad, changes its mind, and slowly turns an empty world into its own.

## The core rules

Everything we add has to serve at least one of these, and break none.

1. **It feels.** Everything that happens leaves a mark on it, and the mark has a cause.
2. **It wonders.** It has questions of its own, guesses, tries, and can be surprised.
3. **It does things.** Making objects is only one of them. It also plays, experiments, acts, rests, tidies, watches.
4. **It is organized.** Things have a place, and the place has a reason. This is what keeps chaos from being noise.
5. **It learns.** What it likes and knows comes from what it lived through, so no two cats end up alike.
6. **It is free, but it can't break itself.**

New ideas go on the list in section 11 first. We finish one mechanic at a time, foundations before details, and
come back to each one later to take it further.

## 1. The rule that holds it together

**Color is how much the cat cares.**

Every *thing* has the soft color squares, on a scale from dull to bright:

- The cat, what it is working on, and what it loves are bright and glowing.
- Things it has lost interest in fade: grayer, darker, softer colors, but never fully plain.
- If it returns to an old piece, the brightness comes back.
- Only the cat wears every color. Each thing it makes has its own small color family, so pieces
  look different from each other and the cat always stands out.
- **Furniture** has a quieter look: clean edges, one muted color, faint squares, no glow.
- **Nothing from outside is shown as it came.** Anything found online is rebuilt from the cat's own cubes, keeps
  only the main colors it is known for (nudged to fit this world), and goes through the same squares as the cat.
  You should never be able to tell where something came from.
- The **environment** (ground, walls, podiums) has no squares. It is the place, not a thing in it.

Nobody has to explain this to the player. You can look across the world and see what
mattered to it.

## 2. How the cat works

Four layers. Only the last needs an AI service, and the cat still lives without it.

### Body
Walking, looking, sitting, sleeping, carrying and placing blocks. Code we write.

### Feelings
Everything is a sliding scale, never an on/off switch, and there are four kinds:

| Kind | Scales | How fast it moves |
|---|---|---|
| **Right now** | sad to joyful, calm to restless, bored to fascinated, tired to awake, ashamed to proud, lonely to content, scared to safe | Minutes |
| **Who it is** | cautious to bold, messy to tidy, selfish to compassionate, stubborn to easygoing, private to open, serious to playful | Weeks; starts random in each world |
| **About you** | trust, warmth, curiosity about you, gratitude, hurt, missing you | Days |
| **About everything else** | interest, fondness, pride, frustration, nostalgia: kept separately for *each* piece, place and subject | Hours to days |

What makes them feel real:

- **Every change has a cause**, for example "frustrated: the lighthouse fell short twice". No cause, no change.
- **They mix.** It can be proud of a piece and sad to finish it, or fond of you and still hurt.
- **They affect each other.** Tired makes it less patient. Trust makes it more open.
- **They fade at different speeds.** Annoyance goes quickly; hurt and trust go slowly.
- **Who it is bends how it feels.** The same failure makes a stubborn cat try again and a cautious one hide it.
- **They change what it does**: what it builds, where it walks, how close it comes to you, what it asks.

You never see the numbers. You read them from its color, movement, work and notebook. A hidden
screen shows them all while we are building, so we can check that they make sense.

The strongest feelings blend into a mood:

| Mood | Typical cause | What you see |
|---|---|---|
| Curious | A new interest | Brighter; patches shift a little faster |
| Focused | A build is going well | Steady color, few glitch lines |
| Proud | Finished something it likes | Warm glow that spreads to the piece |
| Frustrated | A build keeps failing | Red shift, jittery blocks, more glitches |
| Sad | Gave up on something it loved; alone too long | Blue shift, slower, dimmer |
| Bored | Same kind of thing too often | Color drains toward gray |
| Asleep | Low energy | Very soft blocks; dreams mix old interests |

The mood tints the cat most, and the world around it a little.

### Memory and taste
- Everything it saw, made, abandoned and felt is saved.
- Each world starts with a random personality: favorite shapes, colors, sizes and subjects,
  how patient it is, how tidy it is.
- Taste changes with experience. Success with towers makes it like tall things.

### Imagination (the AI part)
Asked only at big moments, never every second:
1. **Choose:** "Here are three things you found, your mood and your memories. Which one, and why?"
2. **Design:** "Describe how you'd build it."
3. **Reflect:** "It's done. What do you think, and what does it remind you of?"

Everything between those moments is ordinary code. That keeps it free or close to it, and
it means a lost connection never freezes the cat.

## 3. The internet as a dice roll

A truly random web page is usually spam, a login screen or something nasty. A random
Wikipedia article is safer, but very many are minor athletes and small villages. So:

1. **Roll** from Wikipedia's "Vital articles", about 50,000 subjects picked by people as the
   ones that matter: animals, machines, buildings, foods, myths, ideas. About 1 roll in 10
   comes from all of Wikipedia instead, for real surprises.
2. **Filter** out real people, violence, tragedies, adult topics, and lists.
3. **Offer three.** The cat picks using its taste and mood.
4. **Wander.** The next idea often comes from a *link inside the last article*: lighthouse, then lens,
   then eye, then owl. This is what makes the chaos make sense, because each idea has a path back.
5. **Jump** when it is bored: a fresh roll, somewhere new.

**The idea list ships with the game**, and only the chosen subject is looked up online, a few
small requests per idea. Wikipedia limits how fast programs may ask, and it refused most
requests in a December 2026 test from a shared cloud machine. This way the cat never waits on it.
Looked-up pages are kept, so with no connection it wanders through what it already knows.

Rolls lean toward things with a shape. An unweighted roll of the astronomy list gave gems like "Eagle Nebula"
and "Life on Mars", but also "Luminosity distance".

Abstract subjects are allowed. "Gravity" or "Tuesday" can't be copied, so the cat has to
invent something. Those may be the best pieces.

Each world has its own seed. The internet changes, so every roll is also saved, and a world
always remembers exactly what happened in it.

### The big computer
The heart of step 5, and maybe of the whole game: a huge old terminal in the world. When the cat is curious, it walks
over and *uses* it. Everything it does online happens here, on a giant screen, **live and real**: what it types, the page it
found, the picture loading, the link it follows, the moment something catches its eye. Then it walks off and makes something of it.

**It stands in the middle of the world** (built; it does nothing yet). A tower with a terminal on each side, a giant screen above
each one, and a beam of light into the sky, so you and the cat can always find it. All four giant screens show what the
cat is looking at. Every side has its own color, so you know where you are. A first idea for the terminals, one job each: *Look*
(search and read), *Play* (daily puzzles), *Map* (its world from above, already real) and *Days* (the calendar, already real).

- **The screen shows the real thing in the game's own look.** The cat reads through the services below, and we draw the page
  ourselves. That is light, safe and fits the style. A true web browser on a surface in the world also exists as free add-ons
  for Godot 4, on computers only. It would make the game bigger and open the door to anything on the web, so it's a later extra, for approved sites.
- **A light touch on the screens.** Web pages get a very subtle version of the game's look: slightly bigger pixels, a hint of the
  colors, faint lines, soft edges. Never so much that text or pictures get harder to see, and it can be turned off.
- **When nobody uses it, it's a clock** (built): the real time and date, so the cat gets a sense of the days.
- **It already likes pressing the keys** (built): it gets up on its hind legs and taps, and the screen shows the nonsense it typed.
- **It knows what day it is**, from the real calendar. A new day is an event it can feel something about.
- **Hobbies grow by themselves.** Anything it enjoys several times, online or not, can become one. It then looks forward to it,
  does it daily, keeps a streak, is upset when it misses or fails, and may one day lose interest and drop it.
- **Dailies it could love**, each real and new every day: a word puzzle, a chess puzzle (Lichess offers its daily one without an
  account), NASA's picture of the day, Wikipedia's article of the day and "on this day", the weather, the moon.
- **The answer becomes a seed.** The word was "crane"? It may look up cranes, then build one, act like one, or be cross because it lost.

**About Wordle:** the cat gets a daily word puzzle of its own, with its own name and look, that it truly has to guess, getting better
over time. Not the real Wordle: The New York Times has had hundreds of copies taken down, and says it objects to use of the name and
copyrighted gameplay, not to similar word games. Its rules for programs playing on its site still need checking.

### Understanding what it found
Today the 14 starter subjects have hand-written shapes, colors and movements. That can't scale to random
subjects, so everything that comes in is first turned into one **understanding card**, in the same format for all:

| On the card | Where it comes from | What the cat uses it for |
|---|---|---|
| What it does: swims, spins, crawls, burns, floats | Action words in the article | Acting like it, moving parts |
| How big, heavy and fast | Facts in Wikidata, words like "slow" or "giant" | Movement, size, experiments with it |
| What it looks like: shape words, main colors | The article and a free picture | Sculpting and drawing |
| What it sounds like | Sound words | Noises and tunes |
| Where it lives, what it goes with | Links and categories | Scenes, sections, the next idea |
| How it feels: calm, dangerous, sad, silly | Tone of the words | Mood, and how it feels about it |

- **Without an AI**, a word list turns action words into movement: "swims" becomes weaving and gliding, "rotates"
  becomes turning. It covers common actions and will be rough or empty for some subjects.
- **With the AI**, it writes the card and invents the movement itself, as the same few numbers `acting.gd` already uses.
- Anything on the card can be wrong. A cat that misunderstands something is part of the charm.
- Cards are kept, so it knows that subject for good, and can mix two of them: a snail that spins.
- The text is only ever read for information. Nothing from the internet is run as code.

### Online senses: many services, one switchboard
The cat never asks for a service by name. It has a **need**, and a switchboard finds who can fill it:

| Need | Who could answer | Then in the world |
|---|---|---|
| A subject | Built-in list, Wikipedia, a museum object, a book title, a living creature | A new interest |
| Facts for the card | Wikipedia, Wikidata | Movement, size, weight |
| Something to look at | Met Museum, Openverse, Wikimedia Commons, NASA | A drawing, colors, a painting |
| A shape | Poly Haven, Poly Pizza | Rebuilt in cubes |
| A sound | Freesound, Openverse audio | A noise, a mood |
| Something happening right now | Weather, earthquakes, where the space station is, the moon | Rain, a tremble, a light crossing the sky |
| A link between two ideas | Wikipedia links, a word-association service | The next idea, a strange mix |
| "What would I do?" | The AI, or its own feelings and memories | An event |

- **It picks** among those that can fill the need, by mood, by what worked before, and by whim. If one fails or
  is slow, the next one is tried, and in the end it uses what it already knows. Nothing ever waits on the internet.
- **They work together.** Earthquake far away, so what is an earthquake, so a picture of one, so a shaking tower
  experiment, so a drawing of the fallen tower.
- **Adding a service is small**: one short file that says what it can answer, its limits, its license, and whether it needs a key.
- **Only a fixed list of services.** Never random addresses. Answers have a size limit, are checked, and are only
  ever data. Nothing about you or your files is sent. Every service can be turned off in the menu.
- **Polite.** Each has its own daily limit well under what is allowed, and answers are kept so nothing is asked twice.

Looked up in December 2026, to be checked again when each is added:

| Service | Key | Limit | If the game is sold |
|---|---|---|---|
| Met Museum (art) | None | 80 a second | Fine for its public domain pictures |
| Openverse (free pictures, audio) | None | Limited, amount not confirmed | Depends on each picture's license; filter for it, give credit |
| Wikipedia, Wikidata | None | About 200 a minute | Fine with credit |
| Open-Meteo (weather) | None | 10,000 a day | Needs a paid plan |
| NASA | Free key | 1,000 an hour; 50 a day without one | To check |
| Freesound | Free key | To check | Needs permission |
| Datamuse (word links) | Needed from January 1, 2027 | 100,000 a day | Reportedly needs an agreement |
| iNaturalist (living things), USGS (earthquakes), space station position | To check | To check | To check |

**Asking "if you were this cat, what would you do?"** Google's search page can't be used for this: Google forbids programs
from sending it searches, and there is no official way to get its AI answers. The same idea works through the Gemini API, which can
also look things up with Google Search. We send who the cat is, how it feels, what it just saw, and the list
of things it can do. It answers with an **event built only from those things**: "startled by the tower; circle it twice; build a smaller one
beside it; feel protective". The game checks it, then plays it out. So the answer can be anything, and still can't break the world.
The search part has its own limits (listed as 5,000 free a month on newer models, but developers report free keys being
refused), so the cat uses it rarely, and plain thinking most of the time.

## 4. How it makes things

| Method | How it works | Cost | Use |
|---|---|---|---|
| **Designs it** (main) | The AI returns a short recipe of simple shapes: boxes, domes, cones, mirrored parts. Our code turns that into voxels. | Free allowance, or roughly a cent | Most sculptures |
| **Paints it** | Shrinks a freely licensed picture to a small grid in the cat's own palette, or the AI draws the grid. | Free | Paintings |
| **Finds it** | Downloads a free 3D model and rebuilds it in voxels. Poly Haven has about 520 and needs no account; Poly Pizza reportedly has over 10,000 and needs a key. | Free for hobby use | Rare "found objects" |
| **Remixes it** | Bends, stacks, recolors or merges its own old pieces. | Free, works offline | Dreams, moods, no connection |

Why recipes and not AI-made 3D model files: recipes are tiny and cheap, match the voxel
style, can be built **piece by piece while you watch**, and can go wrong in charming ways.

Every design is checked before building: does it stand up, does it fit, is it more than a
lump? A bad one becomes a failed attempt, which the cat has feelings about. Failure is
part of the story, not an error message.

The **starter pack** has 14 subjects made by hand, each coming out a little different every time, so
none of this needs an AI key.

### It is an artist, not only a builder
The same interest can come out in many ways. Which one depends on its mood, its taste, and what it did last.

| Way | What it does |
|---|---|
| **Sculpts** (first version built) | Cube by cube |
| **Draws** (first version built) | Freehand, on canvas. It looks at a picture, finds the shapes, and redraws them with its own strokes: outline, hatching, darker lines. Every cat has its own hand, chosen once: shaky or sure, tight or loose, careful or careless. The style should also grow with practice, and spread to paper, walls and floors |
| **Performs** (first version built) | Pretends to *be* something: swims like a whale, creeps like a snail, stands like a cactus. Later: whole scenes with props it made, dances, little shows with light |
| **Recreates a scene or a motion** | A storm, a train arriving, a tide, a football match, a volcano, using moving parts, toys and light |
| **Makes effects** | Rain of squares, drifting lights, patterns on the floor, a sky that changes |
| **Makes sounds** | Small tunes and noises that belong to a piece or a room |
| **Writes small programs** | Not real code, but a tiny safe language of its own: "when someone walks by, light up", "turn slowly", "copy that movement". It builds contraptions and toys that keep working by themselves |
| **Calls something online** | From a fixed list of free, safe services: today's weather, a picture of space, where the space station is, a random fact, the moon's phase. It turns the answer into something in the world. If a service is down, it shrugs and does something else |

### Playing and experimenting (first version built)
The cat has real physics toys and is curious about them. It picks something it can't predict yet, sets it up, wonders,
makes a guess, tries it, and compares. Surprised, it hops and often tries again or changes something. Once it
can predict the result, it gets bored of it. What it learns is saved.

Built so far: towers, dominoes, a ball on a ramp, dropping light and heavy things, and changing gravity.
Further: seesaws and catapults, chain reactions, swings, balancing, bridges that may not hold, floating and sinking,
magnets, bounce, ice, wind, knocking over its own old work and minding or not minding, inventing its own
experiments out of toys, and using what it learned when it builds.

## 5. Watching it think and work

### Thinking
When an idea lands, the cat stops, tilts its head and looks up at nothing. Its patches swirl
slowly. A small, blurry shape made of the same soft blocks forms above its head.

- The shape is a **hint, not a label**: a rough outline of the subject, never text.
- It starts as a smudge and gets a little clearer as the cat becomes sure.
- It flickers between shapes when the cat is torn between ideas, and falls apart when it drops one.
- While the cat walks around, the shape trails behind it faintly and comes and goes.

**When it decides**, the cloud of pixels settles into a rough icon of what it landed on. Usually it then acts on it; now and
then it lets it go. **It seldom speaks**: only when a
feeling is almost too much, when it needs something from you, or when it can't help sharing something about what it loves.
Everything else is for you to guess from what it does. Words appear in pixel letters above its head, line under line, float up
and crumble away. How they look is how it feels: plain white for simple things, a rolling rainbow for ideas, a bright burst for
surprise, slow sagging blue when sad, shaking red when angry, small and trembling when scared, bouncing gold when happy, dim
and slow when sleepy. The words are hand-written for now; from step 6 the AI can find its own.

### Work sites
You can tell from a distance that something is being made somewhere:

- The cat paces out the spot, then marks the ground with a faint glowing outline.
- A pale ghost of the plan hovers there, incomplete and slightly wrong.
- A small pile of loose blocks appears beside it, and the piece rises bit by bit.
- If the cat leaves for a while, the site stays, dimmer. If it gives up, the site goes gray and
  either stays as a ruin or gets cleared, depending on the cat.

### Pace
Slow enough to be calm, busy enough to be worth watching. Starting points, to be tuned by eye:

| Moment | Roughly |
|---|---|
| Wandering and noticing things | 1 to 4 minutes |
| Thinking an idea over | 20 to 60 seconds |
| Small piece | 5 to 10 minutes |
| Big piece | 30 minutes or more, over several visits |

It takes breaks: steps back to look, naps, fixes a block, gets distracted. It works on one main
piece at a time, with at most two others left waiting.

## 6. The world

### An organized cat
It has a system, it is its own, and it gets better at it.

- **It knows what belongs together.** Every pair of things has a closeness, from subject (whale and boat), color, size,
  kind (drawings with drawings), when they were made, and how it felt about them.
- **Sections.** Close things become a section with a purpose: a sea corner, a gallery of drawings, a play yard, a quiet spot.
- **Walls, paths and space.** It puts up low walls and dividers between sections, lines things up along walls, keeps
  the middle open, leaves clear paths, and gives its favorites room to breathe.
- **It rearranges.** Now and then it steps back, looks, and moves something because it would sit better elsewhere.
  Outgrown sections get split, and thin ones get merged.
- **It learns its own taste.** Every layout is scored on a handful of qualities: closeness to related things, lined up or loose,
  open or cozy, symmetry, color harmony, wall or center, clear views. Each cat weighs these differently. It
  notices what it keeps coming back to and enjoys, and the weights shift. A tiny brain: a few dozen numbers,
  no internet, saved with the world, and you can watch its taste drift over weeks.
- **The computer is the middle.** The cat likes to keep ways open from it in all directions, and lays its world out around them.
  Between them it thinks in **loose plots**: a sketch of what goes where, not a grid it must obey. It has a reason for each choice
  ("the sea things are by the blue side"), bends its own plan when something fits better, and makes side paths when a part fills up.
- **It grows outward.** The world has no end, but the cat starts beside the computer and only goes a little further when the near
  plots are full. A quiet spot further out is a rare, deliberate choice.
- **It must stay light, however much it makes.** The world is kept in square tiles. Near you: everything. Further away: simpler shapes.
  Far away: only a dot on the map, though the cat still remembers it. Tiles load a little at a time as you walk. The cat also
  keeps house: it stores, recycles or merges old things it no longer cares about. We test this with worlds of many
  hundreds of things before calling step 4 done.
- **It knows what the computer can carry.** The game is made for a medium PC, and may get heavy late on, when there is a huge
  amount in the world. It measures how hard the computer works. Past 85% the cat stops adding: it moves, repaints and takes
  apart old things it no longer needs, and only makes something new where something old went. A light PC simply gets there
  sooner, and can always start a new world.
- **It cares about the result.** A mess it made bothers a tidy cat. A well placed piece pleases it.

### The rest

- Starts as one empty studio on the checkered floor.
- When several pieces belong together, the cat founds a room for them. When it wants a
  change, it walks somewhere empty and starts over.
- A tidy cat sorts and labels. A messy cat leaves piles. Both come from its personality.
- It furnishes. It picks a spot for each thing it likes to do (a nap corner, a painting corner, a
  workbench) and brings in rugs, lamps, shelves and seats that suit its mood and taste. It uses
  them too: it sleeps in the bed, paints at the easel, and puts small pieces on the shelf.
- It revisits, repairs, extends, moves or knocks down old work.
- Everything is saved. When you come back, it has done a sensible amount while you were gone.

The whole place is the cat's to shape: floors, walls, paths, hills, light and sky color, as well as sculptures.

**You** walk around in first person. You can watch, sit nearby, pet it, and leave it a gift: a
block, or a single word it may or may not care about. You can't give it orders.
It gets used to you over time.

A **notebook** in the world holds its short notes, so you can find out why something exists.

### You and the cat
Mostly you observe. **The cat lives in its own world and never feels it has to socialize.** It is absorbed in its interests,
goes deep into them, likes its own routines, and is content alone. You get a brief, honest moment of attention, then it goes
back to what it was doing. Sitting near you without looking or talking is how it shows it likes you. It says what it means.
It is never cold or a joke for being this way: it cares a lot, in its own way.

- **You can do what it does.** Place cubes, draw on a canvas, stack toys and knock them over, act things out,
  move furniture. You are another being in the same place, with the same tools, not a menu above it.
- **It only knows what it sees.** It notices you when you're in its view and near enough. If you build something
  behind its back, it finds it later and wonders where it came from.
- **What you do can catch its interest.** It comes closer, watches, guesses what you're making, and may join in, hand
  you a cube, copy it, make its own versions, or answer it with something else. Or it isn't impressed.
- **You influence, it decides.** What you do adds to its interest in a subject, more if it trusts and likes you. Its
  own moods and interests still carry most of the weight, so it is never your puppet. How much sway you
  have is a scale, and it differs in every cat.
- **It respects what's yours**, mostly. It asks before changing your things, unless it's in that kind of mood.
- **It asks what you have.** Early on, the game asks what you could share: pictures, 3D models, sounds,
  writing, or an AI key. All of it is optional, and you can change it any time.
- **You can hand it files.** Drop one into the game and it appears in the world as an object the cat
  can find, inspect, love or ignore. A photo might become a painting, a model a sculpture, a sound a mood.
- **It asks its own questions.** No written list. Each question grows out of what it is making, feeling or
  wondering about at that moment, such as asking whether you ever finish things after abandoning a tower.
- **It learns who you are** from your answers, your gifts, what you stop to look at, and how you treat it.
  It keeps beliefs with a sureness scale, can be wrong, and changes its mind.
- **It gives back.** If you keep doing something for it, it notices and does something for you in its own
  way: a piece based on what it knows about you, a room it made for you, or saving you a spot while it works.
  It is never a fixed reward for a fixed number of gifts, and a selfish cat may take its time.
- **You can see and erase what it knows about you** at any time. It stays on your computer, and the game
  asks before any of it goes to an online AI.
- **You are a resource, now and then.** Out of nowhere it may walk up and ask for a picture, a color, a word, a choice
  between two things, or something moved, and then walk off with it. **How comfortable it is with asking grows with your
  relationship**: a stranger is hardly ever asked, and only small things; later it asks more easily, for more personal things
  and for your opinion, and it treasures what you give more. Saying no is fine, and it remembers how you said it.
- **It asks for things.** Only for kinds of things you said you have, and only for a reason: "I'm making an
  owl. Do you have a picture of one?" It asks rarely, through its thought shape and a short note.
- **It remembers.** Gifts it loved make it trust you. Being ignored now and then is fine; it finds another way.
- **Your files stay yours.** The game never searches your computer. It sees only what you hand it, keeps
  a copy on your computer, and asks before sending any of it to an online AI. Only known picture, model,
  sound and text types are accepted, with a size limit.

## 7. Free, but it can't break itself

The cat decides **what** it wants. A separate, strict builder decides **whether and where** it can
happen. The AI never touches the world directly; it can only make requests.

- **Reserved plots.** Before building, the cat claims an area with a margin around it. Two pieces can't
  claim the same space, unless the cat chooses to extend or merge an old one on purpose.
- **Checked before the first block.** Size limits, no overlap, stands up, and a clear way in and out.
- **Paths stay open.** A block that would wall in the cat, you, or a doorway is refused.
- **Never stuck.** If the cat makes no progress for a while it tries another route, then backs off,
  then abandons the task. As a last resort it naps and wakes somewhere safe.
- **Every job can stop at any moment** and either resume or be cleaned up, block by block.
- **Bad AI answers are harmless.** Wrong or missing answers are thrown away and it uses its own ideas.
- **Safe saves.** Regular saves with several older copies, so one bad save can't lose a world.
- **Limits** on blocks and glowing pieces near you, so a busy world stays smooth.

Each of these gets an automatic test, and worlds are run at high speed for many simulated days
to catch problems before you ever see them.

## 8. What it costs

Prices and limits change; these were looked up in December 2026.

- **A Gemini subscription does not cover this.** Google bills the API that programs use
  separately from the subscription.
- **There is a free API allowance.** Google doesn't publish the number. Developers report about 500
  requests a day on Flash-Lite and about 20 on Flash. We'd use Flash-Lite, and only a few
  dozen requests an hour.
- **If paid:** at $0.30 per million tokens (word pieces) sent and $2.50 per million received, my estimate for 8 sculptures and 60
  small thoughts is **under 20 cents an hour**. A hard daily limit will be built in.
- **Alternative:** a small AI model running on your own computer. Free, private and
  unlimited, but designs will be weaker and it needs a decent graphics card.

The brain is a plug-in part: Gemini, a local model, or none. We can switch without
rebuilding the cat.

### Rules to respect
- Google's terms require API users to be 18 or over, and bar apps aimed at or likely to be used by
  under-18s. They also describe the API as being for professional use, not consumers.
- On the free allowance Google may use what is sent to improve its products. We'd send only the
  cat's thoughts, plus any word you gift it.
- **Looks fine for building this for yourself, but not for selling as it stands.** A sold version should work fully
  without Gemini: its own ideas and designs first, with an AI on the player's computer as an extra. Your
  key must never be inside a copy that other people get. We build with that in mind from the start.
- Wikipedia text and most pictures need credit. The game will keep a credits list automatically.
- Your key stays on your computer, outside the project, and never goes to GitHub.

## 9. Build order

Each step ends with something you can open and judge. The foundations come first. A step that is done can
still be deepened later; section 11 holds what comes next for each.

| Step | What gets built | It's done when |
|---|---|---|
| **1. Walk in** (built) | First-person view. The filter works on many things at once, each from dull to bright, in a plain environment. | It looks right up close and far away |
| **2. It does things** (built) | Sculpting from cubes, work sites, freehand drawing, furnishing, physics experiments, acting, safe saves | You watch it work at a nice pace, quit, come back, and it's all there. Long automatic runs never overlap things or trap the cat |
| **3. It feels and wonders** (built) | All the feeling scales with causes, moods, personality, boredom, the thinking pose and blurry thought shape, the notebook. Feelings choose what it does | You can tell its mood, and roughly what is on its mind, from across the room, and the notebook says why |
| **4. It is organized** (built) | Paths and loose plots around the computer, relations between things, sections, walls, rearranging, taste that learns, an endless world in tiles that stays light | You can tell the sections apart without being told, two worlds are laid out differently, and a world with hundreds of things runs as smoothly as a new one |
| **5. It gets curious** | The big computer, days and daily hobbies, its own word puzzle, the internet dice roll, filter, the switchboard with its first few services, understanding cards, wandering from idea to idea | You can stand at the screen and follow what it finds, and next day it comes back to its hobby. 100 rolls in a row give a chain that is odd but followable, and for most subjects that move, the cat acts them out in a fitting way that nobody wrote for it |
| **5b. It isn't alone** | The raccoon (his body is built): the same kind of mind with its own feelings, taste, job and memory. Friendly and unfriendly meetings, working together, and now and then making the opposite of what the cat makes | You can tell the two apart by what they do, without looking at them, and how they get along changes over days for reasons the notebook gives |
| **5c. Anything can sprout** | A groundwork for pastimes: the game only knows general rules (things that change with time, need care, react, can be gathered), and what they read online decides which pastime grows out of them | They read about something people do, such as gardening or baking, and it becomes a real, lasting activity with its own place, steps and results, though nobody built that activity into the game |
| **6. It imagines** | The AI brain: "what would I do?" events, choose, design, reflect, and invent acts and experiments | It builds something nobody prepared, and you can recognize most of them |
| **7. It is an artist** | Drawing from real pictures, found 3D models rebuilt in cubes, scenes, effects, small programs, sounds, online services | Two interests in a row come out in completely different forms |
| **8. It knows you** | Building, drawing and playing yourself; the cat noticing, joining in and making its own versions. Its own questions, learning about you, handing it files, requests, giving back | You build something in front of it and it reacts in a way that fits its mood. You give it a photo and it makes something of it, or clearly doesn't care |
| **9. It lives on** | Rooms and new places, revisiting old work, life while you're away | A world left running for hours looks lived in |
| **10. Polish** | Sound, petting, menus, long unattended tests | You'd show it to someone |

Steps 3 and 4 come before the internet because everything later leans on them: feelings decide *what* it does,
and order decides *where*. Both work with no connection and no key.

At step 9 many worlds can be run quickly without graphics and compared, to prove that every
world turns out different and none gets stuck.

### What is needed from you
- **Steps 1 to 5:** only your opinion on how it looks and feels.
- **Step 6:** a free Gemini API key from Google AI Studio, typed into the game on your computer. Never paste it in chat.
- **Step 7, optional:** a free Poly Pizza account.

## 10. What could go wrong

- **Up to 62 soft things can be drawn at once.** Each now has its own block size, which was the biggest
  unknown and works. In a fuller world the nearest 62 get the squares and the rest are drawn plainly; far away the difference is small.
- **AI sculptures may look like lumps.** We test this early in step 6 with about 30 subjects before
  building on it. Fallbacks: let it correct its own design once, or use more found objects.
- **Wandering from idea to idea is not proven yet.** Wikipedia's limits stopped the first test. It gets
  tested properly in step 5. Wikipedia also asks programs to give a contact address, so we need to
  choose one that isn't personal.
- **Truly unscripted questions need an AI.** Without one, the cat builds questions from its real memories
  and feelings, which stays personal but is less surprising. An AI running on the player's own computer closes that gap.
- **It could feel random instead of alive.** Causes, memory and followable idea chains are the cure.
  They matter more than how clever the AI is.
- **Speed.** Still untested on a real graphics card.
- **Voxels.** We only need gallery-sized pieces, so we write a small system of our own and avoid
  depending on a large add-on.

## 11. The idea list

Where new ideas wait, in the order the build steps need them. Nothing here is forgotten, and nothing here interrupts a step.

**For step 3 again, feeling and wondering** (built: noticing you, being startled, showing off, dreams, open questions)
- Wondering out loud: a thought shape showing what it *expects* to happen, then what did
- Special interests: one subject at a time that it can't stop returning to, knows everything about, and works into everything
- Superstitions: it links two things that happened together, and may be wrong
- Little rituals that grow by themselves, such as always circling a finished piece
- Embarrassed after a fall; sulking with its back to you; making up afterwards
- Favorite spots, a favorite toy, a comfort object

**For step 4 again, order** (built: named places with signs and fences, paths laid and worn, collections, a corner for failures,
swapping and stepping back, repainting, taking apart, a map drawn by hand)
- A shelf for small things; tiny copies of big pieces
- A quiet spot far out that it tells nobody about; a place just for you
- Places that change with its life: a sad corner it avoids, a place it stops visiting and later finds again
- Rows by size or color that it has to redo because one thing doesn't fit
- Bridges and platforms, so the world also grows up

**For step 5b, the raccoon** (his body, walk, sniffing and paw rubbing are built, see `scripts/raccoon.gd`)
- As colorful as the cat where a real one is gray, black where a real one is black. Black eyes with one tiny sparkle.
- Shows his moods the same way: tint, posture, thoughts, pixel words. Also a little in his own world, but in another way:
  the cat plans and sorts, he rummages, carries things around, washes them, and hides favorites
- **Opposites, once in a while:** he sees what the cat makes and makes its counterpart: moon and sun, tall and flat, one loud
  color and a quiet one, a tidy row and a heap. Not a rule, more a habit that comes and goes with his mood
- **Together:** one holds, one stacks; passing cubes; a drawing half each; a tower with alternating taste; an act for two;
  racing each other; sitting back to back; one asks, the other brings
- **Not so friendly:** borrowing without asking, moving something the cat had just put straight, sulking at opposite ends,
  both wanting the computer, a stolen cube and a chase, then a gift left at the door to make up
- How they feel about each other is a set of scales like those about you, so a friendship has a history
- They notice each other the honest way: only what they could really see. Each keeps its own notebook; they don't always agree
- He's awake at night more. His own corner, his own path, his own idea of tidy

**For step 5c, anything can sprout**
- The idea: gardening should be possible, but not built in. The game ships only general building blocks. A page about something people
  do is read for its actions, things and order, and that becomes a **pastime card**, in one format for all, as acts and designs already are
- **The building blocks**
  - *Stages:* a thing goes through forms over real time: seed, sprout, flower; dough, loaf; egg, chick; sketch, painting
  - *Needs:* something runs low and asks for care: water, warmth, turning, feeding, dusting, company
  - *Actions:* what to do to it, from the verbs on the page: dig, pour, stir, stack, polish, fold, wind up, listen, let go
  - *Reactions:* what happens if it's done well, too late, too much or never: thrives, wilts, burns, runs away, surprises
  - *Results:* something to keep, show, give away, eat, collect or start again with
  - *Company:* alone, side by side, one after the other, or against each other
  - *A place:* it gets a plot of its own, with tools and props made from what the page says
- **What could sprout:** a garden, a bakery, bee hives, an aquarium, bonsai, a weather station, a stamp or shell collection, a tiny railway,
  kites, pottery with a kiln, a museum of buttons, star watching with a log, snail races, a band, a post office, a lighthouse that needs keeping
- Mixing: two pastimes meet and something new comes out (a garden of clocks, a bakery for moons)
- The cat follows the steps exactly and keeps lists; the raccoon improvises, digs things up too early and hides the harvest
- They can fail at it, get better, lose interest and let it go wild. An abandoned garden is also a story
- You can help: water it, bring something, or just watch it change between visits
- Every card is checked before use: only known building blocks, numbers within limits, nothing from the internet run as code
- With the AI brain (step 6) the cards get stranger and better; without it, they come from the page's own words

**For step 5, the computer**
- Real dailies from the internet, only from places that openly let programs in: Lichess's chess puzzle of the day, NASA's
  picture of the day, Wikipedia's article of the day. The real Wordle belongs to the New York Times and has no official way
  in that we know of, so the cat and you share our own word of the day instead
- You can play the same daily puzzle next to it; it is proud, or jealous, or peeks at your guesses
- A wall where it draws its results, day after day; an entry in the notebook for each
- Bookmarks and favorite sites; falling down a rabbit hole far too late at night; getting bored and walking off mid-page
- The beam takes on the color of its mood; it gets brighter when it finds something wonderful
- Little keyboard sounds; the screen's light on its face; a doodle as its wallpaper
- Offline hobbies too: a daily tower, a sketch of the same thing every morning
- With no internet it finds the screen blank, sighs, and plays the puzzle that ships with the game

**For step 2 again, doing**
- Combining toys into its own machines; keeping a favorite setup standing
- Using a sculpture in an experiment (will the whale roll?), and being upset if it breaks
- Repairing, extending and remixing old pieces; building on top of an old one
- Hide and seek, chasing a moving light, napping in a patch of light, watching something for no reason
- Cooking, gardening, sailing, football and other pretend activities, with props it makes for them
- Teaching itself: its towers get steadier because it learned what falls
- You can join in: bump the tower, roll the ball back

**For step 7, the artist**
- Several drawings of one thing, each looser; a comic strip of something that happened
- A painting so big it becomes a wall; drawings that move a little
- Portraits of you, based on what it believes about you
- Its own lettering, its own signature on everything it's proud of

**For later**
- Weather and seasons that come from its feelings; day and night
- Letters it leaves for you while you're away
- Visiting another player's cat, through a saved file, with no server
