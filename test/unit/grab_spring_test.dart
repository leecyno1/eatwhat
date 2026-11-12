import 'package:eatwhat_app/v2/features/home/game/grab_spring.dart';
import 'package:flutter_test/flutter_test.dart';

/// 抓取跟随用临界阻尼弹簧，闭式积分 → 帧率无关：30/60/120fps 手感一致，
/// 取代旧的每帧 0.35 lerp（太快、且随设备帧率漂移）。
void main() {
  group('GrabSpring', () {
    test('从静止收敛到目标', () {
      final spring = GrabSpring();
      var x = 0.0;
      for (var i = 0; i < 60; i++) {
        x = spring.update(x, 1.0, 1 / 60);
      }
      expect(x, closeTo(1.0, 1e-3));
    });

    test('帧率无关：30/60/120fps 在同一时刻落在同一点', () {
      double run(int fps) {
        final spring = GrabSpring(smoothTime: 0.18);
        var x = 0.0;
        final dt = 1 / fps;
        final steps = (0.4 * fps).round();
        for (var i = 0; i < steps; i++) {
          x = spring.update(x, 1.0, dt);
        }
        return x;
      }

      final at30 = run(30);
      final at60 = run(60);
      final at120 = run(120);
      // 闭式解可精确复合，帧率之间只允许浮点误差。
      expect(at60, closeTo(at30, 1e-9));
      expect(at120, closeTo(at60, 1e-9));
    });

    test('临界阻尼：从静止出发单调逼近、不过冲', () {
      final spring = GrabSpring(smoothTime: 0.2);
      var x = 0.0;
      var previous = 0.0;
      for (var i = 0; i < 120; i++) {
        x = spring.update(x, 1.0, 1 / 60);
        expect(x, lessThanOrEqualTo(1.0 + 1e-9));
        expect(x, greaterThanOrEqualTo(previous - 1e-9));
        previous = x;
      }
    });

    test('dt<=0 时原地不动', () {
      final spring = GrabSpring();
      expect(spring.update(0.3, 1.0, 0), 0.3);
      expect(spring.update(0.3, 1.0, -0.1), 0.3);
    });

    test('smoothTime 越大滞后越明显', () {
      double lag(double smoothTime) {
        final spring = GrabSpring(smoothTime: smoothTime);
        var x = 0.0;
        for (var i = 0; i < 12; i++) {
          x = spring.update(x, 1.0, 1 / 60); // 0.2s
        }
        return 1.0 - x;
      }

      expect(lag(0.30), greaterThan(lag(0.10)));
    });

    test('reset 清零速度', () {
      final spring = GrabSpring()..update(0.0, 1.0, 1 / 60);
      expect(spring.velocity, isNonZero);
      spring.reset();
      expect(spring.velocity, 0);
    });
  });
}
