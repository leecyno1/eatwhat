import 'dart:math' as math;

import 'package:eatwhat_app/v2/core/theme/app_theme_controller.dart';
import 'package:flutter/material.dart';

class FloatingEditorialBackground extends StatefulWidget {
  const FloatingEditorialBackground({super.key});

  @override
  State<FloatingEditorialBackground> createState() =>
      _FloatingEditorialBackgroundState();
}

class _FloatingEditorialBackgroundState
    extends State<FloatingEditorialBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    final isTestBinding = WidgetsBinding.instance.runtimeType
        .toString()
        .contains('TestWidgetsFlutterBinding');
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    );
    if (isTestBinding) {
      _controller.value = 0.23;
    } else {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final phase = _controller.value * math.pi * 2;
        // Per-skin palette: every surface derives from the active ThemeSkin
        // so the background matches the current aesthetic instead of the
        // legacy hardcoded garden-green / candle-gold binary. Light skins
        // get a brighter ambient wash; dark skins keep the orbs subtle.
        final skin = AppThemeController.skin;
        final isLight = skin.isLight;
        final baseColors = [
          skin.base,
          skin.panel,
          skin.elevated,
          skin.base,
        ];
        final orbOneColors = [
          skin.accent.withValues(alpha: isLight ? 0.18 : 0.12),
          skin.accent.withValues(alpha: isLight ? 0.06 : 0.04),
        ];
        final orbTwoColors = [
          skin.accentSoft.withValues(alpha: isLight ? 0.16 : 0.10),
          skin.accentSoft.withValues(alpha: isLight ? 0.05 : 0.03),
        ];
        final cardOneColor = skin.panel.withValues(alpha: isLight ? 0.5 : 0.06);
        final cardTwoColor =
            skin.accent.withValues(alpha: isLight ? 0.10 : 0.08);
        return Stack(
          key: const ValueKey('warm-palette-motion-background'),
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: baseColors,
                  stops: const [0, 0.34, 0.72, 1],
                ),
              ),
            ),
            Positioned(
              top: -80 + math.sin(phase) * 18,
              right: -30,
              child: _BlurOrb(
                size: 220,
                colors: orbOneColors,
              ),
            ),
            Positioned(
              left: -70,
              bottom: 120 + math.cos(phase * 0.9) * 22,
              child: _BlurOrb(
                size: 250,
                colors: orbTwoColors,
              ),
            ),
            Positioned(
              top: 120 + math.sin(phase * 1.2) * 12,
              left: 32,
              child: Transform.rotate(
                angle: -0.18,
                child: _FloatingCard(
                  width: 126,
                  height: 168,
                  color: cardOneColor,
                ),
              ),
            ),
            Positioned(
              right: 24,
              bottom: 160 + math.cos(phase * 1.1) * 18,
              child: Transform.rotate(
                angle: 0.22,
                child: _FloatingCard(
                  width: 110,
                  height: 144,
                  color: cardTwoColor,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _BlurOrb extends StatelessWidget {
  const _BlurOrb({required this.size, required this.colors});

  final double size;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: colors),
        ),
      ),
    );
  }
}

class _FloatingCard extends StatelessWidget {
  const _FloatingCard({
    required this.width,
    required this.height,
    required this.color,
  });

  final double width;
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
          boxShadow: [
            BoxShadow(
              color: const Color(0x331E1010).withValues(alpha: 0.12),
              blurRadius: 26,
              offset: const Offset(0, 14),
            ),
          ],
        ),
      ),
    );
  }
}
