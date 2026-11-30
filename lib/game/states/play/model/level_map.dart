enum TileKind { grass, stone }

enum ObjectKind {
  spawn,
  grave,
  boris,
  tree,
  blueTree,
  flowers,
  grass,
  pumpkin,
  exit,
}

typedef MapCell = ({int column, int row});
typedef MapObject = ({MapCell cell, ObjectKind kind});

class LevelMap {
  const LevelMap(this.terrain, this.objects);

  final List<List<TileKind?>> terrain;
  final List<MapObject> objects;

  int get columns => terrain.first.length;
  int get rows => terrain.length;
  MapCell get spawn =>
      objects.singleWhere((object) => object.kind == ObjectKind.spawn).cell;

  TileKind? tileAt(int column, int row) {
    if (column < 0 || column >= columns || row < 0 || row >= rows) return null;
    return terrain[row][column];
  }

  bool isSolid(int column, int row) => tileAt(column, row) != null;
}
