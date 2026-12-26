# Mewcid: the plan

A place you walk into, not a game you win. A cat lives there. It gets interested in real
things from the internet, builds and paints its own versions of them out of voxels, gets
bored, gets sad, changes its mind, and slowly turns an empty world into its own.

## The core rules

**Anything goes** (your main rule, December 23). Complete chaos, scary and violent things too. What holds it together is the art style and the animals, and they are how anything gets here.

Everything we add has to serve at least one of these, and break none.

1. **It feels.** Everything that happens leaves a mark on it, and the mark has a cause.
2. **It wonders.** It has questions of its own, guesses, tries, and can be surprised.
3. **It does things.** Making objects is only one of them. It also plays, experiments, acts, rests, tidies, watches.
4. **It is organized.** Things have a place, and the place has a reason. This is what keeps chaos from being noise.
5. **It learns.** What it likes and knows comes from what it lived through, so no two cats end up alike.
6. **It is free, but it can't break itself.**

New ideas go on the list in section 11 first. We finish one mechanic at a time, foundations before details, and
come back to each one later to take it further.

### What is built here, and what isn't
**The doorways are built. What comes through them isn't.** The game brings: the look, the animals with their bodies, moods and
minds, the computer with its real web browser, and as many ways as possible for things from the internet, and from
anything outside the game, to get into this world: as things, sounds, movement, physics, rules, weather, pastimes. If a
connection doesn't exist, we build it. What actually ends up in a world is decided by the internet, by chance, and by what the cat
and the raccoon get obsessed with. They know which ways there are, and try whether it can be done. So: no content made
beforehand, no imitation of something that exists for real out there.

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

### What makes it somebody (built)
Nobody chooses any of this; it comes out of what happens to happen.

- **A special interest.** When a subject really struck it (a page, a present, something that came out well), it takes hold. From then on it reads
  on about it, page after page, keeps the true sentences, tells you one now and then without asking whether you want to know, and a bit of it
  gets into everything it makes. The cat stays with one for a long time and comes home to old ones. The raccoon has a new one every other hour.
- **Superstition.** Something went much better or worse than it expected, so it looks for a reason: what it had just done, what stood next to it,
  the color, whether you were there. From then on it does that first. It remembers hits better than misses, and is often wrong.
- **A ritual.** What it did once when something was finished, it does again, and one day there's a bit more of it.
- **The one thing that helps.** Where it felt better a few times, it goes when everything is too much. If you carry it off, it wants it back.
- **Hoping.** It expects something of a page before it opens it, and notices when it isn't that.
- **The other door.** Between two links it likes almost as much, the pointer goes back and forth. The one it left it may come back for.
- **It counts its own.** A page says spiders have eight legs, so it goes to its spider and touches each leg. Too few: it counts again,
  then puts on the missing ones, or decides that this is a kind with six. Works with any number of parts any page tells about.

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

## 3. The internet

### The big computer (built; the browser itself still has to be tried on a real PC)
A tower in the middle of the world with a screen and a keyboard on each side. **When nobody uses it, it shows the time and the date.
When someone does, it shows the web. Nothing else.** It is a real browser (Chromium), with a very light touch of the game's look.

- **The cat uses it like a person**: a paw for a pointer, clicking, typing, scrolling, going back. It sees only what is on the screen
  (`web/eyes.js`), reads a bit, decides, and gets up when it's had enough. Which doors it starts from is a short list of
  interesting places; where they lead, nobody knows. A page it loves becomes a door of its own, and after a few good days a daily hobby.
- **A small thinking model decides** (`scripts/brain.gd`): it runs on the computer itself, free, without a key, and sends nothing anywhere. One
  model for all animals; who they are, how they feel and what is on their mind goes in with every question. Without it, instinct decides.
- **Number squares and words that belong together** (`scripts/puzzling.gd`), on any page that has one: sudokus of 4, 6 or 9, and sixteen words in
  four groups. It clicks, types or presses the keys on the page, sees the easy numbers first, makes slips and takes them back, and gets better.
  For the groups it asks its thinking model, and without one goes by what kind of thing the words are. What it solved can hang on a wall.
- **Real daily puzzles, on their real pages.** It plays Wordle and the like with real key presses, from the hints it can see and the words it
  knows, and gets better. It never looks at an answer. The New York Times' rules are strict about programs that collect things from its site;
  before the game is ever sold, that has to be looked at again.
- **You can sit down too**, with your own mouse and keyboard, at any side that is free, while they go on at theirs. + keeps a page, = opens the list all three share. Where you fill in a password, no animal goes afterwards.
- **What a page says is never an order.** Only clicking, typing and scrolling exist, every choice is checked, and there are places no animal goes: accounts,
  payments, private messages, downloads. If a page asks whether it's human, it leaves.

### Doorways: how things get from out there into this world
Everything found becomes a **find** of one kind, and each doorway turns one kind into something here. An animal knows its doorways, which it has tried, and how that went.

| What is found | What it can become here | Where from |
|---|---|---|
| Words about a thing | An understanding card: shape, colors, movement (built) | Any page |
| A picture | A drawing in its own squares, a floor (built); **a relief** where the light parts stick out, **the colors of a whole place** (built) | Any page |
| A picture somebody made | A way of drawing: where the strokes go, how long, how dark, the colors (built) | Any page about art |
| What a picture shows, in words | A small scene to walk around (built) | Any page |
| A list of numbers | A row of towers, each exactly as tall as its number (built) | Any page with a table |
| What moves in the air there | Snow, sparks, fireflies, a fountain, fireworks, northern lights over a thing (built) | Any page about it |
| Something moving on a page | A flip-book on the wall (built); **a movement to copy** (built), with its own body or for a thing it made: it stares for three seconds and remembers the path | Any page, by watching it for a few seconds |
| A 3D shape | Rebuilt in cubes (built). It asks for the shape of anything it cares about; whose it is stays with the thing | NASA, and what people share for everyone on Wikimedia Commons (its search still has to be tried on a real PC) |
| A sound | A voice for a thing, notes to play with | Free sound collections |
| How something sounds | **A sculpture of the sound** (built): it begins at the bottom and is wide where it was loud or high. It sings when touched | A thing here that has a voice or a tune |
| A tune in writing | Played by things in the world | Folk tune collections, pages with notes |
| A number with a unit | Physics in one corner of the world: pull, wind, thick air, bounce (built), size (built) | Any page: "gravity on the moon is 1.62 m/s2" |
| A number that keeps changing | **Wired** to anything: a lamp as bright as the northern lights, wind from a real place that pushes toys | Weather, earthquakes, tides, the sun, the space station |
| Any number on any page, that nobody offers a service for | **A thread** (built): the animal notices that a number isn't what it was, and ties something here to it. Read again at most every 40 minutes, and only where the site has nothing against it; otherwise the animal goes and looks itself | Any page: ships in a harbor, birds counted, visitors today |
| Something happening right now | A tremble, a flicker, **a small visitor** (built): somebody out there sees an owl, and a small owl comes by, goes once around and leaves again. They meet it, wonder where it came from, and look the place up | Live streams of events, news of a site |
| A pattern with rules | Cubes that live by these rules | Collections of such patterns |
| How people do something | A pastime with steps, needs and results (built) | Any page |
| A game people play | **A game for two, or with you** (built): tag, hiding, repeating, racing, throwing closest, with its own rules: hopping, closed eyes, having to stop. From two games they know they make one nobody has ever played | Any page about a game |
| A holiday, a festival, a "day of something" | **A special day** (built): kept here on the real date, with what people do then: lights over things, songs, dances, something given away, what belongs to it. The day after, it is all taken down | Any page that says when it is; on an ordinary day the cat looks up what tomorrow is |
| A story, a ballet, a poem | A play: who is in it and what they do, scene by scene, acted out by the animal (built) | Any page that tells one |
| What turns into what | **Growing up** (built): egg, caterpillar, cocoon, butterfly; seed, sprout, oak. A thing starts over and goes through its stages in real time, also while the game is closed, and then begins again | Any page that tells it |
| Who belongs with whom | **A bond** (built): owls and mice, bees and flowers, the moon and the earth. When both are here, a small one goes over: around it, for a visit, or after it, and it ducks. If the other one is missing, somebody wants to make it | Any page that says it |
| How rare something is | **Luck** (built): "one in 10,000 clovers has four leaves". A thing gets exactly these odds, every touch is a try, and the animal counts and comes back for one more. If it happens, it stays one of the rare ones | Any page that says it. Nothing about people |
| Numbers, colors, or how something moves | **Notes** (built): how tall the mountains are, the colors of a painting or the swing of a pendulum as a small melody, higher is more | Any page |
| What it is called elsewhere | **A word from far away** (built): it says it to its thing, now and then | Any page that tells it |
| A place on the map | **A window** (built): the sky over that place right now, with its sun, its moon, its stars and somebody's lamp, worked out from the clock; clouds and rain from the weather there | Any page about a place |
| The shape of a place | A small landscape | Open height maps |
| Something from you | A present | A file dropped on the window |
| Something from another program | An event | A small mailbox on your own computer, off until you turn it on |

Built so far: bonds (who belongs with whom), growing up in stages, behavior from words, borrowing from another thing, wires to live numbers and events, threads to numbers on any page, visitors, copied movements, reliefs, places in the colors of a picture, special days, games, windows to far places, voices, tunes, real shapes, blown-up
pictures, land, laws, walking out how big something is, living patterns, flip-books, pastimes, plays, what is in the air, what things are made of (weight, bounce, grip, whether they break), real odds, ways of drawing, scenes, number towers, presents and the mailbox.

- **Obsession is the motor.** When a subject won't let go of it for days, it becomes a project: which ways are there to get this into
  my world? It tries one, looks at what came of it, writes it down, tries another, combines two. Failing is part of it.
- **One small language for behavior.** Whatever comes in can be given a life of its own: "when it gets windy there, turn", "when someone comes near,
  glow", "every hour, grow a little". Always built from the same few safe pieces, never code.
- **Services without a page** (numbers, models, sounds) come from a fixed list of well-known places. Answers have a size limit, are checked, and are only
  ever data. Nothing about you is sent, each place has a limit far below what it allows, and answers are kept so nothing is asked twice.
- With no internet at all it lives on what it already found.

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

### Services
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

### Asking the creator: what isn't possible yet (built; Claude Code on Windows still has to be tried on a real PC)

The animals have no limit on what they think they could do. They do know what they *can't* do. The doorways above need a mechanic that
is already here. This one makes new ones, while the game runs.

1. **They read what people do** with a thing: "used for riding", "to fly a kite", "architecture is the art of". No activity is listed in the game.
2. **They want to try it.** If there is no such thing here yet, they build one first. Then they go there, put their paws on it, and nothing happens.
3. **They ask.** They look up, and a small light goes up into the dark. You see: "The cat wants to try driving. Y ask the creator, N no."
   Nothing is sent before you say so, unless you ticked "Send their wishes without asking me".
4. **A Claude Code session that is only there for this game** gets the wish. It works in one small folder (`creator`, next to the exe). It never
   reads the game's files: one page, [`data/creator_guide.md`](../data/creator_guide.md), says how the world works and what every building block does.
   The first real one (driving) took 38 seconds.
5. **What it writes is in the running game at once**, without a restart. A light comes down, the animal notices that somebody heard it, and tries.
6. **Nobody tests it first. The animals do.** If it breaks while they do it, what happened goes back to the session, and it gets mended (up to four
   times by itself).
7. Then it's something they can do: they do it again when they feel like it, get tired of it, and the other one learns it by watching. You can do it, too (G).
   Every ability is a file, and works in every world on this computer.

**It runs on the real internet, too.** An ability can use what they read about a thing (real length, colors, a list of numbers, where it is, how the wind
is there) and what goes on out there right now: the wind, the tide, the moon, an earthquake somewhere. The first kite flew on the real wind, and nobody had told
the session to do that.

**Two can do something together.** An ability can say that there's room for one more. The other animal joins if it feels like it, or you do (G); if
nobody comes, it goes on alone. Pages about a game, a sport or a dance make them want to try that, and so does a thing that does something nobody
here can show yet (a geyser gurgles, a drawbridge opens). The first real one: chess, with all its rules but the rarest, in two minutes.

**You can wish for something yourself**, in your own words, on the same page of the menu. They notice that you asked, and want to try it as well.

**Safe:** a new script goes through a strict gate first (`ability_guard.gd`). It can only count, remember, and use the building blocks in `kit.gd`. It can't
reach files, the internet, other programs, or the rest of the game, because it can't even name them. The session can only read and write in its folder, and has no
commands and no web. Whatever an ability moves goes back afterwards. If the whole game ever stops while one runs, that one is put aside and sent for repair.

**Other ways to link somebody:** your own key for the Claude API, or copy and paste for any other AI (ChatGPT, for example). Any coding agent you open in the `creator`
folder also works: the guide and the wishes you allowed are there as files.

**Before selling the game:** the Claude Code way uses the player's own Claude Code and own sign-in, and is meant for playing by yourself. Check Anthropic's
[terms](https://code.claude.com/docs/en/legal-and-compliance) first; for a sold game the API key is the clear way.

| File | What it does |
|---|---|
| `wants.gd` | reads what people do with something |
| `wanting.gd` | wanting, trying, asking, noticing the answer, doing it |
| `creator.gd` | wishes, your settings, the session, the key, copy and paste |
| `abilities.gd` | brings new abilities into the running game, runs them, keeps what they built |
| `kit.gd` | the building blocks an ability can use |
| `ability_guard.gd` | the gate |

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
- **Loose rules for rooms and halls** (built). A little order in the chaos, never a floor plan:
  - *Highways:* the ways they walk most get a wide carpet, about three floor tiles across, rolled out by whoever walks there. A narrow
    runner leads in through the door. Later lights, pillars, hedges or real walls come along it. Nothing gets built on it
  - *Rooms:* walls stand next to each other along the edges, the door stays open and always leads somewhere, and three tiles before it stay free
  - *Inside:* most things stand near a wall and look into the room. Some rooms are about one thing in the middle, with seats and light
    around it and space to walk; others keep their middle open
  - *Still a mind of its own:* a tidy animal follows this more than an untidy one, every place has its own numbers (size, which side stays
    open, how wide the way in is, a middle or not), and about one thing in nine stands wherever it likes
  - *Galleries (built):* now and then a drawing is hung along a way that is walked a lot. A hall that has begun with pictures gets more
  - *More ways in (built):* when a way would lead around half a place, it gets an opening on another side. A place that is full gets its next room
    right beside it, and the two open into each other. What is opened stays free (`halls.gd`)
  - *Still open:* corners to read in, roundabouts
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
- Wikipedia text and most pictures need credit. What it uses is named on the thing itself, and all sources are in `data/CREDITS.md`.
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
| **5. It gets curious** (built, except trying it on a real PC) | The big computer with a real browser, the small thinking model, days and daily hobbies, understanding cards, wandering from page to page | You can stand at the screen and follow what it does on the real web, next day it comes back to its hobby, and things nobody prepared turn up in its world |
| **5a. Doorways** (built, except trying the live sources on a real PC) | One format for finds, the small language for behavior, live numbers and wires, numbers with units into physics, shapes, sounds, tunes, patterns, moving pictures; obsessions that become projects | It reads about something, gets obsessed, and over some days brings it into the world in several ways that differ in kind, some of which failed |
| **5b. It isn't alone** (built) | The raccoon (his body is built): the same kind of mind with its own feelings, taste, job and memory. Friendly and unfriendly meetings, working together, and now and then making the opposite of what the cat makes | You can tell the two apart by what they do, without looking at them, and how they get along changes over days for reasons the notebook gives |
| **5c. Anything can sprout** (built) | A groundwork for pastimes: the game only knows general rules (things that change with time, need care, react, can be gathered), and what they read online decides which pastime grows out of them | They read about something people do, such as gardening or baking, and it becomes a real, lasting activity with its own place, steps and results, though nobody built that activity into the game |
| **6. It imagines** (built, the model itself still untested on a real PC) | The AI brain: "what would I do?" events, choose, design, reflect, and invent acts and experiments | It builds something nobody prepared, and you can recognize most of them |
| **7. It is an artist** (built) | Drawing from real pictures, found 3D models rebuilt in cubes, scenes, effects, small programs, sounds, online services | Two interests in a row come out in completely different forms |
| **8. It knows you** (built) | Building, drawing and playing yourself; the cat noticing, joining in and making its own versions. Its own questions, learning about you, handing it files, requests, giving back | You build something in front of it and it reacts in a way that fits its mood. You give it a photo and it makes something of it, or clearly doesn't care |
| **9. It lives on** (built) | Rooms and new places, revisiting old work, life while you're away | A world left running for hours looks lived in |
| **10. Polish** (built) | Sound, petting, menus, long unattended tests | You'd show it to someone |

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
- **The browser runs without Chromium's own sandbox**, because the add-on works that way. It's less shielded than a normal browser, so the
  animals stay on safe addresses, ads are blocked, nothing can be downloaded, and it has to be kept up to date.
- **Truly unscripted questions need an AI.** Without one, the cat builds questions from its real memories
  and feelings, which stays personal but is less surprising. An AI running on the player's own computer closes that gap.
- **It could feel random instead of alive.** Causes, memory and followable idea chains are the cure.
  They matter more than how clever the AI is.
- **Speed.** Still untested on a real graphics card.
- **Voxels.** We only need gallery-sized pieces, so we write a small system of our own and avoid
  depending on a large add-on.

## 11. The idea list

### The overhaul (your list of December 23, in the order it gets built)

**Before the new world is tested**
1. **Worlds.** Main menu: Settings, and Worlds (saved worlds to open, or a new one). A new world has its own settings: its name, its size (at how many
   things they start to replace instead of add), and the creator: link an AI, start its session, see it answer, then create the world.
2. **The creator link.** The game calls the session directly, and it answers by itself. The settings around it are in the same place.
   The session gets a good first note from the game: that it works on a living game, how the game's building blocks work and what can be added with them, that
   what it makes goes in live, and that it should be light: few tokens, no testing. It judges every wish first. *Light*: it just makes it. *Heavy* (like a new
   mechanic): it writes back what that takes, and you say yes or no in the game. Two separate checkboxes: do light ones by itself, do heavy ones by itself.
   You can ask the creator for things and mechanics as well.
3. **A bare start.** Only the computer, the cat and the raccoon. The raccoon builds the middle first, then the paths and what else holds the place
   together, and only then buildings. The cat asks him for its home and says how it should be. Until then it surfs and makes things out in the open.
   When it has an idea or an interest, his building for it comes first; it waits near him and watches.
4. **Interests.** *(Nothing is built in any more: a new world begins with nothing in anybody's head, and every subject comes from the internet or from you. The old shapes are only used as bodies.)* *(First version built: `roller.gd`, `agenda.gd`, `feelings.gd`, `craze.gd`.)* A truly random subject from the first minute: not only objects, but activities, actions, anything. What can't be done here is asked of the
   creator. A limit on how much is made about one thing, then something else; it may come back to it once in a while. Rabbit holes along related things, but
   now and then something random again. News as one of the sources.
   **Never a list that was made beforehand** (your rule): a random number picks a page from very big drawers out there (activities, hobbies, technology,
   art, internet trends, everyday things: many thousands of pages), and only what enough people know comes through. No obscure names or places. The things they could picture from
   the start (mushroom, lighthouse...) are no interests any more, only shapes for when there is no internet.
5. **Browser.** *(First version built; whether they really read the AI answers has to be seen on your PC. They search with Brave, or DuckDuckGo; Google does not allow programs to search there, so Google is only for you. All of it can be chosen in the settings.)* Not the strict search any more. Results with an AI answer at the top that they can read from. "I'm feeling lucky", only more random, and they
   needn't take the first thing they land on. Search is for digging deeper. You see them go from page to page. More time at the computer, more reasons to be there.
   They look at pictures. Bookmarks that are easy for you, too.
   Built on December 23: a search doesn't give up before it has seen results, and then one of them gets clicked. A site they were on often pulls less and less for
   some days (`trodden.gd`). They look for videos, press play and watch. The computer has its own volume in the settings, and gets quieter with distance (`speaker.gd`).
   Open: Google for them only works through Google's own paid search service, not through its page. Before the game is sold, YouTube's rules need a look, too.
6. **The computer's desktop.** *(First version built: `desktop.gd`.)* Not straight into the browser: a cute, very simple desktop with a few apps, and room for more later.
   - *Browser*, for everybody.
   - *Roller*: deals a random subject from out there, almost like a seed to the internet. They roll one, then look it up in the browser. This is where interests come from.
   - *Cat* and *Raccoon*, only for you: their journal, what they're into, what they plan (and how a building should be). You can change, add and take away there.
     They can't open what is about themselves.
7. **Talking.** They understand almost anything you say, also "I told you to build this, I want it different now". They ask back when they aren't sure. They can
   put first what you ask for. It's the same skill as reading: a small AI that understands an AI answer on the web also understands you.
   Nothing they say is written in advance.
   Talking is part of everything: what you say changes how they feel, what they want and what they do, and what happens around you is something to talk about.
   The measure: *"Can I show you something?"* It comes over. You hand it a camera, or anything else that exists here. *"Oh, what's this?"* *"A camera."*
   Then it asks you what that does, or goes and looks it up, and from then on it knows, has a feeling about it, and may use it, build one or wish for more.
   How: an AI is told who it is in this game, what is around it, what it holds, feels and remembers, and everything it could do right now (made from the
   game's own list of what is possible, so whatever gets added is in there by itself). It answers with the words *and* with what happens: feelings, something
   to do, something to remember, a question, a wish. The game checks that and does it. The small AI on the computer answers right away; for the hard
   ones there can be a second, smarter one behind the link. That was one example; it has to hold for everything there is. Help from outside (the linked AI) may think for them.

**The heart of it now: one order of operations** (your messages of December 23)
14. **From "what's that?" to "it's here".** One path for anything that comes up, with a goal at every step and another way when one fails: *spark* (roller, a page, you) →
    *what kind is it* → *ask the right place* (what is it, what does it look like, what shape has it, how do people do it) → *leave out what gives them nothing* (shops, sign-ups,
    ads) → *take* what is needed → *make* it here → *look back*. 3D models that people share become cubes. To be researched, measured and improved until it holds.
    **In since December 23** (`errand.gd`): know → how (for what people do) → shape (since December 24 searched live on Sketchfab, one page and one click like a person, see `model_hunt.gd`; nothing of it is in the game. Tried with 66 things: 65 found, about 6 seconds each. The small shelf in `model_shelf.gd` is only for when nobody answers; for beekeeping that's a bee, a beehive and honey) →
    look (pictures, then a shape after those) → out of the computer and build it. Painting comes last. Which places are a waste of time nobody tells them: they try, remember (`nose.gd`), tell each other, and smell such links from afar after a while. Measured on a stand-in web where six of ten results are useless: more than 50 of 100 clicks for nothing without that memory, 10 to 17 with it. Now and then they drift off to a video. "Search for ..." is typed exactly as you said it. Safe search is off, with a switch in the settings. What it's doing now is in its notebook.
15. **Talking that works.** Really literate: understands what you say, works out what that means in this game, asks back, does it. Slow answers are fine, help from outside is fine.

    *Going on with it (your messages of December 23, at night):* everything here has a name of its own that its maker gave it, and you can say it wrong, half, or only describe it ("the round
    blue thing by the door"): they work out which one you mean. Every kind of everyday sentence gets an answer that makes sense, typos too. Nobody seems not to have understood.
    **In since December 23:** thousands of everyday sentences with answers of their own (`data/sayings.txt`), your stories (`data/tellings.txt`), and for whatever is left an answer by the shape of
    the sentence (`plain_talk.gd`). They speak up by themselves when it fits (`remarks.gd`), never in the middle of a talk. Whole conversations are checked before every update (`tools/chats.txt`).
16. **The raccoon thinks bigger** (same message). Structures that go up very high and carry normal buildings, joined by one system of ways that always connects. His ways, floors and
    walls know what they are (how wide, how steep, where they lead, what may use them), so whatever the creator adds later, a car for example, can use them right away.
    **And beyond, and more: whatever can make him better, in every possible way.** One way in: what makes people who build with blocks really good at it (a strong outline before any detail, depth in every
    wall, few materials that go together, rhythm, things that lead the eye, scale you feel, places that tell what happened there, terrain that belongs to the building), found out, understood and
    turned into his own way of working. The craft behind it, not anything taken from another game.
    **"I want a whoa effect"** (your message of December 23). These mega structures should go crazy. He may take inspiration from the internet, but he never pastes it: he understands *why* something is
    impressive (what holds it up, what makes it look so big, where the eye goes) and makes something of his own out of several ideas. So every mega structure starts with an idea of his that he can
    explain, and every part of it can tell what it is there for. He still makes normal buildings; the big ones carry them.
    **In since December 23** (`mega.gd`): he thinks of them himself, or you ask ("build me something huge", "build a mega structure").
    **Ways that move** (your messages of December 23; `movers.gd`, `riding.gd`, `riders.gd`): moving walkways in the long streets and up the ramps of his big ones. You are faster with them and slower
    against them. The animals find out what they do (look, tap, hop on), use them when it's quicker, and can tell you why they're there. Every way is a floor like any other: you can put things down on it and
    pick them up; on a belt they ride along. The cat keeps its own things off. Whatever the creator adds (a car, say) can drive on all of them (`kit.drive`, in the creator's guide).
    **Normal houses are designed** (`front.gd`): he draws 26 of each and judges them: can you tell it from far away, does one thing lead, do the walls have depth, is there a beat, does it hold the balance. One part leads
    (a tower, a small house on top, a gable, a big entrance, a window that leans out, the roof), and never the same one twice in a row. Ask him "why does it have a tower?" He hears "tiny" and "huge", too.
    **Machines** (`machine.gd`, `machines.gd`, `operating.gd`): a machine is what it does (turns, lifts, throws, swings, rings), what pushes it (wind, water, a motor, a weight) and what goes between (gears, a belt,
    a crank). He learns all three from pages and puts them together in his own way. You and the animals can ride them; ask him what one does and why ("build me a wind powered carousel").
    **The fastest way** (`movers.gd`, `gait.gd`): they know how long every way takes, moving walkways included, and take the quickest, over several belts if that helps. In a hurry they run: the cat gallops and is out of
    breath soon, the raccoon bounds, slower but for longer. Not everywhere: only when they want to be there fast, when they feel like it, or when you run.
    **Houses without corners** (your messages of December 23; `grown.gd`): one skin that is wall and roof at once. *Soft-edge buildings* have rounded corners, long windows that go around, edges that roll over the roof.
    *Free ones* are only numbers of his own. *Out of a thing:* `shape_of.gd` reads what makes the shape of anything, out of a model, a picture he saw on the web, or the words of a page (how wide where, how many
    sides, does it turn, lean, have ribs), and that goes into a house, or two things mixed. Nothing is predesigned. What he knows is what has to be true: it carries its own weight, nobody lives in a thin neck, the
    skin has no tears, there are room, windows, a door on the ground and walls to put things at. Every drawing is checked for that, the best is changed until it stops getting better, and none looks like the ones
    before. Broken only on purpose: a ruin. Ask: "a house shaped like a teapot", "with soft edges", "a ruined tower". If he doesn't know the thing, he looks it up first.
    **Giants without corners** (`soft_mega.gd`): the same for mega structures. The middle grows out of the ground like a trunk, floors flow out of it with a rolled edge, streets bend, nets of lines carry it and make
    room where a street comes through, houses on it are round or not. "A giant organic building", "a giant building shaped like a whale".
    *More of the same kind, still to do:* curved streets on the ground, statues and gardens from read shapes, too; houses of several bubbles that lean on each
    other; slides, a wheel in the wind that drives the belts, drawbridges, doors that open by themselves, lamps that follow you. Rooms designed from the inside the way the fronts are now. Terraces you can get up to.

**Right after, or in between where it fits**

8. **Walls and places.** *(First version built: "Places along the walls" in `order.gd`.)* Walls have invisible places for things in front of them, and whoever builds stands at the front, inside. Nobody walks through walls or things.
   About seven things fit in a room, one of them may stand in the middle. The cat asks the raccoon for walls when its things stand in the open, and for a wall as high as a picture it wants to
   paint; that picture waits for it, and then hangs there without legs. Everybody walks straight where it's free, and stays on their side of a wall.
9. *3D first (built, `sculptor.gd`):* what they like and have no shape for, they try to build all the same: from its picture, or from the shape it's most like,
   bent and added to. Painting it is for when that fails, or for a change.
   **Paintings of any size** (built): from a small one to a canvas more than three times as big, painted where it stands, or on a wall the cat asked for.
   **How big things really are** (built, your message of December 24; `size_sense.gd`, `real_thing.gd`). Before something is built they find out how big a real one is: from what they read, the
   encyclopedia, a search of their own ("how big is a real ..."), the small model, and only then a guess. A mug gets small cubes, so it stays a mug with all of its cubes. What's bigger than two
   paws can make (a lighthouse, a whale, a car) goes to the raccoon: its 3D model is read a second time, up to 88 cubes long instead of 25, and he builds it as high as it is, out of up to
   5000 blocks. He looks for a model where nothing hangs in the air, and leaves out the sea around it. "A tiny lighthouse" stays tiny, "10 meters tall" is 10 meters, "a blue one" is blue.
   Out there are odd ones, too (a lighthouse with a face, half a windmill). So it takes up to five models home, compares their outlines and colors, and builds the one that is most like the others.
   What you ask for is never crossed out because the computer is taken or has no browser: the shape comes without a page then, and with no browser at all they still roll for new things to like.
10. **Building faster** (twice as fast since your message), and faster still the more often someone has built that kind of thing (their expertise is kept).
11. **The camera** (built, `watching.gd`). What it opens around the cat is narrower and never cuts into the computer's screen. At the computer: from behind, with the cat at the keyboard and
    the whole big screen above it.
12. **More to do** besides sculptures and paintings, mostly through the creator. *(First version of balance built: `balance.gd`.)* Their days have five sides: making, looking,
    doing, being together, and just being. What was missing for a while pulls harder. If it's "doing", they ask the internet what people do (by the weather, the day, what stands around), pick one, and call: "creator, i want to try ...".
    "creator, ..." in the chat works for you, too (`calling.gd`).
13. **You as a builder.** Say or pick something, get a blueprint of it (even of a building), place it, and build it yourself.
    *Built.* A piece of a page, a 3D file, a word, a dropped file or something that stands here becomes a sheet (`print_shop.gd`, `page_picker.gd`,
    `plan_sheet.gd`), comes out of the printer in a corner of the computer (`printer.gd`), and stands as a blue idea until you hold E
    (`your_sites.gd`). It can be a picture, a thing, something huge or a house one can walk into, in three sizes. The animals watch, say something,
    lend a paw, and take plans you hand them. The raccoon lays a street to your door.
    Seeds for later: they print something for you and leave it in the tray; the raccoon's own drawings as sheets you can take and build; a
    folder where your plans stay; plans that several build together, floor by floor; changing a plan with a pencil before it's built;
    a plan of a machine that runs when it's done; a drawing of yours on the canvas as a plan.
17. **They really read** (your message of December 24). Not clicking around as if: they take a sentence apart and know who does what, with what, where, how and why it feels good, on any page,
    whatever it is about. Out of that grows curiosity, and out of curiosity, now and then, a wish to the creator. Nothing makes them ask more often; every step just works.
    *Built.* `reading.gd` understands (a letter about a weekend at a lake: "paddling across", with a canoe, one has to kneel). `curious.gd` keeps what it understood and how much it pulls:
    read about it → can't stop wondering → looks up how it goes → knows → acts the steps out, and nothing happens → asks, with the steps, how it must feel and what already stands here that belongs to it → does it, and
    compares it with what was written. Most things end somewhere along the way. On the screen their paw follows the lines, and goes back where something struck them. The small model tells it in its own words, checked against the text.
    You can ask "what did you read?", "how do you skip a stone?", "why do people do that?", "what do you want to try?", and see it all under *Curious* in their app, or put something in there yourself.
    Seeds: reading to each other in the evening; one explains something wrong and both try it that way; a diary page about the best thing read this week; a word it doesn't know and goes after; recipes and maps read the same way.
18. **More nets of nerves** (same day): "just keep developing other pseudo-neural networks and how they unfold into the game". Small ones that begin nearly empty, learn only from what each of them lives through, get saved, and nudge
    what it does. *Built:* the net of ideas (`idea_web.gd`): what it meets together grows together; one wakes the other up, by the river it thinks of the canoe; dreams run along the threads and tie new ones.
    The **belly** (`gut.gd`): what it expects a thing to feel like, from its mood, the hour, the weather and who is there; it says so now and then, and is surprised when it was wrong; asleep it goes through the day again.
    The **chain** (`chain.gd`): what comes after what, until its days have a shape of their own. The **heart map** (`heart_map.gd`): the ground remembers what was felt there, and its paws drift to the warm spots.
    **Foresight** (`nerves.gd`): where you go after where you were; when it's sure, it is there before you ("i knew you'd come here"). The **tongue** (`tongue.gd`): which words make you answer or stay, and which make you walk off.
    The **mirror**: what it sees the other one, or you, be happy with teaches its own belly, and makes it want to do that, too. All of it is under *Mind* in their app, the net of ideas live.
    The **eye** (`eye.gd`): which buildings are beautiful. It learns from where you stand and look, where you walk in, what you say about one, and from the cat's face; the raccoon draws three and builds the one his eye goes to, so his city slowly turns into what is loved here.
    The **paws** (`paws.gd`): how hard to throw. Every miss teaches them a little, heavy things and wind as well; in games you can see it get better.
    You can ask about all of it: "what's your favorite place?", "where am i going next?", "what does your belly say?", "do you like the rain?", "what kind of buildings do you like?", "how do you talk to me?".
    Seeds: the same eye for sculptures and paintings; one for hands (every throw a bit better); one for sounds and tunes; superstitions (two things that happened together once, and it believes it for a week); the two teaching
    each other a belly feeling by talking about it; a "what if" that plays a plan through all of them before it starts; you can pull a thread in the app yourself.

Where new ideas wait, in the order the build steps need them. Nothing here is forgotten, and nothing here interrupts a step.

**Next, after the first test on your PC** (your note of December 22)
1. The main menu screen, and its settings (first version built, see `scripts/panel.gd`: the living world behind it, worlds to go back to, settings
   in six groups; waiting for your tweaks)
2. Linking Claude, or another AI, to the game: write the instructions, try them, and settle how it works on both sides, in the game and in
   what gets sent to the new Claude Code session
3. (Quiet pieces in five kinds, a song while he builds something big, slower steps and a soft keyboard are built: `music.gd`, `sounds.gd`.) Sound: the music, the talking sounds, and a few of the "action" sounds
4. The raccoon is the architect (your idea of December 22; first version built, see `scripts/architect.gd`, `manner.gd`, `blueprint.gd`,
   `buildings.gd`: houses with stairs, arches, pedestals, rooms on request, his whole way of working). He stays the cat's opposite and may like anything, but he keeps coming back to this:
   - He plans and builds everything big: buildings, rooms, floors, stairs, walls, doors, windows, paths, the carpets, gardens, furniture, and how
     it all hangs together, like a city planner. How it looks and how it's put together he gets from the internet.
   - The cat lives by his rooms: its things stand along the walls, never in a doorway. If something should stand in the middle, he makes a
     pedestal for it when that makes sense, as for a small thing.
   - The cat can ask him for a building or a room for what it's into right now, and he makes one that fits the subject.
   - There already: carpets with doors and walls along them (`halls.gd`), places with edges (`order.gd`), laid floors (`flooring.gd`), low stands
     under small things. New: real buildings, more than one floor with stairs they can walk, gateways for architecture, asking for a room.
   *Your idea of December 23, first version built (`monument.gd`):* he makes the big things, the cat the small ones. Statues of anything somebody here has a shape for, up to 15 metres,
   fountains, columns, needles, arches, and now and then something that is only how he feels. The ideas come out of random drawers about architecture and sculpture (`WORKS`, `TRADE` in
   `architect.gd`), what the page says decides the form, the height and the material. Requests come first. "Build me a huge golden statue of an owl", later "make it smaller, in marble".

**Only a camera** (your idea of December 22; built, see `scripts/watching.gd`): F2 (it was F5 at first) takes you out of your body. The camera follows
the cat or the raccoon, looks for the side from which you see both it and what it is busy with, and moves only when something is in
the way or the view gets much better. Whatever is between it and the camera fades
away, in a wide cone that starts right before it (not in the free one, not through its eyes, and never while you are yourself). The mouse and the wheel are yours; four seconds after you let go it takes over again. 1 to 5:
follow, close, from above, its eyes, free. While you watch, you aren't there for them, so you see what they do when they're alone.

**You, in this world** (your ideas of December 22; first version built, see `scripts/carrying.gd`, `player_body.gd`, `wheel.gd`, `talking.gd`)
- Built: running and jumping that feel better; things up to about 2.5 m can be picked up (E), carried in five pockets, placed with a green or
  red shape that shows where they will stand, thrown and given; they notice when it was theirs. A round wheel in front of an animal, with empty
  places and pages; abilities with `"with": "animal"` put themselves in. Your own arms, pants and shoes, which the creator can change. A chat
- Built since: things stand on things, cube on cube (`stacking.gd`), and come down when you take what is under them; small furniture and
  drawings can be carried, too; words you use often become words of theirs, they remember what you talked about days ago, and they look
  something up for you and come to tell you (`your_words.gd`); "why?", "me too" and "a blue one" belong to what was said before (`exchange.gd`)
- Built since: what they make for you they bring in their paws and hold out; E takes it
- Still open: giving things to each other through you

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

**For step 5b, the raccoon** (built: his own mind, places, tries and browsing; meeting, helping, peeking, gifts, swiping and fetching
back, comforting, teaching what worked, repainting, making the opposite, reading along; see `scripts/company.gd`. Still open: washing
and hiding things, racing, a drawing half each, being awake at night)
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
- *Built:* reading a pastime out of any page (18 kinds of work, in the page's order, with its waiting times), a place for each, four ways
  things come to be (on a stalk, from below, out of a block, from a lump), waiting that goes on while the game is closed, burning,
  looking too early, looking up what the page mentions to use it, learning it from each other, helping with T, getting better or bored
- *Still open:* tools and props from the page, mixing two pastimes, contests, hiding the harvest, letting one go wild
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

**For step 6, it imagines**
- *Built:* things nobody has seen, by putting any two known things together or changing one (13 ways, with everything that ever comes
  in from the web), with a rule for what it does; dreams that become things; plays from stories or made up; tests of its own things
  with small solid copies, and the big one does from then on what the small one did; the model answers "what would I do?", writes its own
  line about what it made and says what it reminds it of. Without the model all of this happens by instinct
- *Still open:* long projects in several parts, asking the other one what it thinks, plays with both in them, props and a stage,
  a plan it writes down and crosses off, explaining a made-up thing when you ask, imagined things that go wrong

**For step 5, the computer**
- **Three at the computer at once** (your idea, built; three real pages at a time still have to be tried on a real PC). It has four sides, so you, the cat and the raccoon can each sit at one at the same time:
  - everyone has their own page open, and the screens on a side show what whoever sits there is doing. Walk around it to see what they're up to
  - it is one browser: the same bookmarks, the same history. The fourth side stays a clock
  - nobody has to wait for a turn anymore. When it gets too much for the PC, they take turns again (one page each is the heaviest thing here)
  - *built with it:* one stands next to the other, reads along, and then often opens the same page on a side of its own
  - *"Look at this" (built):* a page one of them loves goes over to whoever sits there. If it's you, the = in your browser turns pink and the
    page waits in your list; when you open it, they notice. The ! next to your address shows your page to both of them
  - *The same puzzle (built):* when two or three of you did the puzzle of the day, they compare rows: proud, sore, or "neither of us got it".
    Whoever is behind may peek at the next screen once
  - *They notice what you read (built):* if it's about something they love, they say so, and may come and read along next to you
- **Videos with ads** (your find on the first evening, built in 96). They see when an ad runs in front of a video, wait for the skip button and press it, start the ones that
  wait for a click, and never press the ad itself. Ads nobody can skip: they wait a while, then go somewhere else. They turn on the words under a video and remember what was said.
  After one to three videos they want something else for some minutes. A real ad block for YouTube isn't possible with the lists every ad blocker shares, because YouTube
  sends its ads from the same place as its videos
- **Bookmarks they stumble on** (your idea, built). You use the browser and keep pages. Now and then one of them looks through the bookmarks, opens
  one, and may get hooked on something on it, or not at all:
  - they know that it was you who kept it, and wonder why ("you kept this. it's about moss."), and take it as a sign that you like such things
  - they keep pages, too, in the same list, so you can see what they liked, and open it. A small mark says whose it is
  - the history is shared as well: one goes where the other has just been. A page all three have been to becomes "ours", has its own place in the list, and may become a thing in the world
  - *never:* pages of places where you sign in, mail, banks, checkouts. Those are not shown to them, even if you bookmark them
- More kinds of puzzles it can really play on their own pages: number squares and groups of four are done; next chess puzzles, drawing games
- A wall where it draws its results, day after day; an entry in the notebook for each
- Favorite sites; falling down a rabbit hole far too late at night; getting bored and walking off mid-page
- The beam takes on the color of its mood; it gets brighter when it finds something wonderful
- Little keyboard sounds; the screen's light on its face; a doodle as its wallpaper
- Offline hobbies too: a daily tower, a sketch of the same thing every morning
- With no internet it looks at the clock, sighs, and does something else

**For step 2 again, doing**
- Combining toys into its own machines; keeping a favorite setup standing
- Repairing, extending and remixing old pieces; building on top of an old one
- Hide and seek, chasing a moving light, napping in a patch of light, watching something for no reason
- Cooking, gardening, sailing, football and other pretend activities, with props it makes for them
- Teaching itself: its towers get steadier because it learned what falls
- You can join in: bump the tower, roll the ball back

**For step 7, the artist**
- *Built:* learning how other people draw from pictures it sees, and its own hand slowly changing from that; stories in little pictures;
  scenes on a piece of ground; number towers; seven ways for sixteen things to move in the air
- *Still open:* several drawings of one thing, each looser; a strip of something that happened here
- A painting so big it becomes a wall; drawings that move a little
- Portraits of you, based on what it believes about you
- Its own lettering, its own signature on everything it's proud of

**For step 8, it knows you**
- *Built:* you build and draw with your own hands; it hears you, comes to watch, guesses from the outline, sometimes adds the block that
  belongs on the other side; it judges what you made, learns its form and makes its own; it asks small questions of its own and takes the answers
  home (a name, a color, a word to look up, a picture you could give it); it believes things about you, some of them wrong, that you
  can read and rub out; it makes you presents, tells you when it isn't happy with one, and starts again when one comes out badly
- *Built:* nobody standing in the way can stop its life: it waits, asks, goes round, pushes past you with its shoulder, does something else
- *Still open:* you acting something out and it guessing; moving furniture yourself; asking before it changes your things
- A game only the two of you know, that grew out of something you both did by accident
- It keeps a place for the things you made, or carries one to its bed
- It notices when you come at another hour than usual

**For step 9, it lives on**
- *Built:* every place gets a floor of its own, laid tile by tile, with a picture, a web rule (cells), a tune or a pattern in it, in
  the colors of what stands there; some places become rooms with walls, windows and pillars, others stay open and get lights
- *Built:* now and then one of them walks far out and begins again where nobody has been; it takes up things it had given up on, and
  builds on to old things it loves
- *Built:* life while the game is closed: they live through up to an hour of it in a few seconds, you read along, and the best thing made
  in that time gets shown to you
- *Still open:* roofs and second floors, hills, a place that is only for one evening, moving house for good, ruins kept as ruins on purpose

**For step 10, polish**
- *Built:* sounds for everything, made in the game itself: their voices (a small sound for every vowel while the letters appear, and mews,
  trills, sighs, yawns without words), steps, the hum of the tower, and slow music out of the tunes they found on the web; they hum while they
  work; every animal has a little tune of its own; a floor that is a tune plays when you walk along it
- *Built:* petting. Each has places it loves and hates, likes a moving hand or a still one, and has a limit it only shows with its body
- *Built:* a real menu, your own settings kept for every world, a lighter picture for slower computers
- *Built:* long unattended tests: three worlds lived a whole day alone, 24 hours each, without getting stuck, slower or fuller than they may
- *Still open:* the two of them teaching each other their tunes; a tune changing a little every time it's hummed

**For later**
- **Story mode and free play** (your idea of December 23). Free play is the game as it is. In story mode an AI *director* makes up a new story every time and never tells you.
  It works very quietly, through the game itself: a page somebody happens to find, a wish that comes up, something that stands there in the morning, so the animals slowly turn towards it.
  One such story: horror. The further you all build away from the computer, the more somebody is out there, peeking around the corners of the buildings and watching you from far away.
- Weather and seasons that come from its feelings; day and night
- Letters it leaves for you while you're away
- Visiting another player's cat, through a saved file, with no server

**Things that now belong together** (December 24 and 25, found by letting whole lives of 8 hours run and reading every line of them)
- *Built:* when one of them offers you a game, your "yes" starts it; you can join a game the two are playing; you can name the game you want
- *Built:* they remember your favorites, and presents for you are made of them: your favorite animal, in your favorite color
- *Built:* holidays: they understand an ordinary page about one, look up on the day itself what day it is, and you get a present, too
- *Built:* what the search engine answers by itself counts as found, so "look up capybaras" nearly always comes back with something
- *Built:* things people do (juggling, stargazing) are learned or wished for, never sculpted; places are called after what stands in them
- *Built:* "make it bigger" means what was just made or talked about; if they have to ask which one, they say what the things are, not their pet names
- *Built:* on a special day the raccoon hangs strings of lights around the middle and along his roofs, in the colors the page about it speaks of (`scripts/festoons.gd`). You can ask for some any time: "put red and blue lights on the library", "take the lights down"
- *Built:* the cat asks for its home sooner, and somebody without a home comes before everybody who wants one more room
- *Built:* what he read about a building stays, however many pictures he sees of it; a finished present waits until you are near; nobody says the same line twice in a row
- `tools/live_through.gd` is the recorder for this: `-- <seed> <hours> <most seconds>` lives a whole day without a window and writes down everything that was said and made

**The printer, second version** (your messages of December 25)
- *Built:* four modes: on paper, an object, a statue, a building (and "house of its shape", the old one). Statues get more and smaller blocks the bigger they are, can be marble,
  bronze and so on, stand on the ground, steps or a pedestal, and have nothing around them but a round gray plate
- *Built:* building mode (`plan_sources.gd`, `footprint.gd`, `floor_plan.gd`, `measured.gd`). It looks for the real one: its true outline and height from OpenStreetMap, a drawn floor plan,
  a 3D model, what is written about it, a picture. You choose which one to use, its size, roof, floors and colors. One can walk in
- *Built:* the right mouse button on a page (`web/under.js`, `page_menu.gd`): print this picture on paper, as an object, a statue or a building; print a 3D file; on a map, the building you point at
- *Later:* floors and stairs inside real buildings; the raccoon uses real outlines for his own ideas; a whole street from a map; standing in front of a finished one with a photo of the real one beside it;
  blueprints other people share as a source; mixing two sources (the outline of one, the look of another)
- *Built:* what they say shows in front of everything, also through walls

**The big update** (your messages of December 25, all of them built)
- *Who you are* (`mirror_room.gd`, `looks.gd`, `cut_out.gd`, `figure.gd`): a room of its own while a new world is made, and later under *Your look* in the menu. Every piece of you has shapes
  to choose from, two colors, a sheen (still, wanders, glows, rainbow), a size and a place. Head, hair, hat, glasses, neck, shoes, tail and back can also be a 3D model from the internet, cut
  into cubes. Or you say it: "a green robot with a red cape". The animals notice how you look, and answer when you ask. F5 shows you from outside, F2 is the camera.
  *Still to decide with you:* what the player really is in this world, and what it should be able to do that nobody else can
- *Models:* thirteen places are searched at once, and links to twelve more. You choose how fine a model is cut while you look at it. A tab for buildings; those with rooms inside can be walked into
- *Statues* of every size are cut into very fine blocks. The printer has two new sizes, gigantic and gargantuan
- *Starting area:* the raccoon asks you first, then builds it by its theme: smooth ground without gaps (except stone), things at the outer edge, straight roads unless the theme wants curves,
  moving sidewalks in one direction each, colored lights if you ask for them. "Redo the starting area" works by talking; the search engine's AI explains what you mean if he doesn't know
- *Every building* has a road or path to its door, in its own theme, with a fitting piece in the corners
- *Builds*, an app on the computer: everything he and the cat made, with pictures, folders, delete and change
- *Nobody shares a model of it:* pictures on canvases of different sizes, and signs in front that say what this place is about
- *Later:* upper floors in walk-in houses; poses and gestures for you; clothes the cat makes for you; the look of a character as something to share

**Living together without getting stuck** (December 26)
- *The raccoon starts by himself* if his question about the starting area isn't answered within 5 minutes, also while you sit at the computer. After an answer he begins in under a minute
- *Nobody walks on the spot:* on a moving floor that goes the other way they step off and walk beside it. They don't walk through each other, move over when asked, and count as there when the other one stands on the spot
- *Nothing said over and over:* what they bring up by themselves takes longer and longer to come again if nobody reacts
- *Playing:* a game the other one had no time for is made up for later; "stop" is stop for both
- *News about a word nobody knows:* it tells you that it made one up, and asks whether it got it right

**Tabs and favorite channels** (same day)
- *Built:* tabs in the browser (`tabs.gd`, `tab_strip.gd`). You, the cat and the raccoon each have their own, also after a reload. A tab is only a note (page, how far down, how far
  into the film), so many open ones cost nothing. The animals open things for later, come back to them, and close what no longer interests them
- *Built:* a video can be paused, left open in its tab and watched to the end later. No video twice
- *Built:* channels (`channels.gd`). You recommend some, in their app on the computer or by talking ("you should watch videos by ..."); they look for that channel and watch the newest one they
  haven't seen. They also find channels by themselves, and drop those they stop liking
- *Later:* they recommend channels to you and to each other; watching something together in one tab

## Trying it on your PC

- The game looks for a new version every few minutes, waits for a quiet moment, saves, and comes back as the new one (`scripts/updates.gd`).
  Every build that passes its checks is put up as `newest` on GitHub, so pushing here is all it takes
- The folder `update` next to the game shows how it's going: `state.json` (version, speed, memory, who does what, what went wrong), written every two seconds
- `do.json` in there asks for something once: `{"try": true}` asks every service one harmless question and the model one thing (answers in `tried.json`), `{"look": true}` puts a picture into `look.png`, `{"surf": "cat"}`, `{"pace": 4.0}`, `{"stand": [0.0, 8.0, 0.0]}`.
  Nothing you look at yourself is written down or pictured
- The world is kept in `world` next to the game, not in Windows' own folders, so the game folder can be copied to another computer as it is (`World.live_beside`)
- `state.json` also tells how many questions the small model answered (`thoughts`), and what an animal at the computer did last and sees (`who.….surfing`)
- **Tried so far** (Windows 11, RTX 5060 Ti): 165 pictures a second, about 2.5 GB of memory; two updates came in by themselves, 2 seconds each; the browser, the ad
  list, the model (half a second for a thought) and 13 of 14 services work. Found and mended there: the model's answers were never waited for, answers full of
  blanks, going round in circles on two pages, typing behind what already stood in the search box

What to look at, in this order: does it start and how fast is it; does an update come in while it runs; a real page on one side; both animals and you
at the computer at once; does the model wake up, and how long is a thought; can you hear them; which services answer; one wish through Claude Code.
