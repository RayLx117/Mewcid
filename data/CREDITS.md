# Where things come from

Mewcid looks things up while it runs. What it finds there is not part of this repository. `data/shapes.txt` only lists names of files.

## In the game
[Godot Engine](https://godotengine.org) (MIT).

**words.txt**: from [SCOWL](http://wordlist.aspell.net), Copyright 2000-2016 by Kevin Atkinson, through
[wordlist-english](https://github.com/jacksonrayhamilton/wordlist-english) (MIT). Permission to use, copy, modify, distribute
and sell these word lists, the associated scripts, the output created from the scripts, and its documentation for any purpose
is hereby granted without fee, provided that the above copyright notice appears in all copies and that both that copyright
notice and this permission notice appear in supporting documentation. Kevin Atkinson makes no representations about the
suitability of this array for any purpose. It is provided "as is" without express or implied warranty.

**The browser** in the computer is [Godot CEF](https://github.com/dsh0416/godot-cef) (MIT) with the
[Chromium Embedded Framework](https://bitbucket.org/chromiumembedded/cef) and Chromium (BSD and other licenses, in `cef-licenses`).
**The thinking** runs on [NobodyWho](https://github.com/nobodywho-ooo/nobodywho) (EUPL 1.2) with a small Qwen model, which the game
fetches from Hugging Face the first time.

What the animals find on the web belongs to the people who made it. In here it becomes a small drawing or a figure in their own squares,
and every find remembers the page it came from.

## Asked while it runs
| Place | For |
|---|---|
| [Free 3D Models by Mint](https://github.com/mintdotgg/free-3d-models) (CC0) | What things look like from all sides. `data/models.txt` lists their names, each file is fetched when somebody wants it |
| [NASA 3D Resources](https://github.com/nasa/NASA-3D-Resources) | Real shapes: spacecraft, craters, asteroids, storms |
| [Terrain tiles on AWS](https://registry.opendata.aws/terrain-tiles/) | The ground of real places |
| [Wikimedia Commons](https://commons.wikimedia.org) and [Openverse](https://openverse.org) (with Freesound) | Recordings. Only ones that are free to use and change; who made it is written on the thing that uses it |
| [The Session](https://thesession.org) | Folk tunes |
| [EasyList and EasyPrivacy](https://easylist.to) (GPL 3 or CC BY-SA 3.0) | What ads look like, so the browser leaves them out. Not part of the game, each copy gets them from there |
| [Open-Meteo](https://open-meteo.com) | Weather, waves, where places are |
| [USGS](https://earthquake.usgs.gov) | Earthquakes |
| [NOAA Space Weather](https://www.swpc.noaa.gov) | Storms on the sun |
| [Where the ISS at?](https://wheretheiss.at) | The space station |
| [iNaturalist](https://www.inaturalist.org) | Animals and plants seen just now |
| [Wikipedia](https://www.wikipedia.org) | What people are writing about right now |

## Before this is ever sold
Not read closely yet, and to be settled first:
- **Open-Meteo's** free service is, as far as we know, for non-commercial use. It would need a paid plan or another source.
- The terms of **The Session** and **Where the ISS at?**
- NASA's names and logos may not be used as if NASA supported the game.
- Recordings under "BY-SA" ask that changed versions are shared in the same way.
