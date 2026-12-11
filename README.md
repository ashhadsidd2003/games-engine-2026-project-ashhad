# Logic Escape XR

Name: Muhammad Ashhad Siddiqui (individual project)

Student Number: D23124786

Class Group: TU856/4

Module: Games Engines 1 / eXtended Reality, TU Dublin, 2026

Engine: Godot 4.7, Meta Quest 3 (hand tracking)

Video:

[![YouTube](http://img.youtube.com/vi/a-fJPTI_KEs/0.jpg)](https://www.youtube.com/watch?v=a-fJPTI_KEs)

# Description of the project

Logic Escape XR is a VR escape room that teaches **logic gates**. You wake up trapped in a sealed lab. To get out you must first learn the six basic gates, then beat a lockdown challenge of endless, randomly generated circuit puzzles before the timer runs out.

The goal is for the player to understand **NOT, AND, OR, XOR, NAND and NOR**, read and complete truth tables, and work out what a multi-gate circuit does: the same skills that exam questions on logic circuits test.

# Instructions for use

- Put on the Quest 3 and use your **hands**. No controllers needed.
- **Press a button** by poking it with your index finger. It clicks, sinks in and changes colour: **green = 1 (ON), red = 0 (OFF)**.
- The **screen on the left** of every room tells you what to do.
- On the **main menu**, choose:
  - **LEARN:** six training rooms, one gate each. After the last one you pick a difficulty and go into the escape.
  - **ESCAPE:** pick a difficulty and go straight to the lockdown.
- **Settings:** on the main menu, the **MUSIC** and **VOICE** switches at the far corners of the desk turn the music and the narrator on (green) or off (red). Your choice is saved.
- A **MENU** button on the far right of the desk takes you back to the main menu from any room. It needs two taps ("SURE? TAP AGAIN") so you can't quit by accident.

## The training rooms

Each room shows one gate wired to switches and a light, with the gate's truth table in 1s and 0s. A narrator voice introduces the gate. Get the light into the right state and the door slides open.

| Room | Gate | Task |
|---|---|---|
| 1 | **NOT** | The switch starts ON, so the light is OFF. Flip it to turn the light ON. |
| 2 | **AND** | Light ON only when **both** switches are ON. |
| 3 | **OR** | Light ON when **at least one** switch is ON. |
| 4 | **XOR** | Light ON when the switches are **different**. |
| 5 | **NAND** | Starts with the light ON. Turn it **OFF** (only both switches ON does that). |
| 6 | **NOR** | Light ON only when **both** switches are OFF. |

## The escape challenge (Puzzle Lab)

The lab is in lockdown. A countdown clock runs on the wall, and three **power cells** next to the desk are dead. Every 3 correct answers in a row restores one cell and raises the level, which makes the circuits bigger. Restore all three cells and the exit door opens.

The puzzles rotate between three types:

- **Predict:** the switches are locked. Will the light be ON or OFF? Press **1** or **0**. One try only.
- **Light it up:** flip switches to turn the light on, but you only get the **minimum number of flips needed**, so random poking doesn't work.
- **Truth table:** a two-switch circuit and its truth table with two outputs missing. Fill them in one at a time with 1 and 0.

After every answer the wires light up green where they carry a 1, and the screen shows the working gate by gate, e.g. `AND(1, 0) = 0`, then `OR(0, 1) = 1`. A wrong answer explains why it was wrong.

**Consequences and rewards**

- A wrong answer costs a **life** and **time**, flashes the room red and resets your streak. Lose all lives, or run out of time, and the lab seals itself: **GAME OVER**, with RETRY and MENU buttons.
- A right answer gives points (more for higher levels and longer streaks) and **+10 seconds**.
- Under 30 seconds, the room light pulses red and a warning beep counts down.
- Escaping gives a final score (puzzle points + time bonus + lives bonus), a **rank (S, A, B or C)**, and saves your **best score**, which is shown on the menu.
- **Mistake review:** every puzzle you get wrong is saved (the last 10), together with the answer you gave. In later runs it comes back as a **REVIEW** round showing what you answered last time, until you get it right.
- A **HINT** button on the far left of the desk (two taps) shows the rules of the gates in the circuit, or which switch to flip next.

**Difficulty**

| | Easy | Medium | Hard |
|---|---|---|---|
| Time | 8 min | 5 min | 3 min |
| Lives | 5 | 3 | 2 |
| Wrong answer | -10 s | -15 s | -20 s |
| Hint | free | -10 s | -20 s |
| Correct answers per power cell | 2 | 3 | 3 |
| Extra flips in Light it up | +2 | 0 | 0 |
| Points | x1 | x1 | x2 |

## Feel and comfort

- **Fade to black** whenever you move between rooms, so the jump never feels like a lurch.
- **Safe buttons:** a button ignores your finger for just over a second after it appears, only counts a *new* touch (a finger already resting there does nothing), and can't double-press if your hand wobbles. HINT and MENU sit at the far edge of the desk and need two taps.
- **Sound:** clicks, door, correct/wrong sounds, a warning beep, a robotic "lab computer" narrator voice, a calm music track for the menu and training, and a tense track for the escape.
- Playable **sitting down**: everything is within reach from one spot.

# How it works

## Scenes and scripts

| Piece | Files | Job |
|---|---|---|
| Switch | `switch.tscn`, `switch.gd` | An `Area3D` that detects the fingertip. Toggles on/off, animates, clicks and emits a `switched` signal. Includes the safety delay and double-press protection. |
| Lamp | `lamp.tscn`, `lamp.gd` | Grey when off, glowing yellow when on. |
| Door | `door.tscn`, `door.gd` | Slides up or down with a tween and plays sounds. |
| Lab room | `lab_room.tscn`, `lab_room.gd` | Walls, coloured light strips, desk, doorway, info screen and wall clock. Each room sets its own title, text and colour. |
| Circuit view | `circuit_view.gd` | Draws any circuit on the desk from code: switches, gate blocks, wires and the lamp. Colours each wire by the value it carries. |
| Training room | `room_1/2/3.tscn`, `room_xor/nand/nor.tscn`, `room.gd` | Lab room + circuit + door. Opens the door when the light matches the target. Emits `solved`. |
| Puzzle brain | `puzzle_brain.gd` | Generates, solves and explains circuits. |
| Puzzle Lab | `room_4.tscn`, `puzzle_lab.gd` | The escape challenge: rounds, lives, timer, score, hints, power cells, game over and escape. |
| Menu | `menu_room.tscn`, `menu.gd` | Learn/Escape, then Easy/Medium/Hard. Emits `chosen`. Also holds the MUSIC and VOICE switches and saves them. |
| Narrator | `narrator.gd`, `voice/` | Plays the recorded voice line for a sentence. Each file is named after the MD5 fingerprint of its sentence, so the code just calls `Narrator.say("...")`. |
| Game | `main.tscn`, `game.gd` | The player and all the rooms. Moves the player between rooms with a fade, plays the music and owns the MENU button. |

## Signals: how the pieces talk

Each piece only knows about the pieces inside it, and announces changes with a signal:

- Training: `switch` → `switched` → **circuit view** updates the wires → `switches_changed` → **room** checks the light and opens the door → `solved` → **game** fades and moves the player to the next room.
- Menu: **menu** → `chosen("escape", "HARD")` → **game** moves the player to the lab and calls `start("HARD")`.
- Escape: **puzzle lab** → `started` / `solved` → **game** switches the music.

## The puzzle generator (`puzzle_brain.gd`)

A logic circuit is a **tree**: the light is the root, gates are the branches and switches are the leaves. The generator builds random trees **recursively**:

- `make_circuit()`: at the depth limit, or on a random "stop early" roll (1 in 3), make a switch. Otherwise pick a random gate and build its inputs (one for NOT, two for the rest). The early stop gives lopsided circuits like `OR(AND(A, B), C)`, like the ones in exams. Level 1 uses AND, OR and NOT; from level 2, XOR, NAND and NOR are added too.
- `evaluate(node, switches)`: also recursive. A switch returns its value; a gate evaluates its inputs and combines them.
- **Generate and test:** circuits and puzzles are generated at random, then checked, and thrown away if unsuitable. There are at most 4 switches (16 combinations), so every check is done by brute force over all of them:
  - at most 4 switches, and a minimum number of gates per level;
  - no `NOT(NOT(x))`;
  - Predict: ON and OFF answers come up equally often, so always guessing one answer doesn't work;
  - Light it up: the circuit starts OFF, and the flip limit is the smallest number of flips that lights it (found by trying every combination);
  - Truth table: exactly two switches, with two random rows hidden.
- `nearest_solution()` finds the closest winning switch setting, which the hint uses to say which switch to flip.
- `explain()` writes out the working gate by gate for the feedback screen.

`circuit_view.gd` lays the tree out on the desk: switches in the left column, each gate one column to the right of its furthest input and halfway between its inputs vertically, and the lamp on the far right.

# List of classes/assets in the project

| Class/asset | Source |
|---|---|
| `switch.gd`, `switch.tscn` | Self written |
| `lamp.gd`, `lamp.tscn` | Self written |
| `door.gd`, `door.tscn` | Self written |
| `lab_room.gd`, `lab_room.tscn` | Self written |
| `circuit_view.gd` | Self written |
| `room.gd`, `room_1/2/3.tscn`, `room_xor/nand/nor.tscn` | Self written |
| `puzzle_brain.gd` | Self written (design worked out with the AI assistant, see below) |
| `puzzle_lab.gd`, `room_4.tscn` | Self written |
| `menu.gd`, `menu_room.tscn` | Self written |
| `narrator.gd` | Self written |
| `game.gd` | Self written |
| `main.tscn` | Modified from the Godó Hands starter scene in [xr26](https://github.com/skooter500/xr26) |
| `hands/`, `assets/`, fingertip detection | From [xr26](https://github.com/skooter500/xr26) (Bryan Duggan, MIT licence) |
| `addons/` (Godot XR Tools, OpenXR Vendors, hand pose detector) | From [xr26](https://github.com/skooter500/xr26) |
| `sounds/` (effects and music) | Generated by the AI assistant with a Python script (simple tones and noise) |
| `voice/` (narrator) | Generated by the AI assistant with [eSpeak NG](https://github.com/espeak-ng/espeak-ng) |

"Self written" means written for this project with the help of an AI assistant, as explained under What I learned. What I designed myself:


- The game design: the escape-room story, the Learn/Escape structure, the room order, the rule for each room (for example the NOT room starting with the switch ON so that "light ON opens the door" works the same everywhere), the three puzzle types, lives, timer, hints, difficulty levels, and the layout and comfort decisions from testing in the headset.
- The **puzzle generator design**, worked out together with the AI assistant in a brainstorming session (see What I am most proud of): treating a circuit as a tree, the random "stop early" rule, and generating puzzles and then checking them.
- The scripts and scenes listed above (see What I learned for how I built them).

# References

- **Godó Hands** starter kit by Bryan Duggan: VR setup, hand tracking and fingertip detection (MIT licence). https://github.com/skooter500/xr26
- **Godot XR Tools** and **Godot OpenXR Vendors** plugins, included in the starter kit.
- **Godot Engine** 4.7. https://godotengine.org
- **Sound effects and music** (`sounds/`): made by the AI assistant with a Python script that builds them from simple tones and noise. I asked for a calm track for the menu and training and a tense one for the escape. No recorded or third-party audio is used.
- **Narrator voice** (`voice/`): generated by the AI assistant with **eSpeak NG**, an open-source speech synthesiser (https://github.com/espeak-ng/espeak-ng).

# What I am most proud of in the assignment

I am most proud of the endless puzzle generator and how it turns into learning: every circuit is new, the game shows the working gate by gate after each answer, and the puzzles you get wrong come back later as REVIEW rounds until you get them right.

I'm proud of it because I helped design it instead of just being shown it. My lecturer suggested making a program that generates endless small puzzles, and the AI assistant and I worked out the design together. Realising that every circuit is a tree turned "infinite puzzles" into a simple recursive algorithm. When we tried building the trees to a fixed depth, I noticed every circuit came out perfectly even and looked nothing like exam questions, so I suggested letting a branch stop early at random. That is the "stop early" rule that gives lopsided circuits like `OR(AND(A, B), C)`. I also worked through examples by hand that came out unsolvable or too easy, which led to generating a circuit, checking it, and throwing it away if it isn't suitable. After playing it, I found the puzzles too easy, which led to the flip limit, the minimum number of gates per level and the one-try Predict.

# What I learned

I had never used Godot before this project, so I used an AI assistant as a tutor to learn it step by step, and to help me write the code and build files from my designs, like the lab room. I designed the game, decided every rule and change, and tested every build in the headset, noting what felt wrong (puzzles that were too easy, accidental button presses, a lurch when changing rooms) and getting it fixed until it felt right.

The first big hurdle was getting a build onto the headset at all: my laptop's integrated graphics card cannot run Quest Link, so I learned to export Android builds and deploy them over USB instead.

I learned how Godot projects are structured: scenes as reusable building blocks, nodes in a tree, and signals as a clean way for objects to talk without knowing about each other.

Testing in VR taught me things I would never have found on a screen: a hand resting near a button presses it, a sudden jump between rooms feels like falling, and buttons at the edge of the desk need to be out of the way of resting hands.

I changed one thing from my proposal: instead of dragging gates into empty slots, the challenge uses generated circuits with Predict, Light it up and Truth table rounds, because that gave endless practice instead of a fixed set of puzzles. If I had more time, I would add the gate-placing puzzles, circuits where one switch feeds two gates, and a more natural-sounding narrator voice.

---

# Proposal submitted earlier

I want to build an educational VR escape room game that teaches players how logic gates work. The player is trapped in a futuristic laboratory and must solve puzzles using AND, OR and NOT gates to unlock doors and eventually escape.

Some puzzles will involve changing the inputs of a gate using switches to get the required output. In others, the inputs will be fixed, and the player will have to choose the correct logic gate and place it into an empty slot to complete the puzzle.

## How Players Will Learn

The aim is to teach players how different logic gates work, how their inputs affect their outputs, and how to use them to solve simple problems.

The game will start with guided examples of AND, OR and NOT gates, followed by puzzles where players apply what they have learned. Players will be able to experiment with switches and see the output change through lights. Incorrect solutions will provide feedback, while correct solutions will unlock the next area.

The final challenge will involve using multiple gates together to solve a more difficult puzzle.

## Development Plan

I'll start with a basic VR room, working switches and a door that unlocks when the correct output is produced. I'll then add the different logic gates, puzzles involving placing gates into slots, and a final challenge combining multiple gates.

If time allows, I may add more gate types such as XOR and NAND, along with improvements to the visuals and sound.

## Technologies

- **Godot 4 and GDScript** for the 3D environment, logic gate puzzles and door mechanics.
- **OpenXR** for running the game on a Meta Quest VR headset.
- **Godot XR Tools** for controller interactions, including pressing switches and grabbing and placing logic gates.
