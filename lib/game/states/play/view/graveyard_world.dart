import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

import '../../../game_layout.dart';
import '../../../view/screen_ui.dart';
import '../../../world/graveyard_sky.dart';
import '../model/level_map.dart';
import '../model/player_state.dart';
import '../services/graveyard_assets.dart';
import '../services/graveyard_audio.dart';
import 'descent_camera.dart';
import 'graveyard_hud.dart';
import 'graveyard_terrain.dart';
import 'skeleton_view.dart';

class GraveyardWorld extends World {
  GraveyardWorld({
    required this.level,
    required this.assets,
    required this.audio,
    required this.camera,
    required this.hud,
    required this.onPitReached,
  });

  final LevelMap level;
  final GraveyardAssets assets;
  final GraveyardAudio audio;
  final CameraComponent camera;
  final GraveyardHud hud;
  final void Function() onPitReached;
  static const _tile = GameLayout.tileSize;

  late final SkeletonView player;
  late final Set<MapCell> _exitCells;
  late final int _firstExitColumn;
  late final int _exitRimRow;
  bool _finished = false;

  Vector2 _groundAnchor(MapCell cell) =>
      Vector2((cell.column + 0.5) * _tile, (cell.row + 1) * _tile);

  @override
  Future<void> onLoad() async {
    _exitCells = {
      for (final object in level.objects)
        if (object.kind == ObjectKind.exit) object.cell,
    };
    final firstExit = _exitCells.reduce((left, right) {
      return left.column <= right.column ? left : right;
    });
    _firstExitColumn = firstExit.column;
    var rimRow = firstExit.row;
    while (rimRow > 0 &&
        level.isSolid(_firstExitColumn - 1, rimRow - 1) &&
        !level.isSolid(_firstExitColumn, rimRow - 1)) {
      rimRow--;
    }
    _exitRimRow = rimRow;

    final worldWidth = level.columns * _tile;
    final worldHeight = level.rows * _tile;
    player = SkeletonView(
      position: _groundAnchor(level.spawn),
      level: level,
      assets: assets,
      audio: audio,
    );
    await addAll([
      GraveyardSky(width: worldWidth, height: worldHeight),
      GraveyardTerrain(level, assets),
      for (final object in level.objects)
        if (object.kind == ObjectKind.boris)
          BorisVision(_groundAnchor(object.cell)..y -= 44)
        else if (object.kind != ObjectKind.spawn &&
            object.kind != ObjectKind.exit)
          GraveyardProp(
            kind: object.kind,
            assets: assets,
            position: _groundAnchor(object.cell),
          ),
      player,
      DescentCamera(
        camera: camera,
        player: player,
        worldWidth: worldWidth,
        worldHeight: worldHeight,
      ),
      PositionComponent(
        priority: 9,
        children: [
          screenText(
            '↓',
            Vector2((_firstExitColumn - 0.5) * _tile, _exitRimRow * _tile - 61),
            size: 21,
            color: amber,
            weight: FontWeight.bold,
          ),
        ],
      ),
    ]);
  }

  @override
  void update(double dt) {
    if (_finished) return;
    final column = (player.x / _tile).floor();
    final row = (player.y / _tile).floor();
    if (_exitCells.any((cell) => cell.column == column && row >= cell.row)) {
      _finished = true;
      onPitReached();
      return;
    }
    if (player.y >= (_exitRimRow - 0.5) * _tile) {
      if (player.state.pose == PlayerPose.falling &&
          column >= _firstExitColumn) {
        hud.show('Into the underworld');
      } else if (column >= _firstExitColumn - 5) {
        hud.show('Drop into the next pit');
      } else {
        hud.show('Follow the lower passage');
      }
    } else if (row > level.spawn.row + 1) {
      hud.show('Into the abyss');
    } else if (column >= level.spawn.column + 5) {
      hud.show('Find the drop');
    } else {
      hud.show(GraveyardHud.controls);
    }
  }
}
