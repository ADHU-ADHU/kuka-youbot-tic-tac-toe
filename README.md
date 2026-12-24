# KUKA youBot · Tic-tac-toe

[**Watch the physical robot play**](https://drive.google.com/file/d/1XzgaHTLdaAgdcO6QOB4fop77U-BUWV5V/view) · Umeå University · Modeling in Robotics (5EL254)

[![KUKA youBot gripper above a stack of green pieces beside the game board](youbot.jpg)](https://drive.google.com/file/d/1XzgaHTLdaAgdcO6QOB4fop77U-BUWV5V/view)

A mouse click takes a fraction of a second. The arm has to reach a stack, close its gripper around one piece, lift it clear and place it on the board. The challenge was keeping the game in sync with the arm while it moved.

I built the MATLAB app and the Simulink/Stateflow sequence for this team project. I also worked with a teammate on the inverse kinematics. The video shows the physical setup. This repository contains an offline version for inspecting the control logic.

## Follow one move

Suppose X takes the centre square. The app sends player 1 and cell 5, then pulses `ValidMoveCmd`. The decoder selects the top piece on X's stack and looks up the centre of the board at `[240, 0, -95]` mm. It records the next pickup 20 mm lower. Holding the command high cannot consume a second piece.

The controller approaches 50 mm above the piece, descends, closes the gripper, lifts, travels above the centre square, lowers the piece and releases it. Once the arm has lifted away, the chart clears `SequenceActive`. The app polls that signal every 100 ms before issuing a pending computer move.

| Part | Where to look |
| --- | --- |
| Operator interface | [YouBotGame.m](YouBotGame.m) handles human and computer turns, board state and the command handshake. |
| Pick and place | [Tic_Tac_Toe.slx](Tic_Tac_Toe.slx) contains the Stateflow chart under `RobotSequencer/PickPlaceFSM`. [DecodeMove.m](DecodeMove.m) is the standalone move decoder. |
| Arm geometry | [youBotIK.m](youBotIK.m) computes both elbow configurations and checks each position with forward kinematics. |
| Optional game policy | [trainTicTacToeAgent.m](trainTicTacToeAgent.m) trains a Double DQN to select a board cell. The app checks for a win or block first and uses a legal fallback if needed. Robot motion is controlled separately. |

## Try it offline

With this folder as the current MATLAB directory, run the following command to exercise the exported functions without opening the model.

```matlab
checkYouBot
```

[The checks](checkYouBot.m) cover a held command signal, invalid IDs, independent stack heights and the position error for both elbow configurations at 24 poses. They were added for this release.

For the interactive version, use MATLAB, Simulink and Stateflow. The course model was saved in R2025b.

1. Open `Tic_Tac_Toe.slx`, start the simulation and wait for it to run.
2. Enter `app = YouBotGame;` in the MATLAB command window. Choose a mode and press **Reset** before playing.
3. Watch `SequenceActiveDisplay` during a move. For a fresh game, close the app and restart the simulation so the decoder also resets its stored stack heights.

The app can play without a trained checkpoint. To train a policy separately, run `trainTicTacToeAgent` with Reinforcement Learning Toolbox and Deep Learning Toolbox. The script saves `ticTacToeAgent_hard.mat` in the working directory. It also writes training checkpoints.

## Scope and checks

The offline model keeps the original three charts. An input sink replaces the lab's hardware interface. The App Designer source is exported as a MATLAB class with audio removed, a startup check and timer cleanup. The two standalone robotics functions mirror their embedded MATLAB Function blocks. Editing a standalone file does not update its block.

The chart uses timed transitions. Completion indicates the sequence has ended, without a sensor confirming a successful grasp. The kinematics clamp the cosine term at the workspace boundary. Check the forward position error before interpreting a solution. The offline checks do not assess collisions or hardware limits.

The model package and wiring were checked structurally, and the position calculations were cross-checked independently in Python. This offline export and its MATLAB checks have yet to be run in MATLAB.
