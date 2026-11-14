import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'admin_page.dart';
import 'support/admin_data.dart';
import 'support/eatwhat_jwt.dart';
import 'support/server_http.dart';

Future<void> main(List<String> args) async {
  final config = AdminServerConfig.fromEnvironment(
    Platform.environment,
    args: args,
  );
  final server = AdminServer(config);
  final httpServer = await server.start();

  stdout
    ..writeln(
      'EatWhat admin server listening on '
      'http://${httpServer.address.address}:${httpServer.port}',
    )
    ..writeln('GET  /admin        (运营后台单页)')
    ..writeln('POST /admin/api/login')
    ..writeln('GET  /admin/api/stats')
    ..writeln('GET  /admin/api/users')
    ..writeln('GET  /admin/api/orders');

  ProcessSignal.sigint.watch().listen((_) async {
    await httpServer.close(force: true);
    exit(0);
  });
}

/// 运营后台服务：管理员登录 + 数据看板 + 用户/订单管理。
/// 只读聚合现有 auth / payment 的 JSON 数据，不侵入其运行。
class AdminServer {
  AdminServer(this.config)
      : _store = AdminDataStore(
          usersPath: config.usersStorePath,
          ordersPath: config.ordersStorePath,
        );

  final AdminServerConfig config;
  final AdminDataStore _store;

  Future<HttpServer> start() async {
    final server = await HttpServer.bind(config.bindAddress, config.port);
    server.listen((request) => unawaited(_handle(request)));
    return server;
  }

  Future<void> _handle(HttpRequest request) async {
    try {
      final path = request.uri.path;

      if (request.method == 'GET' && path == '/health') {
        await writeJsonResponse(
          request.response,
          HttpStatus.ok,
          {'status': 'ok', 'service': 'admin'},
        );
        return;
      }

      if (request.method == 'GET' &&
          (path == '/' || path == '/admin' || path == '/admin/')) {
        request.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.html
          ..write(adminPageHtml);
        await request.response.close();
        return;
      }

      if (request.method == 'POST' && path == '/admin/api/login') {
        await _login(request);
        return;
      }

      if (!_authorized(request)) {
        await writeJsonError(
          request.response,
          HttpStatus.unauthorized,
          'unauthorized',
          '需要管理员登录',
        );
        return;
      }

      if (request.method == 'GET' && path == '/admin/api/stats') {
        await writeJsonResponse(
            request.response, HttpStatus.ok, await _store.readStats());
        return;
      }
      if (request.method == 'GET' && path == '/admin/api/users') {
        await writeJsonResponse(
          request.response,
          HttpStatus.ok,
          {'users': await _store.readUsers()},
        );
        return;
      }
      if (request.method == 'GET' && path == '/admin/api/orders') {
        await writeJsonResponse(
          request.response,
          HttpStatus.ok,
          {'orders': await _store.readOrders()},
        );
        return;
      }

      await writeJsonError(
        request.response,
        HttpStatus.notFound,
        'route_not_found',
        '路由不存在',
      );
    } on Object {
      await writeJsonError(
        request.response,
        HttpStatus.internalServerError,
        'internal_error',
        '服务内部错误',
      );
    }
  }

  Future<void> _login(HttpRequest request) async {
    final body = await _readJson(request);
    if (body == null) {
      await writeJsonError(
        request.response,
        HttpStatus.badRequest,
        'invalid_json',
        '请求体必须是 JSON 对象',
      );
      return;
    }
    final username = body['username']?.toString().trim() ?? '';
    final password = body['password']?.toString() ?? '';
    final ok = _constantTimeEquals(username, config.username) &&
        _constantTimeEquals(password, config.password);
    if (!ok) {
      // 统一口径，不区分用户不存在与密码错误。
      await writeJsonError(
        request.response,
        HttpStatus.unauthorized,
        'invalid_credentials',
        '用户名或密码错误',
      );
      return;
    }
    final token = EatWhatJwt.issue(
      userId: 'admin:$username',
      expiresAt: DateTime.now().add(config.tokenTtl),
      secret: config.jwtSecret,
    );
    await writeJsonResponse(request.response, HttpStatus.ok, {
      'token': token,
      'expiresIn': config.tokenTtl.inSeconds,
      'username': username,
    });
  }

  bool _authorized(HttpRequest request) {
    final header = request.headers.value(HttpHeaders.authorizationHeader) ?? '';
    final token =
        header.startsWith('Bearer ') ? header.substring(7).trim() : '';
    if (token.isEmpty) return false;
    final subject = EatWhatJwt.verify(token, secret: config.jwtSecret);
    return subject != null && subject.startsWith('admin:');
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  Future<Map<String, dynamic>?> _readJson(HttpRequest request) async {
    try {
      final text = await utf8.decoder.bind(request).join();
      final decoded = jsonDecode(text);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } on Object {
      return null;
    }
  }
}

class AdminServerConfig {
  const AdminServerConfig({
    required this.bindAddress,
    required this.port,
    required this.username,
    required this.password,
    required this.jwtSecret,
    required this.usersStorePath,
    required this.ordersStorePath,
    this.tokenTtl = const Duration(hours: 12),
  });

  factory AdminServerConfig.fromEnvironment(
    Map<String, String> environment, {
    List<String> args = const [],
  }) {
    final username = environment['ADMIN_USERNAME']?.trim() ?? '';
    final password = environment['ADMIN_PASSWORD'] ?? '';
    if (username.isEmpty || password.isEmpty) {
      throw StateError('需要配置 ADMIN_USERNAME 与 ADMIN_PASSWORD（管理员账号，不硬编码默认值）');
    }
    final secret = environment['ADMIN_JWT_SECRET']?.trim().isNotEmpty == true
        ? environment['ADMIN_JWT_SECRET']!.trim()
        : environment['EATWHAT_AUTH_JWT_SECRET']?.trim() ?? '';
    if (secret.length < 32) {
      throw StateError('ADMIN_JWT_SECRET（或 EATWHAT_AUTH_JWT_SECRET）至少 32 字符');
    }
    return AdminServerConfig(
      bindAddress: InternetAddress.tryParse(
            environment['ADMIN_BIND_ADDRESS'] ?? '',
          ) ??
          InternetAddress.loopbackIPv4,
      port: args.isNotEmpty
          ? int.tryParse(args.first) ?? 8792
          : int.tryParse(environment['ADMIN_PORT'] ?? '') ?? 8792,
      username: username,
      password: password,
      jwtSecret: secret,
      usersStorePath:
          environment['ADMIN_USERS_STORE_PATH']?.trim().isNotEmpty == true
              ? environment['ADMIN_USERS_STORE_PATH']!.trim()
              : '.dart_tool/eatwhat/users.json',
      ordersStorePath:
          environment['ADMIN_ORDERS_STORE_PATH']?.trim().isNotEmpty == true
              ? environment['ADMIN_ORDERS_STORE_PATH']!.trim()
              : 'payment_orders.json',
    );
  }

  final InternetAddress bindAddress;
  final int port;
  final String username;
  final String password;
  final String jwtSecret;
  final String usersStorePath;
  final String ordersStorePath;
  final Duration tokenTtl;
}
