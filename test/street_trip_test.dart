import 'package:flutter_test/flutter_test.dart';
import 'package:night_market_match/game/street_trip.dart';

void main() {
  /// 每 0.05 秒看一次：人是連續走的，沒有瞬間移動。
  void walks(StreetTrip trip, double until, {double fastest = 200}) {
    var last = trip.at(trip.start).at;
    for (var t = trip.start; t < until; t += 0.05) {
      final now = trip.at(t).at;
      expect((now - last).distance, lessThan(fastest * 0.05 + 0.01), reason: '$t 秒：$last → $now');
      last = now;
    }
  }

  test('走過來：從原本的地方出發，看到攤位停一下，走到攤位前', () {
    for (final from in const [Offset(-50, 506), Offset(620, 548), Offset(300, 506), Offset(500, 418)]) {
      const to = Offset(279, 396);
      final trip = StreetTrip.toStall(start: 10, from: from, to: to, laneY: from.dy == 418 ? 506 : from.dy);
      expect(trip.at(10).at, from);
      final end = 10 + trip.seconds;
      walks(trip, end + 1);
      expect(trip.at(end + 0.01).at, to);
      expect(trip.at(end + 0.01).done, isTrue);
      expect([for (var t = 10.0; t < end; t += 0.1) trip.at(t).noticing], contains(true));
      expect(trip.seconds, lessThan(14));
    }
  });

  test('離開：走回原本散步的地方；沒有地方回去就一直走出畫面', () {
    const seat = Offset(279, 396);
    for (final to in const [Offset(900, 506), Offset(330, 506), Offset(1045, 418)]) {
      final back = StreetTrip.leave(start: 0, from: seat, laneY: 506, to: to);
      walks(back, back.seconds + 1);
      expect(back.at(back.seconds + 5).at, to);
    }
    final off = StreetTrip.leave(start: 0, from: seat, laneY: 506, toLeft: true);
    walks(off, 30);
    expect(off.at(30).at.dx, lessThan(-60));
    expect(off.at(30).facingLeft, isTrue);
  });
}
