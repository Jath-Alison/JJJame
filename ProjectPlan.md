# Project Plan: JJJame (Working Title)

## 1. Executive Summary & Architecture

* **Core Objective:** Build a chaotic, timing-and-coordination 2D local multiplayer platformer (1–4 players) where players share forgiving NSMB-inspired movement and each control a single object-dependent color-trigger button linked to dynamic level toys. The initial 2-week push targets a playable vertical slice (3–5 levels + Sandbox) architected to scale cleanly into extended development.
* **Chosen Approach / Stack:**
* **Engine & Language:** Godot 4.8 + GDScript.
* **Autoloads (Global Singletons):**
* `ColorBus`: Manages active player count (1–4), auto-remaps raw channels (`raw_channel % active_player_count`), and broadcasts `channel_triggered(channel_id)`.
* `InputManager`: Custom GDScript wrapper mapping `device_id` (`-1` KB1, `-2` KB2, `0..3` Gamepads) to P1–P4.
* `AudioManager`: Lightweight SFX player for timing feedback (jump, toggle-click, cannon-fire, bubble-pop).


* **Skinnable Theming:** A single shared `ColorTheme` Resource (`.tres`) mapping each channel (Red, Green, Yellow, Blue) to a color palette and distinct geometric shape icon for instant readability and future reskinning.
* **Modular Scene Architecture:** `ColorToy.gd` base class inherited by 4 grid-snapped toy scenes (`ToggleBlock`, `Conveyor`, `ToggleHazard`, `TriggerCannon`), placed inside a duplicated `LevelBase.tscn` template (`TileMapLayer` static terrain + `Toys` container + Checkpoints + Goal).


* **Key Constraints & Guardrails:**
* **Team & Git Workflow:** Lead owns Autoloads, `Player`, `MultiTargetCamera2D`, and base scripts; 2 newer devs focus on level/scene assembly. Use Terminal/VS Code Git (ignoring `.godot/`) on Git-enabled machines, and a **Lead-as-Integrator** single-`.tscn` handoff for non-Git machines.
* **Strict MVP Cap:** 1 color button per player; no slopes, crouch-sliding, player-carrying, enemies, or in-game level editor during the initial vertical slice.
* **Clean Fallbacks:** Time-box full player-to-player collision testing to 1–2 hours; if wedging/clipping degrades feel, disable player-to-player collision cleanly via collision masks.



---

## 2. Milestones & Actionable Backlog

### Milestone 1: Repo Setup, Core Infrastructure & Movement Prototype

**Milestone Goal:** All 3 devs have a working Godot 4.8 environment, `InputManager` + `ColorBus` are live, and 1–4 players can run, jump, wall-jump, and bubble-respawn in an empty test room with dynamic camera framing.

* [ ] **1.1 Project & Git Workflow Initialization (Lead)**
* *Objective & Context:* Establish a conflict-free folder structure and shared `.gitignore` before any scenes are built.
* *Dependencies:* None
* *Sub-tasks:*
* [ ] **1.1.1:** Create Godot 4.8 project with clean directories: `res://autoloads/`, `res://entities/player/`, `res://toys/`, `res://levels/`, `res://themes/`, `res://ui/`, `res://audio/`.
* [ ] **1.1.2:** Add standard Godot `.gitignore` (ignoring `.godot/`, `*.import` cache if needed, export builds) and verify all 3 devs are on the exact same Godot 4.8 build.
* [ ] **1.1.3:** Document the 3-step handoff rule in `README.md` (Git users pull/branch via Terminal/VS Code; non-Git devs duplicate `LevelBase.tscn` and send the single `.tscn` file to Lead).


* *Definition of Done:* Repo is cloned, opens cleanly in Godot 4.8 with zero errors, and a test commit/pull succeeds.


* [ ] **1.2 Core Autoloads & `ColorTheme` Resource (Lead)**
* *Objective & Context:* Decouple player inputs, color channels, and visual theming so toys and levels never hardcode player counts or colors.
* *Dependencies:* Task 1.1
* *Sub-tasks:*
* [ ] **1.2.1:** Build `ColorTheme.gd` (`Resource`) and `default_theme.tres` defining 4 channels (Red/Square, Green/Triangle, Yellow/Diamond, Blue/Circle).
* [ ] **1.2.2:** Build `ColorBus.gd` Autoload with `active_player_count`, `get_remapped_channel(raw_channel)`, and `trigger_channel(channel_id)`.
* [ ] *1.2.2a:* Verify modulo mapping (`raw_channel % active_player_count`) produces deterministic assignments for 1P, 2P, 3P, and 4P.


* [ ] **1.2.3:** Build `InputManager.gd` Autoload supporting 1–2 keyboard layouts + up to 4 hot-plugged gamepads via `device_id`.
* [ ] **1.2.4:** Build `AudioManager.gd` Autoload with a pooled `AudioStreamPlayer` array for overlapping SFX.


* *Definition of Done:* Debug HUD prints live per-player inputs and `ColorBus` trigger events for 1–4 simulated players.


* [ ] **1.3 Player Controller, Bubble State & Collision Test (Lead)**
* *Objective & Context:* Nail the forgiving NSMB-inspired platforming feel before building levels.
* *Dependencies:* Task 1.2
* *Sub-tasks:*
* [ ] **1.3.1:** Implement `Player.tscn` (`CharacterBody2D`) with horizontal acceleration/deceleration, sprint speed, variable jump height, wall-slide, and wall-jump.
* [ ] *1.3.1a:* Add Coyote Time (~0.1s) and Jump Buffering (~0.1s).


* [ ] **1.3.2:** Implement a player-controlled `Bubble` state with four-direction movement. After a short revive cooldown, contact with any living teammate pops the bubble. If all players are bubbled, reset the team at the checkpoint.
* [ ] **Bubble revive cooldown follow-up:** Playtest deaths near living teammates. Increase the current 0.75-second cooldown if revives still happen too quickly. Keep bubble movement available throughout the cooldown.
* [x] **1.3.3:** Headless collision tests reproduced players getting pinned at a wall and at a step with full player-to-player collision. The terrain-only collision mask let both players move clear.
* [ ] **Movement and controls follow-up:** Playtest the movement room with keyboard and gamepad. Try solid player collisions around walls and steps in a live multiplayer session. Tune acceleration, stopping, sprinting, jump height, wall slides, and wall jumps based on how they feel in play. Check stick dead zones, default bindings, and the timing of coyote jumps and buffered jumps.
* [ ] **Wall-jump momentum follow-up:** Let horizontal input influence momentum as soon as a wall jump begins. Tune the initial push so the player clears the wall without a fixed-speed lockout.
* [ ] **Natural movement follow-up:** Tune how momentum carries through direction changes, takeoff, and landing. Playtest quick reversals and transitions between walking and sprinting with keyboard and gamepad.


* *Definition of Done:* 2+ players can platform smoothly, trigger their assigned color channel, enter/exit bubbles, and reset on a team wipe.


* [ ] **1.4 Dynamic Multi-Target Camera (Lead)**
* *Objective & Context:* Frame all living players smoothly without losing platform readability.
* *Dependencies:* Task 1.3
* *Sub-tasks:*
* [x] **1.4.1:** Frame all active players with a camera that smoothly pans and zooms between configurable limits.
* [x] **1.4.2:** Add an off-screen tether. If an active player stays outside the viewport bounds for more than 1.5 seconds, place them in a player-controlled bubble.


* *Definition of Done:* Splitting 2–4 players apart smoothly zooms out to the cap and bubbles trailing players without trapping anyone off-screen.



---

### Milestone 2: Modular Color Toys & Sandbox Test Room

**Milestone Goal:** All 4 core colored toys are built on a shared `ColorToy.gd` base, dropped into a pre-built Sandbox room, and playtested for chaotic coordination feel.

* [ ] **2.1 `ColorToy` Base Class (Lead)**
* *Objective & Context:* Standardize channel binding, auto-remapping, and visual skinning so adding Toy #5+ post-MVP is plug-and-play.
* *Dependencies:* Task 1.2
* *Sub-tasks:*
* [ ] **2.1.1:** Create `ColorToy.gd` with `@export var raw_channel: int` (0–3), automatic `ColorBus` connection on `_ready()`, and automatic color/shape styling from `default_theme.tres`.
* [ ] **2.1.2:** Expose virtual `_on_channel_triggered()` method and optional `@export var starts_active: bool`.


* *Definition of Done:* A dummy child scene inheriting `ColorToy.gd` automatically recolors and responds to its remapped player's button across 1P–4P modes.


* [ ] **2.2 Implement the 4 MVP Toys (Lead + Assisted Dev)**
* *Objective & Context:* Deliver 4 distinct, combinable toys with clear visual/audio telegraphing.
* *Dependencies:* Task 2.1
* *Sub-tasks:*
* [ ] **2.2.1:** **`ToggleBlock.tscn`:** Toggles collision + solid/ghost visuals. On solidifying, check overlapping players via `Area2D` and push them to the nearest non-clipped position within a set radius; if no valid space exists, bubble-kill the player.
* [ ] **2.2.2:** **`Conveyor.tscn`:** Reverses belt velocity applied to standing bodies and flips directional arrow visuals on trigger.
* [ ] **2.2.3:** **`ToggleHazard.tscn`:** Plays a 0.3s visual flash + audio click telegraph before arming its lethal `Area2D` (triggers player `Bubble` state).
* [ ] **2.2.4:** **`TriggerCannon.tscn` & `Projectile.tscn`:** Plays a 0.25s telegraph, then fires a Bullet-Bill style projectile that passes through solid walls, bubbles players on side/bottom contact, and bounces players upward on top stomp (generous top hitbox).


* *Definition of Done:* Each toy works independently and in combination with 1–4 players, with zero physics freezes or missed triggers.


* [ ] **2.3 `LevelBase.tscn` Template & Pre-Built Sandbox (Team)**
* *Objective & Context:* Empower the two newer devs to assemble levels on a uniform grid without touching code.
* *Dependencies:* Task 1.4, Task 2.2
* *Sub-tasks:*
* [ ] **2.3.1:** Build `LevelBase.tscn` containing `TileMapLayer` (static terrain tileset), grid-snapped `Toys` node, `Checkpoints` node, `Goal` area (any living player wins), and `MultiTargetCamera2D`.
* [ ] **2.3.2:** Assemble `Sandbox.tscn` from `LevelBase.tscn` featuring all 4 toys across all 4 color channels in an open playground layout.


* *Definition of Done:* Team can playtest 1P–4P in `Sandbox.tscn`, test all 4 toys, and confirm movement/timing feels crisp.



---

### Milestone 3: Vertical Slice Levels, Game Flow & Polish

**Milestone Goal:** 3–5 playable levels + Sandbox are connected through a clean Title → Player Join → Level Select → Gameplay → Win loop, ready for external playtesting and extended development.

* [ ] **3.1 Level Design & Assembly — 3 to 5 Levels (2 Devs + Lead Integration)**
* *Objective & Context:* Introduce mechanics progressively so players learn coordination organically without text tutorials.
* *Dependencies:* Task 2.3
* *Sub-tasks:*
* [ ] **3.1.1:** **Level 1 (Toggle Blocks):** Focus on mid-jump platform switching and wall-jump chains.
* [ ] **3.1.2:** **Level 2 (Conveyors + Blocks):** Momentum-boosted jumps and reversing belt timing.
* [ ] **3.1.3:** **Level 3 (Hazards + Timing):** Navigating telegraphed spike/laser corridors while toggling floors.
* [ ] **3.1.4:** **Level 4 (Cannons + Stomp Chains):** Firing projectiles for teammates to bounce across gaps.
* [ ] **3.1.5:** **Level 5 (Chaos Gauntlet — Stretch):** Combines all 4 toys in a fast-paced coordination course.


* *Definition of Done:* Every level is completable in 1P (auto-remapped) and 2P–4P without soft-locks, verified by full playthroughs.


* [ ] **3.2 Minimal UI & Game Loop (Lead)**
* *Objective & Context:* Wrap the levels in a frictionless couch-co-op flow.
* *Dependencies:* Task 1.2, Task 3.1
* *Sub-tasks:*
* [ ] **3.2.1:** Build **Title & Player Join Screen** ("Press Jump to Join" for 1–4 players, displaying each player's assigned Color + Shape badge).
* [ ] **3.2.2:** Build **Level Select** (Levels 1–5 + Sandbox) and **Level Complete / Pause Overlay** (Next Level, Restart, Level Select).
* [ ] **3.2.3:** Wire basic SFX into `AudioManager` (jump, wall-jump, color-trigger click, hazard arm, cannon fire, projectile bounce, bubble pop, goal fanfare).


* *Definition of Done:* A group of 1–4 players can launch the exported PC build, join with controllers/keyboard, play through all levels + Sandbox, and return to menus with zero crashes.



---

## 3. Open Questions & Deferred Decisions

* **Unresolved Questions:**
* *Exact Push-Out Radius on `ToggleBlock`:* Tune during Task 2.2.1 playtesting (start at 1 tile / 32–64px) to balance forgiveness against unintentional wall-clipping.


* **Known Risks & Fallbacks:**
* **Git Merge Conflicts on `.tscn` Files:** *Fallback:* Strictly enforce that only the Lead edits `project.godot`, Autoloads, and `LevelBase.tscn`; newer devs only edit their own assigned `Level_XX.tscn` files.
* **3-Player Channel Imbalance:** *Fallback:* If `raw_channel % 3` gives P1 noticeably more workload than P2/P3 on a specific level, level designers can balance channel counts per level or reserve Channel 3 for secondary toys.
* **Camera Zoom Readability:** *Fallback:* If `min_zoom` makes platforms too small when players split up, tighten `min_zoom` and shorten the off-screen bubble tether grace timer.


* **Deferred Scope (Post-MVP / Extended Development):**
* Additional colored toys: **Spring/Bounce Pads**, **Track-Moving Platforms**, **Physics See-Saws**.
* **Enemies** that interact with or trigger color channels.
* Expanded NSMB movement: **Slopes, crouch-sliding, player-carrying**.
* **Custom Art & Animation Skin** (swapped cleanly via `ColorTheme.tres` and sprite scenes).
* **In-Game Level Editor** and **Online Multiplayer**.
