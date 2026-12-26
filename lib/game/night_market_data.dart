import '../l10n/l10n.dart';

/// 夜市小吃與關卡資料。
/// 小吃的種類：一般（每局都會出現）、稀有（偶爾混進牌桌，配到有加成）、季節限定（只在那段期間出現）。
enum FoodKind { regular, rare, seasonal }

/// 季節限定小吃出現的期間（含頭尾，可以跨年，例如 12/1～2/28）。
typedef Season = ({int fromMonth, int fromDay, int toMonth, int toDay});

class Food {
  const Food(this.emoji, this.id, {this.image, this.kind = FoodKind.regular, this.season});

  final FoodKind kind;

  /// 季節限定小吃的期間；其他小吃是 null。
  final Season? season;

  bool get isRare => kind == FoodKind.rare;
  bool get isSeasonal => kind == FoodKind.seasonal;

  /// [day] 這天這道小吃會不會出現（一般和稀有一直都會；季節限定只在期間內）。
  bool availableOn(DateTime day) {
    final s = season;
    if (s == null) return true;
    final md = day.month * 100 + day.day;
    final from = s.fromMonth * 100 + s.fromDay;
    final to = s.toMonth * 100 + s.toDay;
    return from <= to ? md >= from && md <= to : md >= from || md <= to;
  }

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

/// 稀有小吃：偶爾混進牌桌，配到有金幣加成。id 寫進存檔，上架後不要改。
const rareFoods = <Food>[
  Food('🧆', 'stinky_tofu', image: 'assets/foods/stinky_tofu.png', kind: FoodKind.rare),
  Food('🍜', 'oyster_vermicelli', image: 'assets/foods/oyster_vermicelli.png', kind: FoodKind.rare),
  Food('🥯', 'pepper_bun', image: 'assets/foods/pepper_bun.png', kind: FoodKind.rare),
  Food('🥞', 'wheel_cake', image: 'assets/foods/wheel_cake.png', kind: FoodKind.rare),
  Food('🍮', 'douhua', image: 'assets/foods/douhua.png', kind: FoodKind.rare),
  Food('🥙', 'gua_bao', image: 'assets/foods/gua_bao.png', kind: FoodKind.rare),
];

/// 季節限定小吃：只在那段期間出現，錯過了明年同一季還能收。id 寫進存檔，上架後不要改。
const seasonalFoods = <Food>[
  Food('🍡', 'tangyuan', image: 'assets/foods/tangyuan.png', kind: FoodKind.seasonal,
      season: (fromMonth: 12, fromDay: 1, toMonth: 2, toDay: 28)),
  Food('🧊', 'aiyu', image: 'assets/foods/aiyu.png', kind: FoodKind.seasonal,
      season: (fromMonth: 7, fromDay: 1, toMonth: 8, toDay: 31)),
  Food('🍙', 'zongzi', image: 'assets/foods/zongzi.png', kind: FoodKind.seasonal,
      season: (fromMonth: 5, fromDay: 15, toMonth: 6, toDay: 30)),
  Food('🥮', 'mooncake', image: 'assets/foods/mooncake.png', kind: FoodKind.seasonal,
      season: (fromMonth: 9, fromDay: 1, toMonth: 10, toDay: 15)),
];

/// 圖鑑裡的全部小吃：一般、稀有、季節限定。
const allFoods = <Food>[...foods, ...rareFoods, ...seasonalFoods];

/// [day] 這天可能混進牌桌的特別小吃（全部稀有＋當季的季節限定）。
List<Food> specialFoodsOn(DateTime day) => [...rareFoods, ...seasonalFoods.where((f) => f.availableOn(day))];

class Level {
  const Level({required this.name, required this.city, required this.pairs, required this.seconds, this.signature});
  final String name;
  final String city;
  final int pairs;
  final int seconds;

  /// 這一攤的招牌小吃（[Food.id]）：一定會上桌，第一組就配到它金幣多 [MatchingGame.signatureBonusRate]。
  final String? signature;

  Food? get signatureFood => signature == null ? null : foodById(signature!);
}

/// [food] 是哪幾個夜市的招牌（圖鑑顯示用）。
List<Level> marketsWithSignature(Food food) => [
      for (final l in levels)
        if (l.signature == food.id) l
    ];

/// 夜市依知名度排序：前面是比較冷門的，最熱門的放在最後最難的關卡。
/// 難度：牌數由少到多（2 → 4 → 6 → 8 → 10 → 12 → 16 → 20 張），同一階段的關卡逐關縮短時間；
/// 平均每組可用的秒數從十幾秒逐漸降到約 4 秒。每局開始還有翻牌記憶的時間，不算在內。
final levels = <Level>[
  Level(name: l10n.market01, city: l10n.market02, pairs: 1, seconds: 20, signature: 'rice_roll'),
  Level(name: l10n.market03, city: l10n.market04, pairs: 2, seconds: 25, signature: 'heilun'),
  Level(name: l10n.market05, city: l10n.market06, pairs: 2, seconds: 20, signature: 'sweet_potato_balls'),
  Level(name: l10n.market07, city: l10n.market08, pairs: 3, seconds: 30, signature: 'egg_cake'),
  Level(name: l10n.market09, city: l10n.market02, pairs: 3, seconds: 25, signature: 'tea_egg'),
  Level(name: l10n.market10, city: l10n.market11, pairs: 3, seconds: 20, signature: 'pudding'),
  Level(name: l10n.market12, city: l10n.market13, pairs: 4, seconds: 32, signature: 'meat_skewer'),
  Level(name: l10n.market14, city: l10n.market15, pairs: 4, seconds: 28, signature: 'grilled_corn'),
  Level(name: l10n.market16, city: l10n.market17, pairs: 4, seconds: 24, signature: 'bubble_tea'),
  Level(name: l10n.market18, city: l10n.market19, pairs: 5, seconds: 32, signature: 'tanghulu'),
  Level(name: l10n.market20, city: l10n.market02, pairs: 5, seconds: 27, signature: 'oyster_omelette'),
  Level(name: l10n.market21, city: l10n.market22, pairs: 6, seconds: 34, signature: 'grilled_squid'),
  Level(name: l10n.market23, city: l10n.market24, pairs: 6, seconds: 29, signature: 'fried_shrimp'),
  Level(name: l10n.market25, city: l10n.market11, pairs: 8, seconds: 40, signature: 'mango_ice'),
  Level(name: l10n.market26, city: l10n.market19, pairs: 8, seconds: 35, signature: 'papaya_milk'),
  Level(name: l10n.market27, city: l10n.market02, pairs: 10, seconds: 50, signature: 'beef_noodles'),
  Level(name: l10n.market28, city: l10n.market17, pairs: 10, seconds: 46, signature: 'sausage_bun'),
  Level(name: l10n.market29, city: l10n.market02, pairs: 10, seconds: 42, signature: 'chicken_cutlet'),
];

/// 用代號找小吃。
Food foodById(String id) => allFoods.firstWhere((f) => f.id == id);
