# EVERYTHING EXPLODES!
## Game Design Document (GDD)
**Version:** 1.2  
**Document status:** Development specification — updated after design review (22 Nov 2026); greybox decisions added (29 Nov 2026)  
**Purpose:** Primary design and implementation reference for Claude Code  
**Engine:** Godot 4 (GDScript), web export, mobile-first and responsive  
**Change history:** See `DEVLOG.md`. Sections changed in v1.1 are marked **[v1.1]**, and in v1.2 **[v1.2]**.

---

# 1. GAME OVERVIEW

## 1.1 Concept

*Everything Explodes!* is a whimsical, character-driven environmental puzzle game inspired by classic Minesweeper and the movement mechanics of Hunter Assassin.

Players control a character navigating themed environments filled with concealed hazards, booby-trapped everyday objects and environmental obstacles.

The primary objective is to reach the exit without losing all three hearts.

Players identify dangerous objects through Minesweeper-style floor numbers and proximity-based audio and visual feedback, navigate around hazards, and eventually learn to manipulate their surroundings, disarm selected hazards and exploit environmental chain reactions.

The game's identity combines:
- Environmental deduction.
- Free character movement.
- Spatial navigation.
- Hazard detection.
- Environmental interactions.
- Cartoon-style slapstick and exaggerated explosions.

The experience should be accessible and entertaining while offering meaningful puzzle-solving challenges.

## 1.2 Creative Direction

**Tone:** Silly, whimsical, playful and exaggerated.

The game should evoke the spirit of cartoon slapstick and games such as Kick the Buddy.

Explosions are a central part of the game's personality. They should be visually entertaining, exaggerated and occasionally ridiculous.

The game should not adopt a serious military or bomb-disposal aesthetic.

Ordinary environments should become amusingly dangerous through unexpected object interactions and chain reactions.

## 1.3 Core Design Principles

1. **Freedom of movement:** Players should be able to explore without arbitrary movement restrictions.
2. **Readable danger:** Players must have reasonable opportunities to identify hazards before triggering them.
3. **Meaningful consequences:** Mistakes should matter without every mistake automatically ending a level.
4. **Environmental creativity:** Objects should have defined behaviours and opportunities for interaction.
5. **Multiple solutions:** Levels should reward experimentation and creative problem-solving.
6. **Accessible information:** Essential gameplay information must be available through both visual and audio feedback.
7. **Humour:** Explosions, character reactions and environmental consequences should reinforce the game's personality.

---

# 2. CORE GAMEPLAY

## 2.1 Primary Objective

The standard objective is to navigate a character from a designated starting position to an exit.

Players must avoid hazards and survive until they reach the exit.

Some levels may introduce additional objectives, including:
- Disarming a specified number of hazards.
- Activating particular environmental objects.
- Collecting specific items.
- Reaching the exit after completing another task.
- Discovering or triggering particular environmental interactions.

The primary objective remains escape unless a level explicitly establishes a different requirement.

## 2.2 Core Gameplay Loop

1. **Observe:** Examine the environment and identify its objects, obstacles and possible hazards.
2. **Navigate:** Direct the character through the environment.
3. **Detect:** Receive proximity warnings through audio and visual feedback.
4. **Decide:** Choose whether to avoid, investigate through movement, disarm or manipulate an object.
5. **Escape:** Reach the exit and satisfy any additional objectives.
6. **Evaluate:** Receive a completion result and performance rating.

The basic action is avoidance. Disarming and environmental manipulation are introduced progressively.

## 2.3 Player Freedom

The game has no mandatory:
- Countdown timer.
- Movement limit.
- General action-point budget.
- Consumable action allowance.

Players can move and experiment freely.

Difficulty should come primarily from environmental complexity, hazard behaviour, uncertainty and the player's limited health.

---

# 3. MOVEMENT AND CONTROLS

## 3.1 Movement System

**[v1.1]** Movement is a hybrid of careful square-by-square stepping and Hunter Assassin-style tap-to-move with a path preview.

**Step mode (adjacent square):**
- Tapping a square adjacent to the character (including diagonals) moves the character there immediately.
- This is the careful, Minesweeper-like way to probe unknown ground.

**Route mode (distant square):**
1. Tapping a distant square shows a path preview line from the character to that square.
2. Squares on the route that the player has not yet proven safe are tinted amber in the preview.
3. Tapping the same square again confirms the route and the character moves.
4. Tapping a different square replaces the preview.

**Movement rules:**
- The character moves smoothly; movement appears continuous rather than jumping between squares.
- Game logic is cell-based: triggers, numbers and hazard activation happen when the character *enters* a cell.
- The character auto-pauses whenever the danger level rises (see §7). The player then re-plans.
- Tapping anywhere during movement stops the character (movement interruption).
- The character navigates around physical obstacles (furniture).
- Walkable floor objects (cushions, rugs, toys — see §4.3) are treated as ordinary floor by the pathfinder. The preview shows clearly when a route crosses them.
- The pathfinder prefers squares the player has already proven safe (visited squares). It uses only player knowledge.
- Automatic pathfinding must never use hidden hazard positions to avoid hazards.

**Flagging [v1.1]:**
- The player can flag a cell they suspect holds a hazard: long-press on touch, right-click on desktop. Repeating the action removes the flag.
- Flagged cells show a visible flag marker.
- The pathfinder never routes through a flagged cell. If the only route to a destination crosses a flag, the preview says so and the player must step manually or remove the flag.
- The player can still step onto a flagged cell deliberately using step mode (adjacent tap). This prevents a wrong flag from making a level unsolvable.
- Flags are player knowledge only. Placing a flag never reveals whether the cell is actually dangerous.
- Flags are cleared when the level restarts.

**Interacting with objects:**
- Tapping a walkable floor object means walking onto it.
- Tapping an interactive object (introduced in Phase 6 of development, e.g. the lamp) walks the character next to it; tapping it again interacts.

The player is responsible for deciding whether a route is safe.

## 3.2 Grid System

Use an invisible grid to organise the environment.

**[v1.1]** Levels are rectangles, not squares, so they suit both portrait and landscape screens.

Initial proposed dimensions (columns × rows):

| Level category | Grid dimensions |
|---|---|
| Small | 7 × 10 |
| Medium | 10 × 14 |
| Large | 14 × 20 |

These dimensions are starting parameters for prototyping, not fixed requirements.

Logic runs in cell space; rendering is continuous. The character's logical position is the cell it currently occupies.

The grid should support:
- Character positioning.
- Object placement.
- Hazard placement.
- Collision detection.
- Proximity calculations.
- Pathfinding.
- Level validation.

Objects may occupy multiple cells where appropriate.

## 3.3 Camera

**[v1.1]** Use a top-down camera that follows the player.

- The game supports both portrait and landscape.
- The camera always shows approximately 7 cells across the screen's short side (about 50 px per cell on a typical phone, above the minimum comfortable tap size). Portrait shows more rows; landscape shows more columns. The excess is cropped.
- At level start, a brief overview shows the whole level, including the start and exit, before the camera settles on the character.
- The player can zoom out to an overview at any time (pinch on touch; button or scroll wheel on desktop). Hidden hazards remain hidden in the overview.
- The camera must preserve visibility of the character and its immediate surroundings, and the exit must always be findable.

---

# 4. LEVEL STRUCTURE

## 4.1 Standard Level Components

A level may contain:

| Component | Purpose |
|---|---|
| Starting position | Character's entry point |
| Exit | Primary destination |
| Hazards | Dangerous objects or concealed traps |
| Obstacles | Objects that restrict movement |
| Interactive objects | Objects that can be manipulated |
| Optional objectives | Additional completion requirements |
| Environmental clues | Information that helps identify danger |

Not every level needs every component.

## 4.2 Themed Environments

Levels should be organised around recognisable environmental themes.

Potential environments include:
- Living rooms.
- Kitchens.
- Gardens.
- Offices.
- Workshops.
- Playgrounds.
- Other everyday or imaginative locations.

Each environment should have its own object vocabulary.

The same object may be harmless in one level and dangerous in another.

For example, a television may be an ordinary obstacle in one living-room level and a booby-trapped hazard in another.

Objects must not automatically be classified as dangerous simply because they belong to a particular environment.

## 4.3 Hazard, Obstacle and Interactive Object Categories

**Hazards:** Objects or environmental elements that can damage the player or cause dangerous events.

**Obstacles:** Objects that restrict or alter movement.

**Interactive objects:** Objects that can be pushed, pulled, activated, destroyed or otherwise manipulated.

An object may belong to multiple categories.

For example, a standing lamp may obstruct a route and also participate in an environmental chain reaction.

## 4.4 Floor Objects and Furniture **[v1.1]**

Objects fall into two physical layers:

| Layer | Examples | Movement | How it can be dangerous |
|---|---|---|---|
| Floor objects | Cushions, rugs, toy bricks, dog toys, extension leads, floorboards | Walkable | Contact hazards (step on it) |
| Furniture | TV, sofa, lamp, shelves | Blocks movement | Proximity, conditional or chain-reaction hazards (later phases) |

Design rules:
- Walkable floor clutter should be common and **mostly harmless**, so a floor object is not automatically suspicious.
- Levels should often make the shortest route cross floor clutter, with a safer route that is longer or tighter. Choosing whether to step on something is a core decision.

---

# 5. PROCEDURAL LEVEL GENERATION

## 5.1 Generation Approach

**[v1.1] Role of the generator:** The game ships a **fixed set of levels that is identical for every player**. The procedural generator is primarily an **offline design tool**:

1. The generator produces large numbers of candidate levels from templates and rules.
2. The validator rejects unfair or unsolvable candidates.
3. Remaining candidates are scored on quality metrics (route choices, near-misses, difficulty).
4. The developer playtests the top candidates and selects the best.
5. Selected seeds are frozen into the game's ordered level list.

Teaching levels (where a mechanic is introduced) are handmade.

An "endless mode" that generates new levels at runtime is a possible later feature and is deferred.

Use rule-based procedural generation assembled from designed templates.

Do not implement unrestricted random placement.

The generator should combine:
- Environment themes.
- Predefined layout templates.
- Starting positions.
- Exit positions.
- Object placement rules.
- Hazard placement rules.
- Difficulty parameters.
- Environmental interaction rules.

The goal is variation without sacrificing level quality.

## 5.2 Generation Sequence

1. Select environment theme.
2. Select an appropriate layout template.
3. Establish starting and exit positions.
4. Place environmental obstacles.
5. Place ordinary objects.
6. Place visible hazards.
7. Place concealed hazards where applicable.
8. Place interactive objects and special environmental elements.
9. Configure hazard behaviour.
10. Validate the generated level.
11. Present the level to the player.

## 5.3 Level Validation

Every generated level must pass validation before becoming playable.

Validation should include:

- The starting position is accessible.
- The exit is reachable.
- Obstacles do not create unintended movement traps.
- Hazards are placed according to their behaviour rules.
- The level has at least one viable solution.
- Essential objectives are achievable.
- The player has a reasonable opportunity to detect avoidable hazards.
- The layout does not generate unavoidable damage unless explicitly intended by a designed challenge.

The validation system should evaluate actual player capabilities, not assume the player knows hidden hazard positions.

## 5.4 Seed Persistence

Every generated level must have a persistent generation seed.

When a player dies and restarts a level, the same layout and hazard placements must be restored.

The player should not receive a different puzzle simply because they failed.

The generator should also support reproducible testing using saved seeds.

---

# 6. HAZARD SYSTEM

## 6.1 General Principles

Hazards are the central source of danger.

They can be ordinary visible objects, concealed objects or environmental traps.

Different levels can feature different hazards and combinations of hazards.

Not all hazards need to be explosive, although explosions should remain a defining feature of the game.

## 6.2 Hazard Behaviour Categories

### A. Contact Hazards

Activate when the character steps onto them.

**[v1.1]** Contact hazards are floor objects (see §4.4), because the pathfinder routes around furniture.

Example: a booby-trapped cushion.

### B. Environmental Hazards

Activate through interactions involving other objects.

Example: an unstable lamp falling onto an explosive object.

### C. Proximity Hazards

Activate when the character enters a defined activation radius.

Example: a motion-sensitive explosive, or a booby-trapped television that goes off when the character walks beside it.

### D. Conditional Hazards

Activate when a particular condition is satisfied.

Example: an explosive object activated by a switch or environmental event.

These categories describe behaviour, not mutually exclusive object classes.

A hazard may exhibit multiple behaviours.

## 6.3 Visible Hazards

Visible hazards appear as ordinary environmental objects.

The player can see the object but does not necessarily know that it is dangerous.

When the character approaches an active visible hazard, the object begins glowing red.

The glow becomes more noticeable as the character approaches.

**[v1.1]** The glow is a supplementary clue. The primary visual equivalent of the beep is the danger meter (§7.2), which carries the same information as the audio.

## 6.3.1 MVP Hazard Set **[v1.1]**

| Hazard | Type | Starting damage (tunable) |
|---|---|---|
| Suspicious cushion | Visible, contact | Minor (1 heart) |
| Toy bricks | Visible, contact | Minor (1 heart) |
| Lumpy rug | Visible, contact | Major (2 hearts) |
| Floor mine | Hidden, contact | Major (2 hearts) |

Candidates for later phases: squeaky dog toy, frayed extension lead (contact); jack-in-the-box, booby-trapped TV (proximity); remote control that detonates the TV (conditional).

Damage values are starting suggestions; final damage calculation remains an open decision (§17).

## 6.4 Hidden Hazards

Some levels contain concealed hazards.

Examples include:
- Mines beneath floor surfaces.
- Concealed explosive objects.
- Hidden environmental traps.

Hidden hazards must be detectable through the game's warning system: floor numbers (§7.0) and the beep and danger meter (§7.1–7.2).

A player who spots a hidden hazard (through numbers, the beep or its visual indicator) can always walk around it by stepping or choosing a different route.

They should also have subtle visual indicators for players who play without sound.

Possible indicators include:
- Slight floor distortion.
- Subtle texture differences.
- A faint shimmer.
- A small environmental irregularity.

The indicators should be discoverable without being excessively obvious.

Detection and activation must be separate.

A player should receive a reasonable warning before entering an avoidable hazard's activation zone.

---

# 7. PROXIMITY DETECTION

## 7.0 Floor Numbers **[v1.1]**

The game uses two information layers: floor numbers for deduction and the beep for early warning.

- When the character enters a cell, that cell shows a number: the count of active hazards in the 8 surrounding cells (Minesweeper rules).
- The number remains on the floor as a chalk mark after the character leaves. The trail of numbers becomes a map the player can reason from.
- A cell the character has visited is "proven safe" for path preview and pathfinding purposes (§3.1).
- Numbers count hazards regardless of walls or obstacles.
- Players can flag suspected hazard cells (§3.1) to record their deductions.
- Numbers must be readable at the minimum cell size and in both light and busy floor textures.

## 7.1 Beep System

The beep is a passive detection system.

**[v1.1]** The beep is the longer-range early-warning layer:
- It reacts to the **nearest** active hazard.
- Proposed starting detection range: 3 cells.
- Distance is measured in grid cells including diagonals (Chebyshev distance: the larger of the column and row difference), ignoring walls.
- A rise in beep level (a new warning tier) auto-pauses route movement (§3.1).

It operates continuously and communicates proximity to active hazards.

Proposed behaviour:

| Proximity | Audio response | Visual response |
|---|---|---|
| Outside detection range | No beep | No hazard glow |
| Entering detection range | Slow beep | Faint red glow |
| Approaching hazard | Increasing beep frequency | Brighter red glow |
| Immediate proximity | Rapid, loud beeping | Strong red glow |

The beep should communicate proximity to the nearest active hazard.

The exact detection radii, frequency curve and volume levels should be configurable and tuned through testing.

The system must not provide an automatic directional arrow pointing towards the hazard.

## 7.2 Visual Detection

**[v1.1]** The beep is non-directional, so its visual equivalent must be too.

- A **danger meter** shows exactly the same information as the beep: tier and pulse rate for the nearest hazard. It is non-locational, for example a pulsing screen-edge vignette or an indicator on the character. The exact form is to be chosen during prototyping.
- Players must not be disadvantaged by playing with sound disabled, and must not be advantaged either.
- Visible hazards' red glow and hidden hazards' subtle environmental indicators are **supplementary** clues on top of the meter and the numbers.

## 7.3 Additional Feedback

Environmental clues may supplement proximity detection.

Examples:
- Flickering lights.
- Electrical crackling.
- Smoke.
- Suspicious wires.
- Character reactions.

These are supplementary clues and should not replace the core detection system.

## 7.4 Detection and Activation

Detection radius and activation radius must be configured separately.

A warning should generally occur before an avoidable hazard activates.

Different hazard types may have different detection and activation behaviours.

---

# 8. PLAYER HEALTH AND FAILURE

## 8.1 Health System

The character starts each level with three hearts.

Health is displayed prominently during gameplay.

Damage is caused by explosions and other dangerous events.

## 8.2 Damage Severity

Different hazards may inflict different amounts of damage.

Initial proposed values:

| Damage severity | Health lost |
|---|---:|
| Minor | 1 heart |
| Major | 2 hearts |
| Catastrophic | 3 hearts |

These values should be configurable per hazard.

**[v1.1]** Catastrophic hazards are reserved for **boss levels**. Boss levels carry greater risk and must offer matching rewards. Catastrophic hazards must always be clearly telegraphed.

Explosion damage may also depend on proximity to the explosion's centre.

The final damage calculation should be determined by the hazard configuration.

## 8.3 Temporary Invulnerability

After receiving damage, the character receives a brief period of invulnerability.

During this period:
- Additional damage from the same uninterrupted event should not be applied.
- The character should display a clear visual indicator, such as flashing.
- The duration should be configurable.

This prevents chain reactions from unfairly draining all health instantly.

## 8.4 Death

When all three hearts are lost, the character dies and the level attempt ends.

The player restarts the same level with:
- Full health.
- The same procedural generation seed.
- The same object placements.
- The same hazard placements.
- The same starting and exit positions.

The level should return to its original state.

**[v1.1]** The layout and hazard placements stay the same on every retry until the level is cleared.

**Scorch marks:** On a retry, each cell where the player triggered a hazard in a previous attempt shows a scorch mark. Retries are therefore quick, and the main challenge is the first attempt. Scorch marks reset once the level is cleared.

Health does not carry over between levels.

---

# 9. EXPLOSIONS AND ENVIRONMENTAL INTERACTIONS

## 9.1 Explosion System

Explosions are both a danger mechanic and a means of changing the environment.

Possible consequences include:

- Player damage.
- Object destruction.
- Obstacle removal.
- Route creation or obstruction.
- Chain reactions.
- Activation of other environmental elements.

Not every explosion should produce every consequence.

Each hazard should have configurable explosion behaviour.

## 9.2 Chain Reactions

Objects may interact with one another.

Example:

1. The character approaches an unstable lamp.
2. The lamp is knocked over.
3. It falls onto a booby-trapped object.
4. The object explodes.
5. The explosion destroys nearby obstacles.
6. A previously blocked route becomes accessible.

Chain reactions should be deterministic and governed by explicit interaction rules.

Avoid arbitrary interactions that players cannot reasonably anticipate.

## 9.3 Environmental Manipulation

Players should eventually be able to manipulate selected objects.

Potential interactions:
- Push.
- Pull.
- Knock over.
- Activate.
- Destroy.
- Trigger.

The lamp-on-a-pillar example is an important reference interaction.

Players should be able to deliberately cause certain environmental reactions when doing so offers a strategic advantage.

Environmental manipulation should create opportunities for clever solutions, not merely additional ways to die.

---

# 10. DISARMAMENT AND SPECIAL ACTIONS

## 10.1 Basic Gameplay

Avoidance is the primary action.

Disarming and environmental interaction are introduced progressively.

The player should not begin the game with every possible action available.

## 10.2 Disarming

Only designated hazards can be disarmed.

Disarming should eventually involve different interactions depending on the hazard.

Possible implementations include:
- Simple tap-to-disarm interactions.
- Context-specific actions.
- Small disarming puzzles.

The final interaction model and any hazard-specific mini-games remain to be designed.

There are no general disarming-charge restrictions in the current design.

## 10.3 Special Objectives

Some levels may require disarming a specified number of hazards before escaping.

Other levels may require environmental manipulation or completion of a special task.

These objectives should be clearly communicated before gameplay begins.

---

# 11. LEVEL PROGRESSION

## 11.1 World Structure

Organise the game into themed worlds.

Each world contains multiple levels based on a common environment or visual theme.

Potential worlds:
- The Living Room.
- The Kitchen.
- The Garden.
- The Workshop.
- Other environments to be designed.

Each world should introduce and develop its own environmental vocabulary.

## 11.2 Difficulty Progression

Introduce complexity progressively.

Proposed progression:

**Phase 1: Basic Navigation**
- Visible hazards.
- Basic proximity detection.
- Simple routes.
- Basic escape objectives.

**Phase 2: Environmental Obstacles**
- Furniture and other obstacles.
- More complicated room layouts.
- Multiple possible routes.

**Phase 3: Concealed Hazards**
- Hidden mines.
- Subtle visual indicators.
- More advanced proximity-based navigation.

**Phase 4: Environmental Reactions**
- Objects that can fall or move.
- Explosive interactions.
- Chain reactions.

**Phase 5: Special Hazards**
- Proximity-sensitive hazards.
- Conditional hazards.
- More complex behaviour combinations.

**Phase 6: Disarmament**
- Designated disarmable hazards.
- Disarming interactions.
- Levels with clearance objectives.

**Phase 7: Advanced Puzzles**
- Combined hazard types.
- Multiple environmental interactions.
- More complex layouts.
- Optional objectives and alternative solutions.

These phases describe the intended learning progression, not a mandatory release order for every individual feature.

**[v1.1] Pressure sources.** Because there is no timer, pressure comes from these sources, introduced gradually rather than all at once:

| Pressure source | Introduced in |
|---|---|
| Tight gap between detection and activation | Phase 1 onwards |
| Hazards masking each other under the "nearest hazard" beep rule | Phase 3 (concealed hazards) |
| Proximity hazards placed in corridors | Phase 5 (special hazards) |
| Star rating rewards | Once scoring exists |

## 11.3 Teaching New Mechanics

Use a combination of short introductions and practical level-based learning.

Each new mechanic should initially appear in a relatively simple situation.

Subsequent levels should combine it with previously introduced mechanics.

Avoid long text-heavy tutorials.

The player should learn primarily by playing.

---

# 12. MULTIPLE SOLUTIONS AND PLAYER EXPERIMENTATION

## 12.1 Design Principle

Levels should support multiple valid approaches wherever practical.

Players should be able to:
- Take alternative routes.
- Avoid hazards using different paths.
- Manipulate environmental objects.
- Trigger chain reactions strategically.
- Disarm hazards when the level supports it.

The game should reward creative problem-solving rather than forcing one prescribed solution.

## 12.2 Solvability

A generated level must have at least one valid solution.

The validation system should consider:
- Character movement capabilities.
- Obstacle placement.
- Hazard activation.
- Available interactions.
- Health and damage.
- Required objectives.
- Exit accessibility.

A theoretically possible solution is not necessarily a fair or enjoyable solution.

Generated levels must be tested for reasonable discoverability and player feedback.

---

# 13. SCORING AND COMPLETION

The exact scoring system remains open.

A proposed three-star performance system could consider:

- **[v1.1] Confirmed:** clearing a level without dying earns a star ("clean run").
- Successful escape.
- Remaining health.
- Completion of optional objectives.
- Environmental discoveries.
- Creative interactions.

There should be no mandatory time limit or move limit.

Players should be allowed to solve levels at their own pace.

Performance ratings should reward mastery without making experimentation unnecessarily punishing.

---

# 14. TECHNICAL AND IMPLEMENTATION REQUIREMENTS

## 14.0 Engine and Platform **[v1.1]**

- **Engine:** Godot 4 (current stable release), Compatibility renderer.
- **Language:** GDScript. C# cannot export to the web in Godot 4 and must not be used.
- **Target:** Web export, mobile-first, responsive, playable on desktop. Performance on ordinary Android phones takes priority over high-end desktop graphics.
- **Input:** One input layer handles touch and mouse identically. Keyboard shortcuts on desktop are optional.
- **Mobile web performance:** Use texture atlases and compressed textures; prefer `CPUParticles2D`; keep the web build small.
- **Testing:** Test on Safari/iOS early, which has WebGL 2.0 quirks.
- **PWA:** Installable-app support comes after the core game works (Godot's web export has a PWA option).
- **Saves:** Use `user://`, which is persisted in the browser on web builds.
- **Code style:** The developer is learning from the code. Every script must be commented to explain *why* as well as *what*, with a short overview comment at the top of each system.

## 14.1 Architecture

The implementation should use modular systems.

Recommended logical modules:

1. Game State Manager.
2. Level Manager.
3. Procedural Generation System.
4. Grid and Navigation System.
5. Character Controller.
6. Pathfinding System.
7. Object and Obstacle System.
8. Hazard Behaviour System.
9. Proximity Detection System.
10. Health and Damage System.
11. Explosion and Chain Reaction System.
12. Environmental Interaction System.
13. Level Validation System.
14. Progression and Save System.
15. Audio and Visual Feedback System.

These are logical responsibilities, not instructions to create fifteen separate files.

The architecture should avoid tightly coupling hazard behaviour, character movement and visual presentation.

## 14.2 Data-Driven Design

Hazards and environmental objects should be configurable through data rather than hardcoded individually.

A hazard definition should support fields such as:

- Unique identifier.
- Display name.
- Visual asset.
- Hazard category.
- Detection radius.
- Activation radius.
- Damage amount.
- Disarmable status.
- Explosion behaviour.
- Interaction rules.
- Environmental consequences.

Values should be configurable without rewriting the core hazard system.

## 14.3 Procedural Generation

The generator should support:

- Reproducible seeds.
- Environment-specific templates.
- Configurable difficulty.
- Rule-based object placement.
- Hazard placement.
- Validation.
- Debug generation.
- Saved level reproduction.

## 14.4 Performance

The game should run smoothly on its intended target hardware.

Avoid unnecessary physics calculations for objects that do not require them.

Use deterministic grid-based logic where possible, particularly for:
- Pathfinding.
- Hazard proximity.
- Collision checks.
- Level validation.

Visual effects can use separate animation and particle systems.

## 14.5 Accessibility

Provide:
- Visual hazard indicators independent of audio.
- Adjustable sound levels.
- Clearly distinguishable hazard states.
- Readable health indicators.
- Interruptible movement.
- Consistent control behaviour.

Vibration feedback on supported devices may be added as an optional feature.

---

# 15. MVP DEVELOPMENT SCOPE

The first playable version should establish whether the central gameplay loop is enjoyable.

Do not attempt to build every proposed feature immediately.

## MVP Features

**Character and environment**
- Top-down camera that follows the player, with level overview (§3.3).
- Grid-based environment with rectangular levels.
- Hybrid movement: adjacent stepping and route mode with path preview (§3.1).
- Auto-pause on rising danger.
- Flagging suspected hazard cells (§3.1).
- Basic obstacle navigation.
- Movement interruption.

**Hazards**
- The MVP hazard set (§6.3.1): cushion, toy bricks, lumpy rug (visible); floor mine (hidden).
- Floor numbers (§7.0).
- Proximity detection.
- Danger meter (§7.2).
- Red visual glow.
- Beep feedback.

**Health**
- Three-heart health system.
- Hazard-specific damage.
- Temporary invulnerability.
- Death and restart.

**Levels**
- One environment theme (The Living Room).
- **[v1.1]** The core loop is first proven on handmade levels. The generator (Milestone 4) then produces candidates in the same level format.
- Several designed layout templates.
- Rule-based procedural generation used as a design tool (§5.1).
- Persistent generation seeds, frozen into a fixed level list.
- Level validation.
- Starting position and exit.
- Scorch marks on retry (§8.4).

**Gameplay**
- Escape objective.
- Unlimited movement.
- No mandatory timer.
- No movement or action-point budget.
- Basic level completion.

**Presentation**
- Basic cartoon-style visual direction.
- Character movement animations.
- Explosion effects.
- Basic sound effects.
- Simple level-completion and failure screens.

## Features to Defer

Do not prioritise these until the MVP is playable:

- Complex disarming mini-games.
- Extensive environmental chain reactions.
- Large collections of hazard types.
- Multiple world themes.
- Complex progression systems.
- Advanced scoring.
- Cosmetic unlocks.
- Multiplayer.
- Extensive procedural variation.

---

# 16. DEVELOPMENT MILESTONES

**[v1.1]** Two phases and two playtest gates are added. The full order is:

Phase 0 → Milestone 1 → Greybox fun test → **Gate: is cautious play fun?** → Milestone 2 → Milestone 3 → **Gate: MVP loop playtest** → Milestone 4 → Milestone 5 → Milestone 6.

Each phase ends with tests, a web build tested on a real phone, a devlog entry and a short report.

### Phase 0: Foundations
- Godot 4 project (GDScript, Compatibility renderer).
- Git repository, folder structure, `CLAUDE.md`, `DEVLOG.md`.
- Web export running on a real Android phone in the first week.
- Static hosting for test builds.

**Success criterion:** An empty scene loads in a phone browser from a link.

### Milestone 1: Movement Prototype
Build a small grid-based environment with:
- Character.
- Hybrid movement: adjacent stepping, route mode with path preview and confirm (§3.1).
- Unified touch and mouse input.
- Obstacles.
- Pathfinding (`AStarGrid2D`).
- Following camera, both orientations, overview zoom (§3.3).

**Success criterion:** Movement feels responsive and predictable on phone and desktop.

### Greybox Fun Test
- 3–5 handmade rooms with placeholder art.
- Floor numbers, beep and danger meter only. Damage can be a simple "hit" counter.
- Tune detection radius, number readability and the auto-pause rule.
- **[v1.2] Greybox decisions:**
  - A triggered hazard **stays active**: stepping on it again is another hit, and floor numbers keep counting it. Whether this carries into Milestone 3 (damage and explosions) is still to be decided.
  - Both danger meter candidates (screen-edge vignette and a ring around the character) are built and switchable, so the developer can choose the form (§17 item 16) after playing.

**Gate:** Is cautious play interesting, or does creeping forward solve everything? Do not proceed to Milestone 2 until this is answered and any changes are recorded.

### Milestone 2: Hazard Detection
Introduce:
- Visible hazards.
- Hidden hazards.
- Proximity calculations.
- Beep system.
- Red glow.
- Visual indicators for concealed hazards.

**Success criterion:** Players can use the feedback to identify and avoid danger.

### Milestone 3: Health and Explosions
Introduce:
- Three hearts.
- Different damage values.
- Temporary immunity.
- Explosion effects.
- Death and restart.

**Success criterion:** Hazards feel dangerous, but mistakes remain understandable and fair.

**Gate: MVP loop playtest.** The full core loop on handmade levels is playtested before the generator is built.

### Milestone 4: Procedural Generation
Introduce:
- Environment templates.
- Rule-based placement.
- Seed persistence.
- Solvability validation.

Also include:
- Headless batch runs over thousands of seeds.
- A validator bot that plays using only information the player has.
- Candidate scoring.
- A debug overlay showing seed and hidden hazards.

**Success criterion:** Generated levels are reproducible, playable and varied, and good candidates can be selected and frozen into the level list.

### Milestone 5: Environmental Interactions
Introduce:
- Movable objects.
- Object reactions.
- Basic chain reactions.
- Environmental route changes.

**Success criterion:** Players can use the environment creatively.

### Milestone 6: First Complete Game Slice
Combine the systems into a small playable sequence.

Include:
- Several levels.
- A coherent introduction.
- Increasing difficulty.
- Level completion.
- Level restart.
- Basic progression.

**Success criterion:** A new player can understand the game, enjoy the core loop and complete a sequence of increasingly challenging puzzles.

---

# 17. UNRESOLVED DESIGN DECISIONS

The following are deliberately left open. They must not be silently invented during implementation.

**[v1.1] Resolved:**
- ~~Final target platform and development framework~~ → Godot 4, GDScript, web export, mobile-first (§14.0).
- ~~Camera behaviour on larger levels~~ → following camera with overview (§3.3).
- ~~Flagging suspected hazards~~ → confirmed; the pathfinder avoids flagged cells (§3.1).

**Still open:**

1. *(resolved — see above)*
2. Final visual art style and character design. Art will probably be AI-generated; placeholders until then. A single style reference must be fixed before generating assets.
3. Exact beep frequency, volume and detection curves.
4. Whether different hazards have unique audio signatures.
5. Exact explosion damage calculations.
6. Duration of temporary invulnerability.
7. Specific disarming interactions.
8. Full environmental interaction catalogue.
9. Number of levels per world.
10. Final scoring and star-rating formula.
11. Progression rewards and unlockables.
12. Save system and progression structure.
13. *(resolved — see above)*
14. Commercial model and monetisation.
15. *(resolved — flagging confirmed, see §3.1)*
16. **[v1.1]** Exact form of the danger meter (screen-edge vignette, character indicator or other).
17. **[v1.1]** Boss level structure and the rewards that match their risk.
18. **[v1.1]** Whether explosions become useful to the player earlier than Milestone 5. Currently: kept at Milestone 5.

These decisions can be addressed as development proceeds.

---

# 18. INSTRUCTIONS TO CLAUDE CODE

You are assisting with the development of *Everything Explodes!*.

Treat this document as the current design authority. **[v1.1]** These instructions are also kept in the repository's `CLAUDE.md`. Record every significant change in `DEVLOG.md`.

Follow these instructions:

1. Do not invent major gameplay mechanics or silently change established design decisions.
2. Distinguish confirmed requirements from implementation suggestions.
3. When a design decision is missing, identify it and ask for clarification when necessary.
4. Do not implement deferred features prematurely.
5. Prioritise a working, testable MVP over a large collection of incomplete systems.
6. Keep the code modular and maintainable.
7. Use configurable data for hazards, objects, generation rules and difficulty.
8. Implement procedural generation with reproducible seeds and validation.
9. Never assume a generated level is solvable merely because it was successfully generated.
10. Test gameplay behaviour, particularly movement, detection, damage, chain reactions and level restarting.
11. Preserve existing project architecture and conventions if working in an established codebase.
12. Explain significant technical decisions and their trade-offs.
13. Do not sacrifice gameplay clarity for implementation convenience.

### Recommended working method

Develop incrementally.

For each milestone:

- Explain the intended implementation.
- Identify relevant systems and dependencies.
- Implement the feature.
- Test it.
- Report what works and what remains incomplete.
- Identify any design decisions that need the user's input.

Do not move to a substantially more complex milestone while the previous milestone has unresolved core functionality.

**The ultimate objective is to build a polished, entertaining environmental puzzle game in which players explore, detect danger, navigate creatively and enjoy the chaos of everything exploding.**