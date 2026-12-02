import 'dart:ui';

import 'app_localizations.dart';

export 'app_localizations.dart';

/// App 支援的語言。目前只有台灣繁體中文；加英文時在這裡和 lib/l10n/app_en.arb 一起加。
const supportedAppLocales = [Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant', countryCode: 'TW')];

/// 依手機的語言設定挑出 App 要用的語言，沒有支援的就用第一個（繁體中文）。
Locale resolveAppLocale(List<Locale>? preferred) {
  for (final want in preferred ?? const <Locale>[]) {
    for (final have in supportedAppLocales) {
      if (have.languageCode == want.languageCode) return have;
    }
  }
  return supportedAppLocales.first;
}

AppLocalizations? _current;

/// 全 App 共用的翻譯文字，例如 `l10n.foodName(id)`。
///
/// 不需要 BuildContext，所以資料表（小吃、關卡、成就）、通知和分享文字也能用。
/// 語言在 App 啟動時依手機設定決定（見 [resolveAppLocale]），執行中切換語言要重開 App 才會生效。
AppLocalizations get l10n =>
    _current ??= lookupAppLocalizations(resolveAppLocale(PlatformDispatcher.instance.locales));
