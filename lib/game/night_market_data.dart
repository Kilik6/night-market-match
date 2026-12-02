import '../l10n/l10n.dart';

/// 夜市小吃與關卡資料。
class Food {
  const Food(this.emoji, this.id, {this.image});
  final String emoji;

  /// 不會變的代號，寫進存檔（圖鑑收集），上架後不要改。
  final String id;

  /// 顯示用的名稱，依語言從翻譯檔取得。
  String get name => l10n.foodName(id);

  /// 小吃圖鑑的介紹。
  String get description => l10n.foodDescription(id);

  /// 專屬圖片。emoji 在各平台長得不一樣，也不一定像台灣小吃，這時就用圖片。
  final String? image;

  @override
  String toString() => name;
}

/// id 會寫進存檔（圖鑑收集），上架後不要改。
const foods = <Food>[
  Food('🍗', 'chicken_cutlet', image: 'assets/foods/chicken_cutlet.png'),
  Food('🧋', 'bubble_tea', image: 'assets/foods/bubble_tea.png'),
  Food('🦪', 'oyster_omelette', image: 'assets/foods/oyster_omelette.png'),
  Food('🦑', 'grilled_squid', image: 'assets/foods/grilled_squid.png'),
  Food('🥟', 'xiaolongbao', image: 'assets/foods/xiaolongbao.png'),
  Food('🍜', 'beef_noodles', image: 'assets/foods/beef_noodles.png'),
  Food('🍡', 'tanghulu', image: 'assets/foods/tanghulu.png'),
  Food('🌽', 'grilled_corn', image: 'assets/foods/grilled_corn.png'),
  Food('🍧', 'mango_ice', image: 'assets/foods/mango_ice.png'),
  Food('🌭', 'sausage_bun', image: 'assets/foods/sausage_bun.png'),
  Food('🍠', 'sweet_potato_balls', image: 'assets/foods/sweet_potato_balls.png'),
  Food('🥚', 'tea_egg', image: 'assets/foods/tea_egg.png'),
  Food('🍢', 'heilun', image: 'assets/foods/heilun.png'),
  Food('🍤', 'fried_shrimp', image: 'assets/foods/fried_shrimp.png'),
  Food('🍦', 'soft_serve', image: 'assets/foods/soft_serve.png'),
  Food('🍖', 'meat_skewer', image: 'assets/foods/meat_skewer.png'),
  Food('🧇', 'egg_cake', image: 'assets/foods/egg_cake.png'),
  Food('🍮', 'pudding', image: 'assets/foods/pudding.png'),
  Food('🥤', 'papaya_milk', image: 'assets/foods/papaya_milk.png'),
  Food('🍙', 'rice_roll', image: 'assets/foods/rice_roll.png'),
];

class Level {
  const Level({required this.name, required this.city, required this.pairs, required this.seconds});
  final String name;
  final String city;
  final int pairs;
  final int seconds;
}

/// 夜市依知名度排序：前面是比較冷門的，最熱門的放在最後最難的關卡。
/// 難度：牌數由少到多（2 → 4 → 6 → 8 → 10 → 12 → 16 → 20 張），同一階段的關卡逐關縮短時間；
/// 平均每組可用的秒數從十幾秒逐漸降到約 4 秒。每局開始還有翻牌記憶的時間，不算在內。
final levels = <Level>[
  Level(name: l10n.market01, city: l10n.market02, pairs: 1, seconds: 20),
  Level(name: l10n.market03, city: l10n.market04, pairs: 2, seconds: 25),
  Level(name: l10n.market05, city: l10n.market06, pairs: 2, seconds: 20),
  Level(name: l10n.market07, city: l10n.market08, pairs: 3, seconds: 30),
  Level(name: l10n.market09, city: l10n.market02, pairs: 3, seconds: 25),
  Level(name: l10n.market10, city: l10n.market11, pairs: 3, seconds: 20),
  Level(name: l10n.market12, city: l10n.market13, pairs: 4, seconds: 32),
  Level(name: l10n.market14, city: l10n.market15, pairs: 4, seconds: 28),
  Level(name: l10n.market16, city: l10n.market17, pairs: 4, seconds: 24),
  Level(name: l10n.market18, city: l10n.market19, pairs: 5, seconds: 32),
  Level(name: l10n.market20, city: l10n.market02, pairs: 5, seconds: 27),
  Level(name: l10n.market21, city: l10n.market22, pairs: 6, seconds: 34),
  Level(name: l10n.market23, city: l10n.market24, pairs: 6, seconds: 29),
  Level(name: l10n.market25, city: l10n.market11, pairs: 8, seconds: 40),
  Level(name: l10n.market26, city: l10n.market19, pairs: 8, seconds: 35),
  Level(name: l10n.market27, city: l10n.market02, pairs: 10, seconds: 50),
  Level(name: l10n.market28, city: l10n.market17, pairs: 10, seconds: 46),
  Level(name: l10n.market29, city: l10n.market02, pairs: 10, seconds: 42),
];

/// 用代號找小吃。
Food foodById(String id) => foods.firstWhere((f) => f.id == id);
