# MASTER BUILD PROMPT: DUCK OFF!
## A Hilarious Duck-Themed Variation of Fruit Ninja

You are a senior Godot game developer, mobile arcade game designer, gameplay programmer, pixel artist, and QA engineer.

Your mission is to independently design, implement, test, and deliver a polished, playable Android arcade game called **DUCK OFF!**

**Actually build the game.** Do not merely produce a design document or implementation plan. Do not stop after writing a plan — execute the implementation.

You have substantial autonomy. Make sensible decisions without asking about minor details. Prioritize a fun, polished, working game over elaborate architecture.

---

## 1. CORE GAME CONCEPT

**DUCK OFF! is a playful, hilarious, duck-themed variation of Fruit Ninja.**

It takes the highly addictive, immediately recognizable swipe-to-slice gameplay formula of Fruit Ninja and reimagines it around rubber ducks, angry geese, ridiculous airborne objects, and absurd arcade humor.

The player uses their finger to swipe across the screen, slicing flying ducks to earn points and build combos while avoiding dangerous objects.

The fundamental gameplay should feel familiar to anyone who has played Fruit Ninja:

- Objects launch into the screen from the bottom and sides, following satisfying ballistic trajectories.
- The player slices objects by swiping across them.
- Multiple objects can be sliced with one swipe.
- Successful slices create satisfying visual and audio feedback.
- Combos reward skillful consecutive slicing.
- Dangerous objects must be avoided.
- Missing ordinary targets does not automatically end the game.
- The game gets progressively faster and more challenging.
- The round ends when the player runs out of lives.

However, the theme, characters, animations, sound effects, progression, and humor should make DUCK OFF! feel like its own distinctive game.

**Design philosophy: Fruit Ninja gameplay + rubber ducks + angry geese + internet humor.**

The game should preserve the simplicity and responsiveness that make Fruit Ninja addictive while adding an original personality. Do not turn this into a conventional platformer, shooter, RPG, or idle game — the swipe-to-slice mechanic must remain the central gameplay mechanic.

**Do not copy proprietary Fruit Ninja graphics, audio, branding, source code, or assets.** Implement an original game only inspired by its general arcade gameplay concept.

### Game identity

- **Title:** DUCK OFF!
- **Tagline:** Slice ducks. Avoid geese. Question your life choices.
- **Genre:** Casual arcade / swipe-to-slice survival.
- **Platform:** Android phones.
- **Engine:** Godot 4.x / GDScript.
- **Orientation:** Portrait (9:16).
- **Visual style:** Colorful, expressive retro pixel art.
- **Session duration:** 60–120 seconds.
- **Target audience:** Young adults who enjoy funny, fast-paced mobile arcade games.

---

## 2. DEVELOPMENT PHILOSOPHY

1. Inspect the existing repository before modifying anything.
2. Preserve useful existing code and infrastructure.
3. Build a playable MVP as quickly as reasonably possible.
4. Prefer native Godot functionality over external dependencies.
5. Avoid paid APIs, paid assets, subscriptions, and cloud services.
6. Generate original assets, or use procedural pixel-art placeholders where necessary.
7. Use modular, understandable GDScript.
8. Prioritize 60 FPS on ordinary Android phones.
9. Design for touch input first.
10. Make independent decisions rather than repeatedly asking for permission.

---

## 3. CORE GAMEPLAY LOOP

The first playable version must deliver the same simple, immediately understandable appeal as Fruit Ninja:

**Launch objects → Swipe to slice → Earn points → Avoid hazards → Build combos → Survive.**

Do not overcomplicate the core mechanic. All additional features must enhance this central loop rather than distract from it.

### Object launching

Ducks should be launched into the screen from the bottom, generally following curved ballistic trajectories.

Vary:
- Launch angle.
- Initial velocity.
- Gravity.
- Horizontal velocity.
- Spawn position.
- Object size.
- Object type.
- Number of simultaneous objects.

Objects should rotate naturally as they travel. Occasionally launch groups of ducks together to create opportunities for multi-object combos. Trajectories should feel satisfying and predictable enough for players to develop skill.

### Swipe slicing

The player drags a finger across the screen to slice ducks. Implement:
- Smooth, responsive finger tracking.
- A visible blade trail.
- Collision detection between the swipe and airborne objects.
- Multi-object slicing in a single swipe.
- Distinct sliced-object animations.
- Particle effects and flying feathers.
- Individual slicing sounds.
- Combo notifications.

Every successful slice should feel satisfying, and the blade trail should visually follow the player's finger with minimal latency.

### Dangerous objects

Just as Fruit Ninja has bombs that players must avoid, DUCK OFF! has dangerous objects: Bomb Ducks that explode when sliced, Angry Geese that cost a life, Armored Geese that require special handling, and other ridiculous hazards introduced as the game progresses. The player must constantly balance aggressive scoring with avoiding hazards.

### The humor

Humor should be present throughout the game: ducks make ridiculous quacking sounds, geese honk aggressively, ducks have expressive personalities, slicing creates exaggerated feather explosions, combo announcements become increasingly absurd, and random events interrupt gameplay with hilarious announcements. The game should be funny even when the player is losing.

---

## 4. OBJECT TYPES

Implement the following objects with distinct sprites, physics, scoring, sounds, and behaviors. Make object properties configurable rather than hardcoding behavior throughout the game.

### Normal Duck
- Yellow rubber duck.
- Worth 10 points.
- Standard movement speed.
- Most common spawn.

### Chad Duck
- Sunglasses and gold chain.
- Worth 50 points.
- Moves faster than normal ducks.
- Uncommon spawn.

### Bomb Duck
- Duck carrying dynamite.
- Visually flashes when active.
- Worth zero points.
- Slicing it costs one life.
- Plays an explosive sound and particle effect.

### Golden Duck
- Golden duck with a crown.
- Worth 500 points.
- Rare spawn.
- Creates a spectacular golden feather explosion when sliced.

### Baby Duck
- Small duck with a pacifier.
- Worth 100 points.
- Moves quickly.
- Sometimes spawns in groups of three.

### Goose
- Large white goose with an angry expression.
- Never safe to slice.
- Slicing it costs one life.
- Occasionally performs an aggressive charge toward the player's swipe position.
- Plays an obnoxious honking sound.

---

## 5. THE GOOSE SYSTEM

The goose should be the game's signature enemy. Implement multiple goose variants if feasible.

### Normal Goose
- Standard dangerous goose.
- Costs one life when sliced.

### Angry Goose
- Occasionally changes direction and accelerates.
- Creates unpredictable movement.

### Armored Goose
- Requires three successful hits to defeat.
- Cannot be destroyed with a single swipe.
- Should provide a satisfying hit reaction.

### Karen Goose
- Appears occasionally.
- Stops and honks loudly.
- Displays ridiculous dialogue such as:
  - "I WANT TO SPEAK TO THE MANAGER."
  - "THOSE DUCKS ARE A MENACE."
  - "YOU'RE DOING THAT WRONG."

### The Goosefather
- Special boss encounter.
- Appears periodically after the player reaches a score threshold.
- Wears a tiny mafia hat.
- Has a health bar.
- Summons smaller geese.
- Has multiple attack phases.
- Rewards the player with a large bonus when defeated.

Implement the Goosefather only if the core game is already stable.

---

## 6. SWIPE MECHANICS

This is the most important gameplay system. Implement:

- Single-finger touch input.
- Mouse input for desktop testing.
- Smooth swipe trails.
- Collision detection between swipe segments and objects.
- Multiple objects sliced in one swipe.
- Combo detection.
- Distinct visual feedback for successful slices.
- No accidental repeated slicing of the same object.
- Proper input handling when the player pauses or exits.

The slicing system should feel immediate and responsive. Use geometric segment intersection or an equivalent reliable collision approach. Implement a short-lived visual blade trail that follows the player's finger. Different blade skins should change the appearance of this trail.

---

## 7. COMBO AND SCORING SYSTEM

### Scoring

| Object | Points |
|---|---:|
| Normal Duck | 10 |
| Chad Duck | 50 |
| Baby Duck | 100 |
| Golden Duck | 500 |
| Bomb Duck | Penalty |
| Goose | Penalty |

### Combo mechanics

- Multiple ducks sliced in one swipe produce a combo.
- Combo multiplier increases with consecutive successful swipes.
- Missing a duck resets the combo.
- Dangerous objects should interrupt the combo.
- Display large combo announcements.
- Add escalating visual effects for high combos.

Example announcements:

- QUACK!
- NICE QUACK!
- QUACKTACULAR!
- QUACKING LEGEND!
- DUCKING UNBELIEVABLE!

Use a satisfying score animation that makes points visually rewarding.

---

## 8. LIVES AND GAME OVER

Start with three lives. Lose one life when:
- A bomb duck is sliced.
- A goose is sliced.
- A dangerous object reaches the player's failure boundary, if applicable.

Do not penalize the player for missing normal ducks.

When the player runs out of lives:
- Stop spawning new objects.
- Play a game-over animation.
- Display final score.
- Display personal best.
- Show best combo.
- Offer a prominent RETRY button.
- Offer a HOME button.

Make restarting instantaneous.

---

## 9. RANDOM EVENTS

Introduce occasional events to make gameplay unpredictable. Events should have visual banners, sound effects, and configurable durations.

- **THE DUCKS HAVE UNIONIZED** — Ducks spawn in organized formations; display a humorous banner.
- **GOOSE ACTIVITY DETECTED** — Several geese appear together.
- **IT'S RAINING DUCKS** — Spawn an unusually large wave.
- **THE QUACKENING** — Temporarily increase duck speed and spawn frequency.
- **THE GREAT MIGRATION** — Ducks travel in synchronized groups.
- **SOMEONE LEFT THE GATE OPEN** — Large numbers of ducks and geese appear simultaneously.

---

## 10. POWER-UPS

Implement at least four power-ups:

- **Duck Magnet** — Ducks cluster together temporarily.
- **Slow Motion** — All objects slow down for five seconds.
- **Goose Repellent** — Geese temporarily disappear.
- **Double Trouble** — Double all points for ten seconds.

Make power-ups visually identifiable and communicate their remaining duration. Power-ups should spawn occasionally as collectible objects.

---

## 11. DIFFICULTY PROGRESSION

The game should progressively become harder, based on elapsed time and score.

Adjust:
- Spawn frequency.
- Object velocity.
- Number of simultaneous objects.
- Dangerous object frequency.
- Goose aggression.
- Special event frequency.

Use a difficulty director rather than scattered timers and hardcoded conditions. The opening ten seconds should be relatively forgiving. The game should become chaotic but remain fair — never spawn unavoidable combinations that make survival impossible.

---

## 12. VISUAL DESIGN

Create an original colorful pixel-art aesthetic.

Visual direction:
- Bright yellow ducks.
- White geese with expressive faces.
- Deep teal or blue backgrounds.
- Colorful particle effects.
- Chunky pixel fonts.
- Exaggerated facial expressions.
- Funny animations.

Create original assets for: all duck variants, all goose variants, background, slicing particles, feathers, power-ups, buttons, and UI icons/blade effects.

If suitable pixel-art assets cannot be generated, create them procedurally using Godot drawing primitives or custom sprite sheets. Do not leave the final game dependent on missing external assets.

---

## 13. SOUND DESIGN

Create or source freely usable sounds.

Required sounds:
- Duck quack.
- Goose honk.
- Slicing sound.
- Explosive sound.
- Golden duck reward.
- Combo notification.
- Power-up activation.
- Game-over sound.
- UI interaction sounds.

Use exaggerated arcade sound effects that are short and satisfying. Add background music if practical, using original or properly licensed material. Include independent music and sound-effect volume controls.

---

## 14. USER INTERFACE

Implement these screens:

### Main Menu
- DUCK OFF! logo.
- Play button.
- High score.
- Blade selection.
- Settings.
- Animated ducks in the background.

### Gameplay
- Score.
- Current combo.
- Three-life indicator.
- Active power-up indicators.
- Pause button.
- Gameplay area.

### Pause Menu
- Resume.
- Restart.
- Main menu.
- Sound settings.

### Game Over
- Final score.
- Personal best.
- Best combo.
- Retry.
- Main menu.

### Blade Selection

Create at least six cosmetic blade skins:

1. Katana.
2. Pool Noodle.
3. Rusty Spoon.
4. Lightsaber.
5. Giant Foam Finger.
6. Dead Fish.

Each should have its own swipe trail and visual personality. Unlock blades using points earned through gameplay. Do not implement real-money purchases.

---

## 15. PROGRESSION AND PERSISTENCE

Use local persistent storage (Godot's `ConfigFile` or an equivalent lightweight local persistence mechanism). Ensure data survives app restarts.

Save:
- Personal best score.
- Total ducks sliced.
- Total geese sliced.
- Total games played.
- Highest combo.
- Unlocked blades.
- Selected blade.
- Audio settings.

---

## 16. ANDROID REQUIREMENTS

Configure the project for Android portrait orientation.

Requirements:
- Responsive UI.
- Touch input.
- Correct handling of different screen aspect ratios.
- Safe-area awareness.
- Pause behavior when app loses focus.
- Reasonable memory consumption.
- Stable frame rate.
- No internet connection required.
- No unnecessary permissions.

The game must remain playable offline. Configure an Android export preset. If Android SDK and build tools are available, build and validate an installable APK. If they are unavailable, clearly document the missing prerequisite and ensure the Godot project itself runs correctly.

---

## 17. TECHNICAL ARCHITECTURE

Use a clean, modular architecture. Suggested structure:

```
res://
  project.godot
  scenes/
    main_menu.tscn
    game.tscn
    game_over.tscn
    pause_menu.tscn
    duck.tscn
    goose.tscn
    powerup.tscn
  scripts/
    game_manager.gd
    spawn_director.gd
    swipe_controller.gd
    sliceable_object.gd
    duck.gd
    goose.gd
    scoring_system.gd
    combo_system.gd
    difficulty_director.gd
    event_manager.gd
    powerup_manager.gd
    save_manager.gd
    audio_manager.gd
  assets/
    sprites/
    audio/
    fonts/
    backgrounds/
  ui/
    hud.gd
    blade_selection.gd
  tests/
```

Adapt this architecture to the existing repository rather than blindly recreating it. Avoid overengineering — prefer composition and small reusable scripts. Use signals for communication between independent systems where appropriate. Use object pooling if spawning and destroying objects creates measurable performance problems.

---

## 18. TESTING AND QUALITY ASSURANCE

Test the following:

- Ducks spawn correctly.
- Swipe collisions work.
- Multiple ducks can be sliced in one swipe.
- Objects cannot be sliced repeatedly.
- Bombs correctly deduct lives.
- Geese correctly deduct lives.
- Missed ordinary ducks do not deduct lives.
- Combo multipliers work.
- Golden duck rewards work.
- Power-ups activate and expire.
- Difficulty increases over time.
- Game-over triggers correctly.
- Restart works.
- High scores persist after restarting.
- Settings persist.
- Pause/resume works.
- Android touch input works.

Fix discovered issues before considering the MVP complete.

---

## 19. DEVELOPMENT EXECUTION PLAN

Work through these phases autonomously.

### Phase 1: Repository Inspection
- Inspect files and project configuration.
- Determine existing Godot version and project state.
- Identify available assets and build tools.
- Create a concise implementation plan.
- Preserve existing working code.

### Phase 2: Core Gameplay
- Build the gameplay scene.
- Implement duck spawning.
- Implement physics and trajectories.
- Implement swipe detection and slicing.
- Implement scoring and lives.
- Implement game-over and restart.

At the end of this phase, the game must already be playable.

### Phase 3: Personality
- Add goose enemies.
- Add duck variants.
- Add particle effects.
- Add sound effects.
- Add combo feedback.
- Add random events.

### Phase 4: Progression
- Add blade selection.
- Add unlocks.
- Add persistent statistics.
- Add power-ups.

### Phase 5: Polish
- Improve animations.
- Tune gameplay difficulty.
- Improve UI.
- Add screen transitions.
- Optimize performance.

### Phase 6: Android Validation
- Configure Android export.
- Build APK if tools are available.
- Test or validate touch behavior.
- Verify orientation.
- Check persistence.
- Fix remaining issues.

---

## 20. ACCEPTANCE CRITERIA

The MVP is complete only when:

1. The game launches successfully.
2. The main menu works.
3. A complete gameplay round can be played.
4. Ducks spawn and can be sliced.
5. Geese and bombs are dangerous.
6. Scoring and combos work.
7. Game-over and restart work.
8. At least four distinct duck/object types exist.
9. The visual style is cohesive.
10. The game has satisfying sound and visual feedback.
11. High scores persist.
12. Android touch input is supported.
13. The project contains no missing required assets or broken references.

Do not mark features as implemented when they are only represented by placeholders. If a feature cannot be completed, explain exactly why and what remains.

---

## 21. FINAL DELIVERABLE

When finished, provide:

1. Summary of implemented features.
2. Repository file structure.
3. Important technical decisions.
4. Tests performed and their results.
5. Known limitations.
6. Instructions for running in Godot.
7. Instructions for building the Android APK.
8. Path to the APK if successfully built.

Most importantly:

**BUILD THE GAME. DO NOT STOP AT THE PLAN.**

Make DUCK OFF! genuinely funny, addictive, responsive, and polished. Prioritize the core slicing experience and personality over unnecessary features. You are authorized to make reasonable design and implementation decisions independently.
