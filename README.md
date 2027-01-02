# Purple Thread

A tiny arcade game made in **Godot 4.7.2**. Slide your bucket, catch the falling bombs, and don't let one reach the ground.

**[Play it in your browser](https://purple-thread.vercel.app)**, on a phone or a computer. Turn the sound on.

**Where it stands:** the second of five gates. Eight levels make a lap, and the laps keep getting faster. There's a pause, volume settings, your best score, and a leaderboard for you and the people you know. It's all in plain shapes for now. The real look comes next.

## Controls
| | Touch | Keyboard | Controller |
| --- | --- | --- | --- |
| Slide | Drag anywhere with one thumb | A/D or arrow keys | Left stick or D-pad |
| Pause | The two bars in the top corner | Esc | Start / Options |
| Menus | Tap | Arrow keys, Enter, Esc | D-pad, A / Cross, B / Circle |

You have three buckets, and a miss costs one. A big enough score earns one back. Catching a bomb in the middle of the bucket builds a streak, and a streak is worth more.

## The leaderboard
Every group has its own board. Make up a code, or use the one in the link you were sent, and pick a nickname of up to 12 letters. There are no accounts, and it never asks for your real name or email. Anyone who has a group's code can see its board, so share it with people you know.

With no connection the game plays the same, and your best waits on your device until the board can be reached.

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
| [levels/climb.tres](levels/climb.tres) | How the game gets harder, level by level. Open it in the Inspector |
| [menus/menus.gd](menus/menus.gd) | Which screen is up, and pausing |
| [scripts/board.gd](scripts/board.gd) | The game's side of the leaderboard |
| [server/convex/board.ts](server/convex/board.ts) | The server's side, which runs on [Convex](https://convex.dev) |
| [studio/PHASE.md](studio/PHASE.md) | What's being built now |
| [studio/DECISIONS.md](studio/DECISIONS.md) | Every call, and why |
| [studio/PLAYTESTS.md](studio/PLAYTESTS.md) | What happened each time it was played |
| [CLAUDE.md](CLAUDE.md) | Code conventions and how to run the checks |

The code is under the [MIT license](LICENSE). The name, characters, art and code are our own.
