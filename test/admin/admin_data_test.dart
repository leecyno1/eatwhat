import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import '../../scripts/support/admin_data.dart';

void main() {
  late Directory tempDir;
  late AdminDataStore store;

  // 固定时间，保证统计确定性。
  final now = DateTime.utc(2026, 11, 13, 12);

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('admin_data_test');
    final usersFile = File('${tempDir.path}/users.json');
    final ordersFile = File('${tempDir.path}/orders.json');

    usersFile.writeAsStringSync(jsonEncode([
      {
        'id': 'u1',
        'username': 'alice',
        'email': 'alice@x.com',
        'nickname': 'Alice',
        'passwordHash': 'secret-hash-1',
        'createdAt': '2026-11-13T08:00:00.000Z',
        'lastLoginAt': '2026-11-13T09:00:00.000Z',
        'isMember': true,
        'memberSince': '2026-11-01T00:00:00.000Z',
        'memberExpiresAt': '2026-12-13T00:00:00.000Z',
      },
      {
        'id': 'u2',
        'username': 'bob',
        'email': 'bob@x.com',
        'nickname': 'Bob',
        'passwordHash': 'secret-hash-2',
        'createdAt': '2026-11-03T08:00:00.000Z',
        'lastLoginAt': '2026-11-03T09:00:00.000Z',
        'isMember': false,
      },
      {
        'id': 'u3',
        'username': 'carol',
        'email': 'carol@x.com',
        'nickname': 'Carol',
        'passwordHash': 'secret-hash-3',
        'createdAt': '2026-11-10T08:00:00.000Z',
        'lastLoginAt': '2026-11-10T09:00:00.000Z',
        'isMember': true,
        'memberSince': '2026-10-01T00:00:00.000Z',
        'memberExpiresAt': '2026-11-12T00:00:00.000Z',
      },
    ]));

    ordersFile.writeAsStringSync(jsonEncode([
      {
        'orderId': 'EW1',
        'userId': 'u1',
        'planId': 'yearly',
        'totalAmount': '68.00',
        'status': 'paid',
      },
      {
        'orderId': 'EW2',
        'userId': 'u2',
        'planId': 'monthly',
        'totalAmount': '6.00',
        'status': 'pending',
      },
      {
        'orderId': 'EW3',
        'userId': 'u1',
        'planId': 'monthly',
        'totalAmount': '6.00',
        'status': 'paid',
      },
    ]));

    store = AdminDataStore(
      usersPath: usersFile.path,
      ordersPath: ordersFile.path,
      now: () => now,
    );
  });

  tearDown(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  test('readStats 正确聚合用户/会员/订单/营收与新用户', () async {
    final stats = await store.readStats();
    expect(stats['totalUsers'], 3);
    expect(stats['activeMembers'], 1, reason: '仅 alice 会员在有效期内');
    expect(stats['totalOrders'], 3);
    expect(stats['paidOrders'], 2);
    expect(stats['totalRevenue'], 74.0);
    expect(stats['newUsersToday'], 1, reason: '仅 alice 今天注册');
    expect(stats['newUsersThisWeek'], 2,
        reason: 'alice+carol 在 7 天内，bob 10 天前不计');
  });

  test('readUsers 不泄露 passwordHash，且会员状态判定正确', () async {
    final users = await store.readUsers();
    for (final u in users) {
      expect(u.containsKey('passwordHash'), isFalse, reason: '用户列表绝不能包含密码哈希');
    }
    final alice = users.firstWhere((u) => u['username'] == 'alice');
    final carol = users.firstWhere((u) => u['username'] == 'carol');
    final bob = users.firstWhere((u) => u['username'] == 'bob');
    expect(alice['membershipActive'], isTrue);
    expect(alice['membershipDaysLeft'], greaterThan(0));
    expect(carol['membershipActive'], isFalse, reason: 'carol 会员已过期');
    expect(bob['membershipActive'], isFalse);
    expect(bob['isMember'], isFalse);
  });

  test('readOrders 返回订单字段且不包含会员凭证', () async {
    final orders = await store.readOrders();
    expect(orders.length, 3);
    final paid = orders.firstWhere((o) => o['orderId'] == 'EW1');
    expect(paid['status'], 'paid');
    expect(paid['totalAmount'], '68.00');
    expect(paid.containsKey('membershipCredential'), isFalse);
  });

  test('数据文件缺失时统计返回零值而不抛错', () async {
    final empty = AdminDataStore(
      usersPath: '${tempDir.path}/missing-users.json',
      ordersPath: '${tempDir.path}/missing-orders.json',
      now: () => now,
    );
    final stats = await empty.readStats();
    expect(stats['totalUsers'], 0);
    expect(stats['totalOrders'], 0);
    expect(stats['totalRevenue'], 0);
  });
}
