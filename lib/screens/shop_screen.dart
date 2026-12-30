import 'dart:async';

import 'package:flutter/material.dart';

import '../game/balloon_shop.dart';
import '../game/pinball_shop.dart';
import '../game/ring_shop.dart';
import '../game/fish_shop.dart';
import '../game/game_booth.dart';
import '../game/season.dart';
import '../game/card_skins.dart';
import '../game/items.dart';
import '../game/wheel.dart';
import '../services/ad_service.dart';
import '../services/progress_store.dart';
import '../services/purchase_service.dart';
import '../services/sound_service.dart';
import '../services/store_purchase_service.dart';
import '../theme.dart';
import '../game/stall_decor.dart';
import '../game/stall_unlock.dart';
import '../widgets/booth_art.dart';
import '../widgets/card_widget.dart';
import '../widgets/coin.dart';
import '../widgets/goldfish_art.dart' show NetIcon;
import '../widgets/home_buttons.dart';
import '../widgets/lanterns.dart';
import '../widgets/night_scaffold.dart';
import '../widgets/q_home_art.dart';
import '../widgets/restore_dialog.dart';
import '../widgets/stall_dialog.dart' show TicketIcon;
import '../widgets/street_art.dart';
import '../widgets/wood_list.dart';
import '../l10n/l10n.dart';

/// 夜市商店分兩層：
/// - 商店本身（[stall] 是 null）：「夜市攤位」和「儲值」兩個分頁，攤位分頁裡點一攤進下一層。
///   沒開放儲值的版本（[PurchaseService.open] 是 false）儲值改成「領金幣」，只有看廣告領金幣；連廣告都沒有就沒有這一頁。
/// - 記憶翻牌攤（[ShopStall.cards]）：道具、裝備、卡背三個分頁；撈金魚攤（[ShopStall.goldfish]）：撈金魚的道具。
///   在攤位裡要儲值時，回到商店的儲值分頁。
class ShopScreen extends StatefulWidget {
  const ShopScreen({
    super.key,
    required this.store,
    required this.sounds,
    required this.purchases,
    this.initialTab = 0,
    this.ads,
    this.stall,
  });

  /// 商店：「夜市攤位」分頁的位置。
  static const stallsTab = 0;

  /// 商店：「儲值」分頁的位置（首頁金幣旁的「＋」直接打開這一頁）。
  static const topUpTab = 1;

  /// 記憶翻牌攤裡各分頁的位置。
  static const itemsTab = 0;
  static const gearTab = 1;
  static const skinsTab = 2;

  /// 記憶翻牌攤關掉時回傳這個：回到商店後切到儲值分頁。
  static const goTopUp = 'go_top_up';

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

  /// 卡背：能用金幣買的依價格由便宜到貴（免費的紅燈籠在最前面），接著是新手禮包限定、賽季限定，
  /// 只能靠成就取得的排在最後。
  static final sortedSkins = [
    ...cardSkins.where((s) => s.buyable).toList()..sort((a, b) => a.price.compareTo(b.price)),
    ...cardSkins.where((s) => s.packOnly),
    ...cardSkins.where((s) => s.seasonOnly),
    ...cardSkins.where((s) => s.achievementOnly),
    ...cardSkins.where((s) => s.upcoming),
  ];

  final ProgressStore store;
  final SoundService sounds;
  final PurchaseService purchases;
  final int initialTab;

  /// 看廣告領金幣用。沒給就不顯示這個選項。
  final AdService? ads;

  /// 哪一攤；null 是商店本身（夜市攤位、儲值）。
  final ShopStall? stall;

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
    length: switch (widget.stall) {
      ShopStall.cards => 3,
      ShopStall.goldfish => 3,
      ShopStall.decor => DecorSlot.values.length,
      ShopStall.balloons || ShopStall.rings || ShopStall.pinball => 3,
      null => _hasTopUpTab ? 2 : 1,
    },
    vsync: this,
    initialIndex: switch (widget.stall) {
      ShopStall.cards => widget.initialTab,
      ShopStall.goldfish => 0,
      ShopStall.decor => 0,
      ShopStall.balloons || ShopStall.rings || ShopStall.pinball => 0,
      null => _hasTopUpTab ? widget.initialTab : ShopScreen.stallsTab,
    },
  );

  /// 去儲值：在商店就切到儲值分頁；在記憶翻牌攤就回到商店再切過去。
  void _goTopUp() {
    // 「金幣不夠」的提示條會留在畫面上幾秒，離開商店後才按「去儲值」就什麼都不做
    if (!mounted) return;
    if (widget.stall != null) {
      Navigator.of(context).pop(ShopScreen.goTopUp);
    } else {
      _tabs.animateTo(ShopScreen.topUpTab);
    }
  }

  /// 打開一攤（記憶翻牌攤、撈金魚攤），回來時更新金幣；在裡面按了去儲值就切到儲值分頁。
  Future<void> _openStall(ShopStall stall) async {
    // 撈金魚道具：撈金魚攤開幕前先不賣，免得買了用不到
    if (stall == ShopStall.goldfish && !_store.boothOpen(GameBooth.goldfish)) {
      return _toast(l10n.boothLocked(GameBooth.goldfish.level));
    }
    // 射氣球攤的東西：攤位開張前先不賣
    if (stall == ShopStall.balloons && !_store.boothOpen(GameBooth.balloons)) {
      return _toast(l10n.boothLocked(GameBooth.balloons.level));
    }
    if (stall == ShopStall.rings && !_store.boothOpen(GameBooth.rings)) {
      return _toast(l10n.boothLocked(GameBooth.rings.level));
    }
    if (stall == ShopStall.pinball && !_store.boothOpen(GameBooth.pinball)) {
      return _toast(l10n.boothLocked(GameBooth.pinball.level));
    }
    if (stall == ShopStall.decor) {
      // 攤位裝潢：要先開攤位、攤車升到解鎖等級
      if (!_store.stallOpened) return _toast(l10n.shopDecorNoStall);
      if (!_store.stallFeatureOpen(StallFeature.decor)) {
        return _toast(l10n.unlockLocked(StallFeature.decor.level, StallFeature.decor.label));
      }
      await _store.markDecorDotSeen();
      if (!mounted) return;
    }
    widget.sounds.play(Sfx.flip);
    final result = await Navigator.of(context).push(MaterialPageRoute<Object?>(
      builder: (_) => ShopScreen(
        store: widget.store,
        sounds: widget.sounds,
        purchases: widget.purchases,
        ads: widget.ads,
        stall: stall,
      ),
    ));
    if (!mounted) return;
    setState(() {});
    if (result == ShopScreen.goTopUp && _hasTopUpTab) _tabs.animateTo(ShopScreen.topUpTab);
  }

  /// 卡背列表：沒開放儲值時不顯示新手禮包的限定卡背；賽季限定只在那一季顯示（已經有的都看得到）。
  List<CardSkin> get _skins => [
        for (final s in ShopScreen.sortedSkins)
          if (_store.ownedSkins.contains(s.id) ||
              ((_open || !s.packOnly) && (!s.seasonOnly || _isThisSeason(s))))
            s
      ];

  /// 這款賽季限定卡背是不是這一季的（這個月沒有賽季就都不是）。
  bool _isThisSeason(CardSkin skin) {
    final now = _store.season;
    return now != null && ScoreSeason.ofSkin(skin.id)?.id == now.id;
  }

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
      // 開 App 時沒網路就還沒有商品和價格，進商店時再載入一次
      purchases.ensureLoaded().then((_) {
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
              onPressed: _goTopUp,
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

  /// 招牌重置券：有開放內購用真錢買，沒開放的版本用金幣買。
  Future<void> _buyRenameTicket() async {
    if (_buying) return;
    if (_open) {
      final result = await _waitForStore(l10n.shop07, () => buyRenameTicket(widget.purchases, _store));
      if (mounted) _report(result, l10n.rename08);
      return;
    }
    if (!await _store.buyRenameTicketWithCoins()) {
      if (mounted) _notEnough(ProgressStore.renameTicketCoins);
      return;
    }
    widget.sounds.play(Sfx.coin);
    if (mounted) setState(() {});
  }

  /// 攤位裝潢：沒買過就買下並換上；買過的換上。
  Future<void> _onDecor(StallDecor decor) async {
    final owned = _store.ownedDecor.contains(decor);
    if (!owned && !await _store.buyDecor(decor)) {
      if (mounted) _notEnough(decor.price);
      return;
    }
    await _store.useDecor(decor);
    await _store.markDecorDotSeen();
    widget.sounds.play(owned ? Sfx.flip : Sfx.coin);
    if (!mounted) return;
    setState(() {});
    _toast(owned ? l10n.shopDecorUsed(decor.label) : l10n.shopDecorBought(decor.label));
  }

  Future<void> _buyFishItem(FishItem item) async {
    if (!await _store.buyFishItem(item)) {
      if (mounted) _notEnough(item.price);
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
    if (skin.seasonOnly) {
      final season = ScoreSeason.ofSkin(skin.id);
      if (season != null) {
        _toast(season.id == _store.season?.id
            ? l10n.seasonSkinHow(season.title, SeasonTier.skin.score ~/ 10000)
            : l10n.seasonSkinOver(season.title));
      }
      return;
    }
    if (skin.upcoming) {
      _toast(l10n.skinUpcomingToast(skin.name));
      return;
    }
    if (!_store.skinStallReady(skin)) {
      _toast(l10n.skinStallLockedToast(skin.stallLevel!, skin.name));
      return;
    }
    if (skin.packOnly) {
      _toast(l10n.shop28);
      _goTopUp();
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
        title: Text(
            switch (widget.stall) {
              ShopStall.cards => l10n.street04,
              ShopStall.goldfish => l10n.shop55,
              ShopStall.decor => l10n.shopDecorStall,
              ShopStall.balloons => l10n.shopBalloonStall,
              ShopStall.rings => l10n.shopRingStall,
              ShopStall.pinball => l10n.shopPinballStall,
              null => l10n.shop30,
            },
            style: WoodText.page),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(child: CoinBadge(key: const ValueKey('shop_coins'), coins: _store.coins)),
          ),
        ],
        bottom: TabBar(
                controller: _tabs,
                labelColor: StreetColors.gold,
                labelStyle: WoodText.tab,
                unselectedLabelStyle: WoodText.tabOff,
                dividerColor: Colors.transparent,
                unselectedLabelColor: NightColors.mist,
                indicatorColor: StreetColors.gold,
                indicatorWeight: 4,
                tabs: [
                  if (widget.stall == ShopStall.cards) ...[
                    Tab(text: l10n.shop31),
                    Tab(text: l10n.shop32),
                    Tab(
                      key: const ValueKey('tab_skins'),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [Text(l10n.shop33), const SizedBox(width: 4), _bonusTag(dot: _store.skinAffordable)],
                      ),
                    ),
                  ] else if (widget.stall == ShopStall.decor) ...[
                    for (final slot in DecorSlot.values) Tab(key: ValueKey('tab_decor_${slot.name}'), text: slot.label),
                  ] else if (widget.stall == ShopStall.goldfish) ...[
                    Tab(text: l10n.shop31),
                    Tab(key: const ValueKey('tab_fish_gear'), text: l10n.shop32),
                    Tab(
                      key: const ValueKey('tab_net_skins'),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [Text(l10n.netSkinTab), const SizedBox(width: 4), _bonusTag(dot: false)],
                      ),
                    ),
                  ] else if (widget.stall == ShopStall.rings || widget.stall == ShopStall.pinball) ...[
                    Tab(text: l10n.shop31),
                    Tab(key: ValueKey('tab_${widget.stall!.name}_gear'), text: l10n.shop32),
                    Tab(
                      key: ValueKey('tab_${widget.stall!.name}_skins'),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [Text(l10n.dartSkinTab), const SizedBox(width: 4), _bonusTag(dot: false)],
                      ),
                    ),
                  ] else if (widget.stall == ShopStall.balloons) ...[
                    Tab(text: l10n.shop31),
                    Tab(text: l10n.shop32),
                    Tab(
                      key: const ValueKey('tab_dart_skins'),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [Text(l10n.dartSkinTab), const SizedBox(width: 4), _bonusTag(dot: false)],
                      ),
                    ),
                  ] else ...[
                    Tab(key: const ValueKey('tab_stalls'), text: l10n.shop53),
                    if (_hasTopUpTab) Tab(key: const ValueKey('tab_top_up'), text: _open ? l10n.shop34 : l10n.shop03),
                  ],
                ],
              ),
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: QGameBackdrop(lights: false)),
          Positioned.fill(
            child: AwningBody(
                child: SafeArea(
              top: false,
              child: TabBarView(controller: _tabs, children: [
                if (widget.stall == ShopStall.cards) ...[
                  _itemsTab(),
                  _gearTab(),
                  _skinsTab(),
                ] else if (widget.stall == ShopStall.goldfish) ...[
                  _fishItemsTab(),
                  _fishGearTab(),
                  _netSkinsTab(),
                ] else if (widget.stall == ShopStall.decor) ...[
                  for (final slot in DecorSlot.values) _decorTab(slot),
                ] else if (widget.stall == ShopStall.balloons) ...[
                  _balloonItemsTab(),
                  _balloonGearTab(),
                  _dartSkinsTab(),
                ] else if (widget.stall == ShopStall.rings) ...[
                  _ringItemsTab(),
                  _ringGearTab(),
                  _ringSkinsTab(),
                ] else if (widget.stall == ShopStall.pinball) ...[
                  _pinballItemsTab(),
                  _pinballGearTab(),
                  _marbleSkinsTab(),
                ]
                else ...[
                  _stallsTab(),
                  if (_hasTopUpTab)
                    _open
                        ? _topUpTab()
                        : ListView(
                            padding: const EdgeInsets.all(16),
                            children: [_renameTicketRow(), const SizedBox(height: 12), _adCoinsCard()],
                          ),
                ],
              ]),
            )),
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

  /// 一件商品：木板，左邊圓盤放圖示，右邊按鈕。
  Widget _row(
      {Key? key,
      String emoji = '',
      Widget? icon,
      required String title,
      required String subtitle,
      required Widget action}) {
    return WoodRow(
      key: key,
      seed: title.length * 7 + emoji.hashCode % 5,
      // 有自己畫的圖示用 [icon]；🪙 用黃色金幣，其他維持 emoji
      icon: icon ??
          (emoji == CoinText.marker ? const CoinIcon(size: 30) : Text(emoji, style: const TextStyle(fontSize: 25))),
      title: title,
      lines: [CoinText(subtitle, style: WoodText.body)],
      action: action,
    );
  }

  /// 立體按鈕：用金幣買的是金色，其他（真錢、看廣告）是綠色。
  Widget _buyButton(Key key, String label, VoidCallback? onPressed) {
    final coins = label.contains(CoinText.marker);
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 72, maxWidth: 112),
      child: IntrinsicWidth(
        child: StreetButton(
          key: key,
          label: label,
          onTap: onPressed,
          color: coins ? StreetColors.gold : StreetColors.green,
          edge: coins ? StreetColors.goldEdge : StreetColors.greenInk,
          textColor: coins ? StreetColors.goldInk : Colors.white,
        ),
      ),
    );
  }

  /// 夜市攤位：每一攤賣自己的東西。
  Widget _stallsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 順序跟夜市街一樣：自己的攤位（裝潢）、翻牌攤、撈金魚、射氣球、套圈圈、彈珠台
        _stallCard(ShopStall.decor, l10n.shopDecorStall, _decorStallNote),
        const SizedBox(height: 12),
        _stallCard(ShopStall.cards, l10n.street04, l10n.shop54),
        const SizedBox(height: 12),
        _stallCard(ShopStall.goldfish, l10n.shop55,
            _store.boothOpen(GameBooth.goldfish) ? l10n.shop56 : l10n.boothLocked(GameBooth.goldfish.level)),
        const SizedBox(height: 12),
        _stallCard(ShopStall.balloons, l10n.shopBalloonStall,
            _store.boothOpen(GameBooth.balloons) ? l10n.shopBalloonNote : l10n.boothLocked(GameBooth.balloons.level)),
        const SizedBox(height: 12),
        _stallCard(ShopStall.rings, l10n.shopRingStall,
            _store.boothOpen(GameBooth.rings) ? l10n.shopRingNote : l10n.boothLocked(GameBooth.rings.level)),
        const SizedBox(height: 12),
        _stallCard(ShopStall.pinball, l10n.shopPinballStall,
            _store.boothOpen(GameBooth.pinball) ? l10n.shopPinballNote : l10n.boothLocked(GameBooth.pinball.level)),
        // 招牌重置券放在金幣攤；沒有金幣攤分頁的版本才放這裡
        if (!_hasTopUpTab) ...[
          const SizedBox(height: 12),
          _renameTicketRow(),
        ],
      ],
    );
  }

  /// 招牌重置券（金幣攤第一個；從改店名「去商店買」會直接打開金幣攤）。
  Widget _renameTicketRow() => _row(
        icon: const TicketIcon(),
        title: l10n.shop36(l10n.rename06, _store.renameTickets),
        subtitle: _open ? l10n.rename09 : l10n.rename07,
        action: _buyButton(const ValueKey('buy_rename_ticket'), renameTicketPriceLabel(widget.purchases),
            _buying ? null : _buyRenameTicket),
      );

  Widget _stallCard(ShopStall stall, String title, String subtitle) {
    return PressScale(
      key: ValueKey('shop_${stall.name}_stall'),
      onTap: () => _openStall(stall),
      child: WoodPanel(
        seed: stall.index + 3,
        radius: 18,
        depth: 5,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
          child: Row(
            children: [
              DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Wood.outline, width: 2.5),
                ),
                child: stall == ShopStall.decor ? _DecorStallPicture(_store.stallLevel) : _StreetStallPicture(stall),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(title, style: WoodText.title.copyWith(fontSize: 21)),
                          // 記憶翻牌攤賣卡背：標「加成」，買得起新卡背時亮紅點
                          if (stall == ShopStall.cards) ...[
                            const SizedBox(width: 8),
                            _bonusTag(dot: _store.skinAffordable),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Wood.plaque,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Wood.plaqueEdge, width: 1.2),
                      ),
                      child: Text(subtitle, style: WoodText.body),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const WoodArrow(),
            ],
          ),
        ),
      ),
    );
  }

  /// 「加成」小標籤：提醒卡背有金幣加成；[dot] 時右上角加紅點（有買得起的新卡背）。
  Widget _bonusTag({required bool dot}) => Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            key: const ValueKey('skin_bonus_tag'),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(color: StreetColors.red, borderRadius: BorderRadius.circular(6)),
            child: Text(l10n.skinBonusTag,
                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900, height: 1.3)),
          ),
          if (dot)
            Positioned(
              top: -4,
              right: -4,
              child: Container(
                key: const ValueKey('skin_bonus_dot'),
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: const Color(0xFFFF2D2D),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
              ),
            ),
        ],
      );

  /// 攤位裝潢那一格的小字：還沒開放時寫怎麼解鎖。
  String get _decorStallNote {
    if (!_store.stallOpened) return '🔒 ${l10n.shopDecorNoStall}';
    if (!_store.stallFeatureOpen(StallFeature.decor)) {
      return '🔒 ${l10n.unlockLocked(StallFeature.decor.level, StallFeature.decor.label)}';
    }
    return l10n.shopDecorNote;
  }

  /// 攤位裝潢的一個位置（招牌、燈串、擺飾）：便宜的在前。買過才看得到加多少人氣上限。
  Widget _decorTab(DecorSlot slot) {
    final owned = _store.ownedDecor;
    // 賽季限定的不能買，拿到了才列出來
    final decors = StallDecor.values.where((d) => d.slot == slot && (d.buyable || owned.contains(d))).toList()
      ..sort((a, b) => a.price.compareTo(b.price));
    final on = _store.decorOn(slot);
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: decors.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final d = decors[i];
        final has = owned.contains(d);
        return _row(
          key: ValueKey('shop_decor_${d.name}'),
          icon: Image.asset(d.image, width: 44, height: 44, fit: BoxFit.contain),
          title: d.label,
          subtitle: has ? l10n.decorCardBonus(d.bonus) : l10n.decorCardBonusHidden,
          action: _buyButton(
            ValueKey('buy_decor_${d.name}'),
            d == on ? l10n.shop40 : (has ? l10n.shop41 : '🪙 ${d.price}'),
            d == on ? null : () => _onDecor(d),
          ),
        );
      },
    );
  }

  /// 撈金魚攤：一次性道具。
  Widget _fishItemsTab() {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: FishItem.values.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final item = FishItem.values[i];
        return _row(
          emoji: item.emoji,
          title: l10n.shop36(item.label, _store.fishItemCount(item)),
          subtitle: item.description,
          action: _buyButton(ValueKey('buy_fish_${item.name}'), '🪙 ${item.price}', () => _buyFishItem(item)),
        );
      },
    );
  }

  Widget _fishGearTab() {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: FishGear.values.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final gear = FishGear.values[i];
        final level = _store.fishGearLevel(gear);
        final cost = _store.fishGearCost(gear);
        final next = cost == null ? l10n.shop37 : l10n.shop38(gear.effect(level + 1));
        return _row(
          emoji: gear.emoji,
          title: '${gear.label}  Lv.$level / ${gear.maxLevel}',
          subtitle: level == 0 ? next : '${gear.effect(level)}\n$next',
          action: cost == null
              ? Text(l10n.shop39, style: WoodText.done)
              : _buyButton(ValueKey('upgrade_fish_${gear.name}'), '🪙 $cost', () => _upgradeFishGear(gear)),
        );
      },
    );
  }

  Widget _netSkinsTab() {
    final owned = _store.ownedNetSkins;
    final equipped = _store.equippedNetSkin;
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: netSkins.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final skin = netSkins[i];
        final Widget action;
        if (skin.id == equipped) {
          action = Text(l10n.shop40, key: ValueKey('net_skin_${skin.id}_used'), style: WoodText.done);
        } else if (owned.contains(skin.id)) {
          action = _buyButton(ValueKey('equip_net_${skin.id}'), l10n.shop41, () => _onNetSkin(skin));
        } else {
          action = _buyButton(ValueKey('buy_net_${skin.id}'), '🪙 ${skin.price}', () => _onNetSkin(skin));
        }
        return _row(
          key: ValueKey('net_skin_${skin.id}'),
          icon: NetIcon(torn: false, size: 34, skin: skin),
          title: skin.name,
          subtitle: skin.perkPercent > 0 ? '✨ ${l10n.netSkinPerk(skin.perkPercent)}' : l10n.netSkinNoPerk,
          action: action,
        );
      },
    );
  }

  Future<void> _upgradeFishGear(FishGear gear) async {
    final cost = _store.fishGearCost(gear);
    if (cost == null) return;
    if (!await _store.upgradeFishGear(gear)) {
      if (mounted) _notEnough(cost);
      return;
    }
    widget.sounds.play(Sfx.coin);
    if (mounted) setState(() {});
  }

  Future<void> _onNetSkin(NetSkin skin) async {
    if (_store.ownedNetSkins.contains(skin.id)) {
      await _store.equipNetSkin(skin.id);
      widget.sounds.play(Sfx.flip);
    } else {
      if (!await _store.buyNetSkin(skin)) {
        if (mounted) _notEnough(skin.price);
        return;
      }
      widget.sounds.play(Sfx.coin);
    }
    if (mounted) setState(() {});
  }

  Widget _balloonItemsTab() {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: BalloonItem.values.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final item = BalloonItem.values[i];
        return _row(
          emoji: item.emoji,
          title: l10n.shop36(item.label, _store.balloonItemCount(item)),
          subtitle: item.description,
          action: _buyButton(ValueKey('buy_balloon_${item.name}'), '🪙 ${item.price}', () => _buyBalloonItem(item)),
        );
      },
    );
  }

  Widget _balloonGearTab() {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: BalloonGear.values.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final gear = BalloonGear.values[i];
        final level = _store.balloonGearLevel(gear);
        final cost = _store.balloonGearCost(gear);
        final next = cost == null ? l10n.shop37 : l10n.shop38(gear.effect(level + 1));
        return _row(
          emoji: gear.emoji,
          title: '${gear.label}  Lv.$level / ${gear.maxLevel}',
          subtitle: level == 0 ? next : '${gear.effect(level)}\n$next',
          action: cost == null
              ? Text(l10n.shop39, style: WoodText.done)
              : _buyButton(ValueKey('upgrade_balloon_${gear.name}'), '🪙 $cost', () => _upgradeBalloonGear(gear)),
        );
      },
    );
  }

  Widget _dartSkinsTab() {
    final owned = _store.ownedDartSkins;
    final equipped = _store.equippedDartSkin;
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: dartSkins.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final skin = dartSkins[i];
        final Widget action;
        if (skin.id == equipped) {
          action = Text(l10n.shop40, key: ValueKey('dart_skin_${skin.id}_used'), style: WoodText.done);
        } else if (owned.contains(skin.id)) {
          action = _buyButton(ValueKey('equip_dart_${skin.id}'), l10n.shop41, () => _onDartSkin(skin));
        } else {
          action = _buyButton(ValueKey('buy_dart_${skin.id}'), '🪙 ${skin.price}', () => _onDartSkin(skin));
        }
        return _row(
          key: ValueKey('dart_skin_${skin.id}'),
          icon: SizedBox(
            width: 30,
            height: 44,
            child: CustomPaint(painter: DartIconPainter(skin: skin)),
          ),
          title: skin.name,
          subtitle: skin.perkPercent > 0 ? '✨ ${l10n.dartSkinPerk(skin.perkPercent)}' : l10n.dartSkinNoPerk,
          action: action,
        );
      },
    );
  }

  // ---------- 套圈圈攤、彈珠台攤（跟射氣球攤一樣三個分頁） ----------

  Widget _boothItemsTab<T>({
    required List<T> items,
    required String Function(T) key,
    required String Function(T) emoji,
    required String Function(T) label,
    required String Function(T) description,
    required int Function(T) price,
    required int Function(T) count,
    required Future<bool> Function(T) buy,
  }) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final item = items[i];
        return _row(
          emoji: emoji(item),
          title: l10n.shop36(label(item), count(item)),
          subtitle: description(item),
          action: _buyButton(ValueKey(key(item)), '🪙 ${price(item)}', () async {
            if (!await buy(item)) {
              if (mounted) _notEnough(price(item));
              return;
            }
            widget.sounds.play(Sfx.coin);
            if (mounted) setState(() {});
          }),
        );
      },
    );
  }

  Widget _boothGearTab<T>({
    required List<T> gears,
    required String Function(T) key,
    required String Function(T) emoji,
    required String Function(T) label,
    required int Function(T) maxLevel,
    required String Function(T, int) effect,
    required int Function(T) level,
    required int? Function(T) cost,
    required Future<bool> Function(T) upgrade,
  }) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: gears.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final gear = gears[i];
        final lv = level(gear);
        final c = cost(gear);
        final next = c == null ? l10n.shop37 : l10n.shop38(effect(gear, lv + 1));
        return _row(
          emoji: emoji(gear),
          title: '${label(gear)}  Lv.$lv / ${maxLevel(gear)}',
          subtitle: lv == 0 ? next : '${effect(gear, lv)}\n$next',
          action: c == null
              ? Text(l10n.shop39, style: WoodText.done)
              : _buyButton(ValueKey(key(gear)), '🪙 $c', () async {
                  if (!await upgrade(gear)) {
                    if (mounted) _notEnough(c);
                    return;
                  }
                  widget.sounds.play(Sfx.coin);
                  if (mounted) setState(() {});
                }),
        );
      },
    );
  }

  /// 造型分頁：[prefix] 是按鈕 key 的開頭（例如 ring → buy_ring_gold、equip_ring_classic、ring_skin_gold_used）。
  Widget _boothSkinsTab<T>({
    required String prefix,
    required List<T> skins,
    required String Function(T) id,
    required String Function(T) name,
    required int Function(T) price,
    required int Function(T) perk,
    required String Function(int) perkText,
    required Widget Function(T) icon,
    required Set<String> Function() owned,
    required String Function() equipped,
    required Future<bool> Function(T) buy,
    required Future<void> Function(String) equip,
  }) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: skins.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final skin = skins[i];
        final skinId = id(skin);
        Future<void> onTap() async {
          if (owned().contains(skinId)) {
            await equip(skinId);
            widget.sounds.play(Sfx.flip);
          } else {
            if (!await buy(skin)) {
              if (mounted) _notEnough(price(skin));
              return;
            }
            widget.sounds.play(Sfx.coin);
          }
          if (mounted) setState(() {});
        }

        final Widget action;
        if (skinId == equipped()) {
          action = Text(l10n.shop40, key: ValueKey('${prefix}_skin_${skinId}_used'), style: WoodText.done);
        } else if (owned().contains(skinId)) {
          action = _buyButton(ValueKey('equip_${prefix}_$skinId'), l10n.shop41, onTap);
        } else {
          action = _buyButton(ValueKey('buy_${prefix}_$skinId'), '🪙 ${price(skin)}', onTap);
        }
        return _row(
          key: ValueKey('${prefix}_skin_$skinId'),
          icon: SizedBox(width: 44, height: 44, child: Center(child: icon(skin))),
          title: name(skin),
          subtitle: perk(skin) > 0 ? '✨ ${perkText(perk(skin))}' : l10n.dartSkinNoPerk,
          action: action,
        );
      },
    );
  }

  Widget _ringItemsTab() => _boothItemsTab<RingItem>(
        items: RingItem.values,
        key: (it) => 'buy_ring_${it.name}',
        emoji: (it) => it.emoji,
        label: (it) => it.label,
        description: (it) => it.description,
        price: (it) => it.price,
        count: _store.ringItemCount,
        buy: _store.buyRingItem,
      );

  Widget _ringGearTab() => _boothGearTab<RingGear>(
        gears: RingGear.values,
        key: (g) => 'upgrade_ring_${g.name}',
        emoji: (g) => g.emoji,
        label: (g) => g.label,
        maxLevel: (g) => g.maxLevel,
        effect: (g, lv) => g.effect(lv),
        level: _store.ringGearLevel,
        cost: _store.ringGearCost,
        upgrade: _store.upgradeRingGear,
      );

  Widget _ringSkinsTab() => _boothSkinsTab<RingSkin>(
        prefix: 'ring',
        skins: ringSkins,
        id: (s) => s.id,
        name: (s) => s.name,
        price: (s) => s.price,
        perk: (s) => s.perkPercent,
        perkText: l10n.ringSkinPerk,
        // 圈圈疊兩個，看得出這款的配色
        icon: (s) => Stack(
          alignment: Alignment.center,
          children: [
            Transform.translate(offset: const Offset(-5, -4), child: RingIcon(color: s.colorOf(1), size: 34)),
            Transform.translate(offset: const Offset(5, 4), child: RingIcon(color: s.colorOf(0), size: 34)),
          ],
        ),
        owned: () => _store.ownedRingSkins,
        equipped: () => _store.equippedRingSkin,
        buy: _store.buyRingSkin,
        equip: _store.equipRingSkin,
      );

  Widget _pinballItemsTab() => _boothItemsTab<PinballItem>(
        items: PinballItem.values,
        key: (it) => 'buy_pinball_${it.name}',
        emoji: (it) => it.emoji,
        label: (it) => it.label,
        description: (it) => it.description,
        price: (it) => it.price,
        count: _store.pinballItemCount,
        buy: _store.buyPinballItem,
      );

  Widget _pinballGearTab() => _boothGearTab<PinballGear>(
        gears: PinballGear.values,
        key: (g) => 'upgrade_pinball_${g.name}',
        emoji: (g) => g.emoji,
        label: (g) => g.label,
        maxLevel: (g) => g.maxLevel,
        effect: (g, lv) => g.effect(lv),
        level: _store.pinballGearLevel,
        cost: _store.pinballGearCost,
        upgrade: _store.upgradePinballGear,
      );

  Widget _marbleSkinsTab() => _boothSkinsTab<MarbleSkin>(
        prefix: 'marble',
        skins: marbleSkins,
        id: (s) => s.id,
        name: (s) => s.name,
        price: (s) => s.price,
        perk: (s) => s.perkPercent,
        perkText: l10n.marbleSkinPerk,
        icon: (s) => MarbleSticker(size: 48, skin: s),
        owned: () => _store.ownedMarbleSkins,
        equipped: () => _store.equippedMarbleSkin,
        buy: _store.buyMarbleSkin,
        equip: _store.equipMarbleSkin,
      );

  Future<void> _buyBalloonItem(BalloonItem item) async {
    if (!await _store.buyBalloonItem(item)) {
      if (mounted) _notEnough(item.price);
      return;
    }
    widget.sounds.play(Sfx.coin);
    if (mounted) setState(() {});
  }

  Future<void> _upgradeBalloonGear(BalloonGear gear) async {
    final cost = _store.balloonGearCost(gear);
    if (cost == null) return;
    if (!await _store.upgradeBalloonGear(gear)) {
      if (mounted) _notEnough(cost);
      return;
    }
    widget.sounds.play(Sfx.coin);
    if (mounted) setState(() {});
  }

  Future<void> _onDartSkin(DartSkin skin) async {
    if (_store.ownedDartSkins.contains(skin.id)) {
      await _store.equipDartSkin(skin.id);
      widget.sounds.play(Sfx.flip);
    } else {
      if (!await _store.buyDartSkin(skin)) {
        if (mounted) _notEnough(skin.price);
        return;
      }
      widget.sounds.play(Sfx.coin);
    }
    if (mounted) setState(() {});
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
              ? Text(l10n.shop39, style: WoodText.done)
              : _buyButton(ValueKey('upgrade_${type.name}'), '🪙 $cost', () => _upgrade(type)),
        );
      },
    );
  }

  Widget _skinsTab() {
    final owned = _store.ownedSkins;
    final equipped = _store.equippedSkin;
    final skins = _skins;
    return Column(
      children: [
        _skinCollectionBanner(owned.length),
        Expanded(child: _skinsGrid(skins, owned, equipped)),
      ],
    );
  }

  /// 卡背分頁上方：收藏加成現在幾 %。
  Widget _skinCollectionBanner(int owned) => Container(
        key: const ValueKey('skin_collection'),
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: NightColors.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: StreetColors.gold.withValues(alpha: 0.6), width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.skinCollection(owned, SkinBonusRules.collection(owned)),
                style: const TextStyle(color: StreetColors.gold, fontSize: 15, fontWeight: FontWeight.w900)),
            const SizedBox(height: 2),
            Text(l10n.skinCollectionHint(SkinBonusRules.perOwned, SkinBonusRules.collectionCap),
                style: TextStyle(color: NightColors.mist, fontSize: 12, height: 1.4)),
          ],
        ),
      );

  Widget _skinsGrid(List<CardSkin> skins, Set<String> owned, String equipped) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 0.56,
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
        } else if (skin.seasonOnly) {
          label = l10n.seasonLimited(ScoreSeason.ofSkin(skin.id)?.month ?? 0);
        } else if (skin.packOnly) {
          label = l10n.shop43;
        } else if (skin.upcoming) {
          label = l10n.skinUpcoming;
        } else if (!_store.skinStallReady(skin)) {
          label = '${l10n.skinStallLocked(skin.stallLevel!)}・🪙 ${skin.price}';
        } else {
          label = '🪙 ${skin.price}';
        }
        return InkWell(
          key: ValueKey('skin_${skin.id}'),
          borderRadius: BorderRadius.circular(12),
          onTap: isEquipped ? null : () => _onSkin(skin),
          child: Container(
            // 使用中的卡背外面一圈金框
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: isEquipped ? Border.all(color: StreetColors.gold, width: 3) : null,
            ),
            child: WoodPanel(
              seed: i,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Expanded(
                      child: LayoutBuilder(builder: (context, c) {
                        final w = c.maxHeight * 3 / 4 < c.maxWidth ? c.maxHeight * 3 / 4 : c.maxWidth;
                        return Center(
                          child: SizedBox(
                            width: w,
                            height: w * 4 / 3,
                            // 還沒有的卡背變淡，底下墊深色才不會透出木紋
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: NightColors.card,
                                borderRadius: BorderRadius.circular(w * 0.08),
                              ),
                              child: Opacity(
                                opacity: isOwned ? 1 : 0.55,
                                child: CardBack(skin: skin, width: w),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 10),
                    Text(skin.name, style: WoodText.title.copyWith(fontSize: 15)),
                    if (skin.perkLabel case final perk?)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(perk,
                            key: ValueKey('skin_perk_${skin.id}'),
                            style: const TextStyle(color: StreetColors.redInk, fontSize: 13, fontWeight: FontWeight.w800)),
                      ),
                    const SizedBox(height: 4),
                    CoinText(
                      label,
                      style: TextStyle(
                        color: isEquipped ? StreetColors.greenInk : Wood.ink,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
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
        // 招牌重置券固定排在金幣攤第一個
        _renameTicketRow(),
        const SizedBox(height: 12),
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
        _row(
          key: const ValueKey('remove_ads_card'),
          emoji: '🚫',
          title: l10n.shop44,
          subtitle: l10n.shop50(removeAdsDailyCoins),
          action: removed
              ? Text(l10n.shop46, key: const ValueKey('remove_ads_owned'), style: WoodText.done)
              : _buyButton(
                  const ValueKey('buy_remove_ads'), _price(removeAdsProductId), _buying ? null : _buyRemoveAds),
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

/// 商店裡的各攤（記憶翻牌攤、撈金魚攤）。
enum ShopStall { cards, goldfish, decor, balloons, rings, pinball }

/// 攤位裝潢那一格的圖：自己攤車現在的樣子，大小和 [_StreetStallPicture] 一樣。
class _DecorStallPicture extends StatelessWidget {
  const _DecorStallPicture(this.level);

  final int level;

  @override
  Widget build(BuildContext context) => Container(
        width: 96,
        height: 305 * 96 / 210,
        decoration: BoxDecoration(color: StreetColors.night, borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.all(6),
        child: Image.asset(StallLook.of(level).art, fit: BoxFit.contain, excludeFromSemantics: true),
      );
}

/// 夜市街上的那一攤（攤位圖，透明背景）：跟攤位裝潢一樣墊夜色、整攤放進去。
class _StreetStallPicture extends StatelessWidget {
  const _StreetStallPicture(this.stall);

  final ShopStall stall;

  static const _width = 96.0;
  static const _height = 305 * 96 / 210;

  String get _art => switch (stall) {
        ShopStall.cards => 'assets/street/booth_cards.png',
        ShopStall.goldfish => 'assets/street/booth_goldfish.png',
        ShopStall.decor || ShopStall.balloons => 'assets/street/booth_balloons.png', // 攤位裝潢用 [_DecorStallPicture]
        ShopStall.rings => 'assets/street/booth_rings.png',
        ShopStall.pinball => 'assets/street/booth_pinball.png',
      };

  @override
  Widget build(BuildContext context) => Container(
        width: _width,
        height: _height,
        decoration: BoxDecoration(color: StreetColors.night, borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.all(4),
        child: Image.asset(_art, fit: BoxFit.contain, excludeFromSemantics: true),
      );
}
