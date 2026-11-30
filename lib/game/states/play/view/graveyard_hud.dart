import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

import '../../../view/screen_ui.dart';

class GraveyardHud extends PositionComponent {
  GraveyardHud() : super(priority: 100);

  static const controls = 'Move with A/D or ←/→ · Jump with Space';

  final _instructions = screenText(controls, Vector2(240, 244));

  @override
  Future<void> onLoad() async {
    await addAll([
      RectangleComponent(
        position: Vector2(240, 244),
        size: Vector2(324, 22),
        anchor: Anchor.center,
        paint: Paint()..color = const Color(0xe61a1423),
      ),
      _instructions,
    ]);
  }

  void show(String message) {
    if (_instructions.text != message) _instructions.text = message;
  }
}
