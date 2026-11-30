import 'dart:math' as math;

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../../../game_layout.dart';
import '../model/level_map.dart';
import '../model/player_state.dart';

class PlayerMovement extends Component {
  PlayerMovement({
    required this.position,
    required this.hitbox,
    required this.level,
    required this.state,
    this.onCue,
  });

  final Vector2 position;
  final RectangleHitbox hitbox;
  final LevelMap level;
  final PlayerState state;
  final void Function(PlayerMotionCue)? onCue;

  static const _tile = GameLayout.tileSize;
  static const _walkSpeed = 150.0;
  static const _jumpSpeed = 250.0;
  static const _gravity = 760.0;
  static const _terminalSpeed = 470.0;
  static const _fallCueSpeed = 40.0;
  static const _hardLandingSpeed = 300.0;
  static const _maxReboundSpeed = 110.0;
  static const _edge = 0.001;

  int direction = 0;
  bool _grounded = false;
  bool _announcedFall = false;
  double _verticalSpeed = 0;
  double _wakeTime = PlayerState.wakeDuration;
  double? _jumpStartY;

  double get _halfWidth => hitbox.width / 2;

  void jump() {
    if (!_grounded) return;
    _grounded = false;
    _verticalSpeed = -_jumpSpeed;
    _jumpStartY = position.y;
  }

  @override
  void update(double dt) {
    if (_wakeTime > 0) {
      _wakeTime -= dt;
      if (_wakeTime > 0) return;
      state.pose = PlayerPose.idle;
    }

    var remaining = math.min(dt, 0.1);
    while (remaining > 0) {
      final step = math.min(remaining, 1 / 120);
      _step(step);
      remaining -= step;
    }
  }

  void _step(double dt) {
    final oldX = position.x;
    if (direction != 0) {
      state.facingRight = direction > 0;
      _moveHorizontally(direction * _walkSpeed * dt);
    }

    _verticalSpeed = math.min(_verticalSpeed + _gravity * dt, _terminalSpeed);
    final impactSpeed = _verticalSpeed;
    final blocked = _moveVertically(_verticalSpeed * dt);
    _grounded = blocked && _verticalSpeed >= 0;
    if (blocked) _verticalSpeed = 0;

    final jumpStartY = _jumpStartY;
    if (_grounded) {
      final hardLanding = impactSpeed >= _hardLandingSpeed;
      if (hardLanding || _announcedFall) {
        onCue?.call(
          hardLanding ? PlayerMotionCue.hardLanding : PlayerMotionCue.landed,
        );
      }
      _announcedFall = false;
      if (hardLanding) {
        _grounded = false;
        _verticalSpeed = -math.min(impactSpeed * 0.28, _maxReboundSpeed);
        _jumpStartY = position.y;
        state.pose = PlayerPose.jumping;
        return;
      }
      _jumpStartY = null;
      state.pose = position.x == oldX ? PlayerPose.idle : PlayerPose.walking;
    } else if (jumpStartY != null && position.y < jumpStartY) {
      state.pose = PlayerPose.jumping;
    } else {
      _jumpStartY = null;
      state.pose = PlayerPose.falling;
      if (!_announcedFall && _verticalSpeed >= _fallCueSpeed) {
        _announcedFall = true;
        onCue?.call(PlayerMotionCue.fallStarted);
      }
    }
  }

  void _moveHorizontally(double delta) {
    double target = (position.x + delta).clamp(
      _halfWidth,
      level.columns * _tile - _halfWidth,
    );
    final firstRow = ((position.y - hitbox.height + _edge) / _tile).floor();
    final lastRow = ((position.y - _edge) / _tile).floor();
    final side = delta > 0 ? _halfWidth : -_halfWidth;
    final firstColumn = ((position.x + side) / _tile).floor();
    final lastColumn = ((target + side) / _tile).floor();
    final minColumn = math.min(firstColumn, lastColumn);
    final maxColumn = math.max(firstColumn, lastColumn);
    for (var column = minColumn; column <= maxColumn; column++) {
      for (var row = firstRow; row <= lastRow; row++) {
        if (!level.isSolid(column, row)) continue;
        final boundary = (delta > 0 ? column : column + 1) * _tile - side;
        target = delta > 0
            ? math.min(target, boundary)
            : math.max(target, boundary);
        break;
      }
    }
    position.x = target;
  }

  bool _moveVertically(double delta) {
    final descending = delta >= 0;
    final start = descending ? position.y : position.y - hitbox.height;
    final end = start + delta;
    final firstRow = descending
        ? ((start - _edge) / _tile).ceil()
        : ((start + _edge) / _tile).floor() - 1;
    final lastRow = descending
        ? (end / _tile).floor()
        : (end / _tile).ceil() - 1;
    final step = descending ? 1 : -1;
    final left = ((position.x - _halfWidth + _edge) / _tile).floor();
    final right = ((position.x + _halfWidth - _edge) / _tile).floor();
    for (
      var row = firstRow;
      descending ? row <= lastRow : row >= lastRow;
      row += step
    ) {
      for (var column = left; column <= right; column++) {
        if (!level.isSolid(column, row)) continue;
        position.y = descending
            ? row * _tile
            : (row + 1) * _tile + hitbox.height;
        return true;
      }
    }
    position.y += delta;
    return false;
  }
}
