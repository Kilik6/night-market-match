import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../firebase_options.dart';
import '../game/season.dart';
import '../game/season_names.dart';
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
      return standing;
    } catch (e) {
      debugPrint('賽季榜單讀不到：$e');
      return null;
    }
  }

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
