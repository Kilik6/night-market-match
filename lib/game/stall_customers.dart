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

/// 會坐在攤位板凳上吃的人。[image]、[height]、[facesLeft] 是站著走路的樣子（同 [StallCustomer]），
/// [sit] 是連板凳的背影坐姿圖（高 400px），[seatPx] 是圖上板凳座面多寬，
/// [offsetPx] 是圖上板凳中心比圖中心偏多少（負的＝偏左）。
class StallDiner {
  const StallDiner(this.image, this.sit, this.height, {this.facesLeft = false, this.seatPx = 111.5, this.offsetPx = 0});
  final String image;
  final String sit;
  final double height;
  final bool facesLeft;
  final double seatPx;
  final double offsetPx;

  /// 坐姿圖在夜市街上的高度（插畫座標）：讓圖上的板凳跟插畫的一樣大。
  double get sitHeight => 400 * StallDiners.stoolWidth / seatPx;

  /// 往右挪多少，板凳才會對準插畫上的。
  double get sitShift => -offsetPx * StallDiners.stoolWidth / seatPx;
}

/// 三張板凳共用這份名單，隨機輪流坐。
abstract final class StallDiners {
  /// 夜市街插畫上板凳座面的寬度（以圖寬 1728 計）。
  static const stoolWidth = 31.0;

  /// 空板凳圖（assets/street/stool.png，跟新的坐姿圖同樣的框，板凳位置一致）在街上的高度。
  static const stoolImageHeight = 400 * stoolWidth / 111.5;

  static const _dir = 'assets/street';
  static const all = [
    StallDiner('$_dir/walker_1.png', '$_dir/walker_1_sit.png', 112, seatPx: 115, offsetPx: -35.5),
    StallDiner('$_dir/walker_2.png', '$_dir/walker_2_sit.png', 118),
    StallDiner('$_dir/walker_3.png', '$_dir/walker_3_sit.png', 116),
    StallDiner('$_dir/walker_4.png', '$_dir/walker_4_sit.png', 100),
    StallDiner('$_dir/walker_5.png', '$_dir/walker_5_sit.png', 98, facesLeft: true),
    StallDiner('$_dir/walker_6.png', '$_dir/kid_boy_sit.png', 104, seatPx: 134),
    StallDiner('$_dir/walker_7.png', '$_dir/walker_7_sit.png', 114),
    StallDiner('$_dir/walker_8.png', '$_dir/kid_girl_sit.png', 98, seatPx: 134),
    StallDiner('$_dir/fan_girl.png', '$_dir/fan_girl_sit.png', 112),
    StallDiner('$_dir/fan_cap.png', '$_dir/fan_cap_sit.png', 116),
    StallDiner('$_dir/fan_office.png', '$_dir/fan_office_sit.png', 118),
    StallDiner('$_dir/rival_boba.png', '$_dir/rival_boba_sit.png', 112),
    StallDiner('$_dir/rival_uncle.png', '$_dir/rival_uncle_sit.png', 118),
    StallDiner('$_dir/rival_grandma.png', '$_dir/rival_grandma_sit.png', 108),
    StallDiner('$_dir/rival_squid.png', '$_dir/rival_squid_sit.png', 116),
    // 記者不排隊，但會坐下來吃
    StallDiner('$_dir/reporter.png', '$_dir/reporter_sit.png', 116),
  ];
}
