import 'dart:math';

import 'package:flutter/material.dart';

import '../game/achievements.dart';
import '../game/items.dart';
import '../game/wheel.dart';
import '../services/ad_service.dart';
import '../services/progress_store.dart';
import '../services/reminder_service.dart';
import '../services/purchase_service.dart';
import '../services/sound_service.dart';
import '../services/review_service.dart';
import '../theme.dart';
import '../widgets/coin.dart';
import '../widgets/home_buttons.dart';
import '../widgets/night_scaffold.dart';
import '../widgets/prize_wheel.dart';
import '../widgets/reminder_prompt.dart';
import '../widgets/street_art.dart';
import '../widgets/wood_list.dart';
import '../l10n/l10n.dart';

/// 每日任務、夜市轉盤與連續簽到。有 [ads] 時可以看廣告多轉轉盤、雙倍領簽到和任務獎勵。
class DailyScreen extends StatefulWidget {
  /// 今日任務的順序：可以領的在最上面、還沒完成的在中間、領過的放最下面。
  static List<DailyTask> orderedTasks(ProgressStore store) {
    int rank(DailyTask t) => store.isDailyClaimed(t) ? 2 : (store.isDailyDone(t) ? 0 : 1);
    final tasks = store.todayTasks;
    return [
      for (final r in [0, 1, 2]) ...tasks.where((t) => rank(t) == r),
    ];
  }

  const DailyScreen(
      {super.key, required this.store, required this.sounds, this.ads, this.random, this.reminders, this.reviews});

  /// 評分提示：連續簽到第 7 天時問（沒給就不問）。
  final ReviewPrompter? reviews;

  final ProgressStore store;
  final SoundService sounds;
  final AdService? ads;

  /// 轉盤抽獎用，測試時傳固定種子。
  final Random? random;

  /// 每日提醒：第一次簽到後問玩家要不要開。
  final ReminderService? reminders;

  @override
  State<DailyScreen> createState() => _DailyScreenState();
}

class _DailyScreenState extends State<DailyScreen> {
  ProgressStore get _store => widget.store;
  late final Random _random = widget.random ?? Random();
  final _wheelKey = GlobalKey<PrizeWheelState>();

  /// 轉盤正在轉、或正在播廣告：按鈕先關掉。
  bool _busy = false;

  /// 這一次轉盤是不是看廣告轉的。
  bool _spinByAd = false;

  /// 播獎勵廣告，播放期間暫停背景音樂。播不了時提示並回傳 false。
  Future<bool> _watchAd() async {
    final ads = widget.ads;
    if (ads == null) return false;
    setState(() => _busy = true);
    widget.sounds.pauseMusic();
    final earned = await ads.showRewarded();
    widget.sounds.resumeMusic();
    if (!mounted) return false;
    setState(() => _busy = false);
    if (!earned) _toast(l10n.daily01);
    return earned;
  }

  Future<void> _spin({required bool byAd}) async {
    if (_busy) return;
    if (byAd && !await _watchAd()) return;
    if (!mounted) return;
    setState(() {
      _busy = true;
      _spinByAd = byAd;
    });
    widget.sounds.play(Sfx.flip);
    _wheelKey.currentState?.spinTo(spinWheel(_random));
  }

  Future<void> _onWheelStopped(int index) async {
    await _store.claimWheel(index, byAd: _spinByAd);
    if (!mounted) return;
    widget.sounds.play(Sfx.coin);
    setState(() => _busy = false);
    final prize = wheelPrizes[index];
    _toast(prize.item != null ? l10n.daily02(prize.item!.emoji, prize.item!.label) : l10n.daily03(prize.coins));
  }

  /// 綠色立體按鈕；[big] 是整排寬的主要按鈕，[gold] 是金色（看廣告 ×2）。
  Widget _button(Key key, String label, VoidCallback? onTap, {bool big = false, bool gold = false}) {
    final button = StreetButton(
      key: key,
      label: label,
      onTap: onTap,
      color: gold ? StreetColors.gold : StreetColors.green,
      edge: gold ? StreetColors.goldEdge : StreetColors.greenInk,
      textColor: gold ? StreetColors.goldInk : Colors.white,
      height: big ? 48 : 44,
      fontSize: big ? 17 : 15,
    );
    return big ? button : SizedBox(width: 72, child: button);
  }

  /// 夜市轉盤：每天免費一次，看廣告可以再轉幾次。
  Widget _wheelSection() {
    final free = _store.wheelFreeAvailable;
    final adLeft = _store.wheelAdSpinsLeft;
    final Widget button;
    if (free) {
      button = _button(const ValueKey('wheel_free'), l10n.daily04, _busy ? null : () => _spin(byAd: false), big: true);
    } else if (widget.ads != null && adLeft > 0) {
      button = _button(const ValueKey('wheel_ad'), '📺 ${l10n.daily05(adLeft)}', _busy ? null : () => _spin(byAd: true),
          big: true);
    } else {
      button = Padding(
        padding: EdgeInsets.symmetric(vertical: 10),
        child: Text(l10n.daily06,
            key: ValueKey('wheel_done'),
            textAlign: TextAlign.center,
            style: TextStyle(color: NightColors.mist, fontSize: 14)),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WoodHeading(l10n.daily07),
        const SizedBox(height: 8),
        Center(child: PrizeWheel(key: _wheelKey, size: 220, onStopped: _onWheelStopped)),
        const SizedBox(height: 10),
        button,
      ],
    );
  }

  /// 簽到後看廣告再領一次。
  Future<void> _doubleCheckIn() async {
    if (_busy || !await _watchAd()) return;
    final coins = await _store.doubleCheckIn();
    if (coins == 0 || !mounted) return;
    widget.sounds.play(Sfx.coin);
    setState(() {});
    _toast(l10n.daily08(coins));
  }

  void _toast(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: CoinText(text), duration: const Duration(seconds: 2)));
  }

  Future<void> _checkIn() async {
    final coins = await _store.checkIn();
    if (coins == 0 || !mounted) return;
    widget.sounds.play(Sfx.coin);
    setState(() {});
    _toast(l10n.daily09(coins));
    await _askReminder();
    if (_store.checkInStreak == 7) await widget.reviews?.maybeAsk(ReviewMoment.checkInStreak);
  }

  /// 第一次簽到後問一次要不要每天提醒；iOS 預設開的安靜通知可以趁這時升級成一般通知。
  Future<void> _askReminder() => askReminder(context, _store, widget.reminders, upgradeQuiet: true);

  Future<void> _claimMonthCard() async {
    final coins = await _store.claimMonthCard();
    if (coins == 0 || !mounted) return;
    widget.sounds.play(Sfx.coin);
    setState(() {});
    _toast(l10n.daily14(coins));
  }

  Future<void> _claimAdFreeBonus() async {
    final coins = await _store.claimAdFreeBonus();
    if (coins == 0 || !mounted) return;
    widget.sounds.play(Sfx.coin);
    setState(() {});
    _toast(l10n.daily36(coins));
  }

  /// 夜市月卡的每日領取（有月卡才顯示）。
  Widget _monthCardRow() => _dailyBonusRow(
        key: const ValueKey('daily_month_card'),
        claimKey: const ValueKey('claim_month_card'),
        emoji: '📅',
        title: l10n.daily15,
        subtitle: l10n.daily16(monthCardDailyCoins, _store.monthCardDaysLeft),
        canClaim: _store.canClaimMonthCard,
        onClaim: _claimMonthCard,
      );

  /// 買了永久移除廣告的每日金幣（有買才顯示）。
  Widget _adFreeRow() => _dailyBonusRow(
        key: const ValueKey('daily_ad_free'),
        claimKey: const ValueKey('claim_ad_free'),
        emoji: '🚫',
        title: l10n.daily35,
        subtitle: l10n.daily37(removeAdsDailyCoins),
        canClaim: _store.canClaimAdFreeBonus,
        onClaim: _claimAdFreeBonus,
      );

  /// 每天可以領一次的付費獎勵（月卡、移除廣告）。
  Widget _dailyBonusRow({
    required Key key,
    required Key claimKey,
    required String emoji,
    required String title,
    required String subtitle,
    required bool canClaim,
    required VoidCallback onClaim,
  }) {
    return WoodRow(
      key: key,
      seed: title.length,
      glow: canClaim,
      icon: Text(emoji, style: const TextStyle(fontSize: 25)),
      title: title,
      lines: [CoinText(subtitle, style: WoodText.body)],
      action: canClaim ? _button(claimKey, l10n.daily17, onClaim) : Text(l10n.daily18, style: WoodText.done),
    );
  }

  Future<void> _claim(DailyTask task, {bool doubled = false}) async {
    if (doubled && (_busy || !await _watchAd())) return;
    if (!await _store.claimDaily(task, doubled: doubled) || !mounted) return;
    widget.sounds.play(Sfx.coin);
    setState(() {});
    _toast(l10n.daily19(task.coins * (doubled ? 2 : 1)));
  }

  Future<void> _openChest({bool doubled = false}) async {
    if (doubled && (_busy || !await _watchAd())) return;
    if (!await _store.openDailyChest(doubled: doubled) || !mounted) return;
    widget.sounds.play(Sfx.win);
    setState(() {});
    _toast(l10n.daily20(dailyChestCoins * (doubled ? 2 : 1), ItemType.luckyCat.emoji, ItemType.luckyCat.label));
  }

  /// 任務全部領完的寶箱：顯示進度，能開時發光。
  Widget _chestRow() {
    final total = _store.todayTasks.length;
    final claimed = _store.dailyTasksClaimed;
    final opened = _store.dailyChestOpened;
    final ready = _store.canOpenDailyChest;
    return WoodRow(
      key: const ValueKey('daily_chest'),
      seed: 31,
      glow: ready,
      icon: Text(opened ? '🎉' : '🎁', style: const TextStyle(fontSize: 27)),
      title: l10n.daily21,
      lines: [
        CoinText(
          opened
              ? l10n.daily22
              : l10n.daily23(claimed, total, dailyChestCoins, ItemType.luckyCat.emoji, ItemType.luckyCat.label),
          key: const ValueKey('daily_chest_text'),
          style: WoodText.body,
        ),
      ],
      action: opened
          ? Text(l10n.daily24, style: WoodText.done)
          : ready
              ? _claimButtons(
                  doubleKey: const ValueKey('daily_chest_double'),
                  onDouble: () => _openChest(doubled: true),
                  claimKey: const ValueKey('daily_chest_open'),
                  label: l10n.daily26,
                  onClaim: _openChest,
                )
              : null,
    );
  }

  /// 可以領的時候右邊的按鈕：看廣告 ×2（有廣告才有）在上面、直接領在下面。
  Widget _claimButtons({
    required Key doubleKey,
    required VoidCallback onDouble,
    required Key claimKey,
    required String label,
    required VoidCallback onClaim,
  }) =>
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.ads != null) ...[
            _button(doubleKey, l10n.daily25, _busy ? null : onDouble, gold: true),
            const SizedBox(height: 8),
          ],
          _button(claimKey, label, _busy ? null : onClaim),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final canCheckIn = _store.canCheckIn;
    final day = _store.nextCheckInDay; // 今天簽到後算第幾天
    return NightScaffold(
      title: l10n.daily27,
      titleStyle: WoodText.page,
      actions: [
        Padding(padding: const EdgeInsets.only(right: 16), child: Center(child: CoinBadge(coins: _store.coins)))
      ],
      child: AwningBody(
          child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          if (_store.monthCardActive) ...[
            _monthCardRow(),
            SizedBox(height: _store.adsRemoved ? 10 : 18),
          ],
          if (_store.adsRemoved) ...[
            _adFreeRow(),
            const SizedBox(height: 18),
          ],
          _wheelSection(),
          const SizedBox(height: 22),
          WoodHeading(l10n.daily28),
          const SizedBox(height: 8),
          WoodPanel(
            seed: 12,
            radius: 16,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      for (var i = 0; i < checkInRewards.length; i++) ...[
                        if (i > 0) const SizedBox(width: 4),
                        Expanded(child: _dayCell(i + 1, canCheckIn, day)),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  _button(
                    const ValueKey('check_in'),
                    canCheckIn ? l10n.daily29(checkInRewards[day - 1]) : l10n.daily30,
                    canCheckIn ? _checkIn : null,
                    big: true,
                  ),
                  if (widget.ads != null && _store.canDoubleCheckIn) ...[
                    const SizedBox(height: 10),
                    _button(
                      const ValueKey('check_in_double'),
                      '📺 ${l10n.daily31(checkInRewards[_store.checkInStreak - 1])}',
                      _busy ? null : _doubleCheckIn,
                      big: true,
                      gold: true,
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          WoodHeading(l10n.daily32),
          const SizedBox(height: 8),
          for (final task in DailyScreen.orderedTasks(_store)) ...[
            _taskRow(task),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 4),
          _chestRow(),
        ],
      )),
    );
  }

  /// 簽到日曆的一格：已簽到的天數打勾。
  Widget _dayCell(int d, bool canCheckIn, int day) {
    final done = canCheckIn ? d < day : d <= day;
    final today = canCheckIn && d == day;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: done ? StreetColors.green : Wood.plaque,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
            color: today ? StreetColors.gold : (done ? StreetColors.greenInk : Wood.plaqueEdge), width: today ? 3 : 2),
      ),
      child: Column(
        children: [
          Text('$d',
              style:
                  TextStyle(color: done ? StreetColors.cream : Wood.edge, fontSize: 11, fontWeight: FontWeight.w700)),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              done ? '✓' : '${checkInRewards[d - 1]}',
              style: TextStyle(color: done ? Colors.white : Wood.ink, fontSize: 13, fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }

  Widget _taskRow(DailyTask task) {
    final progress = _store.dailyProgress(task.id).clamp(0, task.target);
    final done = _store.isDailyDone(task);
    final claimed = _store.isDailyClaimed(task);
    return WoodRow(
      seed: task.description.length + task.target,
      title: task.description,
      lines: [CoinText(l10n.daily33(progress, task.target, task.coins), style: WoodText.body)],
      action: claimed
          ? Text(l10n.daily34, style: WoodText.done)
          : done
              ? _claimButtons(
                  doubleKey: ValueKey('daily_double_${task.id}'),
                  onDouble: () => _claim(task, doubled: true),
                  claimKey: ValueKey('daily_${task.id}'),
                  label: l10n.daily17,
                  onClaim: () => _claim(task),
                )
              : null,
    );
  }
}
