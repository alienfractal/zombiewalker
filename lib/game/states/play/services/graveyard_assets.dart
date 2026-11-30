import 'dart:ui';

import 'package:flame/cache.dart';
import 'package:flame/components.dart';

import '../../../../gen/assets.gen.dart';
import '../model/player_state.dart';

class SpriteSpec {
  const SpriteSpec(this.sprite);

  final Sprite sprite;

  SpriteComponent create({required Vector2 size, Vector2? position}) {
    return SpriteComponent(
      sprite: sprite,
      size: size,
      position: position,
      paint: Paint()..filterQuality = FilterQuality.none,
    );
  }
}

class GraveyardAssets {
  final _images = Images(prefix: '');
  final _tiles = <(int, int), SpriteSpec>{};
  final _animations = <PlayerPose, SpriteAnimation>{};
  Future<void>? _sceneryLoading;
  Future<void>? _playerLoading;
  late final Image _atlas;

  Future<void> preloadScenery() => _sceneryLoading ??= _loadScenery();

  Future<void> _loadScenery() async {
    _atlas = await _images.load(Assets.gametile11Small.path);
  }

  Future<void> preloadPlayer() => _playerLoading ??= _loadPlayer().onError((
    Object error,
    StackTrace stack,
  ) {
    _playerLoading = null;
    Error.throwWithStackTrace(error, stack);
  });

  Future<void> _loadPlayer() async {
    final skeleton = Assets.images.skeleton;
    const riseFrames = 20;
    final specs = {
      PlayerPose.waking: (
        skeleton.rise.path,
        186,
        182,
        riseFrames,
        PlayerState.wakeDuration / riseFrames,
      ),
      PlayerPose.idle: (skeleton.idle.path, 72, 172, 20, 1 / 12),
      PlayerPose.walking: (skeleton.walk.path, 117, 178, 20, 1 / 22),
      PlayerPose.falling: (skeleton.fall.path, 183, 106, 20, 1 / 12),
    };
    final animations = await Future.wait(
      specs.entries.map((entry) async {
        final (path, width, height, frames, stepTime) = entry.value;
        final image = await _images.load(path);
        if (image.width != width * frames || image.height != height) {
          throw FormatException('Invalid frame dimensions for $path.');
        }
        final animation = SpriteAnimation.fromFrameData(
          image,
          SpriteAnimationData.sequenced(
            amount: frames,
            stepTime: stepTime,
            textureSize: Vector2(width.toDouble(), height.toDouble()),
            loop: entry.key != PlayerPose.waking,
          ),
        );
        return MapEntry(entry.key, animation);
      }),
    );
    _animations.addEntries(animations);
    const raisedKneeFrame = 13;
    final walkFrames = animation(PlayerPose.walking).frames;
    _animations[PlayerPose.jumping] = SpriteAnimation([
      walkFrames[raisedKneeFrame],
    ], loop: false);
  }

  SpriteSpec tile(int column, int row) => _tiles.putIfAbsent(
    (column, row),
    () => SpriteSpec(
      Sprite(
        _atlas,
        srcPosition: Vector2(column * 64.0, row * 64.0),
        srcSize: Vector2.all(64),
      ),
    ),
  );

  SpriteAnimation animation(PlayerPose pose) =>
      _animations[pose] ?? (throw StateError('Missing animation for $pose.'));

  void dispose() {
    _tiles.clear();
    _animations.clear();
    _images.clearCache();
  }
}
