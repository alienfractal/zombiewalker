import 'dart:io';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_runner/game/game_layout.dart';
import 'package:zombie_runner/game/states/play/behaviours/player_movement.dart';
import 'package:zombie_runner/game/states/play/handlers/player_keyboard.dart';
import 'package:zombie_runner/game/states/play/model/level_map.dart';
import 'package:zombie_runner/game/states/play/model/player_state.dart';
import 'package:zombie_runner/game/states/play/services/level_map_parser.dart';
import 'package:zombie_runner/zombie_runner_game.dart';

void main() {
  test('the screen FSM centers the title in the logical viewport', () {
    final game = ZombieRunnerGame();
    game.camera.viewfinder.position = Vector2(1300, 300);
    game.fsm.showTitle();
    expect(
      game.camera.viewfinder.position,
      Vector2(GameLayout.width / 2, GameLayout.height / 2),
    );
  });

  test('the graveyard opens on solid ground after the skeleton wakes', () {
    final level = LevelMapParser.parse(
      File('assets/maps/graveyard.txt').readAsStringSync(),
    );
    const size = GameLayout.tileSize;
    final start = level.spawn;
    final position = Vector2(
      (start.column + 0.5) * size,
      (start.row + 1) * size,
    );
    final opening = position.clone();
    final movement = _movementFor(level, position);
    final state = movement.state;

    movement.direction = 1;
    movement.update(0.5);
    expect(position, opening);
    expect(state.pose, PlayerPose.waking);
    movement.direction = -1;
    for (var i = 0; i < 200; i++) {
      movement.update(1 / 60);
    }
    expect(position.x, 11);
    expect(position.y, opening.y);
    expect(state.facingRight, isFalse);
  });

  test('walking into an open shaft still reaches the exit while falling', () {
    final level = LevelMapParser.parse('''[terrain]
..........
..........
..........
gggg...ggg
####...###
####...###
[objects]
..........
..........
.P........
..........
..........
....XXX...''');
    const size = GameLayout.tileSize;
    final position = Vector2(
      (level.spawn.column + 0.5) * size,
      (level.spawn.row + 1) * size,
    );
    final movement = _movementFor(level, position);
    movement.update(PlayerState.wakeDuration);
    movement.direction = 1;
    final exits = level.objects.where(
      (object) => object.kind == ObjectKind.exit,
    );
    var reachedExit = false;
    for (var frame = 0; frame < 90; frame++) {
      movement.update(1 / 60);
      final column = (position.x / size).floor();
      final row = (position.y / size).floor();
      reachedExit = exits.any(
        (exit) => exit.cell.column == column && exit.cell.row <= row,
      );
      if (reachedExit) break;
    }
    expect(movement.state.pose, PlayerPose.falling);
    expect(reachedExit, isTrue);
  });

  test('the surface drop rebounds once before the separate exit shaft', () {
    final level = LevelMapParser.parse(
      File('assets/maps/graveyard.txt').readAsStringSync(),
    );
    const size = GameLayout.tileSize;
    final spawn = level.spawn;
    final position = Vector2(
      (spawn.column + 0.5) * size,
      (spawn.row + 1) * size,
    );
    final surfaceY = position.y;
    final floorY = surfaceY + 10 * size;
    final cues = <PlayerMotionCue>[];
    final movement = _movementFor(level, position, onCue: cues.add);
    movement.update(PlayerState.wakeDuration);
    movement.direction = 1;
    for (var frame = 0; frame < 760 && position.x < 53 * size - 16; frame++) {
      movement.update(1 / 60);
    }
    expect(position.x, closeTo(53 * size - 16, 3));
    movement.jump();
    for (
      var frame = 0;
      frame < 140 && !cues.contains(PlayerMotionCue.hardLanding);
      frame++
    ) {
      movement.update(1 / 60);
    }
    expect(cues, [PlayerMotionCue.fallStarted, PlayerMotionCue.hardLanding]);
    expect(position.y, closeTo(floorY, 2));
    movement.direction = 0;
    var reboundY = position.y;
    for (var frame = 0; frame < 30; frame++) {
      movement.update(1 / 60);
      if (position.y < reboundY) reboundY = position.y;
    }
    expect(reboundY, inExclusiveRange(floorY - 12, floorY - 3));
    expect(position.y, floorY);
    expect(cues, hasLength(2));

    final exits = level.objects.where(
      (object) => object.kind == ObjectKind.exit,
    );
    movement.direction = 1;
    var reachedExit = false;
    for (var frame = 0; frame < 360; frame++) {
      movement.update(1 / 60);
      final column = (position.x / size).floor();
      final row = (position.y / size).floor();
      reachedExit = exits.any(
        (exit) => exit.cell.column == column && exit.cell.row <= row,
      );
      if (reachedExit) break;
    }
    expect(reachedExit, isTrue);
    expect(position.y, greaterThan(floorY));
    expect(cues, [
      PlayerMotionCue.fallStarted,
      PlayerMotionCue.hardLanding,
      PlayerMotionCue.fallStarted,
    ]);
  });

  test('a malformed or overlapping object layer fails at parse time', () {
    expect(
      () => LevelMapParser.parse('[terrain]\n..\ngg\n[objects]\nP.\nX.'),
      throwsFormatException,
    );
  });

  test('Space jumps once per press with air steering and a safe landing', () {
    final movement = _movementFor(_jumpTestLevel, Vector2(48, 160));
    final keyboard = PlayerKeyboard(movement);
    final keys = {LogicalKeyboardKey.space, LogicalKeyboardKey.keyD};
    const press = KeyDownEvent(
      physicalKey: PhysicalKeyboardKey.space,
      logicalKey: LogicalKeyboardKey.space,
      timeStamp: Duration.zero,
    );
    const repeat = KeyRepeatEvent(
      physicalKey: PhysicalKeyboardKey.space,
      logicalKey: LogicalKeyboardKey.space,
      timeStamp: Duration.zero,
    );

    expect(keyboard.onKeyEvent(press, keys), isFalse);
    movement.update(0.5);
    expect(movement.position, Vector2(48, 160));
    expect(movement.state.pose, PlayerPose.waking);
    movement.direction = 0;
    movement.update(PlayerState.wakeDuration);

    keyboard.onKeyEvent(press, keys);
    for (var frame = 0; frame < 20; frame++) {
      movement.update(1 / 60);
    }
    expect(movement.state.pose, PlayerPose.jumping);
    expect(movement.position.y, lessThan(128));
    expect(movement.position.x, greaterThan(48));

    keyboard.onKeyEvent(press, keys);
    for (var frame = 0; frame < 40; frame++) {
      keyboard.onKeyEvent(repeat, keys);
      movement.update(1 / 60);
    }
    expect(movement.position.y, 160);
    expect(movement.state.pose, PlayerPose.walking);
  });

  test('jump stops at the underside of a solid tile', () {
    final movement = _movementFor(_jumpTestLevel, Vector2(208, 160));
    movement.update(PlayerState.wakeDuration);
    movement.jump();

    movement.update(1 / 60);
    expect(movement.position.y, closeTo(158, 0.1));
    for (var frame = 0; frame < 12; frame++) {
      movement.update(1 / 60);
    }
    expect(movement.position.y, 160);
    expect(movement.state.pose, PlayerPose.idle);
  });
}

final _jumpTestLevel = LevelMapParser.parse('''[terrain]
........
........
......#.
........
........
gggggggg
[objects]
.......X
........
........
........
.P......
........''');

PlayerMovement _movementFor(
  LevelMap level,
  Vector2 position, {
  void Function(PlayerMotionCue)? onCue,
}) {
  return PlayerMovement(
    position: position,
    hitbox: RectangleHitbox(size: Vector2(22, 62), anchor: Anchor.bottomCenter),
    level: level,
    state: PlayerState(),
    onCue: onCue,
  );
}
