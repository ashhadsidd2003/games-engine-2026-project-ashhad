# Logic Escape XR

**Student:** Muhammad Ashhad Siddiqui, individual project
**Module:** Games Engines 1 / eXtended Reality, TU Dublin, 2026

**Video:** _coming soon_

## What it is

Logic Escape XR is a VR escape room for the Meta Quest 3 that teaches how logic gates work. You are trapped in a futuristic lab. Each room teaches one gate and locks its door until you prove you understand it by getting the gate's light to turn on, pressing real switches with your own fingers (hand tracking).

## How to play

_To be written._

## Rooms

| Room | Teaches | How to escape |
|---|---|---|
| 1 | NOT gate | The switch starts ON, so the light is OFF. Flip the switch to turn the light ON. |
| 2 | AND gate | Both switches must be ON. |
| 3 | OR gate | At least one switch must be ON. |
| 4 | Endless Puzzle Lab | _In progress:_ randomly generated gate puzzles that get harder. |

Each room screen shows the gate's truth table in 1s and 0s.

## How it works

_To be written._ Main scripts: `switch.gd`, `lamp.gd`, `logic_gate.gd`, `door.gd`, `room.gd`, `game.gd`, `lab_room.gd`.

## What I made

_To be written._

## What I used from others

- **Godó Hands** starter kit by Bryan Duggan (lecturer): VR setup, hand tracking, fingertip detection. https://github.com/skooter500
- **Godot XR Tools** and **Godot OpenXR Vendors** plugins (included in the starter kit).
- **AI assistance:** I used an AI assistant (Claude) as a tutor while learning Godot, and it generated some files from my design decisions (for example, the lab room geometry in `lab_room.tscn`). I can explain every script and scene in the project.

## Reflection

_To be written._

## Original proposal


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
