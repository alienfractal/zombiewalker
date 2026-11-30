import 'package:flame/game.dart';
import 'package:flutter/widgets.dart';

import 'zombie_runner_game.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(GameWidget(game: ZombieRunnerGame()));
}
