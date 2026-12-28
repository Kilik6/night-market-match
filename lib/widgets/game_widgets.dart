import 'package:flutter/material.dart';

import '../theme.dart';
import 'coin.dart';
import 'result_frame.dart';
import '../l10n/l10n.dart';

/// 結算視窗的選項。
enum ResultChoice { primary, watchAd, leave, upgrade }

/// 道具列的一格：圖示、名稱、數量（或「廣告」標籤）。
class ItemTile extends StatelessWidget {
  const ItemTile({super.key, required this.emoji, required this.label, required this.badge, required this.onTap});

  final String emoji;
  final String label;
  final String badge;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onTap == null ? 0.4 : 1,
      child: Material(
        color: NightColors.stall,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Column(
              children: [
                Text(emoji, style: const TextStyle(fontSize: 20)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label, style: const TextStyle(color: NightColors.paper, fontSize: 11)),
                ),
                Text(badge, style: const TextStyle(color: NightColors.glow, fontSize: 11, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 有「廣告」標籤的按鈕，讓玩家一眼看出按了會播廣告。
class AdButton extends StatelessWidget {
  const AdButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.onPaper = false,
    this.fill,
    this.prominent = false,
  });

  final String label;
  final VoidCallback? onPressed;

  /// 放在米色結果視窗上時改用深一點的顏色。
  final bool onPaper;

  /// 按鈕底色；沒指定就是透明（只有外框）。
  final Color? fill;

  /// 黃色實心的主要按鈕樣式（過關視窗的「看廣告，金幣 ×2」），「廣告」標籤照樣顯示。
  final bool prominent;

  /// 廣告按鈕的文字樣式，時間到視窗的其他按鈕也用一樣的字。
  static const adLabelStyle = TextStyle(fontSize: 15, fontWeight: FontWeight.w500);

  @override
  Widget build(BuildContext context) {
    if (prominent) {
      return FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: NightColors.glow,
          foregroundColor: NightColors.ink,
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              // 和時間到視窗的廣告標籤一樣：深黃底、淺色字
              decoration: BoxDecoration(color: const Color(0xFFA2580A), borderRadius: BorderRadius.circular(4)),
              child: Text(l10n.widgets01, style: TextStyle(fontSize: 11, color: NightColors.paper)),
            ),
            const SizedBox(width: 8),
            // 深黃色字（和原本廣告按鈕同色）
            Flexible(
              child: Text(label,
                  style: const TextStyle(color: Color(0xFFA2580A), fontWeight: FontWeight.w700, fontSize: 16)),
            ),
          ],
        ),
      );
    }
    final color = onPaper ? const Color(0xFFA2580A) : NightColors.glow;
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: fill,
        foregroundColor: color,
        disabledForegroundColor: color.withValues(alpha: 0.4),
        side: BorderSide(color: onPressed == null ? color.withValues(alpha: 0.3) : color, width: 1.5),
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: onPressed == null ? color.withValues(alpha: 0.4) : color,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              l10n.widgets01,
              style: TextStyle(fontSize: 11, color: onPaper ? NightColors.paper : NightColors.ink),
            ),
          ),
          const SizedBox(width: 8),
          // 有底色的（時間到、大胃王收攤視窗最上面那顆）用粗體，比較顯眼
          Flexible(
              child:
                  Text(label, style: fill != null ? adLabelStyle.copyWith(fontWeight: FontWeight.w700) : adLabelStyle)),
        ],
      ),
    );
  }
}

/// 過關／時間到的結果視窗，菜單紙風格。關閉時回傳玩家的選擇。
class ResultDialog extends StatelessWidget {
  const ResultDialog({
    super.key,
    required this.title,
    required this.lines,
    required this.primaryLabel,
    required this.leaveLabel,
    this.adLabel,
    this.stars,
    this.emphasizeAd = false,
    this.upgradeLabel,
    this.upgradeHint,
    this.onShare,
    this.onShareImage,
    this.emphasisLine,
    this.closeConfirm,
    this.primaryAsLink = false,
    this.scoreDecor,
    this.tipLabel,
  });

  /// 成績下面一行可以點的小提示（例如「金幣夠買卡背了」），點了回傳 [ResultChoice.upgrade]。
  final String? tipLabel;

  /// 有廣告按鈕時，繼續的選項改成廣告下面一行小字連結（不搶看廣告的鋒頭）；
  /// 沒有廣告時照舊是黃色實心大按鈕。
  final bool primaryAsLink;

  /// 成績紙卡旁的裝飾（左邊、左下、右下），沒給就用小吃圖。撈金魚放金魚。
  final List<Widget>? scoreDecor;

  /// 右上角 X 直接關閉、不確認（離開不會損失任何東西時用）。
  static const closeWithoutAsking = (ask: false, title: '', lines: <String>[], cancel: '', leave: '');

  /// 廣告下面的小字連結：深黃粗體加箭頭。
  Widget _link(BuildContext context, String label) => TextButton(
        key: const ValueKey('dialog_primary'),
        onPressed: () => Navigator.of(context).pop(ResultChoice.primary),
        style: TextButton.styleFrom(
          foregroundColor: const Color(0xFF8A4E1C),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          minimumSize: const Size(0, 40),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: CoinText(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF8A4E1C), fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
            const Icon(Icons.chevron_right_rounded, size: 20, color: Color(0xFF8A4E1C)),
          ],
        ),
      );

  /// 有給的話右上角多一個 X，這時下面不再顯示離開的按鈕。
  /// [ask] 為 true 時按 X 先跳確認框（[lines] 每行一段說明），確定才關閉；false 就直接關閉。
  /// 關閉都回傳 [ResultChoice.leave]。
  final ({bool ask, String title, List<String> lines, String cancel, String leave})? closeConfirm;

  /// [lines] 裡要放大加粗的那一行（總分）；null 就都一樣大。
  final int? emphasisLine;

  /// 有給的話多一個「分享成績」按鈕（按了不會關閉視窗），帶入按鈕的位置給 iPad 的分享選單用。
  final void Function(Rect? origin)? onShare;

  /// 有給的話「分享成績」旁邊再多一個「分享圖片」（每日挑戰：分享成績是文字方格，圖片另外分享）。
  final void Function(Rect? origin)? onShareImage;

  final String title;
  final List<String> lines;

  /// 繼續的按鈕（下一攤、再吃一輪）；null 就不顯示（每日挑戰一天只能玩一次）。
  final String? primaryLabel;
  final String leaveLabel;
  final String? adLabel;
  final int? stars;

  /// 時間到的視窗用：廣告按鈕排第一個（淺黃底、深黃字和外框），其他兩個按鈕改成黃色外框。
  /// 沒有廣告選項時照一般樣式。
  final bool emphasizeAd;

  /// 「強化裝備再挑戰」選項；沒給就不顯示。
  final String? upgradeLabel;

  /// 依這一局情況給的裝備建議，顯示在按鈕上方。
  final String? upgradeHint;

  /// 時間到視窗的廣告按鈕底色。
  static const adFill = Color(0xFFFFE08A);

  static const _shape = RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(10)));
  static const _padding = EdgeInsets.symmetric(vertical: 12);

  /// 黃色外框、不填滿的按鈕。
  Widget _outlined(Key? key, String label, VoidCallback onPressed) => OutlinedButton(
        key: key,
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: NightColors.ink,
          side: const BorderSide(color: NightColors.glow, width: 2),
          padding: _padding,
          shape: _shape,
        ),
        // 跟廣告按鈕一樣的字，不要太粗
        child: Text(label, style: AdButton.adLabelStyle),
      );

  /// 「強化裝備再挑戰」：黃色外框加扳手圖示。
  Widget _upgradeButton(BuildContext context) => OutlinedButton.icon(
        key: const ValueKey('dialog_upgrade'),
        onPressed: () => Navigator.of(context).pop(ResultChoice.upgrade),
        style: OutlinedButton.styleFrom(
          foregroundColor: NightColors.ink,
          side: const BorderSide(color: NightColors.glow, width: 2),
          padding: _padding,
          shape: _shape,
        ),
        icon: const Icon(Icons.build_rounded, size: 18, color: Color(0xFFA2580A)),
        label: Text(upgradeLabel!, style: AdButton.adLabelStyle),
      );

  /// 分享按鈕：帶入按鈕的位置給 iPad 的分享選單用。
  Widget _shareButton(Key key, IconData icon, String label, void Function(Rect? origin) onTap) => Builder(
        builder: (buttonContext) => TextButton.icon(
          key: key,
          onPressed: () {
            final box = buttonContext.findRenderObject() as RenderBox?;
            onTap(box == null ? null : box.localToGlobal(Offset.zero) & box.size);
          },
          // 緊湊一點，不要在紙卡和按鈕之間佔太多高度（點擊區仍有 36 高）
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            minimumSize: const Size(0, 36),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.compact,
          ),
          icon: Icon(icon, size: 17, color: const Color(0xFFA2580A)),
          label: Text(label, style: const TextStyle(color: Color(0xFFA2580A), fontWeight: FontWeight.w700)),
        ),
      );

  /// 按右上角 X：需要的話先問要不要離開，確定才關閉結算視窗。
  Future<void> _confirmClose(BuildContext context) async {
    final confirm = closeConfirm!;
    final leave = !confirm.ask ||
        await showDialog<bool>(
              context: context,
              builder: (_) => _CloseConfirmDialog(
                title: confirm.title,
                lines: confirm.lines,
                cancel: confirm.cancel,
                leave: confirm.leave,
              ),
            ) ==
            true;
    if (leave && context.mounted) Navigator.of(context).pop(ResultChoice.leave);
  }

  @override
  Widget build(BuildContext context) {
    final adFirst = emphasizeAd && adLabel != null;
    final upgrade = upgradeLabel != null;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 30, vertical: 24),
      child: ResultFrame(
        title: title,
        onClose: closeConfirm == null ? null : () => _confirmClose(context),
        closeLabel: l10n.widgets05,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, ResultFrame.ribbonHeight / 2 + 14, 18, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 成績、成就、建議放在可以捲動的區域；小螢幕內容太多時捲動，下面的按鈕永遠看得到、點得到
              Flexible(
                child: _OverflowScroll(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ResultScoreCard(
                        decor: scoreDecor,
                        header: stars == null
                            ? null
                            : Text(
                                '${'★' * stars!}${'☆' * (3 - stars!)}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Color(0xFFD9A21B), fontSize: 30, letterSpacing: 6),
                              ),
                        rows: [
                          for (var i = 0; i < lines.length; i++)
                            CoinText(
                              lines[i],
                              textAlign: TextAlign.center,
                              style: i == emphasisLine
                                  ? const TextStyle(
                                      color: Color(0xFF4A2410), fontSize: 26, fontWeight: FontWeight.w900, height: 1.2)
                                  : const TextStyle(
                                      color: NightColors.ink, fontSize: 16, fontWeight: FontWeight.w600, height: 1.4),
                            ),
                        ],
                      ),
                      if (upgrade && upgradeHint != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          key: const ValueKey('upgrade_hint'),
                          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                          decoration: BoxDecoration(
                            color: adFill.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('💡', style: TextStyle(fontSize: 16)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: CoinText(upgradeHint!,
                                    style: const TextStyle(color: NightColors.ink, fontSize: 13, height: 1.5)),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (tipLabel case final tip?) ...[
                        const SizedBox(height: 10),
                        Material(
                          color: const Color(0xFFFFF1C9),
                          borderRadius: BorderRadius.circular(10),
                          child: InkWell(
                            key: const ValueKey('dialog_tip'),
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => Navigator.of(context).pop(ResultChoice.upgrade),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(12, 9, 6, 9),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: CoinText(tip,
                                        style: const TextStyle(
                                            color: Color(0xFF8A4E1C), fontSize: 14, fontWeight: FontWeight.w800, height: 1.35)),
                                  ),
                                  const Icon(Icons.chevron_right_rounded, color: Color(0xFF8A4E1C)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (onShare != null) ...[
                        const SizedBox(height: 2),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 4,
                          children: [
                            _shareButton(
                                const ValueKey('dialog_share'), Icons.ios_share_rounded, l10n.widgets02, onShare!),
                            if (onShareImage != null)
                              _shareButton(const ValueKey('dialog_share_image'), Icons.image_outlined, l10n.widgets04,
                                  onShareImage!),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              if (adFirst) ...[
                AdButton(
                  key: const ValueKey('dialog_ad'),
                  label: adLabel!,
                  onPaper: true,
                  // 淺黃底：深黃字放在亮黃底上對比太低，用淺一點的黃字才看得清楚
                  fill: adFill,
                  onPressed: () => Navigator.of(context).pop(ResultChoice.watchAd),
                ),
                const SizedBox(height: 10),
                if (upgrade) ...[
                  _upgradeButton(context),
                  const SizedBox(height: 10),
                ],
                if (primaryLabel != null && primaryAsLink) ...[
                  Center(child: _link(context, primaryLabel!)),
                  const SizedBox(height: 4),
                ] else if (primaryLabel != null) ...[
                  _outlined(null, primaryLabel!, () => Navigator.of(context).pop(ResultChoice.primary)),
                  const SizedBox(height: 10),
                ],
                if (closeConfirm == null)
                  _outlined(
                      const ValueKey('dialog_leave'), leaveLabel, () => Navigator.of(context).pop(ResultChoice.leave)),
                const SizedBox(height: 8),
              ] else ...[
                // 有廣告時（過關的金幣 ×2）看廣告是黃色實心的主要按鈕，繼續的按鈕改成深黃外框；
                // 沒有廣告時繼續的按鈕是黃色實心
                if (adLabel != null) ...[
                  AdButton(
                    key: const ValueKey('dialog_ad'),
                    label: adLabel!,
                    onPaper: true,
                    prominent: true,
                    onPressed: () => Navigator.of(context).pop(ResultChoice.watchAd),
                  ),
                  const SizedBox(height: 10),
                ],
                if (upgrade) ...[
                  _upgradeButton(context),
                  const SizedBox(height: 10),
                ],
                if (primaryLabel == null) ...[
                  // 沒有繼續的按鈕時，回到首頁就是主要按鈕（右上角有 X 時不顯示）
                  if (closeConfirm == null)
                    FilledButton(
                      key: const ValueKey('dialog_leave'),
                      onPressed: () => Navigator.of(context).pop(ResultChoice.leave),
                      style: FilledButton.styleFrom(
                        backgroundColor: NightColors.glow,
                        foregroundColor: NightColors.ink,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: Text(leaveLabel, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    ),
                ] else if (adLabel != null && primaryAsLink)
                  Center(child: _link(context, primaryLabel!))
                else if (adLabel != null)
                  OutlinedButton(
                    key: const ValueKey('dialog_primary'),
                    onPressed: () => Navigator.of(context).pop(ResultChoice.primary),
                    style: OutlinedButton.styleFrom(
                      // 深黃外框、深色字
                      foregroundColor: NightColors.ink,
                      side: const BorderSide(color: Color(0xFFA2580A), width: 1.5),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: Text(primaryLabel!, style: AdButton.adLabelStyle),
                  )
                else
                  FilledButton(
                    key: const ValueKey('dialog_primary'),
                    onPressed: () => Navigator.of(context).pop(ResultChoice.primary),
                    style: FilledButton.styleFrom(
                      backgroundColor: NightColors.glow,
                      foregroundColor: NightColors.ink,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: Text(primaryLabel!, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  ),
                if (primaryLabel != null && closeConfirm == null) ...[
                  const SizedBox(height: 4),
                  TextButton(
                    key: const ValueKey('dialog_leave'),
                    onPressed: () => Navigator.of(context).pop(ResultChoice.leave),
                    child: Text(leaveLabel, style: const TextStyle(color: NightColors.ink)),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// 按結算視窗右上角 X 跳出的確認框：跟結算視窗同風格的小卡片，
/// 粉圓體標題、置中說明，左邊咖啡色外框「離開」、右邊黃色實心「再看看」。
class _CloseConfirmDialog extends StatelessWidget {
  const _CloseConfirmDialog({required this.title, required this.lines, required this.cancel, required this.leave});

  final String title;
  final List<String> lines;
  final String cancel;
  final String leave;

  static const _brown = Color(0xFF8A5A3B);
  static const _shape = RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(12)));

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      child: GlowCard(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: FittedBox(fit: BoxFit.scaleDown, child: OutlinedTitle(title))),
              const SizedBox(height: 10),
              for (final line in lines)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: CoinText(
                    line,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: NightColors.ink, fontSize: 15, height: 1.5),
                  ),
                ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: const ValueKey('close_confirm'),
                      onPressed: () => Navigator.of(context).pop(true),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _brown,
                        side: const BorderSide(color: _brown, width: 1.5),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: _shape,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(leave, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      key: const ValueKey('close_cancel'),
                      onPressed: () => Navigator.of(context).pop(false),
                      style: FilledButton.styleFrom(
                        backgroundColor: NightColors.glow,
                        foregroundColor: NightColors.ink,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: _shape,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(cancel, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 結算視窗的捲動區域：上下照常裁切，左右放寬，小吃裝飾才不會被切掉。
class _OverflowScroll extends StatelessWidget {
  const _OverflowScroll({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRect(
        clipper: const HorizontalOverflowClipper(60),
        child: SingleChildScrollView(clipBehavior: Clip.none, child: child),
      );
}

/// 翻開全部牌讓玩家記位置的秒數（夜市走透透開局、大胃王和每日挑戰開局都一樣）。
const previewMemorizeSeconds = 5;

/// 翻錯時，從翻開第二張到兩張牌開始蓋回去的時間（含翻牌動畫），讓玩家看清楚兩張牌。
const mismatchHideDelay = Duration(milliseconds: 1500);

/// 翻牌記憶時，等牌翻開（和進畫面的換頁動畫）跑完才開始倒數，讓玩家看滿秒數。
const previewStartDelay = Duration(milliseconds: 800);

/// 開局記牌時的提示條：「記住所有卡牌！」和倒數數字橫排成一條。
/// 蓋在牌桌上方的資訊列上（記牌時不扣時間，不用看），不擋到要記的牌，牌桌大小也不會變。
class PreviewHint extends StatelessWidget {
  const PreviewHint({super.key, required this.secondsLeft, this.height = 60});

  final int secondsLeft;

  /// 提示條的高度；給 [double.infinity] 就填滿要蓋住的那一塊。
  final double height;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return Container(
      key: const ValueKey('preview_hint'),
      height: height,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: NightColors.paper,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: NightColors.glow, width: 2),
        boxShadow: [BoxShadow(color: NightColors.glow.withValues(alpha: 0.35), blurRadius: 16)],
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.widgets03,
              style: TextStyle(color: NightColors.ink, fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 2),
            ),
            const SizedBox(width: 14),
            // 每換一個數字就重建，從大縮回正常大小
            TweenAnimationBuilder<double>(
              key: ValueKey(secondsLeft),
              tween: Tween(begin: reduceMotion ? 1 : 1.6, end: 1),
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutBack,
              builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
              child: Text(
                '$secondsLeft',
                key: const ValueKey('preview_seconds'),
                style: const TextStyle(
                  color: Color(0xFFC0392B),
                  fontSize: 34,
                  height: 1.1,
                  fontWeight: FontWeight.w900,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
