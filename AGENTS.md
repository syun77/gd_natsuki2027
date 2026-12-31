# Repository Instructions

## Project identity

- This repository is a game project built with Godot Engine.
- This copied project now has its own concept: Time Attack is the only game mode, and the player character is 菜月さん (Natsuki). Do not use 重音テト (Kasane Teto) as the intended character or plan additional game modes.
- Existing Teto assets, resource identifiers and other mode implementations are inherited material, not current concept requirements. Character replacement and mode consolidation must follow this direction; see `specs/game-direction.md`.
- The game's central theme is "Bungee Gum," the Nen ability from *Hunter x Hunter*. Use this theme as a guiding constraint for gameplay mechanics, presentation, terminology, and specification decisions.
- Model Bungee Gum primarily as a consistent connection-and-tension system, not as a collection of unrelated special moves. Its core interaction loop is attach, build tension, then contract or detach.
- Preserve the coexistence of adhesion and elasticity, player-controlled timing, reciprocal force between endpoints, environmental interaction, and player-discovered applications across movement, combat, defense, and restraint.
- Treat `specs/bungee-gum-analysis.md` as the current thematic and mechanical foundation for future gameplay specifications.
- Physics-engine simulation is a non-negotiable thematic foundation, not an optional presentation feature. Use a hybrid architecture in which game rules own connection state and safety limits while the physics engine resolves mass, momentum, forces, gravity, and collisions.
- Preserve reciprocal forces, retained momentum after release, and emergent interaction with dynamic objects and terrain. Do not replace the core with canned animations or separate scripted outcomes for each use case.
- Treat `specs/physics-foundation.md` as the current authority for physics architecture and prototype acceptance criteria.
- Build the game as a side-view, stage-clear 2D physics action game. Integrate physical puzzles into traversal; puzzles, traversal, and combat must use the same attachment, tension, contraction, and release rules rather than separate modes.
- Use `CharacterBody2D` for the responsive player controller and explicitly integrate gum forces as persistent external momentum. Use `RigidBody2D` for dynamic world objects and apply the reciprocal gum force to them.
- Do not provide a free conventional jump. Use short surface-contact kick-offs to seed swings and tension while keeping gum traversal mandatory.
- Begin with one active gum connection, ray-based aiming, explicit attach/contract/detach controls, visible tension, and instant section restart. Defer multiple connections, complex enemies, progression systems, and large maps until the core prototype passes its acceptance criteria.
- Treat `specs/game-direction.md` as the current authority for genre, viewpoint, core loop, control model, level structure, and prototype scope.
- Treat `specs/stage-action-concept.md` as the current authority for stage flow, movement vocabulary, combat integration, enemy and gimmick roles, scoring, and reference-game synthesis.
- Use `specs/godot-implementation-plan.md` for the Godot prototype architecture, attachment-point tracking, collision-aware external velocity, and staged verification plan.

## Durable project knowledge

- 菜月さん references live in `images/菜月さん/` (菜月さん1.png, 菜月さん3.png, タイトル画面.png); appearance authority is `specs/natsuki-character-design.md`: blue ponytail, large pale-yellow hair ribbon, brown eyes, white sleeveless flared dress with waist bow and white shoes. Head-top rings are highlights, never a defining ornament. The entrance source now uses a white wide-brim summer hat with dark navy ribbon; lightly holding the brim with one hand is the basic pose. Entrance/exit and idle wear this hat; idle relaxes both arms; climbing uses both hands on rungs. Front waist bow and rear sash follow the approved source pair; see the specification. Other animation designs remain to be replaced.

- Archived food art lives in images/foods/ as production references only. Runtime collectibles are 1UP hats; see specs/one-up-item-assets.md.

- Current setting/art direction is a pop-colored family restaurant: cream ceramic, coral/mint trim, painted frames and muted teal background. `theater_*` filenames remain the current resource identifiers. Edit both atlas copies together (`images/tilesets/` and `natsuki2027/assets/tilesets/`); `restaurant_tileset_source.png` is the color-edit source.

- The first editable map is `natsuki2027/scenes/stages/theater_stage.tscn` (160 × 24 cells, 32 px grid). F6 opens the stage alone; F5 opens the title screen. The shared physics verification scene is `scenes/game.tscn` with the Natsuki player (A/D or arrows, Z for detach/contact kick-off, R for restart). Open `scenes/map_preview.tscn` with F6 for arrows to pan, 1–6 to select a section and Tab for overview.
- Ordinary map layers have collision disabled (except native one-way `OneWayPlatforms`); `TheaterStage/Terrain` owns merged rectangular static shapes on physics layer 1. When editing terrain tiles, update matching shapes and outline nodes together. `tools/build_theater_stage.gd` regenerates the scene/TileSet and overwrites manual edits; run only intentionally.
- Local Godot executable: `~/Library/Application Support/Steam/steamapps/common/Godot Engine/Godot.app/Contents/MacOS/Godot` (4.8 stable Steam). For sandboxed headless runs, use `--log-file /tmp/<task>.log` to avoid a crash writing default user logs. Run the saved-map collision check with `--headless --path natsuki2027 --log-file /tmp/map-check.log --script res://tools/verify_theater_stage.gd`.

- `images/tilesets/theater_tileset.png` is a 512 × 512 RGBA manual-placement atlas (32 px cells, 16 columns, 105 occupied cells). See `specs/theater-tileset-assets.md` and `specs/theater-tileset-atlas.json`; 47-pattern autotiling and seamless joins are not yet validated.

- `specs/tileset-specification.md` defines the proposed initial tileset art direction, 32 px grid, asset separation, and visual acceptance checks; scale and stage dimensions remain subject to prototype validation.

- The Godot project root is `natsuki2027/`; open `natsuki2027/project.godot` in Godot and place engine project files under that directory.
- Image assets are stored in the repository-root `images/` directory. Consult this directory when selecting or integrating game visuals.
- Character references live in `images/菜月さん/`; generated sources live under `images/` and `images/gum-source/`, and runtime-ready sheets under `images/normalized/`. See `specs/character-sprite-audit.md`. Root-level `images/` is outside Godot’s `res://`.

- Gum poses: `images/normalized/natsuki_gum_{fire,pull,hang}.png` and matching Godot copies under `assets/characters/natsuki/`; `gum_animations.tres` provides three eight-frame animations. See `specs/character-gum-animations.md`; poses do not drive physics.

- Normalized Natsuki animation sheets live in `images/normalized/`: 1024 × 512 RGBA sheets, 4 × 2 cells of 256 px. Idle uses the first six cells; run/jump use eight. Ground baseline is cell y=232; see the sprite audit for generation caveats.

- During every task, proactively record durable, repository-specific knowledge in this `AGENTS.md` as soon as it is verified and likely to help future work.
- Examples include required commands, architectural constraints, non-obvious conventions, recurring pitfalls, and user preferences that apply to this repository.
- Keep entries concise, actionable, and generally applicable. Do not add guesses, temporary task state, information already obvious from the code, or duplicated guidance.
- Never record secrets, credentials, tokens, personal data, or other sensitive values.
- If later evidence invalidates an entry, update or remove it immediately instead of appending contradictory guidance.

- Gum fixed-step owner is `scripts/game.gd`: input → `Gum.step` → `Player.simulate` → camera/HUD. Player has no independent physics callback. Tune `resources/game_settings.tres`; attachable terrain/props/anchor tiles use physics bits1/4/16, player is bit2. Keep reciprocal forces and collision momentum cleanup together.
- Gum controls: arrows continuously select eight-way direction, X press fires and arrival starts auto-contract next tick; attached Down relaxes/extends, Up manually shortens only while relaxed, X starts automatic contraction (no-op while already contracting); Z while attached detaches then world-up jumps regardless of contact/rearm: cancel downward external velocity including current gravity, retain upward/horizontal velocity and add kick_speed. Game snapshots validated attachment before detach and passes it to Player.simulate; unattached contact/coyote rules remain. `tools/verify_controls.gd` exercises physical Z/X gestures and cancellation. `tools/verify_gum.gd` covers real ray queries, rigid force/mass response and live Game integration. Input bindings use device -1 (any device); editor-saved device 16 bindings do not match Godot 4.5 synthetic keyboard events.
- Assign the gum settings Resource through the scene's exported property; preloading its instance as a typed script property's default caused uninitialized Resource script values under Godot 4.5.1.

- `specs/keyboard-controls.md` is the implemented Z/X control authority. X only acts on press edges; held/released X never fires after connection loss or return. All pre-attachment held Up/Down, including presses during flight, wait for release before length control. Relaxed mode holds natural length when manual input stops.

## Persistent progress and session recovery

- Use the repository-root `WORKLOG.md` as the durable handoff and recovery record for all work.
- At the start of every task, read `WORKLOG.md` before making changes and resume any relevant unfinished work from it.
- Save a checkpoint after every meaningful unit of work, including important discoveries, decisions, edits, and verification results. Do not wait until the end of the session.
- Before any likely interruption, context compaction, handoff, or end of session, update `WORKLOG.md` so another session can continue without relying on chat history.
- Each active-task checkpoint must state: the goal, current status, completed work, key decisions or assumptions, files changed, commands/tests and their results, blockers, and the exact next action.
- Keep the active entry current rather than accumulating a noisy transcript. Preserve concise summaries of completed tasks only when they remain useful.
- Do not put secrets, credentials, tokens, personal data, or large command outputs in `WORKLOG.md`.
- Progress recording is mandatory, but it does not replace normal source control or verification.

## Development policy

- Before creating or extending a tool for this repository, read and follow `.agents/ツール作成.md` for implementation, editor interactions, file handling, and verification. For tilemap editors, also follow `.agents/タイルマップエディタ作成.md`.

- This project is under active development and does not require backward compatibility. Prefer the best current design, including breaking changes, over compatibility shims, deprecated paths, or preservation of obsolete APIs.
- When changing a design or interface, update every affected implementation, caller, test, configuration, fixture, asset, and document to the new form in the same task. Do not leave mixed old and new patterns behind.
- Implement the solution judged best for the current codebase rather than minimizing the diff. Remove superseded code and stale compatibility machinery when it is safe and in scope.
- Comments and documentation must describe only the current behavior and rationale. Remove migration notes, change-history comments, commented-out old code, and explanations framed around the previous implementation; source control is the history.
- Every implementation task must include a final refactoring phase after the feature or fix is functionally complete. In that phase, review the full touched area for simpler structure, clearer naming, duplication, dead code, consistent interfaces, and alignment with current conventions, then run the relevant verification again.

## Specifications

- Store all project specification documents in the repository-root `specs/` directory. Create or update specifications there rather than placing them beside source files or in ad hoc documentation locations.
- Keep specifications aligned with the current implementation whenever behavior or interfaces change.

- Player feet are the local origin; `scenes/characters/player.tscn` uses normalized 256 px cells at 0.3125 scale, a fixed 20 × 52 px capsule and sprite y=-32.5. `tools/verify_player.gd` checks movement/animation and collision momentum using the same headless invocation as the map check.

- Physical arrow bindings in project.godot are Left=4194319 and Right=4194321. `tools/verify_player.gd` checks physical-key events as well as action-driven movement; action_press alone bypasses key mappings.

- Player floor friction is explicit: after move_and_slide/collision cleanup, ground_friction (900 px/s²) reduces external velocity along the floor tangent. Air momentum remains intact; CharacterBody2D does not provide automatic material friction. verify_player.gd covers both sliding directions and landing/air preservation.

- Shared runtime tuning lives in `resources/game_settings.tres` (schema: `scripts/game_settings.gd`), grouped for the Inspector. Game.Settings is assigned in game.tscn and passed to Player/Gum at ready; standalone Player has the same default asset. Aim Guide colors include alpha (0.9) and line width (2 px). See specs/game-settings.md.


- Static corner wrapping is implemented in `gum_path.gd` / `gum_terrain_geometry.gd`; see specs/gum-wrapping.md. Collision-derived union corners (59 in saved stage), ordered pivots, <=1px endpoint sweep, total-path spring/length limit and terrain reactions. Dynamic obstacle wrapping is unsupported and releases explicitly. Run tools/verify_gum_path.gd alongside gum/controls/player/map suites.

- Wrapping geometry uses edge-relative convex half-plane containment: Geometry2D.is_point_in_polygon misclassified near-edge points at section-04 coordinates, dropping valid shelf corners. Keep translated-shape, large-coordinate shelf and saved-map beam pivot regressions in verify_gum_path.gd.


- Normal locomotion input velocity stays horizontal, including after collision projection; ladder climbing explicitly supplies vertical control; external velocity retains physical sliding/momentum. verify_player.gd covers both high-speed corner directions on actual physics ticks and stable landing.
- Landing Diagnostics defaults OFF: [LandingDiagnostic] logs CONTROL_COLLISION_RESOLVED / HIGH_SPEED_LANDING (30-tick detail throttle), plus persistent unexpected control-Y diagnostics; includes incoming/control/external velocity, discarded Y, normals and gum state. See specs/game-settings.md.

- Runtime camera zoom is owned by Game._update_camera after Player.simulate; Camera Zoom settings control normal/path-length scales, distance thresholds and exponential response. Uses wrapped total path length; X does not change zoom. Verify with tools/verify_camera.gd.

- Jump Diagnostics defaults OFF: `[JumpDiagnostic]` logs each Z request (ACCEPTED / REJECTED_NO_CONTACT / REJECTED_NOT_REARMED), AFTER_MOVE and pre-reset REARMED state. Contact eligibility resets on floor contact or a fully non-contact tick; request contact uses previous move_and_slide results. Toggle in shared Diagnostics settings; see specs/game-settings.md.

- Floor kick eligibility recovers on floor contact even with continuous wall contact; wall/ceiling-only contact does not rearm. verify_player.gd checks three consecutive jumps on saved-stage left wall without any fully non-contact tick.

- Gum LOOSEN color is opaque pink-gray #B8A6AD independent of tension (Gum Loosen Color); CONTRACT retains pink→red tension colors. Line/pivots/endpoint share color; width follows tension and sag actual slack. Either mode can be taut or slack.

- Floor coyote grace uses shared Player Movement/coyote_time (default0.20s,0 disables), world-up kick and fixed-step countdown. Any successful contact/coyote kick consumes it; wall/ceiling do not refill. verify_player.gd covers walk-off/expiry/disabled/consumed/no-repeat cases. JumpDiagnostic includes coyote seconds and ACCEPTED_COYOTE.

- User prefers subdued gray-like loosen feedback over prominent blue-violet.

- Coyote kicks cancel only accumulated downward gravity velocity along world up, capped by current downward external speed, before adding kick_speed. coyote_gravity_velocity follows collision projection and resets on floor/expiry/kick; horizontal, upward and excess downward external momentum remain. verify_player.gd covers delay/timestep/horizontal-and-vertical-speed combinations.

- Idle sheet now depicts hatted Natsuki facing right, both arms relaxed (idle need not hold hat). Six-frame shallow knee-bend loop0/1/2/3/2/1 at6fps,1024×512/256px cells,feet y232; normalized/runtime copies identical. Source images/natsuki_idle_source.png; see specs/character-sprite-audit.md.

- Corner-jump diagnostics use existing Jump Diagnostics: KICK_APPLIED records selected normal/angle and exact launch velocity changes; ACCEPTED/AFTER_MOVE include collider paths, contact points/depths and real displacement. Contact/real-motion fields before movement describe the previous move_and_slide result.

- Settings schema kick_speed is400 (current saved tuning400); other documented baseline values: coyote_time0.2, maximum_length400, camera_long_gum_zoom1.0. Keep specs/game-settings.md default descriptions aligned.


- Floor and coyote kicks add world-up velocity; ceiling retains downward contact kicks; walls never grant kicks (wall contact permits an available coyote/double jump). Contact normals still own collision/friction, never floor launch direction. verify_player.gd includes real left/right tilted corner floor and delayed-coyote launches.


- Manual gum tuning: extension180 px/s, shortening90 px/s, break margin240 px (manual cap160 at max400). Down immediately relaxes without clearing tension; existing above-cap natural length never snaps shorter on extension. Down wins over X, Up+Down relaxes/holds; X attached always consumes its release. Ceiling input/physics fixtures duplicate settings with max900 explicitly; saved gameplay settings stay400.

- Gum glow is renderer-independent local bloom approximation in gum_connection.gd: gum_ribbon.gd shares the base/core and a behind-parent additive Line2D with cached Gaussian masks between live play and replay. Keep the Line2D internal to exclude it from replay_store._collect. Defaults radius18px/opacity0.18, core white mix0.12 at75% ribbon width; uniform line4px+tension4px, with no distance-based widening. User prefers uniform width along the gum. Contract colors stay pink; READY preview is excluded. Tune Gum Appearance glow radius/opacity/core brightness in game_settings; no world lighting or physics effect.

- Gum firing/aim range is attachment_range (default160); connected wrapped path break limit and manual cap use maximum_length (default400). A hit beyond maximum_length is non-attachable even inside firing range. Long-range fixtures must set both explicitly.

- Gum flight/return authority: `specs/gum-flight-return.md`. Gameplay `fire` sweeps tip at2400px/s; arrival tick has zero force, next tick contracts. `attach_at` directly sets up connection physics fixtures. Z immediately releases physics and cosmetically retracts reverse path at3200px/s (max0.25s); fresh X cancels return and fires immediately, outbound X is ignored. Flight/return have no force; use press edges with independent pre-attachment length-key gates.

- Direction preview (line and reticle) is visible only in READY; hide throughout outbound/attached/returning and restore on return completion. Neutral/opposing arrows preserve last direction (initial facing). Valid preview uses configured valid-color alpha directly (default0.9); unavailable preview multiplies invalid alpha by aim_guide_opacity0.3 (default0.27). No input brightness boost. Arrows combine run/aim; A/D remain movement-only. Player.simulate(delta, jump_requested) never suppresses movement for aiming. Saved gum_shot_speed1200 and attachment_range160 are user tuning; timing fixtures set speed2400/ranges explicitly.

- Gum Diagnostics defaults OFF: `[GumDiagnostic] DETACH` logs release reason/current endpoint and path state; HISTORY contains eight pre-force-reset steps. Dynamic obstruction includes collider/segment/hit and `is_target` to investigate self-hits while pulling blocks. Toggle in shared Diagnostics; see specs/game-settings.md.

- Block-pulling release logs confirmed target self-obstruction: rotating LightBox can intersect its own final gum ray (`UNSUPPORTED OBSTACLE`, `is_target=true`) while path is under limit. `_dynamic_obstruction` excludes player and attached-target RIDs; separate dynamic blockers still release. verify_gum.gd covers a rotated far-side adhesion point with reciprocal tension and an independent blocker.

- Rigid target contact can place local gum adhesion <=2px inside static floor during rotation (logs PATH INVALID at y640.48/641.10 for floor640). GumPath.update optional endpoint_contact_tolerance projects only rigid route endpoint to exposed static union exterior; physical adhesion/torque stays fixed. Deep penetration still fails. verify_gum replays contact case; verify_gum_path covers all sides/deep points/internal seams.

- Pinning Diagnostics defaults OFF: player `[PinningDiagnostic]` logs rigid slide contact start/end, input/gum mode changes and30-tick summaries with8-step history, pre/post collision velocities, displacement, collider/rigid state and gum force. Event-only nearby2px shape query (max16) supplements slide contacts; proximity does not prove pinning. verify_player.gd covers blocked fixture/history/toggle.

- Pinning reproduction can report only4 repeated static wall hits (depth5.28px, floor=false), omitting the rigid block. Watch stalled penetration as well as rigid contacts: depth>=1px, incoming>=10px/s, displacement<0.1px/step. Supplied log shows slack/detached gum does not resolve it; gravity accumulates. Do not infer block absence from slide contacts.

- Detailed pinning log confirms compressed gap: wall x64,40px LightBox center96.446 (rotation~-PI/2) gives12.446px gap for20px capsule; player wall depth grows1.45→5.67px, then4 repeated wall hits exhaust max_slides4, hide floor/block and accumulate gravity despite zero displacement. Rightward input remains positive but cannot escape; gum tension0 and later rigid sleep rule out continuous gum pull as persistence cause. Behavioral fix must address compressed contact geometry, not only input/jump/tension.

- Debug UI uses project-wide resources/debug_theme.tres: PixelMplus12 Regular24px, antialiasing/subpixel positioning OFF and oversampling1. Stage generator labels inherit it; see specs/debug-text.md. Console fonts are independent.

- Compression terrain queries exclude nearby movable rigid RIDs in body_test_motion (safe_margin+0.25, max8 iterations); normal support queries do not toggle live masks. Only actual terrain correction uses a terrain-only support refresh. No rigid transform/gum edits. verify_compression.gd covers pressure/mass/rotation/gum/escape; COMPRESSION_RECOVERED is throttled30ticks.

- Non-support rigid contacts use a0.75px skin and8 sequential virtual-velocity impulse iterations. Floor normals use real move_and_slide support without skin separation/restitution; removed player normal momentum is transferred to the supporting body. Commit all contact impulses after player movement so automatic platform carry sees only pre-reaction physical velocities. Keep default platform layers; verify_compression.gd -- --support-only covers center/both edges, kicks and horizontally moving/ascending rigid platforms.

- Godot4.5.1 headless torque fixtures need a physics tick after unfreezing a RigidBody2D before checking inertia/angular impulse response. Contact lever arms use direct-state world COM offset, including automatic/custom COM, not the node's saved center_of_mass field.

- Grounded run animation uses movement input OR horizontal speed>12px/s, so pushing against blocks/walls stays animated even when collision removes velocity. Air/gum/landing pose priority remains higher. Existing verify_player.gd blocked fixture covers zero-displacement run.

- Corner support resolves the contacted rectangle edge (shape index/transform, <=0.5px face distance), sharing its actual face normal for momentum cleanup and friction; raw capsule normals still own engine contacts. All four edges support rotated boxes; unknown shapes retain raw normals. verify_player.gd checks 42 mirrored original-ledge landings including impact drift, upward departure/downward load and retained horizontal momentum.

- Extreme corner normals can be wall-classified even on a walkable rectangular top. Player predicts that geometric support with test_move, temporarily widens floor classification only during move_and_slide, then restores the configured angle. Supported motion removes into-face velocity before movement; external momentum remains for post-move rigid reaction. Rigid proximity contacts share face classification via shape indices. verify_player covers offsets9/9.8px, diagonal pushback, true walls/undersides and restored slope limit.

- One-way floor artwork: `images/tilesets/restaurant_one_way_platform.png` and matching Godot copy;128×32 RGBA, four32px cells left/middle/right/single, visible top y0,height10px (collision remains5px, same top). Registered as source1 in theater_tileset.tres; paint on collision-enabled OneWayPlatforms. Physics bit8, player mask77, box mask73; gum mask5 passes through. Current layout has15 strips/76cells. See specs/one-way-platforms.md and verify_one_way.gd.

- In Godot text resources serialize collision masks as integer values, never `1 | 2 | 4` expressions: Godot4.5.1 loaded that existing box expression as1. Box mask73 preserves terrain collision and adds one-way platforms.

- Stage geometry/markers are authored in `scripts/stage_layout.gd`; generator now intentionally produces1212 solid cells/27rectangles/59gum corners. Preserve160×24 grid. Current tuning gives69.48px floor-kick rise at60Hz: use64px kick steps,128px gum lifts,222px chest-to-beam shots within range240. `tools/verify_stage_route.gd` traverses actual Game including boxes through7 lifts without teleport/tuning overrides; rerun after terrain/tuning changes.

- TileMapLayer support faces use collision RID/server convex polygon geometry (not CollisionObject2D shape owners); guard has_body_rid against erased tiles. verify_one_way covers mirrored outer-edge landings0/5/7/8px for60ticks without sideways drift; native one-way passage remains authoritative.

- PS4/DualShock 4 uses any-device InputMap: D-pad/left stick move+eight-way aim (axis deadzone0.25), Cross=jump/detach, Square=gum_action, OPTIONS=pause_menu. Aim quantizes active axis signs; shared pre-attachment Up/Down gates and press-edge rules apply. verify_controls.gd includes synthetic joypad/live Game coverage; USB/Bluetooth hardware QA remains separate.

- Gum-only anchor artwork: `images/tilesets/restaurant_gum_anchor.png` plus identical runtime tileset copy,32×32 RGBA mint/coral hollow ring; see specs/gum-anchor-tile.md. TileSet source2/(0,0), collision-enabled GumAnchors layer, physics bit16 (player/boxes ignore), gum mask53. Layout.GUM_ANCHORS owns12 saved placements. Artwork fills30×30px inside32px (1px margin), gum-only48×48px octagon (Layout.GUM_ANCHOR_POLYGON),9px beyond artwork per side, including transparent hole for aiming; no wrapping obstacle. TileMap endpoints track collision RID, so erasing disables attachment. Run tools/verify_gum_anchors.gd.

- Gum minimum_length is minimum natural path length (default4px), not a hard endpoint-distance clamp; shared settings asset inherits script default when omitted. Shorter initial attachments never lengthen to4. Gravity stretches taut gum and release/overshoot can pass inside natural length with zero gum force.

- Atlas source0 cell(5,6) is a ring-like decoration with no collision; it cannot attach even when painted on GumAnchors. Use source2 cell(0,0) for functional rings.

- Ring adhesion always resolves hit RID to tile center (aim/tip/path/natural length); terrain/props retain actual hit points. GumAnchors.physics_quadrant_size must be1: Godot default16 groups cell RIDs and get_coords_for_body_rid returns quadrant coordinates. Keep generator/saved layer/fixtures aligned; center distance owns maximum_length validation.

- Gum adhesion VFX assets are `images/effects/gum_attach_{surface,ring}.png`:64px cells,4columns,10frames (last transparent),30fps,pivot32/32; surface normal-X,ring radial. Editable pixelfx source is images/effects/gum-attach.mjs. Runtime copies under assets/effects/; Game binds reusable GumAttachmentEffect to Gum adhesion_started/adhesion_ended signals, follows endpoint/rotating normal and hides at0.30s or release. See specs/gum-attachment-effect.md; run tools/verify_gum_attachment_effect.gd.

- Landing dust assets: images/effects/landing_dust_{normal,heavy}.png,64×32px cells,3columns,10frames (9visible+transparent end),30fps,pivot32/26. Editable landing-dust.mjs uses PixelFX core, heavy option selects strength. Game binds reusable LandingDustEffect to Player.landed, follows rigid contact points and expires at0.30s; suppress spawn settling, airborne<0.05s/<2px and compression recovery. Shared Landing Dust settings select80/450px/s relative normal impact thresholds. See specs/landing-dust-effect.md; run tools/verify_landing_dust.gd.

- READY aim tile blink lives in gum_connection.gd: merged Terrain hits map 0.1px inward to sibling TerrainTiles; ring hits use body RID cell. Draw-only 3Hz cell overlay; run tools/verify_aim_tile.gd.

- Confirmed settings baseline: minimum_length4px, attachment_range160px, pinning_diagnostics/gum_diagnostics OFF; script defaults match saved Resource overrides. Jump/Landing diagnostics remain OFF. See specs/game-settings.md.

- Shot trail is procedural `gum_shot_particles.gd`, bound by Game to Gum.shot_started/shot_advanced actual swept-tip segments; world-space residue survives detach/refire and expires, restart clears. Settings group Gum Shot Particles; draw z4 below gum5/adhesion6. No PNG assets. Run tools/verify_gum_shot_particles.gd with gum/controls/adhesion suites.

- Hit particle rings use procedural `gum_hit_particles.gd` via adhesion_started: ring360deg/surface outward hemisphere, frozen world-space centers, residue survives release/target deletion. Game clears on restart; cap4bursts/64particles; z5 after gum/before patch6. Gum Hit Particles settings include optional arcs(defaultOFF). Run tools/verify_gum_hit_particles.gd with gum/controls/adhesion/shot suites.

- Jump/landing squash-and-stretch is sprite-only in player.gd: accepted upward launches0.84×1.41/0.31s, qualified landed events1.44×0.82/0.31s, quadratic recovery. Scale sprite position with sprite scale around feet; never scale Player/capsule. Tune shared game_settings Player Squash and Stretch (jump_stretch/landing_squash Vector2 multipliers and corresponding duration seconds;0 disables). verify_player_deformation.gd checks actual jump/landing, custom settings and fixed collision geometry; specs/player-controller.md describes behavior.

- Confirmed shared settings baseline: jump stretch(0.84,1.41)/0.31s; landing squash(1.44,0.82)/0.31s; shot particles lifetime0.5/spread16/opacity1; hit particles count16/lifetime0.5/opacity1. All diagnostics OFF; schema defaults match saved Resource.

- Speed afterimages: Player calls player_afterimages.gd after animation/deformation, using actual fixed-step world displacement speed (default100px/s). Frozen nearest-filtered Sprite2D snapshots fade1s, interval0.1s, max8; shared Player Afterimages settings. Child lifecycle clears on restart; run tools/verify_player_afterimages.gd.

- 1UP scene tiles use assets/items/one_up_tileset.tres on Foods. All11 alternative IDs instantiate scenes/items/one_up.tscn;32px image at Sprite2D scale2 (64px display)/36px pickup radius. stage_layout.gd ONE_UPS owns36 fixture placements. Keep Foods IDs/cells for MapEdit; never regenerate manually edited maps.

- Top-level afterimage sprites use absolute Z one below the source artwork's accumulated CanvasItem Z; show_behind_parent alone does not establish their order behind Player.

- Afterimages share an unshaded afterimage_silhouette.gdshader material: texture alpha preserves silhouette, vertex COLOR carries afterimage_color RGB/opacity and per-snapshot fade. Capture COLOR in vertex before fragment texture multiplication; player material stays unchanged.

- Hit shockwave uses gum_hit_shockwave.gd and shaders/gum_hit_shockwave.gdshader via adhesion_started; frozen world center, max4 local screen-refraction quads at Z4, no physics effects. Shared Gum Hit Shockwave settings; restart clears. See specs/gum-hit-shockwave.md and tools/verify_gum_hit_shockwave.gd.

- 1UP gum hits enter REELING: Game locks Player across arrival/completion ticks, resets all velocities and skips movement/gravity; Gum moves the item to visual hand at 1UP Collection/one_up_reel_speed600. Z/X ignored while pulling; success grants one consumed world-up Z jump (no autojump/stacking); target loss grants none. Normal terrain/rigid spring unchanged. Gum ray mask53 includes areas; terrain-only wrapping fixtures clear Foods. See specs/one-up-gum-reel.md and tools/verify_one_up_reel.gd.

- 1UP collection PixelFX burst: `images/effects/one-up-collect.mjs` wraps collect-burst (2× speed, restaurant palette); matching one_up_collect.png runtime copy,112×108 cells/5×5/22frames/30fps. one_up_collectible.collect spawns stage-owned world-frozen one_up_collect_effect.gd at collection center for0.7s (both contact/reel, once); no effect on initial gum hit. See specs/one-up-collect-effect.md and tools/verify_one_up_collect_effect.gd.

- One-way drop: grounded Down+fresh Z (pad Down+Cross) suppresses kick and temporarily clears player mask bit8; restores after feet descend58px or0.5s. Minimum descent60px/s, horizontal momentum retained, coyote consumed; solid floors retain normal kicks. See specs/one-way-platforms.md; verify_one_way.gd covers drop/restoration/solid floor.

- Hit shockwave shader uses a broad refraction band and narrow pink/white core, holds brightness through45% then fades; mask screen sample only once to avoid double attenuation. Confirmed tuning80px/0.6s/5px/opacity0.18 matches schema defaults; verification sets duration explicitly.

- Textureless Polygon2D ignores its UV array in Godot4.5; shockwave radial coordinates must use vertex position/quad_radius varying. Run verify_gum_hit_shockwave_render.gd without --headless for GPU pixel regression; before/after captures live in /tmp.

- Jump buffering: Player Movement/jump_buffer_time defaults0.12s (0 disables), floor-only pending input executes on first supported physics tick; success/drop/reset/reel clears. Special gum/1UP/wall/ceiling actions require fresh presses. Run tools/verify_jump_buffer.gd with player/controls/one-way/one-up-reel suites.

- Ladder source artwork: `images/restaurant_ladder.png`,1024×1536 transparent RGBA, front-facing mint rails/cream rungs/coral fittings; runtime copy under `assets/props/`, used by the ladder scene.

- Climbable ladder: `scenes/props/ladder.tscn`, feet-origin bottom/height128, Up/Down grip/climb120px/s, neutral hold, sideways/Z/active gum release. Shared Player collision pipeline; bit8 ignored only while gripping, restored on release/reset/deletion. `stage_layout.LADDERS` owns saved optional first-shelf placement(464,640). See specs/ladders.md and tools/verify_ladder.gd.

- Spike artwork: `images/tilesets/restaurant_spikes.png` is32×32 transparent RGBA (omnidirectional steel/ivory spikes/coral hub; no safe-looking flat base), nearest filtering; matching `_source.png` is generated original. Runtime copy/scene TileSet live under assets/hazards; paint source0/scene0 on Spikes (20 authored cells), generator uses Layout.SPIKES. Non-solid Area bit64; Game sweeps Player capsule before/after simulate and shares idempotent restart() with R/fall. Run tools/verify_spikes.gd; see specs/spike-tile-assets.md.

- Ladder climb animation: `images/normalized/natsuki_climb.png` and matching runtime copy,512×256/two256px cells,4px pixel clusters/baseline232. Back-facing alternating left-hand/right-foot then right-hand/left-foot; climb_animations.tres6fps, neutral pauses and no facing flip. Generated sheet source is images/natsuki_climb_sheet_source.png.

- Checkpoints: reusable feet-origin scenes/props/checkpoint.tscn under TheaterStage/Checkpoints; stage_layout.gd CHECKPOINTS owns5 placements. Player-only non-solid trigger;8-frame4x2 sign (restaurant_checkpoint_flip_source.png), inactive muted-coral flag → active mint check, stops on check without rebound; Sprite2D scale0.13 preserves approx58px size. Pit/spike deaths call Game.restart(true), restoring last touched node via consumed scene-scoped SceneTree metadata; manual R/menu Retry restart clears it. Reload resets world/1UP/gum/velocity. See specs/checkpoints.md; run tools/verify_checkpoints.gd with spikes/controls/map suites.

- Background decorations: `restaurant_background_decor.png` in images/tilesets and runtime assets/tilesets is384×384 RGBA/16 stamps of96px. Dedicated background_decor_tileset.tres uses32px grid/source0/3×3-cell stamps at atlas coordinates0/3/6/9; BackgroundDecor is collision-free behind terrain. Layout.BACKGROUND_DECOR owns theater_stage's42 placements; shared background_decor.gd builds layer. tools/install_background_decor.gd updates only decor without full map regeneration. See specs/restaurant-background-decor.md and verify_background_decor.gd (-- --render for native capture).

- Checkpoint atlas has unequal transparent bottom padding: checkpoint.gd FRAME_BASELINES aligns each frame’s opaque base to feet-origin y0 via frame_changed. Keep per-frame baseline data aligned when replacing artwork; verify_checkpoints.gd measures alpha bottoms for all8 poses.

- Authored spikes: six64px floor strips plus four64px optional upper strips (20cells), stored in Layout.SPIKES. tools/install_spikes.gd updates only saved Spikes layer; verify_spike_placements.gd checks support/spawn clearance and six real-physics kick crossings. Full verify_stage_route currently fails first lift with saved attachment_range160 versus its240px design; do not claim full-route success from local spike checks.

- Hanging-arm angular in-between source: `images/gum-source/natsuki_gum_hang_inbetweens.png` (1774×887 RGBA,4×2 poses, target10–80deg from up). Runtime normalized sheet is `natsuki_gum_hang_angles.png` in normalized/runtime directories; Player selects raised nearest-angle frame in upper sector(<70deg from up; under5deg keeps original loop) during flight or loaded airborne attachment, independent of speed/distance; lateral fire/pull starts70deg,80deg sample currently unused; mirrors left and uses first wrapped support. Hand samples live in GUM_HANDS; run verify_hanging_poses.gd. See specs/character-gum-animations.md.

- Hanging Pose Diagnostics logs SELECTED/30-tick SAMPLE/EXIT with signed pose angle, angle_source(shot/support), upper_sector, frame/nominal/error/mirror and pose eligibility fields. Schema defaultOFF, saved shared Resource currentlyON for angle investigation; this log measures selection, not artwork arm geometry. verify_hanging_poses.gd sweeps17304 quarter-degree cases across mirrored directions/flight+attachment/speeds0,150,500/distances2,400; nearest-angle ties tolerate0.0001deg.

- Gum visual origin is a bounded player-local hand offset (Gum Appearance/gum_hand_follow_speed360px/s), updated once after deformation in normal and one-up-lock simulation; gum_visual_target returns raw pose sample. Renderer getters never advance tracking; player world translation follows immediately. Physics chest origin unchanged. verify_gum_hand_origin.gd covers pose/mirror/deformation/timestep/lock behavior.

- Gameplay SFX: root sounds/*.wav originals (non-2 variants) copied to assets/sounds; SoundEffects autoload owns up to24 overlapping non-positional one-shots and survives scene reload. Cue timing/spec: specs/sound-effects.md; verify_sound_effects.gd. Pull plays on first contraction step/relaxed restart (including 1UP reel), checkpoint only first activation, manual restart silent.

- `pixelfx/` is an independent nested upstream clone, untracked by the game repository and locally hidden via `.git/info/exclude` (not a submodule). `images/effects/*.mjs` import its core for asset authoring; preserve the checkout when adjusting Git visibility.

- Double jump: one fresh airborne Z/Cross impulse, refreshed on floor or successful non-1UP gum adhesion; existing contact/coyote/gum-release/1UP/ladder jumps take priority without consuming it. Initial/contact/special jumps use kick_speed, spinning air jump uses Player Double Jump/double_jump_kick_speed (default300); vertical speed assignment for air jumps, gum-style downward cancellation for gum release; sprite-only rotation persists until landing/ladder/reset/non-1UP gum adhesion. Motion reset/reeling clears spin without restoring air allowance. See specs/player-controller.md and tools/verify_double_jump.gd; exhausted-air fixtures isolate landing-buffer/rejection tests.

- Rotation-jump tuck source: images/natsuki_double_jump.png,1254×1254 transparent RGBA single right-facing knees-hugged pose. Runtime copy assets/characters/natsuki_double_jump.png is byte-identical; player.tscn double_jump uses AtlasTexture region(328,145,606,935), sprite-only0.175 source scale on top of normal0.3125. Outbound spin prioritizes tuck; non-1UP adhesion stops spin and restores ordinary gum poses; mirrored/rotated visual hand uses crop-relative(143,194). See specs/character-sprite-audit.md.

- Double-jump visual speed is shared Player Double Jump/double_jump_rotation_speed in rev/s (default3.0;0 freezes current angle); read live per step, physics/pose unchanged. verify_double_jump.gd checks custom/live/zero speed and momentum invariants.

- Double-jump spin follows current sprite.flip_h after pose selection: right clockwise/left counterclockwise, midair reversal retains angle, neutral retains facing. fposmod wraps signed rotation; settings speed is magnitude. verify_double_jump.gd exercises real left/right/neutral input with custom/zero speeds and fixed collision/momentum.

- Gum._attach_hit notifies Player.on_gum_attached only for non-1UP terrain/rigid/ring hits: one-shot air-jump refill and immediate rotation/pose/scale reset with unchanged velocities. 1UP retains reset_motion/reel reward rules. verify_double_jump_gum.gd covers actual Game flight→adhesion→release→air jump, held-attachment no-refill and 1UP exclusion.

- Kick tuning is independent: Player Movement/kick_speed controls initial/contact/coyote/gum-release/1UP/ladder jumps; Player Double Jump/double_jump_kick_speed controls spinning air jumps only. Current saved values400/300; preserve user tuning. verify_double_jump.gd uses distinct310/470 fixtures and verifies gum-release priority.

- Double-jump launch directly assigns external_velocity.y = -double_jump_kick_speed, replacing upward/downward momentum and current-tick gravity while preserving X; gravity resumes next tick. Other jump types retain existing compensation. verify_double_jump.gd covers72 combinations of gravity/timestep/vertical+horizontal speed.

- Wall contact never grants a kick or restores air jumps. Wall-only Z uses an available floor coyote jump or ordinary one-use vertical double jump; ceiling kicks remain. verify_double_jump.gd covers both real wall sides.

- Gum-pass barriers: restaurant_gum_pass_barrier.png (32px thin light silver-gray frame, translucent blue glass and subdued blue-gray diagonal highlights), identical images/runtime copies normalized from restaurant_gum_pass_barrier_source.png by tools/build_gum_pass_barrier.py. theater_tileset source3/(0,0), full-cell solid physics bit64; player mask77/box73, gum53 excludes it. Paint collision-enabled GumPassBarriers; independent from one-way drop-through bit8. Layout.GUM_PASS_BARRIERS owns6 saved cells: (4–6,15)/(59–61,16), overhead screens below rings in sections01/03; generator matches. See specs/gum-pass-barrier-tile.md and tools/verify_gum_pass_barrier.gd.

- Checkpoint PixelFX: images/effects/checkpoint-{idle,activate}.mjs → tools/build_checkpoint_effects.mjs exports idle/active60-frame96×96 loops and activation25-frame128×96 burst to source/runtime. checkpoint_effect.gd owns art-only child sprites;0.4s stars/0.8s end, no replay on repeated contact or respawn. Both idle variants alternate50px rising side trails and up to10px top stars (1s side offset/2s cycle), cream/coral inactive and mint/cream active; activation uses2px arcs/up to9px stars with subtle local glow. See specs/checkpoints.md; verify_checkpoints.gd covers lifecycle.
- Local PixelFX Painter expects numeric colors (`hex()` or `fit()`), not raw hex strings; `px(x,y,c)` ignores extra alpha arguments. Use a zero-length `line` for a fading pixel and epsilon-safe end-time checks for transparent final frames.

- 1UP availability sparkles: PixelFX source images/effects/one-up-idle.mjs, regenerate with tools/build_one_up_idle_effect.mjs;96px cells/60frames/30fps/2s. one_up_collectible owns one_up_idle_effect child with position-based phase; being_pulled setter immediately hides/restores it, collection hides before success burst. See specs/one-up-idle-effect.md; verify_one_up_collect_effect.gd covers lifecycle.

- Hanging-only waypoint pulley: scenes/props/pulley_trolley.tscn + scripts/pulley_trolley.gd; Game at(944,384), F5 only. Bind existing Gum.adhesion_started: each fresh hit requests one segment, moving hits ignored/no queue, arrival waits, detach does not stop motor. Export local2D route_points(default80/184/288 on X), LOOP or PING_PONG(default), speed140/force18000. Force servo + per-segment native GrooveJoint2D retain real reciprocal gum physics; no tween/velocity overwrite. Carriage bit16/mask0, only pad(0,42) collides with gum; player/props pass through. Single-wheel PNG/atlas, generated dark route rails. See specs/pulley-trolley.md; verify_pulley_trolley.gd.

- Gameplay HUD has no persistent control-help text; keep control documentation in specs/keyboard-controls.md. HUD/Status remains for runtime gum state.

- Stage-start entrance source artwork: `images/tilesets/restaurant_stage_entrance_source.png` (transparent cream/mint doorway with coral canopy and arrow sign). This original is retained; the ENTRANCE animation variant supplies the normalized runtime sprite, separate from the terrain TileSet.

- Entrance opening patterns: `images/tilesets/restaurant_stage_entrance_animation_source.png`, six states in3×2 reading order; reverse for closing, hold last for character emergence. The approved ENTRANCE variant is normalized separately; see specs/stage-entrance-art.md.

- Current entrance animation sign variant: `images/tilesets/restaurant_stage_entrance_animation_entrance.png`; all six signs read ENTRANCE without arrows. Original arrow sheet retained as source; normalized runtime sheet and lifecycle are documented in specs/stage-entrance-art.md.

- Stage entrance: Game advances stage_entrance.gd for1.10s on fresh/manual restart; checkpoint restore skips. Frozen player/reset_motion, hidden gum, no queued jump/shot.96×128 cells/3×2 sheet built by tools/build_stage_entrance_art.py; source/runtime copies identical. Same-Z ordering puts entrance after stage/before Player. Floor ray aligns feet. Run verify_stage_entrance.gd plus time_attack/controls suites.

- Pause menu is scripts/pause_menu.gd (CanvasLayer PROCESS_MODE_ALWAYS), pauses whole SceneTree; OPTIONS has its own pause_menu action, R remains restart. Esc also toggles; no on-screen HUD menu button. Retry/selection close/unpause before scene transition; close consumes next Game tick to avoid UI Cross becoming jump. _exit_tree releases owned pause. verify_pause_menu.gd covers actual pad events and frozen physics/entrance.

- UI accept explicitly maps any-device Cross plus Enter/KpEnter/Space in project.godot; Godot built-in ui_accept in this project contained keyboard events only. verify_pause_menu.gd uses actual D-pad/Cross events; do not rely solely on emitting Button.pressed for pad QA.

- Exit doorway source art: `images/tilesets/restaurant_stage_exit_source.png`, transparent closed double doors matching entrance with EXIT sign/no arrow. Static source retained; the opening sheet supplies normalized runtime art at Exit markers.

- EXIT opening patterns: `images/tilesets/restaurant_stage_exit_animation_source.png`, six states in3×2 reading order, closed→fully open; reverse closes. Runtime normalization/integration uses restaurant_stage_exit.png; see specs/stage-exit-art.md.

- Exit sequence: Game creates stage_exit.gd at floor-aligned Exit marker; non-solid40×64 Area(bit2/player) triggers once.0.4s opening→0.5s RGB-to-black→hide player/zero masks→0.4s closing→clear. Fixed-step lock, detach/hidden gum, no actor teleport. build_stage_exit_art.py regenerates identical96×128-cell3×2 sheets. Run verify_stage_exit.gd and time_attack/entrance/pause/map suites.

- Clear result uses a full-viewport CenterContainer under HUD; do not combine centered anchors with a second viewport-center position offset (that displaced the result outside the viewport).

- Entrance front-pose source: `images/natsuki_front_entrance_source.png`,1024×1536 transparent RGBA single front-facing hatted Natsuki. Normalize via `tools/build_character_door_art.py` to identical normalized/runtime256px cells (height196,feet232,alpha threshold128). stage_entrance.gd uses static entrance_front on the actor through emergence/closing and restores idle when controls unlock; checkpoint skips it.

- Exit rear-pose source: `images/natsuki_back_exit_source.png`,1024×1536 transparent RGBA back-facing hatted Natsuki, matched to entrance front art. Runtime rear pose uses identical normalized/runtime256px cells (height196,feet232,alpha128) via `tools/build_character_door_art.py`; stage_exit runs to center120px/s with collision sliding before static exit_back/open/fade/close. See specs/character-back-exit.md.

- Exit contact locks controls immediately; stage_exit.gd first retains vertical entry speed and applies shared gravity without horizontal motion until a walkable floor collision, then runs horizontally120px/s to center before rear pose/open/fade/close. Game snapshots velocity.y before reset_motion; landing/approach own private motion while normal Player.simulate remains skipped. verify_stage_exit covers upward entry, no air drift/input and paused landing.

- Additional large hair-lag hanging source: images/gum-source/natsuki_gum_hair_followthrough.png,1774×887 RGBA4×2 temporal poses (gentle torso curve, exaggerated trailing drill-hair sweep/return). Existing poses preserved; tools/build_gum_hair_art.py creates matching normalized/runtime256px cells. gum_hair_pull loops8frames/10fps when airborne attached upward/lateral player_force has dominant horizontal component>=700 (hold>=525); shared Gum Pull Pose setting. Run verify_hair_pull.gd plus hanging/hand/player suites. See specs/character-gum-animations.md.

- Music note:32px transparent source in `images/items/`, identical runtime copy `assets/items/music_note.png`; `scenes/items/music_note.tscn` uses shaders/music_note.gdshader for3s local highlight plus4s±32deg yaw; compensated face width>=94%, ~2px extruded sides, no root/sprite scaling or sensor deformation. Both clocks have positional phases/pause support. Player-only18px contact pickup: hide/item sound/one-shot collected() then free; no score/gum reeling. F6 `scenes/music_note_preview.tscn`; run tools/verify_music_note.gd. See specs/music-note-item-assets.md.

- MusicNotes is an editable scene-tile layer in retained Time Attack and restaurant verification maps; TileSet `assets/items/music_note_tileset.tres`, authored cells `scripts/music_note_layout.gd`. Keep saved cells/arrays aligned; restaurant generator shares helper. Player-only contact pickup; stage reload restores notes, shared score awards10 points. verify_music_note_placement.gd checks actual scene instances and terrain/platform/spike/1UP clearance.

- Current verify_stage_route.gd fails at first upward shot with saved/default attachment_range160 (fixture documents240/222px chest-to-beam). Reproduced with MusicNotes removed; do not treat this as a note placement regression or silently raise user tuning.

- music_note.gd resolves SoundEffects via `/root/SoundEffects` at pickup: early TileSet scene preloads in headless fixtures can compile before autoload identifiers register. verify_music_note_pickup.gd covers physical contacts on retained maps, filtering, gum exclusion, pause/reload and duplicate requests.

- Small score-item artwork is a yellow five-point star at `images/items/star.png`, a standalone32×32 transparent RGBA sprite; runtime is assets/items/star.png. Use nearest-neighbor filtering.
- Stars are30-point contact pickups under each saved stage's `Baguettes` node (3 per stage); keep placements aligned with `scripts/baguette_layout.gd`. Game owns the stage score/HUD and scene reload resets score and pickups. Music notes and baguettes share `contact_pickup.gd`; only baguettes award points. Keep the source and runtime star PNG copies identical.

- Time Attack uses one dedicated 692×24 stage, `scenes/stages/time_attack.tscn`. `tools/build_time_attack_stage.gd` overwrites the saved map with its initial layout. After manual edits, sync Terrain rectangles to the saved TerrainTiles occupancy without rerunning the builder. Game counts active physics time immediately after the entrance animation, freezes it on goal contact, and saves one local best in `user://time_attack_sprint.cfg`. See `specs/time-attack-courses.md`.

- Time Attack's TerrainTiles material fills transparent pixels inside each painted 32px atlas cell. Keep terrain visuals on TileMapLayer and merged StaticBody2D shapes aligned for gum wrapping.

- Time Attack activates checkpoints under the stage’s Checkpoints node. The scene-scoped respawn payload carries elapsed time across automatic death reloads, including fallback to the entrance. Manual retry clears both checkpoint and timer.

- Game fall death checks the player origin against shared restart_y plus the scene’s fall_restart_offset. Time Attack adds64px (default Y=964).

- On macOS, launch MapEdit by double-clicking `tools/mapedit/run.command` in Finder or running `./tools/mapedit/run.sh`. Godot’s MapEdit plugin exchanges versioned gameplay placements for the directly opened Theater or Time Attack stage, rejects stale full pastes and offers confirmed checkpoint-only additions, and applies terrain collision/rim changes in the same Undo action. See `specs/mapedit.md`; verify with `--headless --editor --script res://tools/verify_mapedit.gd`.

- MapEdit stores its last working map and camera zoom/origin on normal quit in the user Application Support directory under `BungeeGumMapEdit/session.json`. This session is separate from manually saved placement JSON and Godot scenes.

- MapEdit uses a dedicated appearance-aware AppKit right sidebar with a scrollable two-column placement grid and a layer-backed content hierarchy. Canvas and minimap drawing each clip explicitly to their own bounds; keep panel frames disjoint.

- MapEdit uses full-cell terrain and 80%-size centered rectangles for anchors and items in both map views. Overlapping tiles prefer the selected kind. Canvas fills and sidebar swatches share Canvas.placementColor. Markers retain pixel positions; start/goal/checkpoint use 14pt screen markers and shared green/pink/orange swatches.

- MapEdit minimap uses Canvas.visibleMapRect in map pixels. Invalidate the overview on canvas resize, camera movement and document changes; minimap clicks and left drags preserve zoom; active drags clamp to map edges.

- MapEdit’s Checkpoints brush places the checkpoint origin at the cell’s bottom-center. It adds/removes checkpoint.tscn instances under Checkpoints through the same Godot Undo action as tiles. Keep Game._setup_checkpoints group discovery; verify_mapedit covers both stages and scene packing.

- MapEdit direct paste uses a localhost-only TCP listener on 127.0.0.1:47653 in the interactive Godot plugin. Swift sends newline-terminated JSON; the plugin replies after confirmation or immediately for unchanged/error and uses the editor confirmation and Undo path.

- Direct paste logs use `[MapEditPaste]` in MapEdit stderr and Godot Output. The first 12 hex digits of SHA-256 over the newline-terminated request correlate the two logs without logging placement JSON.

- MapEdit carries original source cells/markers alongside edits. A stale paste merges independent changes against the source, skips already-applied values, and rejects divergent changes to the same entry.

- After confirmed direct paste, MapEdit advances the source to the exact submitted placements, retaining newer local edits and keeping the source across local Undo and normal restart. Do not advance it on cancel or a partial checkpoint-only apply.

- MapEdit placement display overrides use the BungeeGumMapEdit UserDefaults suite, keyed by placement ID. Canvas, minimap and palette share these styles; exchange IDs remain unchanged.

- Foods is the current MapEdit exchange layer key for 1UP. All11 scene tile IDs and existing placements are preserved; labels display1UP and tile resource is assets/items/one_up_tileset.tres.

- Replace the right palette scroll view’s entire document grid on refresh. Reusing a layer-backed NSGridView by removing rows left stale button drawings over new labels.

- Baguettes uses a separate scene-tile TileMapLayer from MusicNotes. Its Y offset is +16px so scene instances sit at the cell bottom-center. Game updates the layer before connecting score pickups; Time Attack keeps the timer HUD.

- MapEdit’s modeless tile settings save valid name/color/shortcut edits immediately. Placement shortcuts are unique ASCII letters/digits and act when the canvas has focus.

- MapEdit GumBoxes uses a scene-tile layer in Theater and Time Attack with the existing gum_box.tscn rigid body (bit4, mass0.4). Its TileMapLayer collision is disabled; physics and gum adhesion belong to the instantiated body.

- MapEdit can paint instant-death spikes in Theater and Time Attack via Spikes and the shared spike_tileset.tres. Time Attack starts with an empty layer; Game owns both overlap and swept death detection.

- Checkpoint death reload carries Game.collected_items (original parent path + placed local position) and score via RESPAWN_META; 1UP reeling never changes identity. 1UP/contact pickups register recursively after TileMapLayer.update_internals. Manual retry/new entry resets items; Time Attack death at entrance also preserves them. verify_time_attack.gd covers all three pickup types and repeated death.

- Air counter-steering in Player.simulate clears external_velocity.x when move axis opposes it, after Gum.step force and before movement. Only when gum is disconnected; attached swings preserve X even with held opposite input. Detach-jump enables braking in the same tick. Neutral/same-direction and Y momentum remain, grounded uses friction. verify_player.gd covers mirrored free-flight braking, held-force cancellation, real attached momentum and detach-jump transition.

- Shared score_popup.gd spawns stage-hosted ScorePopup numbers (cream fill/white4px outline, dedicated resources/score_popup_theme.tres, rises32px/fades0.65s) from collectible collect methods. Game._add_score handles note/baguette points; Time Attack shows the authored HUD/Timer at y112 alongside HUD/Score. Death score tests allow legitimate new pickups at respawn. verify_music_note_pickup.gd checks popup lifecycle/one-shot points/timer.

- Jump/shot diagnosis: Game._handle_actions prioritizes every fresh jump and detaches OUTBOUND too; simultaneous Z/X suppresses shot. Short flight then return can be intentional Z cancellation, not self-collision. Gum rays exclude Player RID and bit2; RETURNING completion never cancels OUTBOUND. verify_controls covers both gestures.

- Overlapping-ring shots: _step_outbound root visibility excludes only the tip-hit anchor cell RID via _cast_segment optional excluded_rid. hit_from_inside otherwise detects the same ring twice and rejects as BLOCKED PATH. Keep player exclusion and all other blockers; verify_gum_anchors covers center/±20px offsets × five shot directions and next-tick retention.

- Pickup rewards: stars30, notes10, 1UP adds one life with no score. score_popup.spawn_text displays1UP; placement identity/lives/score persist on death. verify_lives/verify_time_attack cover exact rewards and duplicate safety.

- Score popup font/size/fill/outline/width are owned solely by resources/score_popup_theme.tres (Theme default font/size and Label colors/constants); score_popup.gd has no local style overrides. Edit this resource independently of debug_theme.tres.

- Gameplay HUD has no gum-status debug label (state/tension/path/rest/limit/pivots/target). Game has no status updater; retain score/timer, OPTIONS/Esc pause menu and gum visual feedback.

- HUD typography: resources/hud_score_theme.tres and hud_timer_theme.tres independently own font/size and Label colors/outline/shadows for game.tscn HUD/Score and HUD/Timer. No local style overrides; Timer authored hidden, shown by Time Attack setup. Pickup popup theme stays separate.

- Breakable block artwork: images/tilesets/restaurant_breakable_block.png and identical assets/tilesets runtime copy,32×32 RGBA cracked cream/coral ceramic; nearest filtering. Source and specs/breakable-block-tile.md retained; artwork only, no TileSet/behavior integration.

- Brown breakable brick alternative: images/tilesets/restaurant_breakable_brick{,_source}.png with identical runtime tile,32×32 RGBA fully opaque,nearest. Cream ceramic variant retained; brown brick registered as shared TileSet source4/(0,0) and MapEdit dedicated 破壊可能ブロック category (virtual brush storing TerrainTiles; restart editor/recopy stage); existing Terrain collision rebuild applies. Swept gum-tip hits destroy one brick then retract without force; breakable_terrain.gd rebuilds collision/rims, shared terrain_rectangles.gd also serves MapEdit; scene reload restores bricks. Run verify_breakable_terrain.gd. See specs/breakable-block-tile.md.

- MapEdit virtual category styles must resolve stored layer plus tile through MapDocument.placementCategory(kind:tile:); Canvas tile-aware placementColor is shared by cell/hover/minimap rendering. TerrainTiles source4 uses BreakableBlocks style, ordinary terrain retains its own style.

- MapEdit PlacementStyle.outlineRGB is optional (nil=disabled by default/reset); preserve outlineColor when changing name/fill/shortcut. Canvas.drawPlacementOutline shares tile-aware category lookup for cells/preview/minimap/markers; width2px inset, reduced for tiny cells.

- Brick destruction PixelFX: images/effects/brick-break.mjs → tools/build_brick_break_effect.mjs exports brick_break.png/JSON/contact; runtime copy identical.128×128cells/4×4/16frames(15visible+blank),30fps,pivot64/56. breakable_terrain spawns stage-owned brick_break_effect.gd at destroyed cell center,Z7,offset(0,8),expires0.5s; no physics. verify_breakable_terrain.gd covers effect lifecycle. See specs/brick-break-effect.md.

- Brick destruction sound uses SoundEffects crash cue (sounds/crash.wav, identical runtime assets/sounds copy); normal gum adhesion retains hit. verify_breakable_terrain asserts actual destruction cue; sound verifier derives cue count from SoundEffects.clips.

- Entrance/exit door timeline opening/closing uses SoundEffects door_open/door_close (sounds/door1.wav and door2.wav; matching assets/sounds copies). Play opening once at animation start and closing once at timeline completion, after exit landing/approach.

- Free falling speed uses Player Movement/max_fall_speed (default600px/s); player.gd caps downward velocity after jump resolution, before contact solving. Any connected gum (taut/slack) bypasses; detach resumes immediately. Horizontal/upward momentum stays unchanged. verify_player.gd covers default/custom cap and detach; coyote compensation fixture raises cap to isolate compensation.

- Notes/stars share ContactPickup score_item cue (sounds/item3.wav and identical runtime copy); 1UP retains item.wav via item cue.

- MapEdit one-way floor category uses OneWayPlatforms on both supported stages; preserve the empty collision-enabled layer in Time Attack and its generator. Source1 atlas x0/1/2/3 means left/middle/right/single. Old imported sessions need a fresh Godot copy to expose newly added layers.

- MapEdit OneWayPlatforms renders full-width/top-aligned at one fifth of cell height via Canvas.placementRect (main map/preview/minimap); keep hit testing and exchange cell-based. Tile ID labels require14px display height.

- MapEdit snapshot_error is shared by copy/send validation; required stage node names are TerrainTiles/Terrain/Checkpoints and PlacementMarkers/{PlayerSpawn,Exit}. A whitespace-renamed TerrainTiles caused both copy and send rejection. Run tools/verify_mapedit_snapshot.gd for saved-stage/renamed-node/TileSet diagnostics without an editor UI.

- ReplayStore autoload records fixed-tick visual deltas after Game (priority100), persists latest completed start-to-goal run to user://latest_replay.dat with atomic compressed save. Death restart(true) carries recording; manual retry resets. Replay scene creates only visuals, disables tile collision/navigation and removes scene-tile sources; never instantiate live Game/Player/rigid/pickup logic. SoundEffects.played records cues. See specs/replay.md; verify_replay.gd uses /tmp so user replay remains intact.

- Replay camera uses current shared Camera Normal Zoom each applied frame via replay.tscn exported settings Resource; saved camera center is retained. Recorded zoom is unused; changing settings affects existing replays without re-recording. verify_replay covers post-recording/shared and per-frame zoom changes.

- Standalone scenes/test.tscn displays Natsuki with11 upright1UP hats orbiting via scripts/one_up_orbit_demo.gd; F6 previews, no gameplay logic.

- Confirmed game_settings baseline: double jump300px/s/3rev/s; afterimages100px/s, interval0.1s, lifetime1s, RGBA(1,0.72156864,0.8509804,0.23529412); shockwave80px/0.6s/5px/0.18; camera normal zoom1.5. Script defaults match saved Resource tuning.

- Gameplay BGM uses BackgroundMusic Autoload; Game starts it and stops it on exit except death reload (`restart(true)`), preserving playback even without a checkpoint. Manual retry restarts music; menus/replay stop it; pause follows tree. BackgroundMusic sets MP3 looping at runtime. Godot 4.8 loads autoload scripts, editor plugins and the project theme before importing media. Use runtime load for their media dependencies and guard initial theme font loading with ResourceLoader.exists.

- `images/natsuki_front_entrance_source.png` now depicts Natsuki (1024×1536 RGBA), not Teto. Normalized/runtime entrance art is updated. See specs/natsuki-character-design.md and its prompt file.

- Natsuki front direction is user-approved; `images/natsuki_back_exit_source.png` now matches it (1024×1536 RGBA). Character right hand holds hat; hat bow/ponytail are character left. Waist bow is front-side, back has sash only. Both entrance/exit source and normalized/runtime copies are updated.

- Natsuki gum_fire uses left/far palm to fire and right/near hand to hold hat throughout8frames; idle relaxes both arms; climbing uses both hands on rungs. Source images/gum-source/natsuki_gum_fire.png; normalized/runtime copies updated together, feet y232,12fps. Update GUM_HANDS.gum_fire when changing artwork. Upward shots select the Natsuki hang artwork; horizontal mirroring remains the runtime convention.

- Natsuki climb source is images/natsuki_climb_sheet_source.png; normalized/runtime natsuki_climb.png updated together (512×256,2frames,6fps,feet y232). Both hands grip ladder rather than hat; bow/ponytail stay character left in both rear poses. See specs/ladders.md.

- Natsuki double-jump art uses images/natsuki_double_jump.png and identical runtime copy (1254px RGBA): right arm hugs knees, left hand holds hat. Atlas Rect2(315,192,634,870), DOUBLE_JUMP_ART_SCALE0.19, hand offset(112,195). Keep scene/test/art constants aligned; verify_double_jump.gd covers spin/transform/physics.

- Natsuki normal jump uses left hand on hat throughout8frames; right hand balances/lands. Source images/natsuki_jump_source.png, normalized/runtime natsuki_jump.png identical1024×512; lower bounds232/224/218/214/218/224/232/232. Keep fixed-scale pose differences; see sprite audit.

- Natsuki hair-followthrough source/normalized/runtime now replaced: left/far arm reaches upper-right, right/near hand holds hat,8frames. GUM_HANDS.gum_hair_pull=(217,100) in frames3/7,otherwise(199,100). Transparent RGB residue can appear in previews despite alpha0; normalization clears invisible RGB with ImageMagick -background black -alpha background.

- Natsuki run holds hat side brim with near/right hand throughout8frames; far/left arm swings. Source images/natsuki_run_source.png; normalized/runtime natsuki_run.png identical1024×512. Shared55%nearest,feet232 except flight frames3/7 at224; existing playback/physics unchanged.

- Runtime character audit2026-11-15 complete: all13PNG assets depict Natsuki, including pull/hang/hang_angles, normalized entrance/exit, and standalone test.tscn portrait. Character image filenames use natsuki names. Original Teto references outside runtime are retained. Left-facing rendering still mirrors artwork.

- Godot project display name and project directory are `natsuki2027`; open `natsuki2027/project.godot`. Repository root remains gd_natsuki2027. Use the new directory for CLI --path and asset-tool destinations.

- Git ignores Godot `*.import` sidecar files as well as `.import/` and `.godot/` directories via the repository-root .gitignore. Use path-only ext_resource references for imported PNG/TTF files because fresh imports assign local UIDs. Keep tracked script and scene UIDs.

- Character image prefixes and runtime folder use natsuki: assets/characters/natsuki/ for gum/climb, natsuki_*.png for all source/normalized/runtime variants, natsuki.png for static portraits. Renames preserve PNG bytes and import UIDs.

- Hat-holding hand preference: anatomical left/right is flexible; prefer the camera-near hand, keep shoulder/elbow/wrist continuity and clear occlusion of the far arm. Do not swap arms within an animation. Jump source near arm holds hat; frame0 far arm extends back with hidden root, frame1 free arm bends forward slightly ahead of frame2; current normal gameplay selects2/3/5 and landing6, not0/1. See natsuki-character-design.md.

- Straight-up gum_hang now matches hang_angles arm layering: left arm overhead, near right hand on hat. Source/normalized/runtime natsuki_gum_hang.png updated together; GUM_HANDS.gum_hang=(157,62) for8frames. Reach only slightly above hat crown, matching first hang_inbetweens pose; current edit prompt is specs/natsuki-hang-arm-length-prompt.txt.

- Gum arm authority: right-facing art uses LEFT/far hand for gum, RIGHT/near hand on hat; prioritize this over earlier per-asset opposite-hand descriptions. Player is one full-body AnimatedSprite2D, no separate arm/hand renderer. GUM_HANDS samples gum-line origin only;360px/s origin smoothing can briefly lag drawn palm at pose switches. fire/pull/hair/hang/angles all use this arrangement; full-body sheets and hand samples are updated. Idle relaxed, ladder uses both hands.

- Run frames2/6 (1-based) keep far/left arm bent in front like4/8, not dangling behind near hat-holding elbow. Other6 cells preserved; feet y232. Latest edit prompt specs/natsuki-run-arm-2-6-prompt.txt.

- Music-note palette is pale sky-blue with muted blue outline and near-white ice-blue highlight; source images/items/music_note_source.png,32px images/items/music_note.png/runtime assets/items copy identical. Shader shine uses cool highlight vec3(0.86,0.95,1.0).

- The30-point contact pickup uses yellow star art, not food: images/items/star_source.png→star.png and identical runtime assets/items/star.png. Placement/resource identifiers Baguettes/baguette.tscn/baguette_layout.gd remain current; MapEdit label is スター. Radius16,score30,item3.wav and persistence unchanged.

- MapEditの「バリア」はガムが接着せず貫通する透明ブロック。両ステージのGumPassBarriersレイヤー（source3）で配置可能。Time Attackも空レイヤーを保持すること。MapEdit交換は存在するレイヤーだけを列挙するため、レイヤーを消すと配置項目も消える。

- 移動床はmoving_platform.gd/sceneのAnimatableBody2D、Gameが固定stepを所有、sync_to_physics=true。layer8の一方通行上面、ガム貫通。移動マス数と床横幅は独立。両stageのMovingPlatforms配下、Time Attack終盤に横/縦2台。specs/moving-platforms.mdとverify_moving_platform/verify_moving_platform_exchange参照。

- 移動床専用9-slice画像はimages/tilesets/restaurant_moving_platform.pngと同一runtimeコピー（64×10RGBA）。余白L/R8、T/B2px、nearest、幅32px以上・高さ10px固定で中央横伸長。原画と32/96/192pxプレビューを併置。仕様はspecs/moving-platforms.md。

- MapEdit交換形式はversion2。movingPlatforms配列とsourceへ個別id/始点/移動設定を保持し、三者merge・Undo/Redo対象。移動床のsleep剛体運搬には上面近くのwakeが必要（Godot4.5.1）；constant_linear_velocityの追加は二重速度になるため使わない。リプレイ描画形式はversion4でnine_patchとsegmentsを記録する。

- 移動床の自動carry/floor snapはis_on_floor=trueでもslide contacts空になる。Playerは直前の移動床を保持し、エンジン支持中だけUP法線で重力整理・摩擦を処理して、歩き離脱でも床速度をexternalへ一度引継ぐ。verify_moving_platformの左右walk-off回帰を保持。

- Gameのポーズメニュー末尾にチェックポイント移動（デバッグ）。PlayerSpawnからの直線距離順（同距離NodePath順）に番号付けし、既存restart(true)で選択地点へ復帰。debug_checkpoint_usedを死亡metaで保持し、DEBUG TIME表示／自己ベスト更新除外。手動retryで解除。verify_debug_checkpoints.gd参照。

- 移動床のコリジョンは表示幅より左右各4px広い（COLLISION_OVERHANG、幅3マス=画像96/判定104px）。厚5px・上面高・中央は維持。wake帯も同じ幅、Player床抜けはMovingPlatform.support_rect()を使う。既定scene形状とverify_moving_platformの実端/幅検査を同期する。コヨーテはユーザー実走で移動床でも有効と確認済み。

- 移動床ガイドはMovingPlatformRoutes（moving_platform_routes.gd、line_segments.gd）のstage固定バッチ。床中央y5、4px描画/4px間隔、2px幅、8px端stop。背景群の後/TerrainTiles前に同一Z0で置く（背景はZ0なのでZ-1不可）。共有Moving Platform Route設定ON/灰緑alpha0.55。配置/幅/方向/距離変更だけ再構築、物理移動では更新しない。OFFはalpha0でリプレイ兄弟順を保持。Gameのstage差替は元tree indexを維持し、Playerより前に描かない。specs/moving-platform-route-guide.mdとverify_moving_platform_routes.gd参照。

- MapEdit moving-platform overlap uses the starting artwork cell footprint (same row and width), shared by Swift validation and Godot exchange/merge validation. Overlapping placement selects the existing floor; drag/resize rejects overlaps. Route crossings and adjacent footprints remain allowed. Selection redraws both views and adds a yellow outline. Offscreen regression: compile MapDocument.swift + Canvas.swift + tests/main.swift with xcrun swiftc, then run the executable.

- Godot Dictionary equality distinguishes nested int/float values even when scalar equality succeeds. JSON numbers parse as float: canonicalize all moving-platform fields in StageExchange.index_platforms before diff/three-way merge. Exchange regression must JSON roundtrip additions/edits/deletions/resends; scene-only fixtures miss false conflicts.

- Moving-platform carry applies only while supported: Player must not add motor motion_velocity to external_velocity on departure. Jump, walk-off/coyote and drop-through do not inherit motor speed; retain independent gum/rigid/player momentum. verify_moving_platform.gd covers all four motor directions at32/160px/s.

- MapEdit表示形状はPlacementStyle.shapeで種別ごとに保存（四角/丸/三角形、既定四角）。Canvas.placementPathを塗り・縁取り・preview/minimap/移動床で共有し、他のstyle編集でもshapeを保持する。ゲーム交換/衝突には影響しない。

- Time Attack is the sole runtime ruleset: Game always times/saves results; no mode flag/catalog/Stage Mode courses. F5 opens playable title.tscn; its goal opens game_time_attack.tscn; pause and replay return to title.tscn. game.tscn/theater_stage are shared physics/editor fixtures, not a selectable mode. Base-scene props are fixtures; replacing stage_scene discards them.

- 1UP artwork proposal lives in specs/one-up-item-art.md: 32px transparent white summer hat/navy band/pale-yellow ribbon plus readable 1UP text. Transparent trial source: images/items/one_up_hat_trial_source.png. Final32px images/items/one_up_hat.png and identical runtime copy are integrated with lives.

- Time Attack camera right limit comes from game_time_attack.tscn stage_width (22144px = 692×32). Keep it aligned with stage/MapEdit width when resizing; verify_camera.gd checks actual scrolling beyond the former6144px limit and right-edge clamping.

- Residual lives: Game owns total lives_remaining=3, HUD reserves2. _begin_death consumes once;0 reserves death means GAME OVER. restart(true) preserves lives/collected identities; manual retry resets. Game-over pauses physics, permits R/retry/title, excludes debug/pickups and never saves an unfinished best/replay. Run verify_lives.gd.

- Death hat visual sample: `images/samples/natsuki_death_hat/preview.gif` (13.44s loop, quarter-speed descent; sway period 1.25s), transparent `hat_source.png`, reproducible Pillow `render_sample.py`; see `specs/death-hat-animation-sample.md`. Runtime `player_death_effect.gd` uses the same motion with `assets/effects/player_death_hat.png`; Game shows it for0.6s then respawns/ends the run. Display scale0.6 gives ~35px opaque width matching idle hat; preserve this base scale when applying flutter pitch. Head offset is32px above swept body center. Fall/R remain immediate. See specs/player-death-hat-effect.md and verify_spikes.gd. Navy ribbon belongs to hat, yellow ribbon belongs to hair.

- Death smoke uses PixelFX `images/effects/player-death-smoke.mjs`; rebuild PNG/JSON/contact/runtime with `export-player-death-smoke.mjs` (connected Node import works when shell node is absent).96px cells/5×4/19frames/30fps/0.6s/pivot48. `player_death_effect.gd` steps it with hat; smoke child is top_level/world-fixed at body center/Z7, hat Z8. Preserve independent smoke scale/rotation and0.6s respawn. verify_spikes covers transforms/frames/lifecycle; run lives/replay/pause too.

- 1UP帽子のゲーム内表示はSprite2Dのみscale(2,2)、32px原画を64px表示。Foodsセル中心と取得/ガム判定半径36pxは維持する。

- Dormant replay implementation owns BackgroundMusic.start on valid playback entry and stop on exit; restart begins music anew, pause/end menu uses the existing tree pause behavior. Game retains independent death-reload continuity. verify_replay.gd covers entry/restart/title entry/exit music lifecycle.

- LIFE × 0 warning is owned by Game._update_lives: bound looping Tween alternates opaque white/red every0.35s (0.7s cycle); tree pause freezes it, 1UP restoring reserves kills tween and resets white. verify_lives.gd covers blink/recovery.

- Clear results: specs/clear-results.md; Game counts explicit ContactPickup.Kind NOTE/STAR and preserves counts across death. Adds1000 once before ReplayStore.finish. clear_results.gd pauses world with BGM ALWAYS until Game exit restores PAUSABLE. Mouse-only buttons use FOCUS_NONE and consume non-mouse input; R/Esc/OPTIONS cannot dismiss results. verify_time_attack/replay/lives/stage_exit cover integration.

- Clear display timing: stage_exit.gd waits for landing and approach at120px/s, then door open0.4/fade0.5/close0.4s and actual door_close voice completion. Game observes completion inside exit_door.step, then _clear_stage presents results once. ReplayStore.finish is a no-op while replay is disabled.

- Clear results show item icons/counts/subtotals without item-name text or mouse guidance; title is the sole action. clear_results.gd reveals top-down (0.15s fade +0.12s spacing), preserving layout, enabling title only after final reveal. Mouse-only input remains.

- Time Attack uses Game.TIME_LIMIT=180s, elapsed preserved for finish records/death respawn; HUD Timer counts remaining ceil seconds and TimeGauge tracks remaining time. <=30s flashes white/red every0.35s; timeout reuses game-over pause/menu as TIME UP without clear bonus/best update. verify_time_attack.gd covers threshold/expiry/retry.

- HUD/TimeGauge in game.tscn uses explicit StyleBoxFlat fill (opaque user green) and background (same green alpha0.25) so elapsed area stays faint; preserve user HUD positioning.

- Clear scoring adds CLEAR_BONUS1000 plus ceil(max(180-elapsed,0))×10 once; Game._remaining_seconds shares HUD rounding. Frozen result_data includes remaining_seconds/time_bonus; results show breakdown, ReplayStore.finish follows total update. verify_time_attack covers fractional seconds, repeat prevention, zero lower bound and replay score.

- Game._present_results shares frozen result data/UI for clear, last-life GAME OVER and TIME UP. Only clear awards/displays bonuses and best; failures keep item score and completed replay records unchanged. All results use sequential reveal, mouse-only title button, paused world/BGM continuing. verify_lives/time_attack cover both failure endings.

- Game death_voice stores SoundEffects.play(dead) returned AudioStreamPlayer and processes during pause. Game-over waits its actual finished signal (already ended/no voice => immediate); timeout has no death SE or fixed delay. verify_lives awaits real audio completion.

- Controller InputMap is standard any-device Joypad, not DS4-specific: buttons0/2/6 map to jump/gum/pause (Xbox A/X/Menu). Windows controller hardware remains unverified; results UI is intentionally mouse-only, so gameplay pad support does not imply full pad-only navigation.

- Title is a safe playable1280×768 stage: title.tscn owns root-level terrain/player/gum/VFX; title.gd extends Game and reuses _step_player fixed-step controls, without timer/lives/record/BGM start. Reach the raised right door to start clean Time Attack after shared door animation/audio; R reloads title. No START/replay Buttons. Title has no background image (shared teal clear color), two192×32px attachable shelves and four functional source2 rings at cells(8,16)/(16,16)/(24,16)/(29,16), using shared TileSet and quadrant1. Edit title.tscn directly. See specs/title-screen.md; verify_time_attack checks a real walk/jump route and goal entry.


- When replay is enabled, startup replay loading must stay off the main thread: a real40MB compressed replay blocked title rendering before scene ready. ReplayStore Thread decodes/validates, main _process adopts and emits availability_changed; title/pause update via node-bound methods (global-signal lambdas can outlive freed buttons). Store ALWAYS processing needs explicit paused guard for physics recording. Steam editor is Godot4.7.2 at ~/Library/Application Support/Steam/steamapps/common/Godot Engine/Godot.app; /Applications/Godot_mono remains4.5.1.

- Replay size audit: a real8200-frame record was41.7MB ZSTD/294.1MB serialized; music-note yaw/shine triggered472011 whole-node snapshots (~75% of raw bytes). Removing only note snapshots in a /tmp experiment cut compressed size to13.9MB. _collect includes off-camera visible nodes; capture diffs whole node dictionaries, not fields. Prioritize property deltas/procedural decoration; see specs/replay-size-analysis.md.

- Input-only replay experiment (no runtime change): 13 replay comparisons on macOS at60Hz, render30/60/144 and4.5.1→4.7.2 matched observed player/rigid/gum/score/lives, including8200tick death/return run. Eight-action float32 tape262412bytes/ZSTD6168bytes for repetitive136.7s input. RNG particles and idle-time note yaw differ; no Windows/full-course guarantee. See specs/input-only-replay-verification.md; temporary harness in/tmp/input-replay-audit.

- Replay is disabled by ReplayStore.ENABLED=false: no startup loader or recording callbacks; begin/capture/finish/load are no-ops, available/play reject even saved data. Keep title RELAY再生 and pause replay gray/disabled; preserve existing files. Direct replay scene returns to title. verify_replay.gd runs disabled-mode lifecycle/no-write checks; no input-only recording is active.

- Goal StageExit retains door_close AudioStreamPlayer after full close and keeps active until playing ends; Game must observe active transition inside exit_door.step to call _clear_stage. Do not asynchronously set active=false from finished (Game would skip exit branch). Wait uses actual audio, no timer; pause freezes voice. verify_stage_exit checks full-close waiting, real finished, no repeat/large-delta skip and paused voice.

- Results audio: Game enables BGM low-pass (effect1/1200Hz) when presenting any result and keeps music processing while paused; return_to_title preserves the Autoload across immediate transition and calls fade_out(1.0); clear_results plays score_item at each non-separator reveal start using ALWAYS voices. BackgroundMusic.start cancels fade, disables low-pass and restores volume; verify_time_attack covers pause/fade/reveal/restart.

- Checkpoint first activation plays checkpoint SE plus checkpoint_voice (assets/sounds/vo_checkpoint.wav); restoration/repeated contact stays silent. BackgroundMusic routes to BGM, checkpoint_voice, one_up_voice (vo_1up.wav) and dead to DUCKING; default_bus_layout.tres BGM compressor sidechains DUCKING (-24dB/8:1/10ms attack/300ms release). Other SE use Master. verify_sound_effects checks routing/layout and single activation.

- OneUpCollectible.collect plays item SE plus one_up_voice only after collection guards; touch and gum reel share this path. verify_lives checks duplicate collection produces one SE/voice pair and DUCKING routing.

- Main Time Attack scenery is authored directly in scenes/stages/time_attack.tscn/BackgroundDecor:42 stamps (18 windows/8 grounded plants/16 paintings), z=-5, collision disabled. Use existing background_decor_tileset.tres; do not apply the theater-only decor installer/layout to this hand-edited map. Preserve gameplay layers/shapes/markers when decorating.

- Floor plant TileData.texture_origin offsets in background_decor_tileset.tres compensate transparent bottom padding: large-leaf(0,-8), ficus/fern(0,-7). Negative origin moves artwork down; for a plant at cell y, visible bottom aligns to floor (y+2)*32. Hanging plant is unshifted.

- MapEdit supports title.tscn directly (40×24,32px) in Godot Exchange.WIDTHS and Swift MapDocument validation. Editable nodes live at scene root; TerrainTiles owns visible occupancy and Terrain owns derived rectangles. No Polygon2D terrain. PlayerSpawn/Exit markers drive actual title spawn/door. Four tile layers (terrain/one-way/ring/barrier), moving platforms and practice checkpoints; no collectible/spike layers. Restart MapEdit and recopy title after updates. verify_mapedit covers title commit/pack/Undo/Redo; its /tmp/mapedit-title.json can be passed to Swift tests for real clipboard decoding.

- TitleLabel uses breakable_title.gd: editor Label remains the text/font/position authority; runtime creates one title_letter.gd gum-only layer16/mask0 body per non-space character at measured font advances. Actual outbound tip destroys one letter, plays crash and returns with no adhesion force; preview does not destroy. Cosmetic particles expire0.45s. R/reentry restores all; MapEdit excludes letters. verify_breakable_terrain.gd also tests title character hits/neighbor preservation/pass-through/reset.

- Project MCP natsuki_playtest runs sprint_opening and sprint_clear (logic, render_60 or render_open) via tools/mcp_playtest/run.sh. See specs/mcp-playtest.md. Run tools/mcp_playtest/.venv/bin/python tools/mcp_playtest/test_stdio.py and test_failure.py. The 4.8 opening uses GumAnchors(9,16) and landing y576. Full route inputs live in routes.py. playtest.gd observes through Game pause with ALWAYS hooks. Compare through exit entry (2014 ticks) and final result, since door audio completion uses wall time. Revalidate both tapes after stage/tuning changes. verify_stage_route.gd manually steps the shared game.tscn fixture, so it cannot establish a Time Attack clear. Use actual game_time_attack.tscn ticks for that check.

- Visible MCP load tests use tools/mcp_playtest/.venv/bin/python tools/mcp_playtest/test_render.py render_60 sprint_clear (or render_open). Keep fixed_fps exclusive to headless logic. Read DisplayServer.window_get_size at first measured frame (root.size during initialization can be 100×100). TIME_PHYSICS_PROCESS may still report startup latency, so frame_meter.gd times gameplay callbacks between physics hooks and frame_post_draw intervals separately. Results exclude entrance and exit. Test metrics with test_metrics.py.

- Low-FPS checks: Godot --frame-delay adds wall time per frame and tests simulation catch-up, unlike --fixed-fps. It does not emulate a Surface GPU. In the 4.8 M2 sprint_clear comparison, gum_glow_opacity=0 reduced median draw calls on attached ticks (346 to 232.5) with identical player positions. See specs/mcp-playtest.md before tuning.

- To isolate missed gum shots, stand at spawn (160,704) and pulse aim_right + gum_action for one tick every 24 ticks, holding aim_right between shots. Toggle GumShotParticles.visible separately from gum_glow_opacity. The trail persists into READY. Shot and hit particles share normal and additive masks in gum_particle_textures.gd. See specs/mcp-playtest.md for the measured comparison.

- Gum.step stores last_display via _world_display_points before Player.simulate. _draw builds display points again after movement. Profile this visual sampling separately from GumPath.update and its nested geometry.refresh. Game prewarms geometry in _ready. Keep in-place shape, layer and transform checks alongside node membership invalidation; verify_gum_path.gd covers both. Preserve straight-span sample spacing for return playback. sprint_clear has no pivots in its measured connected steps, so use verify_gum_path for wrap changes.

- Off-screen rendering and simulation are separate. Game._process drives stage_visuals.gd for note, hat idle and checkpoint effect loops within a 96px padded viewport. Stationary art uses 512px columns, movable hats use current positions. Standalone previews self-process. verify_checkpoints covers catch-up, activation, canceled reels and removal. Game explicitly steps every MovingPlatform each physics tick. Keep platform phase, pickup collision and gum targets independent of camera visibility.
