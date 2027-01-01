# Purple Thread: Game Brief

Approved by Randall on January 1, 2027. The Features list is locked, and a change to this Brief needs a yes from Randall. **Agreed** means Randall said yes. **Proposed** marks a suggestion of Claude's that was approved with the whole Brief.

## Learning goal (Godot)
**Agreed:** menus, pause, settings, and audio buses (separate volume controls for music and effects). They carry back to the earlier games and forward to every later one.

**Also new here:** talking to an online service from Godot. It is part of the leaderboard feature, so it stays small.

## Question
**Proposed:** Will someone who loved the original keep starting new runs without being asked?

**Because** the climb never ends, and people they know are on the board.

**It's a yes if** the core player starts at least three more runs unasked, and says in their own words what felt special.

## One-line pitch
**Proposed:** Bombs fall faster and faster, you have three chances, and people you know are one score ahead of you.

## Core loop
**Proposed**
1. A wave of bombs falls. Slide to catch each one.
2. Each catch scores. Center catches build a streak worth more. Later levels fall faster and score more.
3. A miss blows up everything on screen and costs one of three buckets. The next wave starts gently, so there is time to breathe.
4. A big enough score earns a bucket back.
5. When the last bucket goes, the leaderboard shows who is just above you, and one tap starts again.

## The climb, designed backward from the end
**Proposed:** eight numbered levels make one lap. After level 8 you start again at level 1, faster, and the laps never run out. This matches what the core player remembers: a set number of levels, then starting over. The levels are planned from the hardest one back.

| Part of a run | What it asks for |
| --- | --- |
| The end that nobody beats | Staying calm at a speed only the best players reach. It keeps creeping up. |
| The wall, where most good runs end | Reading two bombs ahead while keeping a streak alive |
| The middle | Handling quick changes of direction |
| The opening | Learning to slide and catch, with no words on screen |

**What a run-50 player does that a run-10 player doesn't:** catches in the middle of the bucket. A simulation of these numbers showed that chasing the lowest bomb catches everything, so catching alone would only test reactions. A center catch builds a streak that is worth more, and an edge catch is safe but ends it. That gives good players something to chase on every bomb.

## Measuring stick
**Proposed targets,** to be measured in the test room before anything is sized from them.

| Number | Starting target |
| --- | --- |
| Bucket width | One fifth of the play area |
| Bucket top speed | Crosses the play area in 0.6 seconds, on every input |
| Bomber top speed | Never faster than the bucket |
| Fall time, first wave | 2.0 seconds |
| Fall time, level 8 of the first lap | About 1.2 seconds |
| First lap, all eight levels | About 1 minute |
| Fall time at the wall | About 0.8 seconds, around the third lap |
| A good run | 2 to 4 minutes |

**The fairness rule:** if every bomb in a wave falls at the same speed, and the bomber is never faster than the bucket, every wave can be caught. The bucket only has to repeat the bomber's path one fall time later. Nobody can make an impossible wave, including us.

## The look and the sounds
**What the core player remembers:** purple bombs that sizzle and explode, a man on a barrel, and a feeling of excitement and intensity.

**Proposed, from those memories**
- The bombs are the brightest thing on a dark screen. Each one trails a burning purple thread for a fuse, and it sizzles louder as it falls.
- Purple belongs only to what you catch. Nothing else on screen wears it. The bomber rides a rolling barrel along the top. The way it rolls tells you where the next bomb is going. He is round and grumpy, with a big mustache and a rusty orange coat. He looks smug when you miss and panics when you are about to pass him.
- The sound tightens with every level, so the intensity is heard as well as seen.
- A miss is the biggest moment on screen: every bomb goes off in a chain.

**Already settled across these games:** a clean, dark look, no black borders, and sound from the first playable room.

The name, characters, art and code are all our own. Nothing is copied from the original.

## Win and lose
**Proposed:** there is no final win. You lose when the third bucket goes. You win by passing your own best, or the person above you.

## Who plays, and on what
- **Agreed:** the core player comes first. If it feels special to them, it counts as fun.
- **Agreed:** players are in different homes on different devices, and phones come first.
- **Agreed:** the phone is held upright and played with one thumb. **Proposed:** on a wide screen the play area stays upright in the middle, and the background fills the rest.

**Newest player, proposed:** someone who rarely plays games. The first level has to be catchable without instructions. If they get stuck, a few words go on screen.

**Strongest player, proposed:** someone who chases records. Center-catch streaks and later laps are for them, and neither makes level 1 harder.

## How we work
**Agreed: hands-off.** Randall plays and decides at the end of each phase, and talks only to the coordinator. In between, each finished piece goes into that phase's own branch. The live game changes only when a gate passes. Anything public, paid or permanent, and any change to this Brief, still goes to Randall first.

## Controls
**Proposed.** The original used a dial, so sliding has to feel as direct as a dial did.

| Action | Touch | Keyboard | Controller |
| --- | --- | --- | --- |
| Slide | Drag anywhere with one thumb | A and D, arrow keys | Left stick, D-pad |
| Confirm | Tap | Enter, Space | A / Cross |
| Pause | Small target in a top corner | Esc | Start / Options |

## Design pillars
**Proposed**
1. **One thumb is enough.** If it needs a second, it doesn't go in.
2. **Every miss was catchable.** The fairness rule decides arguments.
3. **There is always one more level.**
4. **The person above you has a name.** Beating someone you know matters more than a big number.
5. **Back in within two seconds.** Nothing slow stands between losing and trying again.

## Features
Locked on January 1, 2027.
1. Slide and catch, with three buckets and eight levels that loop faster
2. Scoring, and earning a bucket back
3. Sound and effects for every catch, miss and new best
4. Title screen, pause, and settings with separate music and effects volume
5. End screen with your best saved on the device, and Play Again
6. Live leaderboard with nicknames and a group code
7. The twist: your rival is the bomber

## The live leaderboard
**Agreed:** Convex holds the scores, and Vercel hosts the game.

**Proposed rules**
- Score decides the ranking, and the board also shows the level reached and the time survived. The bomber sets the pace, so nobody can finish a level sooner by playing better. That makes time a poor way to rank.
- Nicknames only. No accounts, emails or real names.
- A group code keeps each group on its own board.
- If the connection drops, the game still plays and keeps your best on the device.
- A small test on a real phone comes before the full board, because nothing here has called an online service from Godot yet.

Scores sent from a browser can be faked. For a board among people who know each other, that is fine.

## The twist: your rival is the bomber
**Agreed on December 31, 2026.** The bomber on the barrel is the person just above you on the leaderboard, with their nickname over their head. Pass their score mid-run and they get knocked off, and the next person up climbs on. Every run becomes a climb through people you know.

It needs no explaining and no second role to build, because it uses the leaderboard's own data. With no connection, or once you lead the board, the bomber is your own best score.

**The other option, your turn to drop:** after you catch a wave, you steer the bomber and record the next one for someone else. It is a bigger surprise and a bigger build. It is parked for a later game.

## Build order
**Proposed.** Five gates, with one playtest at each and a second only if something needs fixing.

| Gate | What Randall plays | Godot learned |
| --- | --- | --- |
| 1. Core loop | One level with sliding, catching, sound, score, losing and trying again | Audio buses |
| 2. Full game | Eight looping levels, end screen, menus and the live leaderboard. The core player's first try comes after this. | Menus, pause, settings, online calls |
| 3. Tune and juice | The same game with its real look, sound and feel | Effects and polish |
| 4. The twist | Your rival on the barrel | Using live data in play |
| 5. Finish | The whole game on real phones, then the v1.0 tag | Release checks |

## How each rule gets tested
| Rule | Test | Gate |
| --- | --- | --- |
| One thumb is enough | Play a whole run one-handed on a real phone | 1 |
| Every miss was catchable | A scripted player catches every bomb in every level, for three laps | 1 and 2 |
| Every input has the same top speed | A measuring check on touch, keyboard and controller | 1 |
| Back in within two seconds | Time it from the last loss to the next bomb | 1 |
| There is always one more level | A scripted player runs three laps without a stall | 2 |
| The game plays offline | Turn on airplane mode mid-run | 2 |
| Groups stay separate | Two group codes never see each other's scores | 2 |
| Leaving the game freezes the run and its sound | Lock a real phone mid-run and come back | 2 and 5 |
| Purple belongs only to what you catch | Check a recording of every screen | 3 |
| The person above you has a name | Pass a test rival mid-run and see the next one climb on | 4 |
| The game never depends on where it's hosted | Run the same build from a subfolder on a different web address, and send and read a score | 2 and 5 |

## Carried over from Lantern Leap
**Proposed.** Carry: the home screen app with its own icon, the loading screen, iPhone sound in silent mode, and a first tap that only wakes the sound. Skip: the sideways screen, best times, ghosts and medals.

**Where it lives, proposed:** a public GitHub repo named purple-thread with the MIT license, the same as Lantern Leap.

**The hosting rule, agreed:** the game never depends on where it's hosted. It uses relative file paths, and it reaches the leaderboard by its full web address. Vercel hosts it for now and gives a preview link for each playtest. A later itch.io version is then a small job.

## Keep
Nothing yet. What Randall loves as built goes here, with the values behind it.

## Out of scope
**Proposed:** accounts, chat, power-ups, several characters, live two-player matches, app store versions, and Lantern Leap v1.0, which keeps its own plan.

## Parking lot
| Idea | From | Status |
| --- | --- | --- |
| Shared leaderboard | Earlier games | In, as Feature 6 |
| Building web versions automatically | Earlier games | Still parked |
| An itch.io page | Earlier games | Still parked |
| The liar, and the fake in the crowd | Earlier games | Still parked |
| "Your light is your speed" | Earlier games | Still parked |
| A dash | Earlier games | Out, because it breaks one thumb |
| Hidden shortcuts | Earlier games | Out, because there is no route to cut |
| Sliding with a mouse on a computer | Claude, 2027-01-01 | Parked. Not in the Controls table |
