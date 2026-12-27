import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../firebase_options.dart';
import '../game/season.dart';
import '../game/season_names.dart';
import '../game/stall_decor.dart';
import 'progress_store.dart';

/// 賽季排行榜上的一行。
class SeasonEntry {
  const SeasonEntry({
    required this.uid,
    required this.name,
    required this.score,
    required this.rank,
    this.flagged = false,
    this.approved = false,
  });

  final String uid;

  /// 玩家送上來的攤位名稱；沒取名或不公開是 null。
  final String? name;
  final int score;

  /// 第幾名（從 1 開始）。
  final int rank;

  /// 被別的玩家檢舉過（開發者在後台核准前先顯示替代名稱）。
  final bool flagged;

  /// 開發者在後台核准過這個名字。
  final bool approved;

  /// 畫面上顯示的名字：沒給名字、被檢舉還沒核准、自己封鎖、過濾不過的都換成替代名稱。
  String shownName(Set<String> hidden) {
    final n = name;
    if (n == null || hidden.contains(uid) || (flagged && !approved) || !nameAllowed(n)) return substituteName(uid);
    return n;
  }
}

/// 一季的榜單：前幾名、自己那一行（沒上榜是 null）、總共幾個人。
class SeasonStanding {
  const SeasonStanding({required this.top, required this.me, required this.total});

  final List<SeasonEntry> top;
  final SeasonEntry? me;
  final int total;
}

/// 攤位的外觀（等級和三個位置的裝潢）：冠軍攤位照這個畫在每個人的夜市街上。
class StallShowcase {
  const StallShowcase({required this.level, this.sign, this.lights, this.ornament});

  factory StallShowcase.of(ProgressStore store) => StallShowcase(
        level: store.stallLevel,
        sign: store.decorOn(DecorSlot.sign),
        lights: store.decorOn(DecorSlot.lights),
        ornament: store.decorOn(DecorSlot.ornament),
      );

  /// 從後台讀到的資料；認不得的裝潢（較新版本才有的）當作沒擺。
  factory StallShowcase.fromMap(Map<String, dynamic> d) {
    StallDecor? decor(String key, DecorSlot slot) =>
        StallDecor.values.where((e) => e.name == d[key] && e.slot == slot).firstOrNull;
    return StallShowcase(
      level: ((d['level'] as num?)?.toInt() ?? 1).clamp(1, 99),
      sign: decor('sign', DecorSlot.sign),
      lights: decor('lights', DecorSlot.lights),
      ornament: decor('ornament', DecorSlot.ornament),
    );
  }

  final int level;
  final StallDecor? sign;
  final StallDecor? lights;
  final StallDecor? ornament;

  StallDecor? decorOn(DecorSlot slot) => switch (slot) {
        DecorSlot.sign => sign,
        DecorSlot.lights => lights,
        DecorSlot.ornament => ornament,
      };

  Map<String, Object?> toMap() =>
      {'level': level, 'sign': sign?.name, 'lights': lights?.name, 'ornament': ornament?.name};
}

/// 上一季的冠軍：榜上那一行和他現在的攤位（攤位沒送上來過是 null，畫成最基本的攤車）。
class SeasonChampion {
  const SeasonChampion({required this.season, required this.entry, this.stall});

  final ScoreSeason season;
  final SeasonEntry entry;
  final StallShowcase? stall;

  /// 冠軍攤位招牌上的名字：開發者在後台核准過才顯示玩家取的名字，不然用替代名稱。
  String shownName(Set<String> hidden) {
    final n = entry.name;
    if (n == null || !entry.approved || hidden.contains(entry.uid) || !nameAllowed(n)) {
      return substituteName(entry.uid);
    }
    return n;
  }
}

/// 賽季排行榜的後端。畫面只依賴這個介面，測試時換成假的。
abstract class SeasonBoardService {
  /// 能不能用（false 時不顯示賽季排行榜，例如 debug 版沒開）。
  bool get available;

  /// 自己的匿名玩家 ID；還沒登入是 null。
  String? get uid;

  /// 送出這一季的最高分。成功回傳 true，不會丟出錯誤。
  Future<bool> submit(ScoreSeason season, {required int score, required String? name});

  /// 讀榜單（前 [limit] 名和自己的名次）。連不上回傳 null，不會丟出錯誤。
  Future<SeasonStanding?> load(ScoreSeason season, {int limit = 50, bool force = false});

  /// 檢舉某個玩家的名稱。成功回傳 true。
  Future<bool> report(ScoreSeason season, String uid);

  /// 只讀自己的名次（2 次讀取，比整份榜單省很多）：首頁橫幅、夜市街按鈕、大胃王結算用。
  /// 連不上或還沒上榜回傳 null，不會丟出錯誤。
  Future<SeasonEntry?> loadMe(ScoreSeason season);

  /// 上次讀到的自己那一行（首頁橫幅、夜市街按鈕顯示名次用，不會連網）；還沒讀過或沒上榜是 null。
  SeasonEntry? cachedMe(ScoreSeason season);

  /// 送出自己攤位現在的外觀（冠軍攤位用）。成功回傳 true，不會丟出錯誤。
  Future<bool> submitStall(StallShowcase stall);

  /// 讀 [season] 的第 1 名和他現在的攤位（2 次讀取，存 1 小時）；本季還沒結束時就是目前領先的人。沒人上榜或連不上回傳 null，不會丟出錯誤。
  Future<SeasonChampion?> loadChampion(ScoreSeason season);

  /// 上次讀到的冠軍（不會連網）。
  SeasonChampion? cachedChampion(ScoreSeason season);
}

class NoSeasonBoardService implements SeasonBoardService {
  const NoSeasonBoardService();

  @override
  bool get available => false;

  @override
  String? get uid => null;

  @override
  Future<bool> submit(ScoreSeason season, {required int score, required String? name}) async => false;

  @override
  Future<SeasonStanding?> load(ScoreSeason season, {int limit = 50, bool force = false}) async => null;

  @override
  Future<bool> report(ScoreSeason season, String uid) async => false;

  @override
  SeasonEntry? cachedMe(ScoreSeason season) => null;

  @override
  Future<SeasonEntry?> loadMe(ScoreSeason season) async => null;

  @override
  Future<bool> submitStall(StallShowcase stall) async => false;

  @override
  Future<SeasonChampion?> loadChampion(ScoreSeason season) async => null;

  @override
  SeasonChampion? cachedChampion(ScoreSeason season) => null;
}

/// 本季最高分或名字和上次送的不一樣就送一次（打完大胃王、開排行榜、開 App 時呼叫）。
/// 沒網路送不出去，下次再補。
Future<void> syncSeasonScore(ProgressStore store, SeasonBoardService board) async {
  final s = store.season;
  if (s == null || !board.available) return;
  final best = store.seasonBest(s);
  if (best <= 0) return;
  final signature = store.seasonSendSignature(s);
  if (store.seasonSent(s) == signature) return;
  if (await board.submit(s, score: best, name: store.seasonBoardName)) await store.markSeasonSent(s, signature);
}

/// 攤位外觀和上次送的不一樣就送一次（開 App、進夜市街時呼叫）；只有這季或上季打過大胃王的人才送。
Future<void> syncStallShowcase(ProgressStore store, SeasonBoardService board) async {
  if (!board.available || !store.stallShowcaseWanted) return;
  final signature = store.stallShowcaseSignature;
  if (store.stallShowcaseSent == signature) return;
  if (await board.submitStall(StallShowcase.of(store))) await store.markStallShowcaseSent(signature);
}

/// Firebase（免費方案）：匿名登入＋Firestore。
///
/// 資料放在 `seasons/{2027-01}/scores/{匿名玩家 ID}`，防作弊和「只能寫自己那筆」靠 firestore.rules。
/// 榜單抓過一次存 5 分鐘，不會每次開都重抓（免費額度每天的讀取次數有限）。
class FirestoreSeasonBoardService implements SeasonBoardService {
  FirestoreSeasonBoardService();

  static const cacheFor = Duration(minutes: 5);
  static const timeout = Duration(seconds: 10);

  final _cache = <String, (DateTime, SeasonStanding)>{};
  String? _version;

  @override
  bool get available => true;

  @override
  String? get uid => Firebase.apps.isEmpty ? null : FirebaseAuth.instance.currentUser?.uid;

  Future<String> _signIn() async {
    if (Firebase.apps.isEmpty) await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    final auth = FirebaseAuth.instance;
    final user = auth.currentUser ?? (await auth.signInAnonymously()).user;
    return user!.uid;
  }

  CollectionReference<Map<String, dynamic>> _scores(ScoreSeason s) =>
      FirebaseFirestore.instance.collection('seasons').doc(s.id).collection('scores');

  @override
  Future<bool> submit(ScoreSeason season, {required int score, required String? name}) async {
    try {
      final me = await _signIn().timeout(timeout);
      _version ??= (await PackageInfo.fromPlatform()).version;
      await _scores(season).doc(me).set({
        'name': name,
        'score': score,
        'at': FieldValue.serverTimestamp(),
        'platform': defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
        'version': _version,
      }, SetOptions(merge: true)).timeout(timeout);
      _cache.remove(season.id);
      return true;
    } catch (e) {
      debugPrint('賽季分數送不出去：$e');
      return false;
    }
  }

  @override
  Future<SeasonStanding?> load(ScoreSeason season, {int limit = 50, bool force = false}) async {
    final cached = _cache[season.id];
    if (!force && cached != null && DateTime.now().difference(cached.$1) < cacheFor) return cached.$2;
    try {
      final me = await _signIn().timeout(timeout);
      final col = _scores(season);
      final topSnap = await col.orderBy('score', descending: true).limit(limit).get().timeout(timeout);
      final docs = [...topSnap.docs];
      // 同分的先打到的排前面（只排已經抓下來的，不用多建索引）
      docs.sort((a, b) {
        final byScore = _score(b.data()).compareTo(_score(a.data()));
        return byScore != 0 ? byScore : _at(a.data()).compareTo(_at(b.data()));
      });
      final top = [for (final (i, d) in docs.indexed) _entry(d.id, d.data(), i + 1)];
      final total = (await col.count().get().timeout(timeout)).count ?? top.length;
      SeasonEntry? mine = top.where((e) => e.uid == me).firstOrNull;
      if (mine == null) {
        final doc = await col.doc(me).get().timeout(timeout);
        final data = doc.data();
        if (data != null) {
          final above =
              (await col.where('score', isGreaterThan: _score(data)).count().get().timeout(timeout)).count ?? 0;
          mine = _entry(me, data, above + 1);
        }
      }
      final standing = SeasonStanding(top: top, me: mine, total: total);
      _cache[season.id] = (DateTime.now(), standing);
      if (mine != null) _lastMe[season.id] = mine;
      return standing;
    } catch (e) {
      debugPrint('賽季榜單讀不到：$e');
      return null;
    }
  }

  @override
  SeasonEntry? cachedMe(ScoreSeason season) => _lastMe[season.id];

  @override
  Future<SeasonEntry?> loadMe(ScoreSeason season) async {
    try {
      final me = await _signIn().timeout(timeout);
      final col = _scores(season);
      final data = (await col.doc(me).get().timeout(timeout)).data();
      if (data == null) return null;
      final above = (await col.where('score', isGreaterThan: _score(data)).count().get().timeout(timeout)).count ?? 0;
      return _lastMe[season.id] = _entry(me, data, above + 1);
    } catch (e) {
      debugPrint('賽季名次讀不到：$e');
      return null;
    }
  }

  /// 冠軍和本季目前第一名一小時讀一次就好。
  static const championCacheFor = Duration(hours: 1);
  final _champions = <String, (DateTime, SeasonChampion)>{};

  @override
  Future<bool> submitStall(StallShowcase stall) async {
    try {
      final me = await _signIn().timeout(timeout);
      await FirebaseFirestore.instance
          .collection('stalls')
          .doc(me)
          .set({...stall.toMap(), 'at': FieldValue.serverTimestamp()}).timeout(timeout);
      return true;
    } catch (e) {
      debugPrint('攤位外觀送不出去：$e');
      return false;
    }
  }

  @override
  SeasonChampion? cachedChampion(ScoreSeason season) => _champions[season.id]?.$2;

  @override
  Future<SeasonChampion?> loadChampion(ScoreSeason season) async {
    final cached = _champions[season.id];
    if (cached != null && DateTime.now().difference(cached.$1) < championCacheFor) return cached.$2;
    try {
      await _signIn().timeout(timeout);
      // 多抓兩筆：同分的話先打到的算冠軍
      final docs = [...(await _scores(season).orderBy('score', descending: true).limit(3).get().timeout(timeout)).docs]
        ..sort((a, b) {
          final byScore = _score(b.data()).compareTo(_score(a.data()));
          return byScore != 0 ? byScore : _at(a.data()).compareTo(_at(b.data()));
        });
      if (docs.isEmpty) return null;
      final top = docs.first;
      final stall = (await FirebaseFirestore.instance.collection('stalls').doc(top.id).get().timeout(timeout)).data();
      final champion = SeasonChampion(
        season: season,
        entry: _entry(top.id, top.data(), 1),
        stall: stall == null ? null : StallShowcase.fromMap(stall),
      );
      _champions[season.id] = (DateTime.now(), champion);
      return champion;
    } catch (e) {
      debugPrint('冠軍攤位讀不到：$e');
      return cached?.$2;
    }
  }

  /// 每季最後一次讀到的自己（快取過期也留著，畫面先顯示舊的名次）。
  final _lastMe = <String, SeasonEntry>{};

  @override
  Future<bool> report(ScoreSeason season, String uid) async {
    try {
      await _signIn().timeout(timeout);
      await _scores(season).doc(uid).update({'flagged': true}).timeout(timeout);
      _cache.remove(season.id);
      return true;
    } catch (e) {
      debugPrint('檢舉送不出去：$e');
      return false;
    }
  }

  static int _score(Map<String, dynamic> d) => (d['score'] as num?)?.toInt() ?? 0;

  static DateTime _at(Map<String, dynamic> d) =>
      (d['at'] as Timestamp?)?.toDate() ?? DateTime.fromMillisecondsSinceEpoch(0);

  static SeasonEntry _entry(String uid, Map<String, dynamic> d, int rank) => SeasonEntry(
        uid: uid,
        name: d['name'] as String?,
        score: _score(d),
        rank: rank,
        flagged: d['flagged'] == true,
        approved: d['approved'] == true,
      );
}
