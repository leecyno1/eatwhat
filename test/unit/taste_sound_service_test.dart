import 'package:eatwhat_app/v2/features/home/game/taste_sound_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// 选择音效服务：路由到正确的音频资产、可静音、后端失败时自动降级 silent，
/// 绝不把异常抛进游戏循环。后端可注入，单测不触碰平台音频通道。
class _FakeBackend implements TasteSoundBackend {
  final List<(String, double)> calls = [];
  bool throwOnPlay = false;

  @override
  Future<void> play(String asset, {double volume = 1}) async {
    if (throwOnPlay) throw StateError('no audio plugin');
    calls.add((asset, volume));
  }
}

void main() {
  group('TasteSoundService 路由', () {
    test('select 播放选择音', () async {
      final backend = _FakeBackend();
      final service = TasteSoundService(backend: backend);
      await service.select();
      expect(backend.calls.single.$1, TasteSoundService.selectAsset);
    });

    test('golden 播放稀有风铃', () async {
      final backend = _FakeBackend();
      final service = TasteSoundService(backend: backend);
      await service.golden();
      expect(backend.calls.single.$1, TasteSoundService.goldenAsset);
    });

    test('reject 播放拉黑闷响', () async {
      final backend = _FakeBackend();
      final service = TasteSoundService(backend: backend);
      await service.reject();
      expect(backend.calls.single.$1, TasteSoundService.rejectAsset);
    });

    test('grab 播放更轻的抓取_tick', () async {
      final backend = _FakeBackend();
      final service = TasteSoundService(backend: backend);
      await service.grab();
      expect(backend.calls.single.$1, TasteSoundService.grabAsset);
      expect(backend.calls.single.$2, lessThan(0.8));
    });
  });

  group('TasteSoundService 静音与降级', () {
    test('enabled=false 时不播放', () async {
      final backend = _FakeBackend();
      final service = TasteSoundService(backend: backend, enabled: false);
      await service.select();
      await service.golden();
      expect(backend.calls, isEmpty);
    });

    test('后端抛错时自动静音且不重抛、不再重试', () async {
      final backend = _FakeBackend()..throwOnPlay = true;
      final service = TasteSoundService(backend: backend);
      await service.select(); // 不抛
      expect(service.enabled, isFalse);
      await service.golden(); // 已降级，不再触碰后端
      expect(backend.calls, isEmpty);
    });

    test('installBackend 替换单例后端', () async {
      final backend = _FakeBackend();
      TasteSoundService.installBackend(backend);
      await TasteSoundService.instance.reject();
      expect(backend.calls.single.$1, TasteSoundService.rejectAsset);
    });
  });
}
