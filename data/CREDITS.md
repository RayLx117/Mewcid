# Where things come from

Mewcid looks things up while it runs. What it finds there is not part of this repository. `data/shapes.txt` only lists names of files.

## In the game
[Godot Engine](https://godotengine.org) (MIT).

**words.txt** and **spelling.txt**: from [SCOWL](http://wordlist.aspell.net), Copyright 2000-2016 by Kevin Atkinson, through
[wordlist-english](https://github.com/jacksonrayhamilton/wordlist-english) (MIT). Permission to use, copy, modify, distribute
and sell these word lists, the associated scripts, the output created from the scripts, and its documentation for any purpose
is hereby granted without fee, provided that the above copyright notice appears in all copies and that both that copyright
notice and this permission notice appear in supporting documentation. Kevin Atkinson makes no representations about the
suitability of this array for any purpose. It is provided "as is" without express or implied warranty.

**kinds.txt**, **sorts.txt** and **meanings.txt**: worked out from [WordNet](https://wordnet.princeton.edu) 3.1, Princeton University.
Its licence:

```
WordNet Release 3.0

This software and database is being provided to you, the LICENSEE, by
Princeton University under the following license.  By obtaining, using
and/or copying this software and database, you agree that you have
read, understood, and will comply with these terms and conditions.:

Permission to use, copy, modify and distribute this software and
database and its documentation for any purpose and without fee or
royalty is hereby granted, provided that you agree to comply with
the following copyright notice and statements, including the disclaimer,
and that the same appear on ALL copies of the software, database and
documentation, including modifications that you make for internal
use or for distribution.

WordNet 3.0 Copyright 2006 by Princeton University.  All rights reserved.

THIS SOFTWARE AND DATABASE IS PROVIDED "AS IS" AND PRINCETON
UNIVERSITY MAKES NO REPRESENTATIONS OR WARRANTIES, EXPRESS OR
IMPLIED.  BY WAY OF EXAMPLE, BUT NOT LIMITATION, PRINCETON
UNIVERSITY MAKES NO REPRESENTATIONS OR WARRANTIES OF MERCHANT-
ABILITY OR FITNESS FOR ANY PARTICULAR PURPOSE OR THAT THE USE
OF THE LICENSED SOFTWARE, DATABASE OR DOCUMENTATION WILL NOT
INFRINGE ANY THIRD PARTY PATENTS, COPYRIGHTS, TRADEMARKS OR
OTHER RIGHTS.

The name of Princeton University or Princeton may not be used in
advertising or publicity pertaining to distribution of the software
and/or database.  Title to copyright in this software, database and
any associated documentation shall at all times remain with
Princeton University and LICENSEE agrees to preserve same.
```

**The browser** in the computer is [Godot CEF](https://github.com/dsh0416/godot-cef) (MIT) with the
[Chromium Embedded Framework](https://bitbucket.org/chromiumembedded/cef) and Chromium (BSD and other licenses, in `cef-licenses`).
**The thinking** runs on [NobodyWho](https://github.com/nobodywho-ooo/nobodywho) (EUPL 1.2) with a small Qwen model, which the game
fetches from Hugging Face the first time.

What the animals find on the web belongs to the people who made it. In here it becomes a small drawing or a figure in their own squares,
and every find remembers the page it came from.

## Asked while it runs
| Place | For |
|---|---|
| [Sketchfab](https://sketchfab.com) | Where they look for the 3D shape of a thing. Only models everybody may use and change (CC BY or CC0). Who made it is written on the thing |
| [Objaverse](https://huggingface.co/datasets/allenai/objaverse) by the Allen Institute for AI (ODC-By 1.0) | Where the files of those models lie |
| [Free 3D Models by Mint](https://github.com/mintdotgg/free-3d-models) (CC0) | What things look like from all sides. `data/models.txt` lists their names, each file is fetched when somebody wants it |
| [Smithsonian 3D](https://3d.si.edu) (CC0) | Things out of a museum |
| [Gazebo](https://app.gazebosim.org), [BlenderKit](https://www.blenderkit.com), [Poly Haven](https://polyhaven.com), [OpenGameArt](https://opengameart.org), [3D Scans](https://threedscans.com), [Zenodo](https://zenodo.org), [3DMR](https://3dmr.eu) | More 3D models, for the animals and for the printer. Only ones that are free to use and change (CC0, CC BY, CC BY-SA, BlenderKit's royalty free ones). Who made it is written on the thing |
| [Amazon Berkeley Objects](https://amazon-berkeley-objects.s3.amazonaws.com) by Amazon.com (CC BY 4.0) | Furniture and lamps. `data/furniture.txt` says what each file is (made by `tools/make_furniture.py`), each file is fetched when somebody wants it |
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
