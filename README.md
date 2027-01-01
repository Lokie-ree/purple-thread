# Purple Thread

A tiny arcade game made in **Godot 4.7.2**. Slide your bucket, catch the falling bombs, and don't let one reach the ground.

**[Play it in your browser](https://purple-thread.vercel.app)**, on a phone or a computer. Turn the sound on.

**Where it stands:** early. The first of five gates has passed: one level that keeps getting faster, with sliding, catching, sound, a score, losing and trying again, all in plain shapes. Menus, more levels, a leaderboard and the real look come later.

## Controls
| | Touch | Keyboard | Controller |
| --- | --- | --- | --- |
| Slide | Drag anywhere with one thumb | A/D or arrow keys | Left stick or D-pad |
| Begin, go again | Tap | Enter or Space | A / Cross |

You have three buckets, and a miss costs one. A big enough score earns one back. Catching a bomb in the middle of the bucket builds a streak, and a streak is worth more.

## Run it yourself
1. Get [Godot 4.7.2](https://github.com/godotengine/godot/releases/tag/4.7.2-stable), the standard version. It's free.
2. Download this repo (the green **Code** button, then **Download ZIP**) and unzip it, or clone it.
3. In Godot's Project Manager, choose **Import** and pick `project.godot`.
4. Press **F5**.

### Your first change
1. Open `scenes/main.tscn` and click the **Bucket** node.
2. In the Inspector, under **Shape**, change **Width** from 72 to 140. Rest your mouse on any setting to see what it does.
3. Press **F5**. Nearly everything lands in the bucket.
4. Put it back to 72 when you're done.

## What's in here
| File | What it's for |
| --- | --- |
| [GAME_BRIEF.md](GAME_BRIEF.md) | What the game is, and the rules it's built by |
| [scripts/game.gd](scripts/game.gd) | The referee: catches, misses, score, and losing |
| [levels/level_1.tres](levels/level_1.tres) | The level's numbers. Open it in the Inspector |
| [studio/PHASE.md](studio/PHASE.md) | What's being built now |
| [studio/DECISIONS.md](studio/DECISIONS.md) | Every call, and why |
| [studio/PLAYTESTS.md](studio/PLAYTESTS.md) | What happened each time it was played |
| [CLAUDE.md](CLAUDE.md) | Code conventions and how to run the checks |

The code is under the [MIT license](LICENSE). The name, characters, art and code are our own.
