enum PlayerPose { waking, idle, walking, jumping, falling }

enum PlayerMotionCue { fallStarted, landed, hardLanding }

class PlayerState {
  static const wakeDuration = 1.1;

  PlayerPose pose = PlayerPose.waking;
  bool facingRight = true;
}
