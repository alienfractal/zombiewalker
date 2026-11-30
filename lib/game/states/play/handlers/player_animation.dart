import 'package:flame/components.dart';

import '../model/player_state.dart';
import '../services/graveyard_assets.dart';

class PlayerAnimationHandler extends Component {
  PlayerAnimationHandler({
    required this.state,
    required this.assets,
    required this.sprite,
  });

  final PlayerState state;
  final GraveyardAssets assets;
  final SpriteAnimationComponent sprite;
  PlayerPose? _pose;

  @override
  void onMount() => _apply();

  @override
  void update(double dt) => _apply();

  void _apply() {
    if (_pose != state.pose) {
      _pose = state.pose;
      final animation = assets.animation(state.pose);
      sprite.animation = animation;
      sprite.size = animation.frames.first.sprite.srcSize * 0.5;
      sprite.position.y = switch (state.pose) {
        PlayerPose.waking => 4,
        PlayerPose.idle => 1,
        PlayerPose.walking || PlayerPose.jumping => 3,
        PlayerPose.falling => -18,
      };
    }
    sprite.scale.x = state.facingRight ? 1 : -1;
  }
}
