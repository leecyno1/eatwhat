import 'package:eatwhat_app/v2/core/external/platform/platform_types.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('DineInMatchResult 新字段带默认值，旧构造不破坏', () {
    const match = DineInMatchResult(
      platform: 'dianping',
      providerDisplayName: '大众点评',
      merchantId: 'm1',
      merchantName: '锅气食堂',
      matchedDishName: '麻婆豆腐',
      url: 'https://example.com/shop',
    );
    expect(match.dishes, isEmpty);
    expect(match.source, 'provider');
    expect(match.linkTarget, ExecutionLinkTarget.web);
    expect(match.fallbackUrl, isNull);
    expect(match.capabilityReason, isNull);
  });

  test('DineInDish 承载菜名/价格/图/dishId', () {
    const dish = DineInDish(
      name: '麻婆豆腐',
      price: Money(amount: 28),
      imageUrl: 'https://example.com/d.jpg',
      dishId: 'd1',
    );
    expect(dish.name, '麻婆豆腐');
    expect(dish.price?.amount, 28);
    expect(dish.imageUrl, 'https://example.com/d.jpg');
    expect(dish.dishId, 'd1');
  });

  test('DineInExecutionSnapshot 支持 message', () {
    const snapshot = DineInExecutionSnapshot(
      status: ExecutionAvailabilityStatus.partial,
      providerStates: [],
      matches: [],
      message: '搜索入口',
    );
    expect(snapshot.message, '搜索入口');
  });
}
