import 'dart:math';

/// 我的攤位的突發事件：一天兩個時段（中午 12 點前、後）各一次，進夜市街時發生。
enum StallEvent {
  /// 警察來了：5 秒「快收攤！」小遊戲，失敗沒收還沒領的收入、暫停營業（看廣告可以馬上復業）。
  police,

  /// 網紅來打卡：接下來一段時間客人加倍。
  influencer,

  /// 觀光團來了：馬上多賣幾份。
  tourGroup,
}

abstract final class StallEventRules {
  /// 每個時段第一次進夜市街有多少機率發生事件（1 是一定發生）。
  static const chance = 1.0;

  /// 一天分兩個時段：這個鐘點以前、以後各一次。
  static const splitHour = 12;

  /// 兩次事件至少隔多久（跨時段也不會一個接一個）。
  static const minGap = Duration(hours: 3);

  /// 還沒領的收入少於這個數不派警察（抓到也沒什麼好扣），改抽其他事件。
  static const policeMinPending = 10;

  /// 警察抓到沒收多少比例的還沒領收入。
  static const confiscateRate = 0.2;

  /// 警察抓到暫停營業多久（看廣告可以馬上復業）。
  static const pause = Duration(minutes: 20);

  /// 舊版暫停一小時：存檔沒記開始時間（stall_pause_from）時，用結束時間往回推這麼久。
  static const legacyPause = Duration(hours: 1);

  /// 躲過警察的機靈獎。
  static const escapeReward = 10;

  /// 收攤小遊戲要點掉幾樣東西、限時幾秒（減少動態效果時放寬）。
  static const policeItems = 6;
  static const policeSeconds = 5;
  static const policeSecondsRelaxed = 8;

  /// 網紅加持多久（客人加倍）。
  static const boost = Duration(hours: 2);

  /// 觀光團馬上買幾份（不超過食材）。
  static const tourPortions = 10;
}

/// 抽今天的事件；沒發生回傳 null。[pending] 是還沒領的收入。
StallEvent? rollStallEvent(Random random, {required int pending}) {
  if (random.nextDouble() >= StallEventRules.chance) return null;
  final r = random.nextDouble();
  if (r < 0.3) return pending >= StallEventRules.policeMinPending ? StallEvent.police : StallEvent.influencer;
  return r < 0.7 ? StallEvent.influencer : StallEvent.tourGroup;
}

/// 警察抓到要沒收多少（無條件捨去）。
int confiscation(int pending) => (max(0, pending) * StallEventRules.confiscateRate).floor();

/// [from]～[to] 跟 [start]～[end] 重疊幾分鐘。
double overlapMinutes(DateTime from, DateTime to, DateTime? start, DateTime? end) {
  if (start == null || end == null) return 0;
  final a = from.isAfter(start) ? from : start;
  final b = to.isBefore(end) ? to : end;
  return b.isAfter(a) ? b.difference(a).inSeconds / 60 : 0;
}
