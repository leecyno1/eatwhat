import 'package:audioplayers/audioplayers.dart';

/// 口味选择的配套音效：简洁大方的四声——普通收集、稀有风铃、拉黑闷响、
/// 抓取轻 tick。音量克制，绝不喧宾夺主。
///
/// 设计要点：
/// - 后端可注入（[TasteSoundBackend]），单测用假后端，绝不触碰平台音频通道。
/// - 任何后端异常都被吞掉并把服务降级为静音（[enabled] = false），
///   之后不再重试——缺插件 / Web 无声卡 / 测试环境都不会把异常抛进游戏循环。
abstract class TasteSoundBackend {
  Future<void> play(String asset, {double volume = 1});
}

/// 生产后端：基于 audioplayers，按资产复用一个播放器，懒创建。
/// 构造函数不碰平台通道，只有首次 [play] 才实例化 [AudioPlayer]。
class AudioplayersTasteBackend implements TasteSoundBackend {
  final Map<String, AudioPlayer> _players = {};

  @override
  Future<void> play(String asset, {double volume = 1}) async {
    final player = _players.putIfAbsent(asset, AudioPlayer.new);
    // play(source) 会从头重新触发，适合短促的一次性音效。
    await player.play(AssetSource(asset), volume: volume);
  }
}

/// 选择音效服务。默认走 [AudioplayersTasteBackend]，可注入假后端做单测。
class TasteSoundService {
  TasteSoundService({TasteSoundBackend? backend, this.enabled = true})
      : _backend = backend ?? AudioplayersTasteBackend();

  /// AssetSource 默认前缀 'assets/'，故这里写相对 assets/ 的路径。
  static const String selectAsset = 'sounds/taste_select.wav';
  static const String goldenAsset = 'sounds/taste_golden.wav';
  static const String rejectAsset = 'sounds/taste_reject.wav';
  static const String grabAsset = 'sounds/taste_grab.wav';

  /// 全局单例，游戏循环默认使用它。
  static final TasteSoundService instance = TasteSoundService();

  /// 替换单例后端（测试 / 平台定制用），并重新启用。
  static void installBackend(TasteSoundBackend backend) {
    instance
      .._backend = backend
      ..enabled = true;
  }

  TasteSoundBackend _backend;

  /// 是否发声。后端一旦抛错即自动置 false，永久降级为静音。
  bool enabled;

  Future<void> select() => _play(selectAsset, 0.9);

  Future<void> golden() => _play(goldenAsset, 0.95);

  Future<void> reject() => _play(rejectAsset, 0.85);

  Future<void> grab() => _play(grabAsset, 0.5);

  Future<void> _play(String asset, double volume) async {
    if (!enabled) return;
    try {
      await _backend.play(asset, volume: volume);
    } catch (_) {
      // 缺插件 / 无声卡 / 测试环境：静默降级，绝不把异常抛进游戏循环。
      enabled = false;
    }
  }
}
