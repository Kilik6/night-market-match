import 'package:flutter/material.dart';

import '../game/stall_decor.dart';
import '../l10n/l10n.dart';
import '../services/progress_store.dart';
import 'coin.dart';
import 'home_buttons.dart';
import 'street_art.dart';

/// 攤位頁「裝潢」分頁的內容：三種位置（招牌／燈串／擺飾），點商品卡先在上面的攤位試擺，再決定要不要買。
/// 買過的永久擁有，可以隨時換或收起來。買過才看得到每件加多少人氣上限；同一套擺兩件才發現隱藏搭配。
class StallDecorPicker extends StatefulWidget {
  const StallDecorPicker({super.key, required this.store, required this.onTry, required this.onUsed, this.onPutAway});
  final ProgressStore store;

  /// 攤位要試擺什麼（null＝這個位置不擺）。
  final void Function(DecorSlot slot, StallDecor? decor) onTry;

  /// 換上了一件裝潢；[bought] 是剛買的。
  final void Function(StallDecor decor, {required bool bought}) onUsed;

  /// 收起一件裝潢（搭配加成可能少了）。
  final VoidCallback? onPutAway;

  @override
  State<StallDecorPicker> createState() => _StallDecorPickerState();
}

class _StallDecorPickerState extends State<StallDecorPicker> {
  ProgressStore get _store => widget.store;
  DecorSlot _slot = DecorSlot.sign;

  /// 選中的商品；剛打開分頁時是正在用的那件，沒有就不選。
  late StallDecor? _picked = _store.decorOn(_slot);
  bool _busy = false;

  void _openSlot(DecorSlot slot) {
    setState(() {
      _slot = slot;
      _picked = _store.decorOn(slot);
    });
    widget.onTry(slot, _picked);
  }

  void _pick(StallDecor decor) {
    setState(() => _picked = decor);
    widget.onTry(_slot, decor);
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    _busy = true;
    await action();
    _busy = false;
    if (mounted) setState(() {});
  }

  Future<void> _main(StallDecor decor) => _run(() async {
        final bought = !_store.ownedDecor.contains(decor);
        if (bought && !await _store.buyDecor(decor)) return;
        await _store.useDecor(decor);
        if (!mounted) return;
        widget.onTry(_slot, decor);
        widget.onUsed(decor, bought: bought);
      });

  Future<void> _putAway() => _run(() async {
        await _store.removeDecor(_slot);
        _picked = null;
        widget.onTry(_slot, null);
        widget.onPutAway?.call();
      });

  @override
  Widget build(BuildContext context) {
    final picked = _picked;
    final inUse = picked != null && _store.decorOn(_slot) == picked;
    final owned = picked != null && _store.ownedDecor.contains(picked);
    final canTap = picked != null && !inUse && (owned || _store.coins >= picked.price);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (final s in DecorSlot.values) ...[
              if (s.index > 0) const SizedBox(width: 8),
              Expanded(child: _tab(s)),
            ],
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            // 賽季限定的不能買，拿到了才出現
            for (final (i, d) in _slot.items.where((d) => d.buyable || _store.ownedDecor.contains(d)).indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(child: _card(d)),
            ],
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            if (inUse) ...[
              Expanded(
                child: StreetButton(
                  key: const ValueKey('decor_put_away'),
                  label: l10n.stall48,
                  color: StreetColors.shutter,
                  edge: StreetColors.ink,
                  onTap: _putAway,
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              flex: 2,
              child: StreetButton(
                key: const ValueKey('decor_main'),
                label: inUse ? l10n.stall47 : (owned || picked == null ? l10n.stall46 : l10n.stall45(picked.price)),
                color: owned ? StreetColors.green : const Color(0xFFF26A3A),
                edge: owned ? StreetColors.greenInk : StreetColors.redInk,
                onTap: canTap ? () => _main(picked) : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _bonusBox(),
      ],
    );
  }

  /// 裝潢加成和隱藏搭配：發現過的顯示名字和擺了幾件，還沒發現的是問號。
  Widget _bonusBox() {
    final found = _store.foundDecorSets;
    const ink = TextStyle(color: Wood.ink, fontSize: 13, fontWeight: FontWeight.w800);
    return Container(
      key: const ValueKey('decor_bonus'),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      decoration: BoxDecoration(
        color: Wood.plaque,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Wood.plaqueEdge, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.decorBonusNow(_store.stallStats.popularityCap, _store.stallDecorBonus),
              key: const ValueKey('decor_bonus_now'), style: ink.copyWith(fontSize: 14, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text(l10n.decorSetsHint(found.length, DecorSet.values.length), style: ink),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final (i, set) in DecorSet.values.indexed) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(child: _setChip(set, found.contains(set))),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _setChip(DecorSet set, bool found) {
    final shown = _store.decorSetShown(set);
    final done = shown >= set.pieces.length;
    return Container(
      key: ValueKey('decor_set_chip_${set.name}'),
      height: 44,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: done ? StreetColors.gold : (found ? const Color(0xFFFFFAEE) : const Color(0xFFE9DCC4)),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: done ? StreetColors.goldEdge : Wood.plaqueEdge, width: 1.5),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(found ? set.label : l10n.decorSetUnknown,
                style: TextStyle(
                    color: done ? StreetColors.goldInk : Wood.ink, fontSize: 13, fontWeight: FontWeight.w900)),
            Text(found ? '$shown/${set.pieces.length}' : l10n.decorSetLocked,
                style: TextStyle(
                    color: done ? StreetColors.goldInk : Wood.ink.withValues(alpha: 0.7),
                    fontSize: 11,
                    fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }

  Widget _tab(DecorSlot s) {
    final on = s == _slot;
    return PressScale(
      key: ValueKey('decor_tab_${s.name}'),
      onTap: () => _openSlot(s),
      child: Semantics(
        button: true,
        selected: on,
        child: Container(
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? StreetColors.gold : const Color(0xFFFFFAEE),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: on ? StreetColors.goldEdge : Wood.plaqueEdge, width: 2),
          ),
          child: Text(
            s.label,
            style: TextStyle(color: on ? StreetColors.goldInk : Wood.ink, fontSize: 15, fontWeight: FontWeight.w900),
          ),
        ),
      ),
    );
  }

  Widget _card(StallDecor d) {
    final picked = d == _picked;
    final owned = _store.ownedDecor.contains(d);
    final inUse = _store.decorOn(_slot) == d;
    return PressScale(
      key: ValueKey('decor_${d.name}'),
      onTap: () => _pick(d),
      child: Semantics(
        button: true,
        selected: picked,
        child: Container(
          height: 144,
          padding: const EdgeInsets.fromLTRB(6, 8, 6, 6),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFAEE),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: picked ? StreetColors.gold : Wood.plaqueEdge, width: picked ? 3.5 : 2),
          ),
          child: Column(
            children: [
              Expanded(child: Center(child: Image.asset(d.image, fit: BoxFit.contain, excludeFromSemantics: true))),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(d.label,
                    maxLines: 1, style: const TextStyle(color: Wood.ink, fontSize: 14, fontWeight: FontWeight.w900)),
              ),
              const SizedBox(height: 2),
              SizedBox(
                height: 20,
                child: inUse
                    ? Text(l10n.stall47,
                        style: const TextStyle(color: StreetColors.greenInk, fontSize: 13, fontWeight: FontWeight.w900))
                    : owned
                        ? const Icon(Icons.check_circle_rounded, color: StreetColors.green, size: 18)
                        : CoinText('🪙 ${d.price}',
                            style: const TextStyle(color: Wood.ink, fontSize: 13, fontWeight: FontWeight.w800)),
              ),
              // 買過才知道加多少人氣上限
              Text(owned ? l10n.decorCardBonus(d.bonus) : l10n.decorCardBonusHidden,
                  key: ValueKey('decor_bonus_${d.name}'),
                  style: TextStyle(
                      color: owned ? const Color(0xFFC2461E) : Wood.ink.withValues(alpha: 0.55),
                      fontSize: 12,
                      fontWeight: FontWeight.w900)),
            ],
          ),
        ),
      ),
    );
  }
}
