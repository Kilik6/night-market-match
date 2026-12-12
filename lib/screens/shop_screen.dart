import 'dart:async';

import 'package:flutter/material.dart';

import '../game/card_skins.dart';
import '../game/items.dart';
import '../game/wheel.dart';
import '../services/ad_service.dart';
import '../services/progress_store.dart';
import '../services/purchase_service.dart';
import '../services/sound_service.dart';
import '../services/store_purchase_service.dart';
import '../theme.dart';
import '../widgets/card_widget.dart';
import '../widgets/coin.dart';
import '../widgets/lanterns.dart';
import '../widgets/night_scaffold.dart';
import '../widgets/q_home_art.dart';
import '../widgets/restore_dialog.dart';
import '../l10n/l10n.dart';

/// 夜市商店：道具、裝備、卡背、儲值四個分頁。沒開放儲值的版本（[PurchaseService.open] 是 false）
/// 最後一頁改成「領金幣」，只有看廣告領金幣；連廣告都沒有的話就沒有這一頁。
class ShopScreen extends StatefulWidget {
  const ShopScreen({
    super.key,
    required this.store,
    required this.sounds,
    required this.purchases,
    this.initialTab = 0,
    this.ads,
  });

  /// 「裝備」分頁的位置（時間到的「強化裝備再挑戰」直接打開這一頁）。
  static const gearTab = 1;

  /// 「儲值」分頁的位置（首頁金幣旁的「＋」直接打開這一頁）。
  static const topUpTab = 3;

  /// 道具依價格由便宜到貴排列。
  static final sortedItems = [...ItemType.values]..sort((a, b) => a.price.compareTo(b.price));

  /// 裝備依第一級的價格由便宜到貴排列；一樣的話，升滿總價便宜的在前。
  /// 用固定的價格排序，升級後順序不會跳動。
  static final sortedGear = [...GearType.values]..sort((a, b) {
      final first = a.costs.first.compareTo(b.costs.first);
      if (first != 0) return first;
      int total(GearType t) => t.costs.fold(0, (sum, c) => sum + c);
      return total(a).compareTo(total(b));
    });

  /// 卡背：能用金幣買的依價格由便宜到貴（免費的紅燈籠在最前面），接著是新手禮包限定，只能靠成就取得的排在最後。
  static final sortedSkins = [
    ...cardSkins.where((s) => s.buyable).toList()..sort((a, b) => a.price.compareTo(b.price)),
    ...cardSkins.where((s) => s.packOnly),
    ...cardSkins.where((s) => s.achievementOnly),
  ];

  final ProgressStore store;
  final SoundService sounds;
  final PurchaseService purchases;
  final int initialTab;

  /// 看廣告領金幣用。沒給就不顯示這個選項。
  final AdService? ads;

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> with SingleTickerProviderStateMixin {
  ProgressStore get _store => widget.store;

  /// 有沒有開放儲值。
  bool get _open => widget.purchases.open;

  /// 最後一頁有東西可以顯示。
  bool get _hasTopUpTab => _open || widget.ads != null;

  late final TabController _tabs = TabController(
    length: _hasTopUpTab ? 4 : 3,
    vsync: this,
    initialIndex: _hasTopUpTab || widget.initialTab != ShopScreen.topUpTab ? widget.initialTab : 0,
  );

  /// 卡背列表：沒開放儲值時不顯示新手禮包的限定卡背（已經有的還是看得到）。
  List<CardSkin> get _skins => _open
      ? ShopScreen.sortedSkins
      : [
          for (final s in ShopScreen.sortedSkins)
            if (!s.packOnly || _store.ownedSkins.contains(s.id)) s
        ];

  /// 正在等商店回應，避免連點重複購買。
  bool _buying = false;

  /// 等 App Store／Google Play 回應時蓋在畫面上的提示（例如「付款處理中…」），null 表示不顯示。
  String? _waitingText;

  /// 付款、恢復購買期間鎖住按鈕並顯示等待提示，結束後收起。
  Future<T> _waitForStore<T>(String text, Future<T> Function() run) async {
    setState(() {
      _buying = true;
      _waitingText = text;
    });
    try {
      return await run();
    } finally {
      if (mounted) {
        setState(() {
          _buying = false;
          _waitingText = null;
        });
      }
    }
  }

  /// 晚到的付款（家長核准、上次沒處理完）在背景發放後，商店畫面跟著更新金幣和已購買狀態。
  StreamSubscription<String>? _deliveredLater;

  @override
  void initState() {
    super.initState();
    final purchases = widget.purchases;
    if (purchases is StorePurchaseService) {
      _deliveredLater = purchases.deliveredLater.listen((_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _deliveredLater?.cancel();
    _tabs.dispose();
    super.dispose();
  }

  void _toast(String text, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: CoinText(text), duration: const Duration(seconds: 3), action: action));
  }

  /// 金幣不夠：提示還差多少，旁邊可以直接去儲值（沒開放儲值時去看廣告領金幣）。
  /// 第一次金幣不夠、而且還沒買新手禮包時，改跳出新手禮包的推薦（只跳一次）。
  Future<void> _notEnough(int price) async {
    if (_open && !_store.starterPackBought && !_store.starterOfferShown) {
      await _store.setStarterOfferShown();
      if (!mounted) return;
      if (await _offerStarterPack() || !mounted) return;
    }
    _toast(
      l10n.shop01(price - _store.coins),
      action: _hasTopUpTab
          ? SnackBarAction(
              key: const ValueKey('go_top_up'),
              label: _open ? l10n.shop02 : l10n.shop03,
              textColor: NightColors.glow,
              onPressed: () => _tabs.animateTo(ShopScreen.topUpTab),
            )
          : null,
    );
  }

  /// 新手禮包推薦視窗。玩家按了購買回傳 true（不管付款有沒有成功，購買流程自己會提示）。
  Future<bool> _offerStarterPack() async {
    final skin = skinById(starterPackSkinId);
    final buy = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        key: const ValueKey('starter_offer'),
        backgroundColor: NightColors.paper,
        title: Text(l10n.shop43, style: const TextStyle(color: NightColors.ink, fontWeight: FontWeight.w800)),
        content: Row(
          children: [
            SizedBox(width: 44, height: 58, child: CardBack(skin: skin, width: 44)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.shop51, style: const TextStyle(color: NightColors.ink, height: 1.4)),
                  const SizedBox(height: 6),
                  CoinText(
                    l10n.shop13(starterPackCoins, starterPackItemsEach, skin.name),
                    style: const TextStyle(color: NightColors.ink, fontSize: 13, height: 1.4),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            key: const ValueKey('starter_offer_close'),
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.shop52, style: const TextStyle(color: NightColors.ink)),
          ),
          FilledButton(
            key: const ValueKey('starter_offer_buy'),
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: NightColors.lantern, foregroundColor: NightColors.paper),
            child: Text(_price(starterPackProductId), style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (buy != true || !mounted) return false;
    await _buyStarterPack();
    return true;
  }

  /// 商店的價格（依玩家地區），還沒載入時顯示預設的新台幣價格。
  String _price(String productId) => widget.purchases.price(productId) ?? defaultPriceLabel(productId);

  /// 依購買結果顯示提示；成功時回傳 true。
  bool _report(PurchaseResult result, String successText) {
    if (!mounted) return false;
    switch (result) {
      case PurchaseResult.success:
        widget.sounds.play(Sfx.coin);
        setState(() {});
        _toast(successText);
        return true;
      case PurchaseResult.cancelled:
        return false;
      case PurchaseResult.pending:
        _toast(l10n.shop04);
      case PurchaseResult.failed:
        _toast(l10n.shop05);
      case PurchaseResult.unavailable:
        _toast(l10n.shop06);
    }
    return false;
  }

  Future<void> _buyPack(CoinPack pack) async {
    if (_buying) return;
    final result = await _waitForStore(l10n.shop07, () => buyCoinPack(widget.purchases, _store, pack));
    if (!mounted) return;
    _report(result, l10n.shop08(pack.coins));
  }

  Future<void> _buyMonthCard() async {
    if (_buying) return;
    final result = await _waitForStore(l10n.shop07, () => buyMonthCard(widget.purchases, _store));
    if (!mounted) return;
    if (result == null) return; // 天數還很多，按鈕本來就是關的
    _report(result, l10n.shop09(monthCardInstantCoins, monthCardDailyCoins));
  }

  Future<void> _buyStarterPack() async {
    if (_buying) return;
    final result = await _waitForStore(l10n.shop07, () => buyStarterPack(widget.purchases, _store));
    if (!mounted) return;
    if (result == null) return;
    _report(result, l10n.shop10(starterPackCoins, starterPackItemsEach));
  }

  /// 新手禮包：限購一次，金幣、道具、限定卡背。
  Widget _starterPackCard() {
    final skin = skinById(starterPackSkinId);
    return Container(
      key: const ValueKey('starter_pack'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF7A1B1B), NightColors.card],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFFD43B), width: 2),
        boxShadow: [BoxShadow(color: const Color(0xFFFFD43B).withValues(alpha: 0.3), blurRadius: 18)],
      ),
      child: Row(
        children: [
          SizedBox(width: 44, height: 58, child: CardBack(skin: skin, width: 44)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(l10n.shop11,
                        style: TextStyle(color: Color(0xFFFFD43B), fontSize: 17, fontWeight: FontWeight.w800)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(color: NightColors.lantern, borderRadius: BorderRadius.circular(6)),
                      child: Text(l10n.shop12,
                          style: TextStyle(color: NightColors.paper, fontSize: 11, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                CoinText(
                  l10n.shop13(starterPackCoins, starterPackItemsEach, skin.name),
                  style: const TextStyle(color: NightColors.mist, fontSize: 13, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _buyButton(
              const ValueKey('buy_starter_pack'), _price(starterPackProductId), _buying ? null : _buyStarterPack),
        ],
      ),
    );
  }

  /// 看廣告領金幣：每天有次數限制。
  Future<void> _watchAdForCoins() async {
    final ads = widget.ads;
    if (ads == null || _buying || _store.shopAdCoinsLeft == 0) return;
    setState(() => _buying = true);
    widget.sounds.pauseMusic();
    final earned = await ads.showRewarded();
    widget.sounds.resumeMusic();
    if (!mounted) return;
    setState(() => _buying = false);
    if (!earned) {
      _toast(l10n.shop14);
      return;
    }
    final coins = await _store.claimShopAdCoins();
    if (!mounted || coins == 0) return;
    widget.sounds.play(Sfx.coin);
    setState(() {});
    _toast(l10n.shop15(coins));
  }

  Widget _adCoinsCard() {
    final left = _store.shopAdCoinsLeft;
    return _row(
      emoji: '📺',
      title: l10n.shop16,
      subtitle: left > 0 ? l10n.shop17(shopAdCoins, left) : l10n.shop18,
      action: _buyButton(const ValueKey('ad_coins'), l10n.shop19, left > 0 && !_buying ? _watchAdForCoins : null),
    );
  }

  /// 夜市月卡：說明、剩餘天數、購買／續購按鈕。
  Widget _monthCardCard() {
    final daysLeft = _store.monthCardDaysLeft;
    final canBuy = _store.canBuyMonthCard;
    return Container(
      key: const ValueKey('month_card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF5A2A1A), NightColors.card],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: NightColors.glow, width: 2),
        boxShadow: [BoxShadow(color: NightColors.glow.withValues(alpha: 0.25), blurRadius: 16)],
      ),
      child: Row(
        children: [
          const Text('📅', style: TextStyle(fontSize: 30)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 窄螢幕放不下時，「最划算」標籤換到下一行
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(l10n.shop20,
                        style: TextStyle(color: NightColors.glow, fontSize: 17, fontWeight: FontWeight.w800)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(color: NightColors.lantern, borderRadius: BorderRadius.circular(6)),
                      child: Text(l10n.shop21,
                          style: TextStyle(color: NightColors.paper, fontSize: 11, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                CoinText(
                  l10n.shop22(monthCardInstantCoins, monthCardDays, monthCardDailyCoins, monthCardTotalCoins),
                  style: const TextStyle(color: NightColors.mist, fontSize: 13, height: 1.4),
                ),
                if (daysLeft > 0) ...[
                  const SizedBox(height: 4),
                  Text(
                    canBuy ? l10n.shop23(daysLeft) : l10n.shop24(daysLeft, monthCardDays),
                    key: const ValueKey('month_card_days'),
                    style: const TextStyle(color: NightColors.jade, fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          _buyButton(
              const ValueKey('buy_month_card'), _price(monthCardProductId), _buying || !canBuy ? null : _buyMonthCard),
        ],
      ),
    );
  }

  Future<void> _buyRemoveAds() async {
    if (_buying || _store.adsRemoved) return;
    final result = await _waitForStore(l10n.shop07, () => buyRemoveAds(widget.purchases, _store));
    if (!mounted) return;
    _report(result, l10n.shop25);
  }

  Future<void> _restore() async {
    if (_buying || !await confirmRestore(context) || !mounted) return;
    final restored = await _waitForStore(l10n.shop26, () => restorePurchases(widget.purchases, _store));
    if (!mounted) return;
    _toast(restoreResultText(restored));
  }

  Future<void> _buyItem(ItemType type) async {
    if (!await _store.buyItem(type)) {
      if (mounted) _notEnough(type.price);
      return;
    }
    widget.sounds.play(Sfx.coin);
    if (mounted) setState(() {});
  }

  Future<void> _upgrade(GearType type) async {
    final cost = _store.upgradeCost(type);
    if (cost == null) return;
    if (!await _store.upgradeGear(type)) {
      if (mounted) _notEnough(cost);
      return;
    }
    widget.sounds.play(Sfx.coin);
    if (mounted) setState(() {});
  }

  Future<void> _onSkin(CardSkin skin) async {
    if (_store.ownedSkins.contains(skin.id)) {
      await _store.equipSkin(skin.id);
      widget.sounds.play(Sfx.flip);
      if (mounted) setState(() {});
      return;
    }
    if (skin.achievementOnly) {
      _toast(l10n.shop27(skin.name));
      return;
    }
    if (skin.packOnly) {
      _toast(l10n.shop28);
      _tabs.animateTo(ShopScreen.topUpTab);
      return;
    }
    if (_store.coins < skin.price) {
      _notEnough(skin.price);
      return;
    }
    final bought = await _store.buySkin(skin);
    if (!bought || !mounted) return;
    await _store.equipSkin(skin.id);
    widget.sounds.play(Sfx.coin);
    if (!mounted) return;
    setState(() {});
    _toast(l10n.shop29(skin.name));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: QColors.skyTop,
      appBar: AppBar(
        backgroundColor: QColors.skyTop,
        surfaceTintColor: Colors.transparent,
        foregroundColor: NightColors.paper,
        title: Text(l10n.shop30, style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(child: CoinBadge(key: const ValueKey('shop_coins'), coins: _store.coins)),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          labelColor: NightColors.glow,
          unselectedLabelColor: NightColors.mist,
          indicatorColor: NightColors.glow,
          tabs: [
            Tab(text: l10n.shop31),
            Tab(text: l10n.shop32),
            Tab(text: l10n.shop33),
            if (_hasTopUpTab) Tab(key: const ValueKey('tab_top_up'), text: _open ? l10n.shop34 : l10n.shop03),
          ],
        ),
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: QGameBackdrop(lights: false)),
          SafeArea(
            child: TabBarView(controller: _tabs, children: [
              _itemsTab(),
              _gearTab(),
              _skinsTab(),
              if (_hasTopUpTab)
                _open ? _topUpTab() : ListView(padding: const EdgeInsets.all(16), children: [_adCoinsCard()]),
            ]),
          ),
          if (_waitingText != null) Positioned.fill(child: _waitingOverlay(_waitingText!)),
        ],
      ),
    );
  }

  /// 等商店回應時的遮罩：擋住點擊，中間顯示轉圈和說明，讓玩家知道不是當掉。
  Widget _waitingOverlay(String text) {
    return ColoredBox(
      key: const ValueKey('store_waiting'),
      color: Colors.black54,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 22),
          decoration: BoxDecoration(color: NightColors.card, borderRadius: BorderRadius.circular(16)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: NightColors.glow),
              const SizedBox(height: 16),
              Text(text, style: const TextStyle(color: NightColors.paper, fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(l10n.shop35, style: TextStyle(color: NightColors.mist, fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row({required String emoji, required String title, required String subtitle, required Widget action}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: NightColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: NightColors.cardBorder, width: 2),
          boxShadow: const [BoxShadow(color: Color(0x59000000), blurRadius: 6, offset: Offset(0, 3))]),
      child: Row(
        children: [
          // 🪙 用自己畫的黃色金幣，其他維持 emoji
          emoji == CoinText.marker
              ? const SizedBox(width: 38, child: Center(child: CoinIcon(size: 32)))
              : Text(emoji, style: const TextStyle(fontSize: 30)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(color: NightColors.paper, fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                CoinText(subtitle, style: const TextStyle(color: NightColors.mist, fontSize: 13)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          action,
        ],
      ),
    );
  }

  Widget _buyButton(Key key, String label, VoidCallback? onPressed) {
    return FilledButton(
      key: key,
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: NightColors.glow,
        foregroundColor: NightColors.ink,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: CoinText(label, style: const TextStyle(fontWeight: FontWeight.w700)),
    );
  }

  Widget _itemsTab() {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: ShopScreen.sortedItems.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final type = ShopScreen.sortedItems[i];
        return _row(
          emoji: type.emoji,
          title: l10n.shop36(type.label, _store.itemCount(type)),
          subtitle: type.description,
          action: _buyButton(ValueKey('buy_${type.name}'), '🪙 ${type.price}', () => _buyItem(type)),
        );
      },
    );
  }

  Widget _gearTab() {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: ShopScreen.sortedGear.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final type = ShopScreen.sortedGear[i];
        final level = _store.gearLevel(type);
        final cost = _store.upgradeCost(type);
        final next = cost == null ? l10n.shop37 : l10n.shop38(type.effect(level + 1));
        return _row(
          emoji: type.emoji,
          title: '${type.label}${type.modeTag}  Lv.$level / ${type.maxLevel}',
          subtitle: level == 0 ? next : '${type.effect(level)}\n$next',
          action: cost == null
              ? Text(l10n.shop39, style: TextStyle(color: NightColors.jade, fontWeight: FontWeight.w700))
              : _buyButton(ValueKey('upgrade_${type.name}'), '🪙 $cost', () => _upgrade(type)),
        );
      },
    );
  }

  Widget _skinsTab() {
    final owned = _store.ownedSkins;
    final equipped = _store.equippedSkin;
    final skins = _skins;
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 0.62,
      ),
      itemCount: skins.length,
      itemBuilder: (context, i) {
        final skin = skins[i];
        final isOwned = owned.contains(skin.id);
        final isEquipped = skin.id == equipped;
        final String label;
        if (isEquipped) {
          label = l10n.shop40;
        } else if (isOwned) {
          label = l10n.shop41;
        } else if (skin.achievementOnly) {
          label = l10n.shop42;
        } else if (skin.packOnly) {
          label = l10n.shop43;
        } else {
          label = '🪙 ${skin.price}';
        }
        return InkWell(
          key: ValueKey('skin_${skin.id}'),
          borderRadius: BorderRadius.circular(12),
          onTap: isEquipped ? null : () => _onSkin(skin),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: NightColors.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isEquipped ? NightColors.glow : NightColors.cardBorder,
                width: 2,
              ),
            ),
            child: Column(
              children: [
                Expanded(
                  child: LayoutBuilder(builder: (context, c) {
                    final w = c.maxHeight * 3 / 4 < c.maxWidth ? c.maxHeight * 3 / 4 : c.maxWidth;
                    return Center(
                      child: SizedBox(
                        width: w,
                        height: w * 4 / 3,
                        child: Opacity(
                          opacity: isOwned ? 1 : 0.55,
                          child: CardBack(skin: skin, width: w),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 10),
                Text(skin.name, style: const TextStyle(color: NightColors.paper, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                CoinText(
                  label,
                  style: TextStyle(
                    color: isEquipped ? NightColors.jade : NightColors.glow,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// 儲值分頁：夜市月卡、永久移除廣告、六種金幣方案、恢復購買。
  Widget _topUpTab() {
    final removed = _store.adsRemoved;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (!_store.starterPackBought) ...[
          _starterPackCard(),
          const SizedBox(height: 12),
        ],
        if (widget.ads != null) ...[
          _adCoinsCard(),
          const SizedBox(height: 12),
        ],
        _monthCardCard(),
        const SizedBox(height: 12),
        Container(
          key: const ValueKey('remove_ads_card'),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: NightColors.card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: NightColors.glow, width: 2),
            boxShadow: [BoxShadow(color: NightColors.glow.withValues(alpha: 0.2), blurRadius: 16)],
          ),
          child: Row(
            children: [
              const Text('🚫', style: TextStyle(fontSize: 30)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.shop44,
                        style: TextStyle(color: NightColors.glow, fontSize: 17, fontWeight: FontWeight.w800)),
                    SizedBox(height: 2),
                    CoinText(l10n.shop50(removeAdsDailyCoins),
                        style: const TextStyle(color: NightColors.mist, fontSize: 13, height: 1.4)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              removed
                  ? Text(l10n.shop46,
                      key: ValueKey('remove_ads_owned'),
                      style: TextStyle(color: NightColors.jade, fontWeight: FontWeight.w700))
                  : _buyButton(
                      const ValueKey('buy_remove_ads'), _price(removeAdsProductId), _buying ? null : _buyRemoveAds),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Padding(
          padding: EdgeInsets.only(left: 4, bottom: 8),
          child: Text(l10n.shop47, style: TextStyle(color: NightColors.mist, fontSize: 13, letterSpacing: 1.5)),
        ),
        for (final pack in coinPacks) ...[
          // 金幣數量放在名稱下面，右邊只放價格，窄螢幕也放得下
          _row(
            emoji: pack.emoji,
            title: pack.name,
            subtitle:
                '🪙 ${pack.coins}・${pack.bonus >= 0.01 ? l10n.shopPackBonus((pack.bonus * 100).round()) : l10n.shopPackBasic}',
            action: _buyButton(ValueKey('pack_${pack.id}'), _price(pack.id), _buying ? null : () => _buyPack(pack)),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 6),
        Text(
          l10n.shop48,
          style: TextStyle(color: NightColors.mist, fontSize: 12, height: 1.5),
        ),
        const SizedBox(height: 10),
        Center(
          child: TextButton.icon(
            key: const ValueKey('restore'),
            onPressed: _buying ? null : _restore,
            icon: const Icon(Icons.restore_rounded, color: NightColors.mist),
            label: Text(l10n.shop49, style: TextStyle(color: NightColors.mist)),
          ),
        ),
      ],
    );
  }
}
