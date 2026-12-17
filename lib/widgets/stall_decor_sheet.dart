import 'package:flutter/material.dart';

import '../game/stall_decor.dart';
import '../l10n/l10n.dart';
import '../services/progress_store.dart';
import 'coin.dart';
import 'home_buttons.dart';
import 'street_art.dart';

/// 裝潢攤位的視窗：三個分頁（招牌／燈串／擺飾），點商品卡先在上面的攤位試擺，再決定要不要買。
/// 買過的永久擁有，可以隨時換或收起來。
class StallDecorSheet extends StatefulWidget {
  const StallDecorSheet({super.key, required this.store, required this.onTry, required this.onUsed});
  final ProgressStore store;

  /// 攤位要試擺什麼（null＝這個位置不擺）。
  final void Function(DecorSlot slot, StallDecor? decor) onTry;

  /// 換上了一件裝潢；[bought] 是剛買的。
  final void Function(StallDecor decor, {required bool bought}) onUsed;

  @override
  State<StallDecorSheet> createState() => _StallDecorSheetState();
}

class _StallDecorSheetState extends State<StallDecorSheet> {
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
      });

  @override
  Widget build(BuildContext context) {
    final picked = _picked;
    final inUse = picked != null && _store.decorOn(_slot) == picked;
    final owned = picked != null && _store.ownedDecor.contains(picked);
    final canTap = picked != null && !inUse && (owned || _store.coins >= picked.price);
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
                for (final (i, d) in _slot.items.indexed) ...[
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
            color: on ? StreetColors.gold : StreetColors.night,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: on ? StreetColors.goldEdge : StreetColors.panelBorder, width: 2),
          ),
          child: Text(
            s.label,
            style:
                TextStyle(color: on ? StreetColors.goldInk : Colors.white, fontSize: 15, fontWeight: FontWeight.w900),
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
          height: 128,
          padding: const EdgeInsets.fromLTRB(6, 8, 6, 6),
          decoration: BoxDecoration(
            color: Wood.plaque,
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
            ],
          ),
        ),
      ),
    );
  }
}
