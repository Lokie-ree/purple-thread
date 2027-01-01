# CLAUDE.md: Purple Thread

Tiny 2D Godot arcade game: slide a bucket, catch the falling bombs. The design source of truth is `GAME_BRIEF.md`. Read it before changing gameplay.

## Engine & language
- **Godot 4.7.2, GDScript only.** Never use Godot 3 syntax:
  - `@export`, `@onready`, `@tool` (not `export`, `onready`, `tool`)
  - `CharacterBody2D` + `velocity` + `move_and_slide()` with no arguments (not `KinematicBody2D`)
  - `signal_name.connect(callable)` and `signal_name.emit()` (not `connect("sig", self, "fn")` or `emit_signal`)
  - `await` (not `yield`); `queue_redraw()` (not `update()`)
- Use static typing on variables, parameters, and return types (`var speed: float = 10.0`, `-> void`).
- If an expression's type can't be inferred (dynamic node access), use an explicit type instead of `:=`.

## Input: touch, keyboard, and controller, always
- Gameplay reads **named actions** from the Input Map (Project Settings > Input Map), never raw keys or buttons. Touch is handled in one place, `scripts/touch.gd`: a tap becomes `confirm`, and a drag becomes a distance that only the bucket asks for.

| Action | Touch | Keyboard | Controller |
| --- | --- | --- | --- |
| `slide_left`, `slide_right` | Drag anywhere | A/D, arrow keys | Left stick, D-pad |
| `confirm` (begin, go again) | Tap | Enter, Space | A / Cross |

- Pause comes at gate 2, with the rest of the menus.
- Every input has the same top speed. `slide_check` measures it.
- A new action needs all three in the same change. A change that adds or alters input isn't done until it's been checked on all three.

## Tuning rules
- Every gameplay number (speeds, jump heights, timers, colors) is an `@export` variable, grouped with `@export_group`. Don't hard-code magic numbers in logic.
- Give each export a `##` doc comment so it shows a tooltip in the Inspector.
- Change values in the scene or the Inspector. Change script defaults only when the new value should apply everywhere.

## Project conventions
- Scripts live in `scripts/`, scenes in `scenes/`, and the level's numbers in `levels/`. The game opens on `scenes/main.tscn`.
- `scripts/game.gd` is the referee. It moves the bucket, the bomber and the bombs in a fixed order, decides what counts as a catch, and sends signals (`caught`, `chain_started`, `bomb_blew`...). `scripts/feel.gd` listens and does every burst, shake and sound, so feel work never touches the rules.
- **The fairness rule:** every bomb in a wave has the same fall time, and the bomber is never faster than the bucket. `LevelData` holds the numbers and `catch_check` proves it.
- Positions are inside `Field`, the upright play area. It is always 360 wide and as tall as the screen. Fall time is in seconds, so a taller phone is not an easier game.
- Never use a drag event's `relative`. With two fingers down, Godot's web build can measure it from the wrong finger. `scripts/touch.gd` keeps each finger's last place instead, and `phone_check` tests it in a real browser.
- The clock counts fixed steps, 120 a second, never screen frames.
- Autoloads: `Touch` (fingers) and `Sfx` (every sound, by name, made in code by `scripts/tone.gd`).
- Sound goes through two audio buses, `Music` and `Effects`, in `default_bus_layout.tres`. Every new sound picks one. Don't put bus effects such as reverb on them: the web build plays sounds as samples, which skip bus effects.
- Purple belongs only to what you catch: the bomb, its thread and its blast.
- The web build lives in `web/`, committed so Vercel can serve it. Only the lead thread exports it, once per playtest: `godot --headless --path . --export-release "Web" web/index.html`
- `web/manifest.webmanifest` is written by hand and survives a rebuild. Its paths are relative, because the game never depends on where it's hosted. The page's own code is `html/head_include` in `export_presets.cfg`: loading screen, sound in an iPhone's silent mode, full screen.
- The icon and the loading screen picture are drawn by `tools/make_app_icon.gd`, never by hand in the `.png`. The top of it says how to run it.
- Graybox visuals only until gate 3: shapes drawn with `_draw()`.
- Never edit the `.godot/` folder.

## Verification (required after every change)
Work runs in the cloud, where Godot 4.7.2 for Linux is `godot`. On the Windows PC, use `C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe` instead.

```
godot --headless --path . --import
godot --headless --path . --quit-after 240
```

A change counts as done only when the output has **no** `SCRIPT ERROR`, `Parse Error`, or `ERROR:` lines. Then run every check that matches the change, in place of `slide_check`:

```
godot --headless --fixed-fps 120 --path . res://tests/slide_check.tscn
```

| Check | Run it after changing | Must end with |
| --- | --- | --- |
| `slide_check` | The bucket or any input | `SLIDE CHECK PASSED` |
| `catch_check` | The level's numbers, the bucket, the bomber or a bomb | `CATCH CHECK PASSED` |
| `loop_check` (misses, buckets, losing, going again) | `scripts/game.gd` | `LOOP CHECK PASSED` |
| `sound_check` | `scripts/sfx.gd` or the audio buses | `SOUND CHECK PASSED` |

`catch_check` plays two bomber paths on each input, about a minute each. Add `-- touch`, `-- keys` or `-- stick` to run one part, and run the three at once.

`players_report` isn't a pass or fail. It plays whole runs with a clumsy, a steady and a sharp scripted player, and prints how long each lasts.

After an export, `node tests/phone_check.mjs` plays the web build in a phone-sized browser, from a subfolder. It fails if a tap, a drag, losing or going again stops working.

## Studio rules (how we work)
Randall is the **Director** and makes every creative call. Claude works in three named hats and says which one is talking:
- **Producer:** tracks the phase, the scope lock, and the tuning budget in `studio/PHASE.md`. Says no to new ideas mid-phase and parks them.
- **Designer:** proposes 2–3 options, each checked against the pillars and the Keep/Avoid lists in `GAME_BRIEF.md`.
- **Builder:** writes the GDScript, runs the verification above, and briefly teaches one new Godot concept per change (a node, signal, tween, etc.).

### Five gates
The Brief's build order names them: core loop, full game, tune and juice, the twist, finish. A gate passes only when Randall plays it and says "pass". Never start the next one before that.

### Scope lock and parking lot
- Once a phase starts, its list is fixed. Any new idea (from Randall, Claude, or a student) goes into the **Parking lot** in `GAME_BRIEF.md` with a date. It is only looked at during the next Brief phase.
- Changing a locked item mid-phase is allowed only as a logged decision with a reason in `studio/DECISIONS.md`.

### Refinement budget (caps the polish loop)
- Each gate gets one playtest, and a second only if something needs fixing. Those are its two tune rounds. After that it's **keep**, **cut**, or **park**. Log which in `studio/DECISIONS.md`.

### Working rhythm: hands-off
- Randall plays and decides at the end of each phase, and talks only to the coordinator.
- One lead thread per phase. Each finished piece is a small pull request into the phase's own branch, such as `gate-1`. `main` changes only when Randall passes the gate.
- Mid-phase, these still go to Randall first, through the coordinator: anything public beyond this repo, paid or permanent, and any change to the Brief. Decide everything else, pick what's easiest to undo, and log it as "Claude, to confirm at the gate".
- Every call Randall makes goes in `studio/DECISIONS.md` the same day. Don't re-open a logged decision unless Randall asks.
- `studio/PHASE.md` stays one page and holds only what's left. History goes to `studio/PLAYTESTS.md`, from the first playtest on.
- Keep `README.md` current, in the same pull request as anything a visitor would notice.
- Each new game should make something from the earlier ones stronger. At each gate, say what got stronger and what could go back to them.
- Players can read this repo. No names, initials, or relatives, and nothing that judges or singles out a person.
