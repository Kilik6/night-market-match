import 'package:flutter/material.dart';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/ad_service.dart';
import '../services/haptics.dart';
import '../services/progress_store.dart';
import '../services/purchase_service.dart';
import '../services/reminder_service.dart';
import '../services/sound_service.dart';
import '../widgets/home_buttons.dart';
import '../widgets/night_scaffold.dart';
import '../widgets/restore_dialog.dart';
import '../widgets/stall_dialog.dart';
import '../widgets/street_art.dart';
import '../widgets/wood_list.dart';
import 'how_to_play_screen.dart';
import 'licenses_screen.dart';
import '../l10n/l10n.dart';

/// 設定：背景音樂、音效（開關和音量）、震動、每日提醒、恢復購買、廣告隱私權（需要的地區）、玩法說明、重置進度、
/// 版本、聯絡我們、隱私權政策、開源授權。
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.store,
    required this.sounds,
    required this.purchases,
    this.reminders,
    this.adPrivacy,
    this.openUrl = _launchExternal,
  });

  /// 遊戲的聯絡信箱（和隱私權政策第 10 節同一個）。
  static const contactEmail = 'nightmarketmatch.app@gmail.com';

  /// 隱私權政策網頁。
  static final privacyUrl = Uri.parse('https://kilik6.github.io/night-market-match/privacy.html');

  /// 用外部 App 開網址或寄信；回傳有沒有開成功。測試時換掉。
  final Future<bool> Function(Uri url) openUrl;

  static Future<bool> _launchExternal(Uri url) async {
    try {
      return await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('開不了 $url：$e');
      return false;
    }
  }

  /// 廣告隱私權選項；所在地區需要時才顯示「廣告隱私權設定」。
  final AdPrivacy? adPrivacy;

  final ProgressStore store;
  final SoundService sounds;
  final PurchaseService purchases;

  /// 每日提醒；沒給就不顯示這個開關。
  final ReminderService? reminders;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  /// 實際安裝的版本，例如「1.0.14 (27)」；讀不到就空白。
  String _version = '';

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  /// 寄信給開發者：收件人、主旨填好，內文先帶版本和系統，方便查問題。
  /// 手機沒有設定寄信 App 時，改成跳提示把信箱給玩家看。
  Future<void> _contact() async {
    final system = kIsWeb ? 'web' : '${Platform.operatingSystem} ${Platform.operatingSystemVersion}';
    String q(String v) => Uri.encodeComponent(v);
    final url = Uri.parse('mailto:${SettingsScreen.contactEmail}'
        '?subject=${q(l10n.settingsContactSubject)}'
        '&body=${q(l10n.settingsContactBody(_version, system))}');
    final opened = await widget.openUrl(url);
    if (opened || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.settingsContactFallback(SettingsScreen.contactEmail))));
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) setState(() => _version = '${info.version} (${info.buildNumber})');
    } catch (e) {
      debugPrint('讀不到版本：$e');
    }
  }

  ProgressStore get _store => widget.store;
  SoundService get _sounds => widget.sounds;

  void _setMusic(bool on) {
    _sounds.musicOn = on;
    _store.setMusicOn(on);
    setState(() {});
  }

  /// 拖動時馬上改音量（背景音樂可以邊拖邊聽），放開才存檔。
  void _setMusicVolume(double v) {
    _sounds.musicVolume = v;
    setState(() {});
  }

  void _setSfxVolume(double v) {
    _sounds.sfxVolume = v;
    setState(() {});
  }

  /// 音效滑桿放開時播一聲，讓玩家聽聽看現在的大小。
  void _saveSfxVolume(double v) {
    _store.setSfxVolume(v);
    _sounds.play(Sfx.coin);
  }

  /// 音量滑桿：左邊小喇叭、右邊百分比。開關關掉時變灰、不能拖。
  Widget _volumeSlider({
    required Key key,
    required double value,
    required bool enabled,
    required ValueChanged<double> onChanged,
    required ValueChanged<double> onChangeEnd,
  }) {
    final color = enabled ? Wood.ink : Wood.ink.withValues(alpha: 0.4);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          Icon(Icons.volume_down_rounded, size: 20, color: color),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: StreetColors.green,
                inactiveTrackColor: Wood.edge.withValues(alpha: 0.45),
                thumbColor: StreetColors.cream,
                // 分 20 段，但不畫段落的小點
                activeTickMarkColor: Colors.transparent,
                inactiveTickMarkColor: Colors.transparent,
                disabledActiveTickMarkColor: Colors.transparent,
                disabledInactiveTickMarkColor: Colors.transparent,
                overlayColor: StreetColors.cream.withValues(alpha: 0.15),
                disabledActiveTrackColor: Wood.edge.withValues(alpha: 0.5),
                disabledInactiveTrackColor: Wood.edge.withValues(alpha: 0.25),
                disabledThumbColor: Wood.plaqueEdge,
              ),
              child: Slider(
                key: key,
                value: value,
                divisions: 20,
                onChanged: enabled ? onChanged : null,
                onChangeEnd: enabled ? onChangeEnd : null,
              ),
            ),
          ),
          SizedBox(
            width: 44,
            child: Text(
              '${(value * 100).round()}%',
              textAlign: TextAlign.right,
              style: TextStyle(
                  color: color,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
        ],
      ),
    );
  }

  void _setSfx(bool on) {
    _sounds.muted = !on;
    _store.setMuted(!on);
    if (on) _sounds.play(Sfx.flip);
    setState(() {});
  }

  /// 打開時震一下，讓玩家知道是什麼感覺。
  Future<void> _setHaptics(bool on) async {
    await _store.setHapticsOn(on);
    vibrateOnMatch(_store, strong: false);
    if (mounted) setState(() {});
  }

  /// 打開每日提醒要先請使用者允許通知；不允許就維持關閉並提示。
  Future<void> _setReminder(bool on) async {
    final reminders = widget.reminders!;
    if (on) {
      final allowed = await reminders.requestPermission();
      if (!mounted) return;
      if (!allowed) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.settings01)));
        return;
      }
      await _store.setReminderOn(true);
      await reminders.reschedule(_store);
    } else {
      await _store.setReminderOn(false);
      await reminders.cancelAll();
    }
    if (mounted) setState(() {});
  }

  /// 恢復購買（Apple 規定要有）：換手機的玩家可以拿回「永久移除廣告」。
  Future<void> _restore() async {
    if (!await confirmRestore(context) || !mounted) return;
    final restored = await restorePurchases(widget.purchases, _store);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(restoreResultText(restored))));
    setState(() {});
  }

  Future<void> _confirmReset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StallDialog(
        title: l10n.settings02,
        face: 'assets/street/player_panic.png',
        actions: [
          StallDialogButton(label: l10n.settings04, primary: false, onTap: () => Navigator.of(context).pop(false)),
          StreetButton(
            key: const ValueKey('confirm_reset'),
            label: l10n.settings05,
            color: StreetColors.red,
            edge: StreetColors.redInk,
            height: 46,
            fontSize: 17,
            onTap: () => Navigator.of(context).pop(true),
          ),
        ],
        children: [StallDialogNote(l10n.settings03)],
      ),
    );
    if (ok != true) return;
    await _store.resetProgress();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.settings06)));
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    Widget section(String title) => Padding(
          padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
          child: WoodHeading(title),
        );
    // 木板上疊一層透明的 Material，列表項目按下去的水波紋才看得到
    Widget group(List<Widget> children) => WoodPanel(
          seed: children.length * 5 + 2,
          radius: 16,
          child: Material(
            type: MaterialType.transparency,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: Column(children: children),
          ),
        );
    final labelStyle = WoodText.title;

    return NightScaffold(
      title: l10n.settings07,
      titleStyle: WoodText.page,
      child: AwningBody(
          child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          section(l10n.settings08),
          group([
            SwitchListTile(
              key: const ValueKey('music_switch'),
              secondary: const Icon(Icons.music_note_rounded, color: Wood.ink),
              title: Text(l10n.settings09, style: labelStyle),
              value: _sounds.musicOn,
              activeThumbColor: Colors.white,
              activeTrackColor: StreetColors.green,
              inactiveThumbColor: Wood.plaque,
              inactiveTrackColor: Wood.edge,
              onChanged: _setMusic,
            ),
            _volumeSlider(
              key: const ValueKey('music_volume'),
              value: _sounds.musicVolume,
              enabled: _sounds.musicOn,
              onChanged: _setMusicVolume,
              onChangeEnd: _store.setMusicVolume,
            ),
            SwitchListTile(
              key: const ValueKey('sfx_switch'),
              secondary: const Icon(Icons.volume_up_rounded, color: Wood.ink),
              title: Text(l10n.settings10, style: labelStyle),
              value: !_sounds.muted,
              activeThumbColor: Colors.white,
              activeTrackColor: StreetColors.green,
              inactiveThumbColor: Wood.plaque,
              inactiveTrackColor: Wood.edge,
              onChanged: _setSfx,
            ),
            _volumeSlider(
              key: const ValueKey('sfx_volume'),
              value: _sounds.sfxVolume,
              enabled: !_sounds.muted,
              onChanged: _setSfxVolume,
              onChangeEnd: _saveSfxVolume,
            ),
            SwitchListTile(
              key: const ValueKey('haptics_switch'),
              secondary: const Icon(Icons.vibration_rounded, color: Wood.ink),
              title: Text(l10n.settings11, style: labelStyle),
              subtitle: Text(l10n.settings12, style: WoodText.body),
              value: _store.hapticsOn,
              activeThumbColor: Colors.white,
              activeTrackColor: StreetColors.green,
              inactiveThumbColor: Wood.plaque,
              inactiveTrackColor: Wood.edge,
              onChanged: _setHaptics,
            ),
            // 賽季排行榜上公開攤位名稱（關掉就顯示替代名稱）；改了下次送分數時一起更新
            SwitchListTile(
              key: const ValueKey('season_public_switch'),
              secondary: const Icon(Icons.leaderboard_rounded, color: Wood.ink),
              title: Text(l10n.settingsSeasonPublic, style: labelStyle),
              subtitle: Text(l10n.settingsSeasonPublicSub, style: WoodText.body),
              value: _store.seasonNamePublic,
              activeThumbColor: Colors.white,
              activeTrackColor: StreetColors.green,
              inactiveThumbColor: Wood.plaque,
              inactiveTrackColor: Wood.edge,
              onChanged: (v) async {
                await _store.setSeasonNamePublic(v);
                if (mounted) setState(() {});
              },
            ),
          ]),
          if (widget.reminders != null) ...[
            section(l10n.settings13),
            group([
              SwitchListTile(
                key: const ValueKey('reminder_switch'),
                secondary: const Icon(Icons.notifications_rounded, color: Wood.ink),
                title: Text(l10n.settings14, style: labelStyle),
                subtitle: Text(widget.purchases.open ? l10n.settings15 : l10n.settings15NoShop, style: WoodText.body),
                value: _store.reminderOn,
                activeThumbColor: Colors.white,
                activeTrackColor: StreetColors.green,
                inactiveThumbColor: Wood.plaque,
                inactiveTrackColor: Wood.edge,
                onChanged: _setReminder,
              ),
            ]),
          ],
          if (widget.purchases.open) ...[
            section(l10n.settings16),
            group([
              ListTile(
                key: const ValueKey('restore_purchases'),
                leading: const Icon(Icons.restore_rounded, color: Wood.ink),
                title: Text(l10n.settings17, style: labelStyle),
                subtitle: Text(
                  _store.adsRemoved ? l10n.settings18 : l10n.settings19,
                  style: WoodText.body,
                ),
                onTap: _restore,
              ),
            ]),
          ],
          if (widget.adPrivacy?.privacyOptionsRequired ?? false) ...[
            section(l10n.settings20),
            group([
              ListTile(
                key: const ValueKey('privacy_options'),
                leading: const Icon(Icons.privacy_tip_outlined, color: Wood.ink),
                title: Text(l10n.settings21, style: labelStyle),
                subtitle: Text(l10n.settings22, style: WoodText.body),
                trailing: const Icon(Icons.chevron_right_rounded, color: Wood.ink),
                onTap: () => widget.adPrivacy!.showPrivacyOptions(),
              ),
            ]),
          ],
          section(l10n.settings30),
          group([
            ListTile(
              key: const ValueKey('settings_howto'),
              leading: const Icon(Icons.lightbulb_outline_rounded, color: Wood.ink),
              title: Text(l10n.settings28, style: labelStyle),
              subtitle: Text(l10n.settings29, style: WoodText.body),
              trailing: const Icon(Icons.chevron_right_rounded, color: Wood.ink),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const HowToPlayScreen())),
            ),
          ]),
          section(l10n.settings23),
          group([
            ListTile(
              key: const ValueKey('reset'),
              leading: const Icon(Icons.restart_alt_rounded, color: StreetColors.redInk),
              title:
                  Text(l10n.settings24, style: labelStyle.copyWith(shadows: outline(StreetColors.redInk, width: 1.3))),
              onTap: _confirmReset,
            ),
          ]),
          section(l10n.settings25),
          group([
            ListTile(
              leading: Icon(Icons.info_outline_rounded, color: Wood.ink),
              title: Text(l10n.settings26, style: labelStyle),
              trailing: Text(_version, key: const ValueKey('app_version'), style: WoodText.body),
            ),
            ListTile(
              key: const ValueKey('settings_contact'),
              leading: const Icon(Icons.mail_outline_rounded, color: Wood.ink),
              title: Text(l10n.settingsContact, style: labelStyle),
              subtitle: Text(l10n.settingsContactHint, style: WoodText.body),
              trailing: const Icon(Icons.chevron_right_rounded, color: Wood.ink),
              onTap: _contact,
            ),
            ListTile(
              key: const ValueKey('settings_privacy'),
              leading: const Icon(Icons.shield_outlined, color: Wood.ink),
              title: Text(l10n.settingsPrivacy, style: labelStyle),
              trailing: const Icon(Icons.open_in_new_rounded, color: Wood.ink),
              onTap: () => widget.openUrl(SettingsScreen.privacyUrl),
            ),
            ListTile(
              key: const ValueKey('licenses'),
              leading: const Icon(Icons.description_outlined, color: Wood.ink),
              title: Text(l10n.settings27, style: labelStyle),
              trailing: const Icon(Icons.chevron_right_rounded, color: Wood.ink),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const LicensesScreen())),
            ),
          ]),
        ],
      )),
    );
  }
}
