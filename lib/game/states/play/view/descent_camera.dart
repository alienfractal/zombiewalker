import 'dart:math' as math;

import 'package:flame/components.dart';

import '../../../game_layout.dart';
import '../model/player_state.dart';
import 'skeleton_view.dart';

class DescentCamera extends Component {
  DescentCamera({
    required this.camera,
    required this.player,
    required this.worldWidth,
    required this.worldHeight,
  }) : super(priority: 40);

  final CameraComponent camera;
  final SkeletonView player;
  final double worldWidth;
  final double worldHeight;

  static const _halfWidth = GameLayout.width / 2;
  static const _halfHeight = GameLayout.height / 2;

  @override
  void onMount() {
    camera.viewfinder.position = Vector2(
      _clampCenter(player.x, _halfWidth, worldWidth),
      _clampCenter(player.y - 44, _halfHeight, worldHeight),
    );
  }

  @override
  void update(double dt) {
    if (!identical(camera.world, parent)) return;
    final current = camera.viewfinder.position;
    final distance = player.x - current.x;
    const deadZone = 54.0;
    final targetX = player.x - distance.clamp(-deadZone, deadZone);
    final targetY =
        player.y + (player.state.pose == PlayerPose.falling ? 45 : -44);
    final alpha = 1 - math.exp(-7 * dt);
    camera.viewfinder.position = Vector2(
      current.x +
          (_clampCenter(targetX, _halfWidth, worldWidth) - current.x) * alpha,
      current.y +
          (_clampCenter(targetY, _halfHeight, worldHeight) - current.y) * alpha,
    );
  }

  double _clampCenter(double target, double half, double span) =>
      span < half * 2 ? span / 2 : target.clamp(half, span - half);
}
