import 'dart:convert';

import '../model/level_map.dart';

abstract final class LevelMapParser {
  static const _terrainLegend = {'g': TileKind.grass, '#': TileKind.stone};
  static const _objectLegend = {
    'P': ObjectKind.spawn,
    'G': ObjectKind.grave,
    'B': ObjectKind.boris,
    'T': ObjectKind.tree,
    't': ObjectKind.blueTree,
    'f': ObjectKind.flowers,
    'b': ObjectKind.grass,
    'k': ObjectKind.pumpkin,
    'X': ObjectKind.exit,
  };

  static LevelMap parse(String text) {
    final layers = <String, List<String>>{};
    List<String>? current;
    for (final (index, line) in const LineSplitter().convert(text).indexed) {
      if (line.isEmpty) continue;
      if (line == '[terrain]' || line == '[objects]') {
        if (layers.containsKey(line)) {
          throw FormatException('Repeated $line.');
        }
        current = layers[line] = [];
        continue;
      }
      if (current == null) {
        throw FormatException('Expected a map layer on line ${index + 1}.');
      }
      current.add(line);
    }

    final terrainRows = layers['[terrain]'];
    final objectRows = layers['[objects]'];
    if (terrainRows == null || objectRows == null || terrainRows.isEmpty) {
      throw const FormatException(
        'Expected non-empty terrain and object layers.',
      );
    }
    final width = terrainRows.first.length;
    if (terrainRows.length != objectRows.length ||
        [...terrainRows, ...objectRows].any((row) => row.length != width)) {
      throw const FormatException(
        'Map layers must be rectangles of equal size.',
      );
    }

    final terrain = <List<TileKind?>>[];
    final objects = <MapObject>[];
    for (var row = 0; row < terrainRows.length; row++) {
      final tiles = <TileKind?>[];
      for (var column = 0; column < width; column++) {
        final tileGlyph = terrainRows[row][column];
        final tile = _terrainLegend[tileGlyph];
        if (tileGlyph != '.' && tile == null) {
          throw FormatException(
            'Unknown terrain glyph "$tileGlyph" at $column,$row.',
          );
        }
        tiles.add(tile);

        final objectGlyph = objectRows[row][column];
        if (objectGlyph == '.') continue;
        final kind = _objectLegend[objectGlyph];
        if (kind == null) {
          throw FormatException(
            'Unknown object glyph "$objectGlyph" at $column,$row.',
          );
        }
        if (tile != null) {
          throw FormatException(
            'Object "$objectGlyph" overlaps terrain at $column,$row.',
          );
        }
        objects.add((kind: kind, cell: (column: column, row: row)));
      }
      terrain.add(List.unmodifiable(tiles));
    }

    if (objects.where((object) => object.kind == ObjectKind.spawn).length !=
            1 ||
        !objects.any((object) => object.kind == ObjectKind.exit)) {
      throw const FormatException(
        'Expected one spawn and at least one exit cell.',
      );
    }
    return LevelMap(List.unmodifiable(terrain), List.unmodifiable(objects));
  }
}
