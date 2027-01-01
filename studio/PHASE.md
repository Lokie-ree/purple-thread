# Purple Thread: current phase

**Phase:** 2 of 5, Core slice. Next is gate 2 of 5 in the Brief, Full game. Not started
**Playtests used:** 0 of 2
**Gate to pass:** Randall plays it and says "pass". Only then does `gate-2` merge to `main`.
**Rule:** only what's on this list. New ideas go to the parking lot in the [Game Brief](../GAME_BRIEF.md).

## This phase's list
The lead thread writes it from the Brief's gate 2 row: eight looping levels, title, pause, settings, end screen with a saved best, and the live leaderboard. A small leaderboard test on a real phone comes before the full board.

## Start here
- Branch `gate-2` from `main`. Vercel gives it its own preview link. Branches that start with `claude/` get none.
- https://purple-thread.vercel.app is live. It changes only when a gate passes.
- `levels/level_1.tres` speeds up every wave and never ends. Gate 2 splits it into levels and laps. A miss drops the pace back two waves.
- `game.gd` starts in `ASLEEP`, then `READY`. The title screen takes their place. The first tap still has to wake the sound.
- Any finger or palm that lands counts as a tap (`scripts/touch.gd`), so menus and the pause button need to cope with a stray one.
- Leaving the game doesn't pause it yet. The Brief tests that at gate 2.
- Ask at the playtest what gate 1 left open, listed in [PLAYTESTS.md](PLAYTESTS.md).

## Tune rounds (2 per target, then keep, cut or park)
| Target | Rounds used | Status |
| --- | --- | --- |
| How the slide feels under a thumb | 0 | Keep. Thumb gain 1.4 |
| How fast it gets hard | 0 | Keep |

## Learning goals
| Godot concept | Planned for | Seen working in |
| --- | --- | --- |
| Audio buses | Gate 1 | `default_bus_layout.tres`, `scripts/sfx.gd` |
| Menus, pause, settings | Gate 2 | |
| Calling an online service | Gate 2 | |
| Effects and polish | Gate 3 | |
| Live data in play | Gate 4 | |

## To show at the gate
- The calls marked "to confirm at the gate" in [DECISIONS.md](DECISIONS.md)

## Passed gates
- **Brief:** approved by Randall 2027-01-01
- **Gate 1, Core loop:** passed by Randall 2027-01-01, on the first playtest

## Done checklist (whole game, checked in Finish)
- [ ] The Question has a written answer, or its test is ready to run
- [ ] Every Feature is built, or cut with a reason
- [ ] Every learning goal is in the game, or moved on purpose
- [ ] Every rule in the Brief's test table has passed
- [ ] Everything works on touch, keyboard, and controller
- [ ] Playtested, with notes
- [ ] Keep list written, with the values behind it
- [ ] "What I learned" note
- [ ] Merged to main and tagged
