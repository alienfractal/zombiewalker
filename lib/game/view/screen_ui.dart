import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/text.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';

const ink = Color(0xff15101a);
const cream = Color(0xfff2dfc9);
const amber = Color(0xffeeaa67);
const haze = Color(0xffc3b0c8);

TextComponent screenText(
  String text,
  Vector2 position, {
  double size = 13,
  Color color = cream,
  FontWeight weight = FontWeight.normal,
}) => TextComponent(
  text: text,
  position: position,
  anchor: Anchor.center,
  textRenderer: TextPaint(
    style: TextStyle(
      fontFamily: 'monospace',
      fontSize: size,
      fontWeight: weight,
      color: color,
      shadows: const [Shadow(offset: Offset(0, 1), color: ink)],
    ),
  ),
);

class ScreenButton extends RectangleComponent
    with TapCallbacks, KeyboardHandler {
  ScreenButton({
    required this.label,
    required Vector2 position,
    required this.onPressed,
  }) : super(
         position: position,
         anchor: Anchor.center,
         size: Vector2(150, 32),
         paint: Paint()..color = amber,
       );

  final String label;
  final void Function() onPressed;
  bool _pressed = false;

  @override
  Future<void> onLoad() async {
    await add(
      TextComponent(
        text: label,
        position: size / 2,
        anchor: Anchor.center,
        textRenderer: TextPaint(
          style: const TextStyle(
            fontFamily: 'monospace',
            color: Color(0xff311d20),
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  void _activate() {
    if (_pressed) return;
    _pressed = true;
    onPressed();
  }

  @override
  void onTapUp(TapUpEvent event) => _activate();

  @override
  bool onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.enter) {
      _activate();
      return false;
    }
    return true;
  }
}
