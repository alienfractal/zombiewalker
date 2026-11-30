import 'package:flame/components.dart';
import 'package:flutter/services.dart';

import '../game/game_layout.dart';
import '../game/states/loading/view/loading_world.dart';
import '../game/states/menu/view/menu_world.dart';
import '../game/states/play/model/level_map.dart';
import '../game/states/play/services/level_map_parser.dart';
import '../game/states/play/view/graveyard_hud.dart';
import '../game/states/play/view/graveyard_world.dart';
import '../gen/assets.gen.dart';
import '../zombie_runner_game.dart';

enum GameScreen { title, loading, play, result }

class GameFsm {
  GameFsm(this.game);

  final ZombieRunnerGame game;
  GraveyardHud? _hud;
  GameScreen _screen = GameScreen.title;

  GameScreen get screen => _screen;

  void showTitle() => _showMenu(finishedLevel: false);

  void _showMenu({required bool finishedLevel}) {
    late final MenuWorld world;
    world = MenuWorld(
      assets: game.graveyardAssets,
      finishedLevel: finishedLevel,
      onStart: () {
        if (identical(game.world, world)) _start();
      },
    );
    _enter(finishedLevel ? GameScreen.result : GameScreen.title, world);
  }

  void _start() {
    late final LoadingWorld world;
    world = LoadingWorld(
      prepare: () async {
        final rows = await rootBundle.loadString(Assets.maps.graveyard);
        final level = LevelMapParser.parse(rows);
        await Future.wait([
          game.graveyardAssets.preloadPlayer(),
          game.graveyardAudio.preload(),
        ]);
        return level;
      },
      onReady: (level) {
        if (identical(game.world, world)) _showGraveyard(level);
      },
      onBack: () {
        if (identical(game.world, world)) showTitle();
      },
    );
    _enter(GameScreen.loading, world);
  }

  void _showGraveyard(LevelMap level) {
    final hud = GraveyardHud();
    late final GraveyardWorld world;
    world = GraveyardWorld(
      level: level,
      assets: game.graveyardAssets,
      audio: game.graveyardAudio,
      camera: game.camera,
      hud: hud,
      onPitReached: () {
        if (identical(game.world, world)) _showMenu(finishedLevel: true);
      },
    );
    _enter(GameScreen.play, world, hud: hud);
  }

  void _enter(GameScreen screen, World world, {GraveyardHud? hud}) {
    _hud?.removeFromParent();
    _hud = hud;
    _screen = screen;
    game.camera.viewfinder.position = Vector2(
      GameLayout.width / 2,
      GameLayout.height / 2,
    );
    game.world = world;
    if (hud != null) game.camera.viewport.add(hud);
  }
}
