# JJJame

JJJame is a local multiplayer platformer about timing jumps and coordinating color-triggered level objects.

## Run the project

1. Install Godot 4.8. The first verified build is `4.8.stable.arch_linux.6b1d9928d`. Use the same engine build across the team before exchanging scenes.
2. Import `project.godot` into the Godot Project Manager, or run `godot --editor --path .` from the repository root.
3. Press **F6** with `main.tscn` open or **F5** to run the project. Choose the active player count and each player’s color, then click **Load stage**. Press a player’s trigger button to toggle the objects in all groups assigned to that player.

The room beside the group preview is for testing movement. Players can stand on teammates or push them sideways by walking or running into them. Jumping with a teammate on top gives them a hop too. Hold jump to go higher. While falling, hold toward a wall to slide, then press jump to push off. **Load stage** returns all players to the starting area.

The spikes at the base of the left wall put a player in a bubble. Move it with **WASD**, the **arrow keys**, or the controller’s **left stick or D-pad**. The bubble can move immediately and brightens after a 0.75-second cooldown, when touching a living teammate revives the player. If everyone is bubbled, players can keep steering until the room resets the team at the checkpoint.

The movement-room camera follows living players. It zooms out as they spread apart and zooms in when they regroup. When multiple living players are active, anyone who stays outside the camera view for more than 1.5 seconds is placed in a player-controlled bubble clamped to the visible area.

Keep local export builds in `builds/` so they stay out of Git.

## Preview controls

| Device | Move | Jump | Sprint | Trigger |
| --- | --- | --- | --- | --- |
| Keyboard 1 | A / D | W | F | G |
| Keyboard 2 | Left / Right | Up | Comma | Period |
| Gamepad | Left stick / D-pad | A / Cross | X / Square | B / Circle |

On **Load stage**, connected gamepads are assigned in device ID order, followed by the two keyboard layouts. Plugging in a controller fills an open seat. If a controller disconnects, an available controller or keyboard can take its seat. Other players keep their assignments until the next stage load. The preview shows each active player's assigned device and current inputs.

## Object groups

Assign each object a group ID from 1 to 4 in the scene. On stage load, groups are assigned in player order and wrap back to Player 1 as needed. With two players, P1 gets groups 1 and 3, and P2 gets groups 2 and 4. Each group takes its assigned player’s color and shape. Trigger routing follows the player assignment even if two players choose the same color.

See [CHANGELOG.md](CHANGELOG.md) for implementation changes.

## Level handoff

Use this workflow once `LevelBase.tscn` is available.

1. With Git, pull the latest changes and create a branch for your assigned level using the terminal or VS Code. Without Git, start from the project copy supplied by the lead.
2. Duplicate `LevelBase.tscn` as your assigned `Level_XX.tscn` in `levels/`. Use the shared assets and edit your level scene.
3. With Git, send your branch to the lead for review. Without Git, send the single `Level_XX.tscn` file to the lead for integration.

The next milestone task is the `ColorToy` base class.
