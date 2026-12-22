import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// 遊戲音效。檔案在 assets/sounds/，由 tools/make_sounds.py 合成；
/// 背景音樂 bgm.wav 由 tools/make_music.py 合成。
///
/// [countdown] 是開局記牌時每秒的倒數聲；剩最後 [hurrySeconds] 秒時，每秒交替播 [hurry]（滴）和 [hurryTock]（答）。
enum Sfx { flip, match, combo, miss, win, lose, coin, countdown, hurry, hurryTock, siren, whistle, shutter }

/// 剩幾秒開始播 [Sfx.hurry]。
const hurrySeconds = 5;

/// 畫面只依賴這個介面，測試時可以換成假的。
abstract class SoundService {
  /// 音效靜音。
  bool get muted;
  set muted(bool value);
  void play(Sfx sfx);

  /// 背景音樂開關。關掉會停止播放，打開會從頭播放。
  bool get musicOn;
  set musicOn(bool value);

  /// 背景音樂音量（設定頁的滑桿，0～1），調整後馬上生效。
  double get musicVolume;
  set musicVolume(double value);

  /// 音效音量（設定頁的滑桿，0～1）。
  double get sfxVolume;
  set sfxVolume(double value);

  /// 暫時暫停／恢復背景音樂（播廣告、App 切到背景時用），不影響開關設定。
  void pauseMusic();
  void resumeMusic();
}

/// 滑桿的預設值：背景音樂在中間（實際音量 0.35，和加滑桿前一樣），音效開到最大。
const defaultMusicVolume = 0.5;
const defaultSfxVolume = 1.0;

/// 一個音效播放器：[restart] 從頭播一次（正在播就打斷重來）。
abstract class SfxPlayer {
  Future<void> restart(double volume);
}

class _AudioSfxPlayer implements SfxPlayer {
  _AudioSfxPlayer(this._player);
  final AudioPlayer _player;

  static Future<SfxPlayer> create(String path) async {
    final player = AudioPlayer();
    try {
      await player.setPlayerMode(PlayerMode.lowLatency);
      await player.setReleaseMode(ReleaseMode.stop); // 播完留著音檔，下次不用重新載入
      await player.setSource(AssetSource(path));
    } catch (_) {
      unawaited(player.dispose().catchError((Object _) {}));
      rethrow;
    }
    return _AudioSfxPlayer(player);
  }

  @override
  Future<void> restart(double volume) async {
    await _player.stop();
    await _player.setVolume(volume);
    await _player.resume();
  }
}

/// 同一種音效輪流用固定幾個播放器，最多 [size] 個，永遠不會再多開。
///
/// 不用 audioplayers 的 AudioPool：低延遲模式下它不知道什麼時候播完，每播一次就多開一個、不會收回，
/// 大胃王翻久了累積好幾百個，iPhone 的音訊系統撐不住，整個畫面會卡死。
class SfxPool {
  SfxPool({required this.size, required this.create});
  final int size;
  final Future<SfxPlayer> Function() create;

  final _players = <SfxPlayer>[];
  final _busy = <SfxPlayer>{};
  bool _creating = false;
  int _next = 0;

  /// 先準備好一個，第一次播才不會慢。
  Future<void> warmUp() => _grow();

  Future<void> _grow() async {
    if (_creating || _players.length >= size) return;
    _creating = true;
    try {
      _players.add(await create());
    } finally {
      _creating = false;
    }
  }

  /// 播一次。輪到的播放器還沒處理完上一次的指令（音訊系統卡住）就略過這聲，不要一直往後排。
  Future<void> play(double volume) async {
    // 照順序輪；輪完一圈還有名額就再開一個
    final needMore = _next >= _players.length && _players.length < size && !_creating;
    if (needMore) await _grow();
    final player = _turn();
    if (player == null || !_busy.add(player)) return;
    try {
      await player.restart(volume);
    } finally {
      _busy.remove(player);
    }
  }

  SfxPlayer? _turn() => _players.isEmpty ? null : _players[_next++ % _players.length];
}

/// 用 audioplayers 播放。每種音效有固定幾個播放器輪流播（[SfxPool]），連續快速翻牌也不會卡。
class AudioSoundService implements SoundService {
  AudioSoundService({
    bool muted = false,
    bool musicOn = true,
    double musicVolume = defaultMusicVolume,
    double sfxVolume = defaultSfxVolume,
  })  : _muted = muted,
        _musicOn = musicOn,
        _musicVolume = musicVolume.clamp(0, 1),
        _sfxVolume = sfxVolume.clamp(0, 1);

  /// 背景音樂滑桿拉到最大時的播放音量。背景音樂要比音效小聲，滑桿中間就是原本的 0.35。
  static const maxMusicVolume = 0.7;

  final Map<Sfx, SfxPool> _pools = {};
  final AudioPlayer _music = AudioPlayer();
  bool _muted;
  bool _musicOn;
  double _musicVolume;
  double _sfxVolume;
  bool _musicReady = false;
  bool _musicPaused = false;

  @override
  bool get muted => _muted;

  @override
  set muted(bool value) => _muted = value;

  @override
  double get musicVolume => _musicVolume;

  @override
  set musicVolume(double value) {
    _musicVolume = value.clamp(0, 1);
    if (_musicReady) _music.setVolume(_musicVolume * maxMusicVolume);
  }

  @override
  double get sfxVolume => _sfxVolume;

  @override
  set sfxVolume(double value) => _sfxVolume = value.clamp(0, 1);

  @override
  bool get musicOn => _musicOn;

  @override
  set musicOn(bool value) {
    _musicOn = value;
    if (value) {
      _startMusic();
    } else {
      _music.stop();
    }
  }

  @override
  void pauseMusic() {
    _musicPaused = true;
    if (_musicReady) _music.pause();
  }

  @override
  void resumeMusic() {
    _musicPaused = false;
    if (!_musicReady || !_musicOn) return;
    if (_music.state == PlayerState.paused) {
      _music.resume();
    } else if (_music.state != PlayerState.playing) {
      _startMusic();
    }
  }

  void _startMusic() {
    if (!_musicReady || !_musicOn || _musicPaused) return;
    _music.play(AssetSource('sounds/bgm.wav'), volume: _musicVolume * maxMusicVolume).catchError((Object e) {
      debugPrint('背景音樂播放失敗：$e');
    });
  }

  /// 會連續播、尾音可能重疊的才給兩個以上。
  static int _poolSize(Sfx sfx) => switch (sfx) {
        Sfx.flip => 3,
        Sfx.match || Sfx.combo || Sfx.coin => 2,
        _ => 1,
      };

  Future<void> init() async {
    // iOS 用 playback 類別：側邊靜音開關打開也照樣有音樂和音效（音量鍵、遊戲內開關仍可關）；
    // 加 mixWithOthers，不打斷玩家正在聽的音樂。沒開背景音訊，App 切到背景就會停。
    try {
      await AudioPlayer.global.setAudioContext(AudioContext(
        android: AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build().android,
        iOS: AudioContextIOS(
          category: AVAudioSessionCategory.playback,
          options: const {AVAudioSessionOptions.mixWithOthers},
        ),
      ));
    } catch (e) {
      debugPrint('音訊設定失敗：$e');
    }
    for (final sfx in Sfx.values) {
      final path = 'sounds/${sfx == Sfx.hurryTock ? 'hurry_tock' : sfx.name}.wav';
      final pool = _pools[sfx] = SfxPool(size: _poolSize(sfx), create: () => _AudioSfxPlayer.create(path));
      try {
        await pool.warmUp();
      } catch (e) {
        debugPrint('音效 ${sfx.name} 載入失敗：$e');
      }
    }
    try {
      await _music.setReleaseMode(ReleaseMode.loop);
      _musicReady = true;
      _startMusic();
    } catch (e) {
      debugPrint('背景音樂載入失敗：$e');
    }
  }

  @override
  void play(Sfx sfx) {
    if (_muted || _sfxVolume <= 0) return;
    _pools[sfx]?.play(_sfxVolume).catchError((Object e) {
      debugPrint('音效 ${sfx.name} 播放失敗：$e');
    });
  }
}
