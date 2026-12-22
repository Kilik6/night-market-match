import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../services/ad_service.dart';
import '../services/progress_store.dart';
import '../services/sound_service.dart';
import 'stall_dialog.dart';
import 'street_art.dart';

/// 開一局大胃王或撈金魚要用一張遊戲券：有券直接用掉；沒有就問要花金幣買還是看廣告換。
/// 拿到券並用掉回傳 true；玩家取消、金幣不夠又不看廣告回傳 false。
Future<bool> usePlayTicket(BuildContext context, ProgressStore store, AdService ads, SoundService sounds) async {
  if (await store.usePlayTicket()) return true;
  if (!context.mounted) return false;
  if (!await _getTicket(context, store, ads, sounds, PlayTicketDialog(store: store))) return false;
  return store.usePlayTicket();
}

/// 先買一張遊戲券放著（撈金魚攤的遊戲券格子），回傳有沒有拿到。
Future<bool> buyPlayTicket(BuildContext context, ProgressStore store, AdService ads, SoundService sounds) =>
    _getTicket(context, store, ads, sounds, PlayTicketDialog(store: store, title: l10n.ticket04, face: null));

/// 跳出買券視窗，用金幣買或看廣告換一張。
Future<bool> _getTicket(
    BuildContext context, ProgressStore store, AdService ads, SoundService sounds, PlayTicketDialog dialog) async {
  final choice = await showDialog<_TicketChoice>(context: context, builder: (context) => dialog);
  switch (choice) {
    case _TicketChoice.buy:
      if (!await store.buyPlayTicket()) return false;
      sounds.play(Sfx.coin);
    case _TicketChoice.ad:
      sounds.pauseMusic();
      final bool earned;
      try {
        earned = await ads.showRewarded();
      } finally {
        sounds.resumeMusic();
      }
      if (!earned) {
        if (context.mounted) _toast(context, l10n.shop14);
        return false;
      }
      if (!await store.addPlayTicketByAd()) return false;
    case null:
      return false;
  }
  return true;
}

/// 還沒開始玩就離開：退回遊戲券並提示。
Future<void> refundPlayTicket(BuildContext context, ProgressStore store) async {
  if (await store.refundPlayTicket() && context.mounted) _toast(context, l10n.ticket10);
}

void _toast(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text), duration: const Duration(seconds: 2)));

enum _TicketChoice { buy, ad }

/// 遊戲券用完時跳出來的小視窗。
class PlayTicketDialog extends StatelessWidget {
  const PlayTicketDialog({super.key, required this.store, this.title, this.face = 'assets/street/player_panic.png'});
  final ProgressStore store;

  /// 沒給是「遊戲券用完了」。
  final String? title;

  /// 標題旁的表情；先買起來放著時不用慌張的臉。
  final String? face;

  @override
  Widget build(BuildContext context) {
    final canBuy = store.coins >= ProgressStore.playTicketCoins;
    final adsLeft = store.adPlayTicketsLeft;
    return StallDialog(
      title: title ?? l10n.ticket01,
      face: face,
      actions: [
        StallDialogButton(
            key: const ValueKey('ticket_cancel'),
            label: l10n.ticket02,
            primary: false,
            onTap: () => Navigator.of(context).pop()),
        StallDialogButton(
          key: const ValueKey('ticket_buy'),
          label: l10n.ticket03(ProgressStore.playTicketCoins),
          onTap: canBuy ? () => Navigator.of(context).pop(_TicketChoice.buy) : null,
        ),
      ],
      children: [
        TicketStrip(label: l10n.ticket04, price: '🪙 ${ProgressStore.playTicketCoins}'),
        const SizedBox(height: 14),
        StallDialogNote(l10n.ticket05(ProgressStore.freePlayTicketsPerDay, store.coins) +
            (canBuy || adsLeft <= 0 ? '' : '\n${l10n.ticket06}')),
        const SizedBox(height: 12),
        StreetButton(
          key: const ValueKey('ticket_ad'),
          label: adsLeft > 0 ? l10n.ticket07(adsLeft) : l10n.ticket08,
          color: const Color(0xFFF2A53A),
          edge: const Color(0xFF8A4F0A),
          height: 46,
          fontSize: 17,
          onTap: adsLeft > 0 ? () => Navigator.of(context).pop(_TicketChoice.ad) : null,
        ),
      ],
    );
  }
}
