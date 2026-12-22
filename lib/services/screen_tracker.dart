import 'package:flutter/widgets.dart';

import '../screens/achievements_screen.dart';
import '../screens/card_modes_screen.dart';
import '../screens/cooking_screen.dart';
import '../screens/daily_screen.dart';
import '../screens/endless_screen.dart';
import '../screens/food_guide_screen.dart';
import '../screens/game_screen.dart';
import '../screens/goldfish_screen.dart';
import '../screens/home_screen.dart';
import '../screens/how_to_play_screen.dart';
import '../screens/level_select_screen.dart';
import '../screens/licenses_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/shop_screen.dart';
import '../screens/stall_screen.dart';
import '../screens/street_screen.dart';
import 'economy.dart';

/// 頁面在統計報表裡的名字。用型別比對（正式版混淆過類別名稱也不會變），不認得的頁面是 null。
String? screenName(Widget w) => switch (w) {
      HomeScreen() => 'home',
      StreetScreen() => 'street',
      StallScreen() => 'stall',
      CookingScreen() => 'cooking',
      CardModesScreen() => 'card_modes',
      LevelSelectScreen() => 'level_select',
      GameScreen() => 'tour_game',
      EndlessScreen(dailyChallenge: true) => 'daily_challenge',
      EndlessScreen() => 'endless',
      GoldfishScreen() => 'goldfish',
      DailyScreen() => 'daily',
      ShopScreen() => 'shop',
      SettingsScreen() => 'settings',
      AchievementsScreen() => 'achievements',
      FoodGuideScreen() => 'food_guide',
      HowToPlayScreen() => 'how_to_play',
      LicensesScreen() => 'licenses',
      _ => null,
    };

/// 換頁時記下目前在哪一頁（Firebase 的 screen_view）。
///
/// 換頁的地方很多，頁面也常是變數傳進來的，所以不在每個地方加名字，而是在新頁面畫出來後，從它的畫面往下找認得的頁面。
class ScreenTracker extends NavigatorObserver {
  final _names = Expando<String>();

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is! PageRoute) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final name = _find(route);
      if (name == null) return;
      _names[route] = name;
      Economy.screen(name);
    });
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    // 回到上一頁：再記一次那一頁
    if (route is! PageRoute || previousRoute == null) return;
    final name = _names[previousRoute];
    if (name != null) Economy.screen(name);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (newRoute != null) didPush(newRoute, oldRoute);
  }

  String? _find(PageRoute<dynamic> route) {
    final root = route.subtreeContext;
    if (root == null) return null;
    // 頁面就在路由最上面幾層，找到第一個認得的就停
    var level = <Element>[root as Element];
    for (var depth = 0; depth < 40 && level.isNotEmpty; depth++) {
      final next = <Element>[];
      for (final e in level) {
        final name = screenName(e.widget);
        if (name != null) return name;
        e.visitChildElements(next.add);
      }
      level = next;
    }
    return null;
  }
}
