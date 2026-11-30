import 'dart:ui';

import 'package:flame/components.dart';

import '../../../game_layout.dart';
import '../model/level_map.dart';
import '../services/graveyard_assets.dart';

class GraveyardTerrain extends Component {
  GraveyardTerrain(this.level, this.assets) : super(priority: -5);

  final LevelMap level;
  final GraveyardAssets assets;
  static const _cell = GameLayout.tileSize;

  @override
  Future<void> onLoad() async {
    for (var row = 0; row < level.rows; row++) {
      for (var column = 0; column < level.columns; column++) {
        final kind = level.tileAt(column, row);
        if (kind == null) continue;
        final leftOpen = !level.isSolid(column - 1, row);
        final rightOpen = !level.isSolid(column + 1, row);
        final origin = Vector2(column * _cell, row * _cell);
        if (kind == TileKind.grass) {
          final atlasColumn = leftOpen ? 0 : (rightOpen ? 2 : 1);
          add(
            assets
                .tile(atlasColumn, 2)
                .create(
                  position: origin + Vector2(0, -5),
                  size: Vector2.all(_cell),
                ),
          );
        } else {
          final atlasColumn = leftOpen ? 3 : (rightOpen ? 5 : 4);
          final atlasRow = row < 10 ? 3 : 4;
          add(
            assets
                .tile(atlasColumn, atlasRow)
                .create(
                  position: origin + Vector2(0, -5),
                  size: Vector2.all(_cell),
                ),
          );
        }
      }
    }
  }
}

class GraveyardProp extends PositionComponent {
  GraveyardProp({
    required this.kind,
    required this.assets,
    required Vector2 position,
  }) : super(position: position, priority: kind == ObjectKind.pumpkin ? 21 : 3);

  final ObjectKind kind;
  final GraveyardAssets assets;

  @override
  Future<void> onLoad() async {
    switch (kind) {
      case ObjectKind.tree:
      case ObjectKind.blueTree:
        final firstColumn = kind == ObjectKind.tree ? 8 : 12;
        const partSize = 49.0;
        for (var row = 0; row < 2; row++) {
          for (var column = 0; column < 2; column++) {
            add(
              assets
                  .tile(firstColumn + column, row)
                  .create(
                    position: Vector2(
                      (column - 1) * partSize,
                      (row - 2) * partSize + 3,
                    ),
                    size: Vector2.all(partSize),
                  ),
            );
          }
        }
      case ObjectKind.grave:
        _addProp(1, 3, 38);
      case ObjectKind.flowers:
        _addProp(2, 0, 36);
      case ObjectKind.grass:
        _addProp(1, 1, 30);
      case ObjectKind.pumpkin:
        _addProp(14, 2, 40, bottomOffset: 1);
      case ObjectKind.spawn:
      case ObjectKind.boris:
      case ObjectKind.exit:
        break;
    }
  }

  void _addProp(int column, int row, double size, {double bottomOffset = 0}) {
    add(
      assets
          .tile(column, row)
          .create(
            position: Vector2(-size / 2, -size + bottomOffset),
            size: Vector2.all(size),
          ),
    );
  }
}

class BorisVision extends PositionComponent {
  BorisVision(Vector2 position) : super(position: position, priority: 4);

  static const _pixels = [
    '......#...#.....',
    '......##.##.....',
    '......#####.....',
    '......#o#o#.....',
    '......#####.....',
    '...########.....',
    '..#########...#.',
    '..########...##.',
    '..###..###.###..',
    '..##########....',
  ];

  double _age = 0;

  @override
  void update(double dt) => _age += dt;

  @override
  void render(Canvas canvas) {
    final down = (_age * 2) % 2 >= 1 ? 1.0 : 0.0;
    final paint = Paint()..isAntiAlias = false;
    for (final (row, line) in _pixels.indexed) {
      for (var column = 0; column < line.length; column++) {
        final glyph = line[column];
        if (glyph == '.') continue;
        paint.color = glyph == 'o'
            ? const Color(0xff25223b)
            : const Color(0xffc9bdde);
        canvas.drawRect(
          Rect.fromLTWH(column * 2.0 - 16, row * 2.0 - 20 + down, 2, 2),
          paint,
        );
      }
    }
  }
}
