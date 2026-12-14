import 'package:flutter/material.dart';

import '../services/ad_service.dart';
import '../services/haptics.dart';
import '../services/progress_store.dart';
import '../services/purchase_service.dart';
import '../services/reminder_service.dart';
import '../services/sound_service.dart';
import '../theme.dart';
import '../widgets/night_scaffold.dart';
import '../widgets/restore_dialog.dart';
import 'how_to_play_screen.dart';
import 'licenses_screen.dart';
import '../l10n/l10n.dart';

/// 設定：背景音樂、音效（開關和音量）、震動、每日提醒、恢復購買、廣告隱私權（需要的地區）、玩法說明、重置進度、版本、開源授權。
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.store,
    required this.sounds,
    required this.purchases,
    this.reminders,
    this.adPrivacy,
  });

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
  static const appVersion = '1.0.0';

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
    final color = enabled ? NightColors.glow : NightColors.mist.withValues(alpha: 0.4);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          Icon(Icons.volume_down_rounded, size: 20, color: color),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: NightColors.glow,
                inactiveTrackColor: NightColors.paper.withValues(alpha: 0.15),
                thumbColor: NightColors.glow,
                // 分 20 段，但不畫段落的小點
                activeTickMarkColor: Colors.transparent,
                inactiveTickMarkColor: Colors.transparent,
                disabledActiveTickMarkColor: Colors.transparent,
                disabledInactiveTickMarkColor: Colors.transparent,
                overlayColor: NightColors.glow.withValues(alpha: 0.15),
                disabledActiveTrackColor: NightColors.mist.withValues(alpha: 0.35),
                disabledInactiveTrackColor: NightColors.paper.withValues(alpha: 0.08),
                disabledThumbColor: NightColors.mist.withValues(alpha: 0.5),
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
              style: TextStyle(color: color, fontSize: 14, fontFeatures: const [FontFeature.tabularFigures()]),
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
      builder: (context) => AlertDialog(
        backgroundColor: NightColors.paper,
        title: Text(l10n.settings02, style: TextStyle(color: NightColors.ink, fontWeight: FontWeight.w800)),
        content: Text(
          l10n.settings03,
          style: TextStyle(color: NightColors.ink, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.settings04, style: TextStyle(color: NightColors.ink)),
          ),
          TextButton(
            key: const ValueKey('confirm_reset'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.settings05, style: TextStyle(color: Color(0xFFC0392B), fontWeight: FontWeight.w700)),
          ),
        ],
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
          child: Text(title, style: const TextStyle(color: NightColors.mist, fontSize: 13, letterSpacing: 1.5)),
        );
    // 用 Material 當底色（不是 Container），列表項目按下去的水波紋才看得到
    Widget group(List<Widget> children) => Material(
          color: NightColors.card,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16), side: const BorderSide(color: NightColors.cardBorder, width: 2)),
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        );
    const labelStyle = TextStyle(color: NightColors.paper, fontSize: 16);

    return NightScaffold(
      title: l10n.settings07,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          section(l10n.settings08),
          group([
            SwitchListTile(
              key: const ValueKey('music_switch'),
              secondary: const Icon(Icons.music_note_rounded, color: NightColors.glow),
              title: Text(l10n.settings09, style: labelStyle),
              value: _sounds.musicOn,
              activeThumbColor: NightColors.glow,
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
              secondary: const Icon(Icons.volume_up_rounded, color: NightColors.glow),
              title: Text(l10n.settings10, style: labelStyle),
              value: !_sounds.muted,
              activeThumbColor: NightColors.glow,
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
              secondary: const Icon(Icons.vibration_rounded, color: NightColors.glow),
              title: Text(l10n.settings11, style: labelStyle),
              subtitle: Text(l10n.settings12, style: TextStyle(color: NightColors.mist, fontSize: 13)),
              value: _store.hapticsOn,
              activeThumbColor: NightColors.glow,
              onChanged: _setHaptics,
            ),
          ]),
          if (widget.reminders != null) ...[
            section(l10n.settings13),
            group([
              SwitchListTile(
                key: const ValueKey('reminder_switch'),
                secondary: const Icon(Icons.notifications_rounded, color: NightColors.glow),
                title: Text(l10n.settings14, style: labelStyle),
                subtitle: Text(widget.purchases.open ? l10n.settings15 : l10n.settings15NoShop,
                    style: const TextStyle(color: NightColors.mist, fontSize: 13)),
                value: _store.reminderOn,
                activeThumbColor: NightColors.glow,
                onChanged: _setReminder,
              ),
            ]),
          ],
          if (widget.purchases.open) ...[
            section(l10n.settings16),
            group([
              ListTile(
                key: const ValueKey('restore_purchases'),
                leading: const Icon(Icons.restore_rounded, color: NightColors.glow),
                title: Text(l10n.settings17, style: labelStyle),
                subtitle: Text(
                  _store.adsRemoved ? l10n.settings18 : l10n.settings19,
                  style: const TextStyle(color: NightColors.mist, fontSize: 13),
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
                leading: const Icon(Icons.privacy_tip_outlined, color: NightColors.glow),
                title: Text(l10n.settings21, style: labelStyle),
                subtitle: Text(l10n.settings22, style: TextStyle(color: NightColors.mist, fontSize: 13)),
                trailing: const Icon(Icons.chevron_right_rounded, color: NightColors.mist),
                onTap: () => widget.adPrivacy!.showPrivacyOptions(),
              ),
            ]),
          ],
          section(l10n.settings30),
          group([
            ListTile(
              key: const ValueKey('settings_howto'),
              leading: const Icon(Icons.lightbulb_outline_rounded, color: NightColors.glow),
              title: Text(l10n.settings28, style: labelStyle),
              subtitle: Text(l10n.settings29, style: const TextStyle(color: NightColors.mist, fontSize: 13)),
              trailing: const Icon(Icons.chevron_right_rounded, color: NightColors.mist),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const HowToPlayScreen())),
            ),
          ]),
          section(l10n.settings23),
          group([
            ListTile(
              key: const ValueKey('reset'),
              leading: const Icon(Icons.restart_alt_rounded, color: Color(0xFFE8735F)),
              title: Text(l10n.settings24, style: TextStyle(color: Color(0xFFE8735F), fontSize: 16)),
              onTap: _confirmReset,
            ),
          ]),
          section(l10n.settings25),
          group([
            ListTile(
              leading: Icon(Icons.info_outline_rounded, color: NightColors.mist),
              title: Text(l10n.settings26, style: labelStyle),
              trailing: Text(appVersion, style: TextStyle(color: NightColors.mist)),
            ),
            ListTile(
              key: const ValueKey('licenses'),
              leading: const Icon(Icons.description_outlined, color: NightColors.mist),
              title: Text(l10n.settings27, style: labelStyle),
              trailing: const Icon(Icons.chevron_right_rounded, color: NightColors.mist),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const LicensesScreen())),
            ),
          ]),
        ],
      ),
    );
  }
}
