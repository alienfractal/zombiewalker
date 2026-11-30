import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../behaviours/player_movement.dart';
import '../handlers/player_animation.dart';
import '../handlers/player_keyboard.dart';
import '../model/level_map.dart';
import '../model/player_state.dart';
import '../services/graveyard_assets.dart';
import '../services/graveyard_audio.dart';

class SkeletonView extends PositionComponent {
  SkeletonView({
    required Vector2 position,
    required this.level,
    required this.assets,
    required this.audio,
  }) : super(position: position, priority: 20);

  final LevelMap level;
  final GraveyardAssets assets;
  final GraveyardAudio audio;
  final state = PlayerState();
  late final PlayerMovement movement;

  @override
  Future<void> onLoad() async {
    final hitbox = RectangleHitbox(
      size: Vector2(22, 62),
      anchor: Anchor.bottomCenter,
    );
    final sprite = SpriteAnimationComponent(
      anchor: Anchor.bottomCenter,
      paint: Paint()..filterQuality = FilterQuality.none,
    );
    movement = PlayerMovement(
      position: position,
      hitbox: hitbox,
      level: level,
      state: state,
      onCue: audio.onCue,
    );
    await addAll([
      hitbox,
      movement,
      PlayerKeyboard(movement),
      PlayerAnimationHandler(state: state, assets: assets, sprite: sprite),
      sprite,
    ]);
  }

  @override
  void onRemove() {
    audio.stopFall();
    super.onRemove();
  }
}
