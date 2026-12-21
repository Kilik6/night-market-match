import 'dart:ui';

import '../l10n/l10n.dart';

/// 雞排店賣的東西（[Food.id]）：翻牌配對到它就補食材。
const stallShopFood = 'chicken_cutlet';

/// 雞排口味：開張送原味，其他花金幣上架；口味越多客人越多。
/// [name] 會寫進存檔，上架後不要改；順序就是存檔轉換和畫面的順序。
enum CutletFlavor {
  original(Color(0xFF4A3524), Color(0xFFD9CBB4)),
  saltPepper(Color(0xFFF7F3E8), Color(0xFF8D9AA6)),
  spicy(Color(0xFFD8321C), Color(0xFFD8321C)),
  plum(Color(0xFFA8326A), Color(0xFFA8326A)),
  cheese(Color(0xFFFFE04A), Color(0xFFF2B51C));

  const CutletFlavor(this.powder, this.can);

  /// 撒在雞排上的粉的顏色、粉罐標籤的顏色。
  final Color powder;
  final Color can;

  /// 粉罐的圖（正著放，蓋子在上面）。
  String get canImage => 'assets/street/powder_${this == saltPepper ? 'salt_pepper' : name}.png';

  /// 口味名稱，例如「香辣」。
  String get label => l10n.flavorName(name);

  /// 菜名，例如「香辣雞排」。
  String get dishName => l10n.flavorDish(label);

  static CutletFlavor? byName(String? name) {
    for (final f in values) {
      if (f.name == name) return f;
    }
    return null;
  }
}
