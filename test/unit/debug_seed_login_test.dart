import 'package:eatwhat_app/core/services/auth_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  tearDown(() async {
    dotenv.clean();
    await AuthService.logout();
  });

  test('调试默认登录共用测试账号（本地会员态）', () async {
    await AuthService.initialize();
    expect(AuthService.isLoggedIn, isFalse);

    final ok = await AuthService.autoLoginSeedForDebug();

    expect(ok, isTrue);
    expect(AuthService.isLoggedIn, isTrue);
    expect(AuthService.currentUser?.nickname, '管理员');
    expect(AuthService.currentUser?.isMember, isTrue);
  });

  test('配置了远端认证地址时仍强制本地登录，不依赖网络', () async {
    // 生产 .env 会设置远端认证地址；调试默认登录必须绕过远端，
    // 直接用本地种子账号，保证模拟器验收一启动就是已登录态。
    dotenv.testLoad(
      fileInput: 'EATWHAT_AUTH_BASE_URL=https://auth.invalid.example',
    );
    await AuthService.initialize();

    final ok = await AuthService.autoLoginSeedForDebug();

    expect(ok, isTrue);
    expect(AuthService.isLoggedIn, isTrue);
    expect(AuthService.currentUser?.username, AuthService.seedUsername);
  });

  test('已登录时重复调用幂等返回 true', () async {
    await AuthService.initialize();
    await AuthService.autoLoginSeedForDebug();
    expect(AuthService.isLoggedIn, isTrue);

    final ok = await AuthService.autoLoginSeedForDebug();

    expect(ok, isTrue);
    expect(AuthService.isLoggedIn, isTrue);
  });
}
