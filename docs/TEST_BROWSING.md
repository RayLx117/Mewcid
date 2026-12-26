# Testing how the animals use the internet

For whoever tests the game on a real computer. The game does it all by itself in its practice mode. You only fill two lists, wait, and
read what it wrote.

## Start

1. Close the game. Start `Mewcid.exe -- --surf-test` (add `--fresh` to go on with the same run, `--minutes=20` to end by itself).
2. Everything is in `%APPDATA%\Godot\app_userdata\Mewcid\surf_test`.
3. First look at `summary.txt`. It must show the version of the newest release and a thinking model that is awake. "there is no browser in
   this copy" in `report.txt` means the browser didn't start: send that and the game's own log, and stop there.

| File | What it is |
| --- | --- |
| `todo.txt` | you write: a subject in each line. `build: colosseum` is for the raccoon |
| `talk.txt` | you write: `cat: hello` or `raccoon: hello` in each line |
| `summary.txt` | how it goes, in numbers |
| `report.txt` | what came of every visit |
| `talked.txt` | every line you wrote, the answer, how long it took, and whether the web was asked |
| `log.txt` | every page, click and reason |
| `001_cat.jpg` ... | every page as they saw it |
| `built_colosseum.jpg` | what the raccoon would build after reading about it |
| `thing_kite.jpg` | what would be built of a thing now, and beside it the picture it was made after (none: a model, or only words) |

## Rounds

**1. By themselves (20 minutes, both lists empty).** Do they look like people who use the internet? They have their own places, watch
something, look up what they like, or begin a question and take one that others ask. Something new should come out of it now and then.

**2. Subjects.** `todo.txt`: a mix of things (kite, teapot, axolotl), things people do (skipping stones, origami, juggling), and ideas
(cottagecore, déjà vu). For each: did it find out what it is, and how it's done or what it looks like? Then some that have clear colors:
blue jay, flamingo, poison dart frog, clownfish, fly agaric. Look at `thing_*.jpg`: does it have the colors and the shape of the picture beside it?
Nothing is built in any more, not even an owl: all of it has to come from the web.

**3. Shapes from the web.** They look for a 3D model of a thing on Sketchfab, live, like a person: type the word, look along the results, click one,
take the shape home. `todo.txt`: samurai helmet, axolotl, gramophone, taco, hot air balloon, theremin, eiffel tower, your own favorite thing.
In `log.txt` look for GO with `sketchfab.com/search`, then MODEL (which one it took, and from whom), then GOT. Does the page open in the game's browser?
Does it click on a result? Does `thing_*.jpg` look like the thing? How long from GO to GOT?
Then in the game: ask the cat "make me a gramophone", and the raccoon "build me a statue of a samurai". Both should come from a real model.

**3b. How big things are.** In `log.txt`: do they type "how big is a real ..." when the first page didn't say it, and does the answer make sense? Then in the game: "make me a
lighthouse", "make me a coffee mug", "make me a tiny lighthouse", "make me a blue whale". The mug should be small and still look like a mug. The big lighthouse should go to the raccoon and be
about as high as a real one, the tiny one shouldn't. How long does each take, and does the game stay smooth next to the big one?

**3c. Looking things up for you.** In the game: "look up capybaras", "look up juggling", "what is a kalimba?", three to each animal. They now also listen to the short answer the
search engine gives by itself (HEAR), and click the results that are about your word. Do they come back with something true about it, in a sentence a child could say? How often do
they come back with nothing? And do they ever click a result that has nothing to do with it?

**3d. Special days.** In `todo.txt`: `christmas`, `halloween`, `what holiday is today`. In the game (on a holiday, or the day before): do they find out by themselves what day it is? Then they
hang up lights, sing, dance, and each makes a present, one for you, too.

**3e. Videos and ads (new in 96).** Watch them on YouTube, or put `how to juggle video` in `todo.txt`. When an ad comes, do they press "Skip" within a second or two after the button is
there? Do they ever press the ad itself or "Learn more"? Do the words under the video come on, and does FILM show some of what was said? After one to three videos they should go on to something else.
Clicks: MISS should be rare now, because they wait up to six seconds for the page. Do they still open "Terms", "Guide" or sponsored cards?

**3f. Clicks and menus (new in 100).** PAGE lines may now say "its own size is ... x ...": that means Windows shows everything bigger, and before 100 they aimed beside the links. MISS should be
rare now; if not, send that size. HEAR should have the answer and never the search engine's menu ("Open menu All Images ..."). Do they stay out of Wikipedia's back rooms (Talk:, Help:, page history)?
No more "how big is a real christmas". One dead link shouldn't end a visit. AD lines have a picture now.

**3g. The printer (new in 100), needs the window.** Right-click a picture: does the menu open at the pointer, and does each kind of printing work? In the printer, building mode: `notre dame`, `white house`,
`colosseum`. Which source did it find ("The real ..." is the outline from the map)? Does it look like the real one? On openstreetmap.org, zoom in on a house and right-click it.

**3h. Tabs and channels (new in 100).** In `todo.txt`: `videos by mark rober`, `videos by practical engineering`, then the first one again. Do they find the channel, open its videos and take the newest?
The second time it must be another film. In `log.txt` look for "The tab stays open for later" and "went back to the tab": does the film go on where it stopped? Do they close tabs with the x, and do they hit it?
In the window: Ctrl+T, Ctrl+W, Ctrl+Tab, the middle mouse button on a link, and right-click, "open it in a new tab". Tell the cat "you should watch videos by ..." and look into its app, Channels.

**3i. The big update.** *Who you are:* menu, Worlds, a new world, Next. Choose something in every group, roll a few times, say "a purple dragon with a top hat", then search online for a head
and for a hat. How long until the pictures in the list are there, and does turning stay smooth? Create the world: do you look like that (F5, and in the floor), and do they say something about it?
*Real pages:* does the skip button of an ad on YouTube get pressed, and how long after it shows? *Printer:* search "dragon", look at which places answer, take one from each, move the slider for how fine.
Then the Buildings tab: walk through the door of a printed house. *Raccoon:* answer his first question with something odd ("like that clown movie") and later say "redo the starting area, make it a jungle".

**4. Buildings.** `todo.txt`: `build: colosseum`, `build: sagrada familia`, `build: pagoda`, `build: guggenheim museum`, `build: taj mahal`.
Nobody told him anything about these. Compare `built_*.jpg` with the real one: is the main idea of it there, and does it look well put together?

**5. Talking.** `talk.txt`, a few lines that belong together, for example `i went to the zoo today` / `we saw a huge elephant` / `why do
elephants have big ears` / `that's cool` / `what do you want to do now`. Is each answer what a nice 9 year old could say? "asked the web"
is where the search engine's AI helped out: did that work, how long did it take, and does the answer fit?

**6. In the game itself**, if you can steer the window: sit down at the computer while the animals surf at the other sides. Search, scroll,
click, type, watch a video. Is the picture sharp, does it react at once, does the game stay smooth?

## What the words in log.txt mean

| Word | Means | Worth a report |
| --- | --- | --- |
| BEGIN, END | a visit, and what came of it | visits that end with nothing |
| WAY | why it went online: places, watch, mine, wander, channels | the same one all the time |
| OFFER | what the search suggested while it typed | always "none for" |
| HEAR | the search engine's own answer | never there, or cut off, or not the answer |
| ASK, TOLD | a question for a talk, and what came back | "nothing", or longer than 12 s |
| WEIGH | how much a page was about what it wanted | a good page with a low number, or the other way round |
| AD | an ad in front of a video, and whether it could be skipped | the same ad for more than 40 s, or a skip button in the picture that it didn't press |
| FILM | a video began, or it is done with it: how long it watched, ads, and what was said in it | always 0 s, or never any letters of what was said |
| DOOR | a page that asks if it's a robot. It leaves and doesn't come back this time | the same place twice |
| MODEL | the 3D model it chose, or that nobody has one | "nobody has" for something common |
| GOT | a model or pictures it takes home | |
| CITY | pictures for the look of the world | |
| MISS | a click that did nothing | what was there, and the picture |
| LOST, STUCK | the page didn't come, or it stood there for 30 s | always |

## What to send back

For each round: the numbers from `summary.txt`, three things that worked, everything that didn't (with its lines from `log.txt` and the
picture's name), and one sentence on how it felt to watch.
