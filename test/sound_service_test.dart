import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:night_market_match/services/sound_service.dart';

class _FakePlayer implements SfxPlayer {
  int plays = 0;
  Completer<void>? stuck;

  @override
  Future<void> restart(double volume) async {
    plays++;
    await stuck?.future;
  }
}

void main() {
  test('音效播再多次也只用固定幾個播放器，而且輪流用', () async {
    final made = <_FakePlayer>[];
    final pool = SfxPool(
        size: 3,
        create: () async {
          made.add(_FakePlayer());
          return made.last;
        });
    await pool.warmUp();
    expect(made, hasLength(1));
    for (var i = 0; i < 3000; i++) {
      await pool.play(1);
    }
    expect(made, hasLength(3), reason: '大胃王翻幾千次也不會一直多開');
    expect(made.map((p) => p.plays), everyElement(1000));
  });

  test('同時連播很多聲，也不會超過上限', () async {
    var made = 0;
    final pool = SfxPool(
        size: 2,
        create: () async {
          made++;
          await Future<void>.delayed(const Duration(milliseconds: 5));
          return _FakePlayer();
        });
    await Future.wait([for (var i = 0; i < 50; i++) pool.play(1)]);
    await Future.wait([for (var i = 0; i < 50; i++) pool.play(1)]);
    expect(made, lessThanOrEqualTo(2));
  });

  test('音訊系統卡住時略過新的音效，不會越排越多；恢復後照常播', () async {
    final player = _FakePlayer()..stuck = Completer<void>();
    final pool = SfxPool(size: 1, create: () async => player);
    final first = pool.play(1);
    await Future<void>.delayed(Duration.zero);
    for (var i = 0; i < 100; i++) {
      await pool.play(1);
    }
    expect(player.plays, 1);
    player.stuck!.complete();
    await first;
    await pool.play(1);
    expect(player.plays, 2);
  });

  test('建立失敗會回報，下次再試', () async {
    var tries = 0;
    final pool = SfxPool(
        size: 1,
        create: () async {
          if (tries++ == 0) throw StateError('x');
          return _FakePlayer();
        });
    await expectLater(pool.warmUp(), throwsStateError);
    await pool.play(1);
    expect(tries, 2);
  });
}
