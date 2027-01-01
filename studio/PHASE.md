# Purple Thread: current phase

**Phase:** 2 of 5, Core slice. This is gate 1 of 5 in the Brief, Core loop
**Started:** 2027-01-01 · **Playtests used:** 0 of 2
**Gate to pass:** Randall plays it on an Android phone and says "pass". Only then does `gate-1` merge to `main`.
**Rule:** only what's on this list. New ideas go to the parking lot in the [Game Brief](../GAME_BRIEF.md).

## This phase's list
- [x] **The bucket slides** on touch, keys and controller. Done when `slide_check` measures the same top speed on all of them
- [x] **One level,** wave after wave, each a step faster. Done when `catch_check` catches every bomb in 24 waves on all three
- [x] **Score, streaks, three buckets, earning one back, losing, going again.** Done when `loop_check` passes, with the next bomb falling within 2 seconds of the last loss
- [x] **Sound from the start,** on two audio buses. Done when `sound_check` passes
- [x] **Web build** with the icon, the loading screen and sound in an iPhone's silent mode. Done when `phone_check` passes
- [x] **On a preview link.** Vercel serves the `gate-1` build, and the same files pass `phone_check`
- [x] **An independent code review.** Its findings are fixed
- [ ] **Randall's playtest**

## Tune rounds (2 per target, then keep, cut or park)
| Target | Rounds used | Status |
| --- | --- | --- |
| How the slide feels under a thumb | 0 | Thumb gain 1.4. Waiting for the playtest |
| How fast it gets hard | 0 | Waiting for the playtest |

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
- **Not tested:** any real phone, any real controller, how any of it feels. "One thumb is enough" can only be tested by hand
- Scripted players last a bit over a minute (clumsy), about 2 minutes (steady) and 4 minutes or more (sharp). How late they react is a guess until a person has played

## Passed gates
- **Brief:** approved by Randall 2027-01-01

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
