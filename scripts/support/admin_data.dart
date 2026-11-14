import 'dart:convert';
import 'dart:io';

/// 运营后台数据聚合层：直接读取现有各微服务的 JSON 数据文件，
/// 不侵入 auth / payment 服务的运行。只做只读聚合，不写回。
class AdminDataStore {
  AdminDataStore({
    required this.usersPath,
    required this.ordersPath,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final String usersPath;
  final String ordersPath;
  final DateTime Function() _now;

  /// 数据看板统计。
  Future<Map<String, dynamic>> readStats() async {
    final users = await _readUsers();
    final orders = await _readOrders();
    final now = _now().toUtc();
    final todayStart = DateTime.utc(now.year, now.month, now.day);
    final weekStart = todayStart.subtract(const Duration(days: 7));

    final activeMembers =
        users.where((u) => u['membershipActive'] == true).length;
    final paidOrders = orders.where((o) => o['status'] == 'paid').toList();
    final revenue = paidOrders.fold<double>(
      0,
      (sum, o) => sum + _amount(o['totalAmount']),
    );

    return {
      'totalUsers': users.length,
      'activeMembers': activeMembers,
      'totalOrders': orders.length,
      'paidOrders': paidOrders.length,
      'totalRevenue': double.parse(revenue.toStringAsFixed(2)),
      'newUsersToday':
          users.where((u) => _after(_date(u['createdAt']), todayStart)).length,
      'newUsersThisWeek':
          users.where((u) => _after(_date(u['createdAt']), weekStart)).length,
      'currency': 'CNY',
    };
  }

  /// 用户列表（不含 passwordHash），按最近登录倒序。
  Future<List<Map<String, dynamic>>> readUsers() async {
    final users = await _readUsers();
    users.sort(
        (a, b) => _date(b['lastLoginAt']).compareTo(_date(a['lastLoginAt'])));
    return users;
  }

  /// 订单列表（最新在前，按订单号时间戳倒序）。
  Future<List<Map<String, dynamic>>> readOrders() async {
    final orders = await _readOrders();
    orders.sort((a, b) => (b['orderId'] ?? '').compareTo(a['orderId'] ?? ''));
    return orders;
  }

  Future<List<Map<String, dynamic>>> _readUsers() async {
    final now = _now().toUtc();
    final list = await _readJsonList(usersPath);
    return list.map((raw) {
      final isMember = raw['isMember'] == true;
      final expiresAt = _nullableDate(raw['memberExpiresAt']);
      final active = isMember && (expiresAt == null || expiresAt.isAfter(now));
      return <String, dynamic>{
        'id': raw['id']?.toString() ?? '',
        'username': raw['username']?.toString() ?? '',
        'email': raw['email']?.toString() ?? '',
        'nickname': raw['nickname']?.toString() ?? '',
        'createdAt': raw['createdAt']?.toString() ?? '',
        'lastLoginAt': raw['lastLoginAt']?.toString() ?? '',
        'isMember': isMember,
        'membershipActive': active,
        'memberSince': raw['memberSince']?.toString(),
        'memberExpiresAt': raw['memberExpiresAt']?.toString(),
        'membershipDaysLeft': _daysLeft(expiresAt, now),
      };
    }).toList();
  }

  Future<List<Map<String, dynamic>>> _readOrders() async {
    final list = await _readJsonList(ordersPath);
    return list.map((raw) {
      return <String, dynamic>{
        'orderId': raw['orderId']?.toString() ?? '',
        'userId': raw['userId']?.toString() ?? '',
        'planId': raw['planId']?.toString() ?? '',
        'totalAmount': raw['totalAmount']?.toString() ?? '0',
        'status': raw['status']?.toString() ?? 'pending',
      };
    }).toList();
  }

  Future<List<Map<String, dynamic>>> _readJsonList(String path) async {
    try {
      final decoded = jsonDecode(await File(path).readAsString());
      if (decoded is List) {
        return decoded.whereType<Map>().map(Map<String, dynamic>.from).toList();
      }
    } on FileSystemException {
      return const [];
    } on FormatException {
      return const [];
    }
    return const [];
  }

  static double _amount(Object? value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  static DateTime _date(Object? value) {
    final parsed = _nullableDate(value);
    return parsed ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  }

  static DateTime? _nullableDate(Object? value) {
    final text = value?.toString().trim() ?? '';
    if (text.isEmpty) return null;
    return DateTime.tryParse(text)?.toUtc();
  }

  static bool _after(DateTime value, DateTime boundary) =>
      value.isAfter(boundary) || value.isAtSameMomentAs(boundary);

  static int? _daysLeft(DateTime? expiresAt, DateTime now) {
    if (expiresAt == null) return null;
    final left = expiresAt.difference(now).inHours;
    if (left <= 0) return 0;
    return (left / 24).ceil();
  }
}
