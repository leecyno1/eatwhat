import 'package:eatwhat_app/v2/core/data/schema/unified_tag_model.dart';
import 'package:eatwhat_app/v2/features/home/game/bubble_body.dart';
import 'package:eatwhat_app/v2/features/home/game/bubble_data_manager.dart';
import 'package:eatwhat_app/v2/features/home/game/bubble_game.dart';
import 'package:eatwhat_app/v2/features/home/game/taste_sound_service.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 选择音效接线：收集 / 稀有收集 / 拉黑 / 抓取分别触发对应音效。
/// 用受控实体（手动挂载、指定 isGolden）保证确定性，不依赖随机发放。
class _RecordingBackend implements TasteSoundBackend {
  final List<String> assets = [];

  @override
  Future<void> play(String asset, {double volume = 1}) async {
    assets.add(asset);
  }
}

UnifiedTagModel _tag() => const UnifiedTagModel(
      id: 'f_spicy',
      label: '辣',
      category: 'flavor',
      iconAsset: 'local_fire_department',
      visual: VisualConfig(
        shapeType: 'chili',
        colors: ['0xFFF45B33', '0xFFFFB545'],
      ),
    );

Future<BubbleGame> _mountGame(
  WidgetTester tester,
  _RecordingBackend backend,
) async {
  SharedPreferences.setMockInitialValues({});
  final game = BubbleGame(
    dataManagerOverride: _EmptyBubbleDataManager(),
    geometryLoader: (_, __) async => null,
    sound: TasteSoundService(backend: backend),
  );
  await tester.pumpWidget(
    MaterialApp(home: Scaffold(body: GameWidget(game: game))),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  return game;
}

Future<BubbleBody> _spawn(
  WidgetTester tester,
  BubbleGame game, {
  bool golden = false,
}) async {
  final body = BubbleBody(
    data: BubbleData(tag: _tag()),
    targetLongSide: 3.0,
    initialPosition: Vector2(4, 3),
    layerIndex: 0,
    isGolden: golden,
    geometryLoader: (_, __) async => null,
  );
  game.world.add(body);
  await tester.pump();
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
  return body;
}

Future<void> _dispose(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}

void main() {
  testWidgets('收集普通实体播放选择音', (tester) async {
    final backend = _RecordingBackend();
    final game = await _mountGame(tester, backend);
    final body = await _spawn(tester, game);
    body.collect(withFeedback: false);
    expect(backend.assets, contains(TasteSoundService.selectAsset));
    expect(backend.assets, isNot(contains(TasteSoundService.goldenAsset)));
    await _dispose(tester);
  });

  testWidgets('收集稀有实体播放风铃', (tester) async {
    final backend = _RecordingBackend();
    final game = await _mountGame(tester, backend);
    final body = await _spawn(tester, game, golden: true);
    body.collect(withFeedback: false);
    expect(backend.assets, contains(TasteSoundService.goldenAsset));
    await _dispose(tester);
  });

  testWidgets('拉黑实体播放闷响', (tester) async {
    final backend = _RecordingBackend();
    final game = await _mountGame(tester, backend);
    final body = await _spawn(tester, game);
    body.rejectNow();
    expect(backend.assets, contains(TasteSoundService.rejectAsset));
    await _dispose(tester);
  });

  testWidgets('抓取实体播放更轻的 tick', (tester) async {
    final backend = _RecordingBackend();
    final game = await _mountGame(tester, backend);
    final body = await _spawn(tester, game);
    body.beginGrab();
    expect(backend.assets, contains(TasteSoundService.grabAsset));
    await _dispose(tester);
  });
}

class _EmptyBubbleDataManager extends BubbleDataManager {
  @override
  Future<void> initialize() async {}

  @override
  List<BubbleData> getInitialBubbles(
    int count, {
    String? category,
    Set<String> excludedTagIds = const {},
  }) =>
      const [];
}
