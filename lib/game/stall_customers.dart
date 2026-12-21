import 'dart:math';

import '../l10n/l10n.dart';

/// 會來攤位買雞排的人。[height] 是在夜市街上的身高（插畫座標），[facesLeft] 是圖本身就面向左邊。
typedef StallCustomer = ({String image, double height, bool facesLeft});

/// 來排隊的是誰。夜市街和攤位頁都看客人號碼（ProgressStore.stallCustomer）查這裡，兩邊才會是同一個人。
abstract final class StallCustomers {
  /// 街上的路人、粉絲、擂台的四位老闆、旅行團的遊客都會來買；
  /// 突發事件的主角（警察、網紅、記者、導遊）不排隊。
  /// 分兩組輪流出場：同一個人至少隔 10 位才再來，隊伍裡不會有兩個一樣的人。
  static const groups = <List<StallCustomer>>[
    [
      (image: 'assets/street/walker_8.png', height: 98, facesLeft: false),
      (image: 'assets/street/walker_6.png', height: 104, facesLeft: false),
      (image: 'assets/street/walker_1.png', height: 112, facesLeft: false),
      (image: 'assets/street/walker_3.png', height: 116, facesLeft: false),
      (image: 'assets/street/walker_5.png', height: 98, facesLeft: true),
      (image: 'assets/street/fan_girl.png', height: 112, facesLeft: false),
      (image: 'assets/street/rival_boba.png', height: 112, facesLeft: false),
      (image: 'assets/street/rival_uncle.png', height: 118, facesLeft: false),
      (image: 'assets/street/tour_grandma.png', height: 98, facesLeft: true),
      (image: 'assets/street/tour_boy.png', height: 96, facesLeft: true),
    ],
    [
      (image: 'assets/street/walker_2.png', height: 118, facesLeft: false),
      (image: 'assets/street/walker_7.png', height: 114, facesLeft: false),
      (image: 'assets/street/walker_4.png', height: 100, facesLeft: false),
      (image: 'assets/street/fan_cap.png', height: 116, facesLeft: false),
      (image: 'assets/street/fan_office.png', height: 118, facesLeft: false),
      (image: 'assets/street/rival_grandma.png', height: 108, facesLeft: false),
      (image: 'assets/street/rival_squid.png', height: 116, facesLeft: false),
      (image: 'assets/street/tour_auntie.png', height: 104, facesLeft: false),
      (image: 'assets/street/tour_uncle.png', height: 108, facesLeft: true),
      (image: 'assets/street/tour_girl.png', height: 102, facesLeft: true),
    ],
  ];

  static final int total = groups.fold(0, (sum, g) => sum + g.length);

  /// 第 [number] 號客人是誰：順序每一輪重新打亂，但同一個號碼永遠是同一個人。
  static StallCustomer of(int number) {
    final round = number ~/ total;
    var at = number % total;
    for (final (i, group) in groups.indexed) {
      if (at < group.length) return ([...group]..shuffle(Random(round * 31 + i)))[at];
      at -= group.length;
    }
    throw StateError('unreachable');
  }

  /// 第 [number] 號客人接到雞排說的話。
  static String thanksOf(int number) {
    final lines = [l10n.cook45, l10n.street71, l10n.street72, l10n.street74, l10n.street75];
    return lines[number % lines.length];
  }
}
