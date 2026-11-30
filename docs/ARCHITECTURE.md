# Zombie Runner architecture

## First playable level

The title leads to loading and the graveyard. The skeleton gets up at his grave, where a small vision of Boris establishes who he is looking for. The surface drop leads ten cells down to a lower passage. The second shaft completes the level. Play Again starts a fresh run.

| Decision | First level |
| --- | --- |
| Logical camera and playfield | 480 × 270 logical pixels with the world filling the view |
| HUD | Bottom-center instructions in the opening and the approach to the pit. Title and result controls are centered on their Flame worlds. |
| Window scaling | Fixed aspect ratio with fractional scaling and letterboxing, including windows below logical size. Nearest-neighbor sampling for sprites. |
| Simulation space | Logical world pixels and a top-left grid origin, positive y downward. A cell is 32 × 32 world pixels. Atlas source cells are 64 × 64. |
| Shared assets | One owner per `ZombieRunnerGame`. Loading awaits preload, retries keep decoded data, and each view creates independent components and animation tickers. |
| Screens | Title → Loading → Play → Result. The FSM owns world selection and removal, and installs and removes viewport HUD components. |
| Flutter UI | Flutter mounts `GameWidget`. The game UI is implemented with Flame components. |

## Level data and ownership

`assets/maps/graveyard.txt` is a rectangular character map with a `terrain` layer and a same-sized `objects` layer. The level parser validates rows and resolves each glyph through the legend into typed placements. A future generator can feed the same two layers to the parser. Terrain defines collision. A tree or grave glyph anchors a decoration that can extend above or across map cells. The first gap has a landing floor. Exit markers deeper in the second shaft define the completion area.

The play world mounts terrain and actor views, tracks arrival at the pit, and reports that outcome to the screen FSM. Flame's movement behaviour handles actor state, gravity, and terrain contacts. The player animation handler chooses cached clips from the actor state. Input sends walk direction and jump presses to the movement behaviour. The skeleton jumps from solid ground, can steer in the air, and stops rising when he hits terrain overhead. The camera follows the skeleton on both axes within the map, keeping extra room below during the descent. The title, loading, play, and result worlds own their respective components.

Player movement emits one audio cue when a descent begins and another on touchdown. A fast impact produces a short rebound. The game owns the preloaded fall yell and body impact from the Unity prototype, and the skeleton view stops the fall yell when the play world is removed.
