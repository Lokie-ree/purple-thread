# Purple Thread: current phase

**Phase:** gate 2 of 5, Full game
**Playtests used:** 0 of 2
**Gate to pass:** Randall plays it and says "pass". Only then does `gate-2` merge to `main`.
**Rule:** only what's on this list. New ideas go to the parking lot in the [Game Brief](../GAME_BRIEF.md).

## This phase's list
- [x] Eight levels that loop into faster laps
- [x] Title, pause, and settings with separate music and effects volume
- [x] End screen with a best saved on the device, and Play again
- [x] New best: a sound, rings, and words on screen
- [x] Leaderboard: group code, nickname, live rows, offline, and its server code
- [ ] The server on Convex, and one call to it from a real phone
- [x] A separate review of the new code. It found 12 problems, and all 12 are fixed
- [ ] A short code tour
- [ ] The web build on the preview link

## The Brief's rules to test at this gate
| Rule | Tested by | Result |
| --- | --- | --- |
| Every miss was catchable, for three laps | `catch_check` | Passed on all three inputs |
| There is always one more level | `catch_check`, 24 waves | Passed |
| The game plays offline | `board_check`, `phone_check` | Passed. Airplane mode on a real phone still to do |
| Groups stay separate | `npm test` in `server/` | Passed |
| Leaving freezes the run and its sound | `phone_check`, `menu_check` | Passed. A real locked phone still to do |
| Never depends on where it's hosted, and can send and read a score | `phone_check`, from a subfolder | Passed with a stand-in for Convex |

## Tune rounds (2 per target, then keep, cut or park)
| Target | Rounds used | Status |
| --- | --- | --- |
| How the slide feels under a thumb | 0 | Keep. Thumb gain 1.4 |
| How fast it gets hard | 0 | Keep |

## Learning goals
| Godot concept | Planned for | Seen working in |
| --- | --- | --- |
| Audio buses | Gate 1 | `default_bus_layout.tres`, `scripts/sfx.gd` |
| Menus, pause, settings | Gate 2 | `menus/` |
| Calling an online service | Gate 2 | `scripts/board.gd` |
| Effects and polish | Gate 3 | |
| Live data in play | Gate 4 | |

## To show at the gate
- The calls marked "to confirm at the gate" in [DECISIONS.md](DECISIONS.md)
- Ask what gate 1 left open, listed in [PLAYTESTS.md](PLAYTESTS.md)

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
