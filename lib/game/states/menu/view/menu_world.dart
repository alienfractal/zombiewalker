import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

import '../../../game_layout.dart';
import '../../../view/screen_ui.dart';
import '../../../world/graveyard_sky.dart';
import '../../play/model/level_map.dart';
import '../../play/services/graveyard_assets.dart';
import '../../play/view/graveyard_terrain.dart';

class MenuWorld extends World {
  MenuWorld({
    required this.assets,
    required this.finishedLevel,
    required this.onStart,
  });

  final GraveyardAssets assets;
  final bool finishedLevel;
  final void Function() onStart;

  @override
  Future<void> onLoad() async {
    await add(GraveyardSky(width: GameLayout.width, height: GameLayout.height));
    const ground = 234.0;
    for (var column = 0; column < 15; column++) {
      add(
        assets
            .tile(1, 2)
            .create(
              position: Vector2(column * GameLayout.tileSize, ground),
              size: Vector2.all(GameLayout.tileSize),
            ),
      );
    }
    await addAll([
      GraveyardProp(
        kind: ObjectKind.tree,
        assets: assets,
        position: Vector2(65, ground + 3),
      ),
      GraveyardProp(
        kind: ObjectKind.blueTree,
        assets: assets,
        position: Vector2(415, ground + 3),
      ),
      GraveyardProp(
        kind: ObjectKind.grave,
        assets: assets,
        position: Vector2(113, ground + 1),
      ),
      GraveyardProp(
        kind: ObjectKind.pumpkin,
        assets: assets,
        position: Vector2(364, ground + 5),
      ),
      PositionComponent(
        priority: 25,
        children: [
          screenText(
            finishedLevel ? 'THE LOWER PIT' : 'ZOMBIE RUNNER',
            Vector2(240, 105),
            size: 37,
            weight: FontWeight.w900,
          ),
          screenText(
            finishedLevel
                ? 'Boris is further below.'
                : 'Boris was sent to the underworld.',
            Vector2(240, 141),
            color: haze,
          ),
          ScreenButton(
            label: finishedLevel ? 'Play Again' : 'Start',
            position: Vector2(240, 184),
            onPressed: onStart,
          ),
        ],
      ),
    ]);
  }
}
