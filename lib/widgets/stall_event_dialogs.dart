import 'dart:async';

import 'package:flutter/material.dart';

import '../services/sound_service.dart';
import '../game/night_market_data.dart';
import '../game/stall_event.dart';
import '../l10n/l10n.dart';
import 'coin.dart';
import 'home_buttons.dart';
import 'street_art.dart';

Widget _panel({required Key key, required List<Widget> children}) => Dialog(
      key: key,
      backgroundColor: StreetColors.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: StreetColors.panelBorder, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
        child: Column(mainAxisSize: MainAxisSize.min, children: children),
      ),
    );

const _title = TextStyle(color: StreetColors.gold, fontSize: 22, fontWeight: FontWeight.w900);
const _body = TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800, height: 1.4);

Widget _okButton(BuildContext context, {String key = 'event_ok'}) => SizedBox(
      width: double.infinity,
      child: StreetButton(
        key: ValueKey(key),
        label: l10n.event07,
        color: StreetColors.gold,
        edge: StreetColors.goldEdge,
        textColor: StreetColors.goldInk,
        onTap: () => Navigator.of(context).pop(),
      ),
    );

/// 網紅、觀光團的通知（已經生效，只是告訴玩家）。
Future<void> showStallEventNotice(BuildContext context, StallEvent event, {int portions = 0, int coins = 0}) =>
    showDialog<void>(
      context: context,
      builder: (context) => _panel(
        key: ValueKey('event_${event.name}'),
        children: [
          Text(event == StallEvent.influencer ? l10n.event08 : l10n.event10, style: _title),
          const SizedBox(height: 12),
          CoinText(
            switch (event) {
              StallEvent.influencer => l10n.event09,
              _ when coins > 0 && portions < StallEventRules.tourPortions =>
                l10n.event38(StallEventRules.tourPortions, portions, coins),
              _ when coins > 0 => l10n.event11(portions, coins),
              _ => l10n.event12,
            },
            textAlign: TextAlign.center,
            style: _body,
          ),
          const SizedBox(height: 18),
          _okButton(context),
        ],
      ),
    );

/// 警察來了：限時把小吃全點掉收進推車。結束後在同一個框裡顯示結果，按「好」關掉。
/// 成功呼叫 [onEscaped]、失敗呼叫 [onCaught]（回傳沒收多少）。回傳有沒有躲過。
Future<bool> showPoliceGame(
  BuildContext context, {
  required List<Food> menu,
  required int seconds,
  required Future<void> Function() onEscaped,
  required Future<int> Function() onCaught,
  SoundService? sounds,
}) async {
  final escaped = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => PopScope(
      canPop: false,
      child: _PoliceGame(menu: menu, seconds: seconds, onEscaped: onEscaped, onCaught: onCaught, sounds: sounds),
    ),
  );
  return escaped ?? false;
}

class _PoliceGame extends StatefulWidget {
  const _PoliceGame(
      {required this.menu, required this.seconds, required this.onEscaped, required this.onCaught, this.sounds});
  final List<Food> menu;
  final SoundService? sounds;
  final int seconds;
  final Future<void> Function() onEscaped;
  final Future<int> Function() onCaught;

  @override
  State<_PoliceGame> createState() => _PoliceGameState();
}

class _PoliceGameState extends State<_PoliceGame> with SingleTickerProviderStateMixin {
  late final _timer = AnimationController(vsync: this, duration: Duration(seconds: widget.seconds));
  late final List<Food> _items = [
    for (var i = 0; i < StallEventRules.policeItems; i++)
      (widget.menu.isEmpty ? foods : widget.menu)[i % (widget.menu.isEmpty ? foods.length : widget.menu.length)],
  ];
  final Set<int> _packed = {};

  /// 結果：null 還在玩；true 躲過；false 被抓。
  bool? _escaped;
  int _taken = 0;

  /// 上一次播滴答時還剩幾秒（整數），每少一秒「滴、答」交替一聲。
  late int _tickedAt = widget.seconds;

  void _tick() {
    if (_escaped != null) return;
    final left = (widget.seconds * (1 - _timer.value)).ceil();
    if (left >= _tickedAt || left <= 0) return;
    _tickedAt = left;
    widget.sounds?.play(left.isOdd ? Sfx.hurry : Sfx.hurryTock);
  }

  @override
  void initState() {
    super.initState();
    _timer.addListener(_tick);
    _timer.forward().whenCompleteOrCancel(() {
      if (mounted && _escaped == null && _timer.isCompleted) _finish(false);
    });
  }

  @override
  void dispose() {
    _timer.dispose();
    super.dispose();
  }

  Future<void> _finish(bool escaped) async {
    if (_escaped != null) return;
    _timer.stop();
    setState(() => _escaped = escaped);
    if (escaped) {
      await widget.onEscaped();
    } else {
      final taken = await widget.onCaught();
      if (mounted) setState(() => _taken = taken);
    }
  }

  void _pack(int i) {
    if (_escaped != null || _packed.contains(i)) return;
    widget.sounds?.play(Sfx.flip);
    setState(() => _packed.add(i));
    if (_packed.length == _items.length) _finish(true);
  }

  @override
  Widget build(BuildContext context) {
    final escaped = _escaped;
    if (escaped != null) {
      return _panel(
        key: ValueKey(escaped ? 'police_escaped' : 'police_caught'),
        children: [
          Text(escaped ? l10n.event03 : l10n.event05, style: _title),
          const SizedBox(height: 12),
          CoinText(
            escaped ? l10n.event04(StallEventRules.escapeReward) : l10n.event06(_taken),
            textAlign: TextAlign.center,
            style: _body,
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: StreetButton(
              key: const ValueKey('event_ok'),
              label: l10n.event07,
              color: StreetColors.gold,
              edge: StreetColors.goldEdge,
              textColor: StreetColors.goldInk,
              onTap: () => Navigator.of(context).pop(escaped),
            ),
          ),
        ],
      );
    }
    return _panel(
      key: const ValueKey('police_game'),
      children: [
        Text(l10n.event01, style: _title),
        const SizedBox(height: 4),
        Text(l10n.event02(_items.length), textAlign: TextAlign.center, style: _body),
        const SizedBox(height: 12),
        AnimatedBuilder(
          animation: _timer,
          builder: (context, _) => ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              key: const ValueKey('police_timer'),
              value: 1 - _timer.value,
              minHeight: 10,
              color: StreetColors.red,
              backgroundColor: const Color(0xFF241D47),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final (i, f) in _items.indexed)
              AnimatedScale(
                scale: _packed.contains(i) ? 0 : 1,
                duration: const Duration(milliseconds: 180),
                child: InkWell(
                  key: ValueKey('police_item_$i'),
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _pack(i),
                  child: Container(
                    width: 72,
                    height: 72,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Wood.plaque,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Wood.plaqueEdge, width: 2),
                    ),
                    child: f.image != null
                        ? Image.asset(f.image!, excludeFromSemantics: true)
                        : FittedBox(child: Text(f.emoji)),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
