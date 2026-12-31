# Changelog

## Multiplayer camera

- **1.4.1** — Added a movement-room camera that frames living players and smooths its pan and zoom as the team moves. The team wipe notice stays fixed on screen.
- **1.4.2** — Added an off-screen tether to the movement-room camera. When multiple living players are active, any player who stays outside the camera view for more than 1.5 seconds enters a player-controlled bubble kept within the visible area.

## Player collision

- **1.3.3** — Headless comparisons reproduced players getting pinned by teammates at a wall and a step with solid player collision enabled. The player scene enables solid player collision for the live playtest. Wall slides and wall jumps require terrain contact.
- Fixed lower players getting stuck while carrying a teammate against a wall or step.
- Grounded players can push teammates sideways, including when backing out of a wall or step.
- Jumping from beneath a teammate gives both players a hop. Ceilings still limit the jump.
- Sideways pushes stop at terrain, and players recover from shallow wall overlaps caused by teammate pressure.

## Bubble revives

- **1.3.2** — Added a test hazard that puts players in fully player-controlled bubbles. Teammate contact can revive a player after 0.75 seconds. Bubbles stay steerable during a team wipe, and the team respawns at a checkpoint away from the spikes.

## Player movement prototype

- **1.3.1, 1.3.1a** — Added a movement room to the group preview. Players can run, sprint, jump at variable heights, wall slide, and wall jump. Ground jumps allow a 0.1-second window after leaving an edge and a 0.1-second input buffer before landing.

## Sound effect playback

- **1.2.4** — Added an eight-voice `AudioManager` pool for overlapping one-shot sound effects. When all voices are busy, the newest sound replaces the one that started first.

## Local player input

- **1.2.3** — Added per-player input for two keyboard layouts and up to four hot-plugged gamepads. The preview shows live movement, jump, and sprint inputs, and the trigger control toggles the assigned player’s groups.

## Verified player group preview

- **1.1.2 (partial)** — Local exports go in the ignored `builds/` directory. The local Godot 4.8 build is documented. Verifying the other developers’ builds is still pending.
- **1.1.3** — Documented the three-step level handoff in the setup guide.
- **1.2.1** — Added a shared palette with red squares, green triangles, yellow diamonds, and blue circles.
- **1.2.2** — Objects use group IDs 1–4. At stage load, groups are distributed across active players in order and inherit their assigned player’s color and shape. Each player’s trigger activates all of their groups.
- **1.2.2a** — Verified group ownership, colors, and trigger routing for 1–4 players. The preview shows one object per group and lets you choose player colors and reload the stage.
