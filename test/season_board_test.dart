import 'package:flutter_test/flutter_test.dart';
import 'package:night_market_match/game/season.dart';
import 'package:night_market_match/game/season_names.dart';
import 'package:night_market_match/game/stall_decor.dart';
import 'package:night_market_match/services/progress_store.dart';
import 'package:night_market_match/services/season_board_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 假的賽季排行榜：記下送了什麼，可以設定成連不上。
class FakeSeasonBoard implements SeasonBoardService {
  FakeSeasonBoard({this.standing, this.online = true, this.champion});

  SeasonStanding? standing;

  /// 上一季的冠軍（冠軍攤位用）。
  SeasonChampion? champion;
  final stalls = <StallShowcase>[];
  bool online;
  final sent = <(int, String?)>[];
  final reported = <String>[];

  @override
  bool get available => true;

  @override
  String? get uid => 'me';

  @override
  Future<bool> submit(ScoreSeason season, {required int score, required String? name}) async {
    if (!online) return false;
    sent.add((score, name));
    return true;
  }

  @override
  Future<SeasonStanding?> load(ScoreSeason season, {int limit = 50, bool force = false}) async {
    if (!online) return null;
    loaded = true;
    return standing;
  }

  @override
  SeasonEntry? cachedMe(ScoreSeason season) => loaded ? standing?.me : null;

  @override
  Future<SeasonEntry?> loadMe(ScoreSeason season) async {
    if (!online) return null;
    loaded = true;
    return standing?.me;
  }

  /// 讀過一次榜單之後，[cachedMe] 才有東西。
  bool loaded = false;

  @override
  Future<bool> report(ScoreSeason season, String uid) async {
    if (!online) return false;
    reported.add(uid);
    return true;
  }

  @override
  Future<bool> submitStall(StallShowcase stall) async {
    if (!online) return false;
    stalls.add(stall);
    return true;
  }

  @override
  Future<SeasonChampion?> loadChampion(ScoreSeason season) async =>
      online && champion?.season.id == season.id ? champion : null;

  @override
  SeasonChampion? cachedChampion(ScoreSeason season) => null;
}

void main() {
  setUp(() => ScoreSeason.debugSeasons = null);

  Future<ProgressStore> storeAt(DateTime now, [Map<String, Object> saved = const {}]) async {
    SharedPreferences.setMockInitialValues({'tutorial_done': true, ...saved});
    return ProgressStore.load(clock: () => now);
  }

  test('名稱過濾：擋髒話、電話、網址、LINE ID，全形和夾空白也擋；一般名字可以', () {
    for (final ok in ['阿嬤的雞排', 'XDD', '小明炸物', '夜市一哥', 'Kevin', '雞排123']) {
      expect(nameAllowed(ok), isTrue, reason: ok);
    }
    for (final bad in [
      '幹你娘',
      '幹 你',
      'ＦＵＣＫ',
      'f.u.c.k',
      '0912345678',
      '加賴abc',
      'line:abc',
      'abc.com',
      'www好吃',
      '@abc'
    ]) {
      expect(nameAllowed(bad), isFalse, reason: bad);
    }
  });

  test('替代名稱：同一個玩家每次都一樣，不同玩家多半不一樣', () {
    expect(substituteName('abc'), substituteName('abc'));
    final names = {for (var i = 0; i < 50; i++) substituteName('player$i')};
    expect(names.length, greaterThan(30));
    expect(nameAllowed(substituteName('abc')), isTrue);
  });

  test('榜上顯示的名字：沒給名字、被檢舉還沒核准、自己封鎖、過濾不過都換成替代名稱', () {
    SeasonEntry e({String? name = '阿嬤的雞排', bool flagged = false, bool approved = false}) =>
        SeasonEntry(uid: 'u1', name: name, score: 1, rank: 1, flagged: flagged, approved: approved);
    final sub = substituteName('u1');
    expect(e().shownName({}), '阿嬤的雞排');
    expect(e(name: null).shownName({}), sub);
    expect(e(flagged: true).shownName({}), sub);
    expect(e(flagged: true, approved: true).shownName({}), '阿嬤的雞排', reason: '開發者核准過就恢復');
    expect(e().shownName({'u1'}), sub);
    expect(e(name: '0912345678').shownName({}), sub);
  });

  test('送分數：本季最高分或名字有變才送；沒網路下次補送；關掉公開就送 null', () async {
    final store = await storeAt(DateTime.utc(2027, 1, 15), {'stall_name': '阿嬤的雞排'});
    final board = FakeSeasonBoard();
    await syncSeasonScore(store, board);
    expect(board.sent, isEmpty, reason: '還沒玩過不上榜');

    await store.recordEndlessScore(12000);
    await syncSeasonScore(store, board);
    await syncSeasonScore(store, board);
    expect(board.sent, [(12000, '阿嬤的雞排')], reason: '一樣的只送一次');

    board.online = false;
    await store.recordEndlessScore(30000);
    await syncSeasonScore(store, board);
    expect(board.sent, hasLength(1));
    board.online = true;
    await syncSeasonScore(store, board);
    expect(board.sent.last, (30000, '阿嬤的雞排'), reason: '有網路了補送');

    await store.setSeasonNamePublic(false);
    await syncSeasonScore(store, board);
    expect(board.sent.last, (30000, null), reason: '不公開：名字改成 null，榜上顯示替代名稱');

    await store.recordEndlessScore(5000);
    await syncSeasonScore(store, board);
    expect(board.sent, hasLength(3), reason: '分數沒破本季最高不送');
  });

  test('沒有賽季的月份不送；每日挑戰不算本季最高', () async {
    final nov = await storeAt(DateTime.utc(2026, 11, 20));
    final board = FakeSeasonBoard();
    await nov.recordEndlessScore(50000);
    await syncSeasonScore(nov, board);
    expect(board.sent, isEmpty);

    final jan = await storeAt(DateTime.utc(2027, 1, 15));
    await jan.recordDailyChallenge(80000);
    await syncSeasonScore(jan, board);
    expect(board.sent, isEmpty);
  });

  test('不能公開的攤位名稱不送出去', () async {
    final store = await storeAt(DateTime.utc(2027, 1, 15), {'stall_name': '加賴abc'});
    final board = FakeSeasonBoard();
    await store.recordEndlessScore(12000);
    await syncSeasonScore(store, board);
    expect(board.sent, [(12000, null)]);
  });

  test('冠軍攤位：上一季是最近結束的那季，還沒結束的不算', () {
    ScoreSeason.debugSeasons = const [
      ScoreSeason(id: '2027-01', decor: StallDecor.lightsNewYear, skinId: 'a'),
      ScoreSeason(id: '2027-02', decor: StallDecor.lightsNewYear, skinId: 'b'),
    ];
    expect(ScoreSeason.lastEnded(DateTime.utc(2027, 1, 20)), isNull);
    // 台灣時間 2 月 1 日 00:00 一到，1 月就結束了
    expect(ScoreSeason.lastEnded(DateTime.utc(2027, 1, 31, 15, 59)), isNull);
    expect(ScoreSeason.lastEnded(DateTime.utc(2027, 1, 31, 16))?.id, '2027-01');
    expect(ScoreSeason.lastEnded(DateTime.utc(2027, 3, 5))?.id, '2027-02');
  });

  test('攤位外觀：打過大胃王賽季才送，外觀變了才再送', () async {
    ScoreSeason.debugSeasons = const [ScoreSeason(id: '2027-01', decor: StallDecor.lightsNewYear, skinId: 'a')];
    final board = FakeSeasonBoard();
    // 攤位開張了但這季還沒打：不送
    var store = await storeAt(DateTime.utc(2027, 1, 10), {'stall_last': 1, 'stall_level': 4});
    await syncStallShowcase(store, board);
    expect(board.stalls, isEmpty);
    await store.recordEndlessScore(5000);
    await syncStallShowcase(store, board);
    await syncStallShowcase(store, board);
    expect(board.stalls.map((s) => s.level), [4]);
    // 換了燈串：再送一次
    store = await storeAt(DateTime.utc(2027, 1, 11),
        {'stall_last': 1, 'stall_level': 4, 'season_best_2027-01': 5000, 'stall_showcase_sent': store.stallShowcaseSignature,
         'stall_decor': ['lightsStar'], 'stall_decor_on_lights': 'lightsStar'});
    await syncStallShowcase(store, board);
    expect(board.stalls.last.lights, StallDecor.lightsStar);
    expect(board.stalls, hasLength(2));
    // 賽季結束後，上一季打過的人（可能是冠軍）外觀變了也照樣送
    store = await storeAt(DateTime.utc(2027, 2, 10), {'stall_last': 1, 'stall_level': 7, 'season_best_2027-01': 5000});
    await syncStallShowcase(store, board);
    expect(board.stalls.last.level, 7);
  });

  test('冠軍攤位：名字跟排行榜一樣直接顯示（被檢舉沒核准、封鎖、沒取名才換）；認不得的裝潢當作沒擺', () {
    const season = ScoreSeason(id: '2027-01', decor: StallDecor.lightsNewYear, skinId: 'a');
    SeasonChampion champ({bool approved = false, bool flagged = false, String? name = '阿嬤的雞排'}) => SeasonChampion(
        season: season,
        entry: SeasonEntry(uid: 'u1', name: name, score: 9000, rank: 1, approved: approved, flagged: flagged));
    expect(champ().shownName({}), '阿嬤的雞排', reason: '不用等後台核准');
    expect(champ(flagged: true).shownName({}), substituteName('u1'), reason: '被檢舉、還沒核准');
    expect(champ(flagged: true, approved: true).shownName({}), '阿嬤的雞排');
    expect(champ().shownName({'u1'}), substituteName('u1'), reason: '自己封鎖');
    expect(champ(name: null).shownName({}), substituteName('u1'));

    final stall = StallShowcase.fromMap({'level': 7, 'sign': 'signNeon', 'lights': 'futureLights', 'ornament': 'kumquat'});
    expect(stall.level, 7);
    expect(stall.sign, StallDecor.signNeon);
    expect(stall.lights, isNull);
    expect(stall.ornament, StallDecor.kumquat);
    // 欄位放錯位置（燈串寫在招牌）也不畫
    expect(StallShowcase.fromMap({'level': 1, 'sign': 'lightsStar'}).sign, isNull);
    expect(StallShowcase.fromMap({'level': 999}).level, 99);
  });
}
