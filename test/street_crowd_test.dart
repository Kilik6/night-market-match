import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:night_market_match/game/stall_customers.dart';
import 'package:night_market_match/game/street_crowd.dart';

void main() {
  test('一開始人就散在整條街，沒有重複的人', () {
    for (var seed = 0; seed < 50; seed++) {
      final crowd = StreetCrowd(Random(seed))..fill(1728, busy: {});
      expect(crowd.visits, hasLength(StreetCrowd.size));
      expect({for (final v in crowd.visits) v.who.image}, hasLength(StreetCrowd.size));
      expect({for (final v in crowd.visits) v.lane}, hasLength(StreetCrowd.size), reason: '走道分開');
      final spots = [for (final v in crowd.visits) ...v.spots];
      expect(spots.toSet(), hasLength(spots.length), reason: '不會兩個人站同一個位置');
      for (final v in crowd.visits) {
        expect(v.spots.isNotEmpty || v.fromLeft != v.toLeft, isTrue, reason: '沒地方停就逛到底，不會原地不動');
      }
    }
  });

  test('走了一位才補一位、隔幾秒才來；正在忙的人不會出現；快輪到的先來', () {
    final crowd = StreetCrowd(Random(3))..fill(1728, busy: {});
    expect(crowd.refill(0, busy: {}, away: {}), isFalse, reason: '人夠了');
    crowd.leave(crowd.visits.first);
    expect(crowd.refill(0.1, busy: {}, away: {}), isFalse, reason: '不會馬上冒出來');
    final soon = [for (var n = 0; n < 40; n++) StallCustomers.of(n)].firstWhere((c) => crowd.of(c.image) == null);
    expect(crowd.refill(10, busy: {}, away: {}, soon: [soon]), isTrue);
    expect(crowd.visits.last.who.image, soon.image);
    expect(crowd.visits.last.startX, isNull, reason: '從街外走進來');

    crowd.leave(crowd.visits.last);
    final only = StallCustomers.groups.first.firstWhere((c) => crowd.of(c.image) == null);
    final busy = {
      for (final g in StallCustomers.groups)
        for (final c in g)
          if (c != only) c.image
    };
    expect(crowd.refill(100, busy: busy, away: {}), isTrue);
    expect(crowd.visits.last.who, only);
    crowd.leave(crowd.visits.first);
    expect(crowd.refill(200, busy: busy, away: {}), isFalse, reason: '沒有人有空');
  });

  test('路人會去每一個停留點：包括冠軍攤位和套圈圈', () {
    final seen = <StreetSpot>{};
    for (var seed = 0; seed < 40; seed++) {
      final crowd = StreetCrowd(Random(seed))..fill(1728, busy: {});
      for (final v in crowd.visits) {
        seen.addAll(v.spots);
      }
    }
    expect(seen, containsAll([StreetSpot.champion, StreetSpot.rings, StreetSpot.balloons, StreetSpot.pinball]));
    expect(seen, hasLength(StreetSpot.values.length));
  });
}
