import 'package:flame/components.dart';
import 'package:flutter/services.dart';

import '../behaviours/player_movement.dart';

class PlayerKeyboard extends Component with KeyboardHandler {
  PlayerKeyboard(this.movement);

  final PlayerMovement movement;

  static const _left = [LogicalKeyboardKey.arrowLeft, LogicalKeyboardKey.keyA];
  static const _right = [
    LogicalKeyboardKey.arrowRight,
    LogicalKeyboardKey.keyD,
  ];

  @override
  bool onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    final left = keysPressed.any(_left.contains);
    final right = keysPressed.any(_right.contains);
    movement.direction = (right ? 1 : 0) - (left ? 1 : 0);
    if (event.logicalKey == LogicalKeyboardKey.space) {
      if (event is KeyDownEvent) movement.jump();
      return false;
    }
    return !_left.contains(event.logicalKey) &&
        !_right.contains(event.logicalKey);
  }
}
