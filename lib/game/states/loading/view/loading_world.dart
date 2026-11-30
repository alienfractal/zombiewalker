import 'dart:async';

import 'package:flame/components.dart';
import 'package:flutter/foundation.dart';

import '../../../view/screen_ui.dart';
import '../../play/model/level_map.dart';

class LoadingWorld extends World {
  LoadingWorld({
    required this.prepare,
    required this.onReady,
    required this.onBack,
  });

  final Future<LevelMap> Function() prepare;
  final void Function(LevelMap level) onReady;
  final void Function() onBack;
  late final TextComponent _status;

  @override
  Future<void> onLoad() async {
    _status = screenText('Entering the graveyard…', Vector2(240, 124));
    await add(_status);
  }

  @override
  void onMount() => unawaited(_prepare());

  Future<void> _prepare() async {
    try {
      final level = await prepare();
      if (isMounted) onReady(level);
    } catch (error, stack) {
      debugPrint('Could not load the graveyard: $error\n$stack');
      if (!isMounted) return;
      _status.text = 'The graveyard could not load.';
      add(
        ScreenButton(
          label: 'Back',
          position: Vector2(240, 165),
          onPressed: onBack,
        ),
      );
    }
  }
}
