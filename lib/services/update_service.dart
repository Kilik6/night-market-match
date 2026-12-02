import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// 強制更新：開 App 時讀網站上的 version.json，版本低於「最低可用版本」就要玩家先更新。
///
/// version.json 放在 https://kilik6.github.io/night-market-version.json，格式：
/// ```json
/// {
///   "ios": {"min_version": "1.0.2"},
///   "android": {"min_version": "1.0.2"}
/// }
/// ```
/// 要強制更新時，等新版在商店上架後，把 min_version 改成新版的版本號即可，不用重新送審。
///
/// 讀不到檔案（沒網路、逾時、格式錯）一律當作不用更新，不能讓玩家卡在門外。
class UpdateService {
  UpdateService({
    Uri? configUrl,
    this.timeout = const Duration(seconds: 5),
    Future<String> Function(Uri url, Duration timeout)? fetch,
    Future<String> Function()? currentVersion,
    TargetPlatform? platform,
  })  : configUrl = configUrl ?? defaultConfigUrl,
        _fetch = fetch ?? _httpGet,
        _currentVersion = currentVersion ?? _appVersion,
        _platform = platform;

  static final defaultConfigUrl = Uri.parse('https://kilik6.github.io/night-market-version.json');

  static final iosStoreUrl = Uri.parse('https://apps.apple.com/app/id6838307083');
  static final androidStoreUrl =
      Uri.parse('https://play.google.com/store/apps/details?id=com.kilik6.nightmarketmatch');

  final Uri configUrl;
  final Duration timeout;
  final Future<String> Function(Uri url, Duration timeout) _fetch;
  final Future<String> Function() _currentVersion;
  final TargetPlatform? _platform;

  TargetPlatform get platform => _platform ?? defaultTargetPlatform;

  /// 這個平台的商店頁面。
  Uri get storeUrl => platform == TargetPlatform.iOS ? iosStoreUrl : androidStoreUrl;

  /// 回傳 true 表示目前版本太舊，必須更新。任何錯誤都回傳 false。
  Future<bool> needsUpdate() async {
    final key = switch (platform) {
      TargetPlatform.iOS => 'ios',
      TargetPlatform.android => 'android',
      _ => null,
    };
    if (key == null) return false;
    try {
      final body = await _fetch(configUrl, timeout).timeout(timeout);
      final json = jsonDecode(body);
      if (json is! Map) return false;
      final entry = json[key];
      if (entry is! Map) return false;
      final minVersion = entry['min_version'];
      if (minVersion is! String) return false;
      final current = await _currentVersion();
      return compareVersions(current, minVersion) < 0;
    } catch (e) {
      debugPrint('版本檢查失敗，略過：$e');
      return false;
    }
  }

  static Future<String> _appVersion() async => (await PackageInfo.fromPlatform()).version;

  static Future<String> _httpGet(Uri url, Duration timeout) async {
    final client = HttpClient()..connectionTimeout = timeout;
    try {
      final request = await client.getUrl(url);
      // GitHub Pages 有快取，加上 no-cache 盡量拿到最新的設定
      request.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
      final response = await request.close();
      if (response.statusCode != 200) {
        throw HttpException('HTTP ${response.statusCode}', uri: url);
      }
      return await response.transform(utf8.decoder).join();
    } finally {
      client.close(force: true);
    }
  }
}

/// 比較兩個版本號（例如 1.0.10 和 1.0.9）。a 比較舊回傳負數，一樣回傳 0，a 比較新回傳正數。
/// 只看數字部分，「+」後面的建置號和「-」後面的標籤都忽略；缺的段數當作 0。
int compareVersions(String a, String b) {
  List<int> parts(String v) => v
      .trim()
      .split(RegExp(r'[+-]'))
      .first
      .split('.')
      .map((p) => int.tryParse(p.trim()) ?? 0)
      .toList();
  final x = parts(a);
  final y = parts(b);
  final n = x.length > y.length ? x.length : y.length;
  for (var i = 0; i < n; i++) {
    final d = (i < x.length ? x[i] : 0) - (i < y.length ? y[i] : 0);
    if (d != 0) return d;
  }
  return 0;
}
