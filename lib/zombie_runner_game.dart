import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';

import 'game/game_layout.dart';
import 'game/states/play/services/graveyard_assets.dart';
import 'game/states/play/services/graveyard_audio.dart';
import 'gamefsm/game_fsm.dart';

class ZombieRunnerGame extends FlameGame<World>
    with HasKeyboardHandlerComponents {
  ZombieRunnerGame()
    : super(
        camera: CameraComponent.withFixedResolution(
          width: GameLayout.width,
          height: GameLayout.height,
        ),
      );

  final graveyardAssets = GraveyardAssets();
  final graveyardAudio = GraveyardAudio();
  late final fsm = GameFsm(this);

  @override
  Color backgroundColor() => const Color(0xff0b0d12);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    await graveyardAssets.preloadScenery();
    fsm.showTitle();
  }

  @override
  void onDispose() {
    graveyardAssets.dispose();
    graveyardAudio.dispose();
    super.onDispose();
  }
}
