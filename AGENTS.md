# Working in Zombie Runner

Read `docs/ARCHITECTURE.md` and the relevant state code before changing game flow, levels, assets, or camera behavior. Follow the `flame-game-structure` skill. RobotFluttbag is the screen and cache reference. CoolorBurn is the character-map reference.

Flutter hosts `GameWidget`. The screen FSM owns Flame worlds and their viewport UI. State views create fresh components from shared, preloaded sprite and animation data. Keep movement and collision in Flame behaviours, gameplay rules and map parsing in pure Dart, and animation selection in handlers. Use FlutterGen paths for bundled assets and regenerate the references when the asset list changes.

Run Dart formatting, Flutter analysis, the relevant tests, and the web build. Inspect the rendered web game when changing art, camera, or UI.
