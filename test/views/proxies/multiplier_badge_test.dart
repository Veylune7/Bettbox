import 'dart:math' as math;

import 'package:bett_box/views/proxies/multiplier_badge.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double _relativeLuminance(Color color) {
  double linearize(double channel) => channel <= 0.03928
      ? channel / 12.92
      : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * linearize(color.r) +
      0.7152 * linearize(color.g) +
      0.0722 * linearize(color.b);
}

double _contrastRatio(Color a, Color b) {
  final la = _relativeLuminance(a);
  final lb = _relativeLuminance(b);
  final lighter = math.max(la, lb);
  final darker = math.min(la, lb);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('parseProxyMultiplier & tier', () {
    test('解析常见倍率并归入 standard / regular / high 分档', () {
      final cases = <(String, double?, ProxyMultiplierTier?, bool)>[
        ('[Derlin]-[中转0.1x]香港·41', 0.1, ProxyMultiplierTier.regular, true),
        ('[Derlin]-[中转0.2x]香港·42', 0.2, ProxyMultiplierTier.regular, true),
        ('[Derlin]-[直连0.5x]香港·33', 0.5, ProxyMultiplierTier.regular, true),
        ('香港 01 0.8倍', 0.8, ProxyMultiplierTier.regular, true),
        ('[Derlin]-[中转1x]香港·10', 1.0, ProxyMultiplierTier.standard, false),
        ('香港 IEPL 1.0x', 1.0, ProxyMultiplierTier.standard, false),
        ('山海 | 香港 01 1.5x', 1.5, ProxyMultiplierTier.regular, true),
        ('[Derlin]-[灵车专线2x]香港·50', 2.0, ProxyMultiplierTier.regular, true),
        ('专线 4x 香港', 4.0, ProxyMultiplierTier.regular, true),
        ('专线 5x 日本', 5.0, ProxyMultiplierTier.regular, true),
        ('专线 8x 新加坡', 8.0, ProxyMultiplierTier.regular, true),
        ('专线 9.9x 台湾', 9.9, ProxyMultiplierTier.regular, true),
        ('专线 10x 韩国', 10.0, ProxyMultiplierTier.high, true),
        ('极速专线 12x 英国', 12.0, ProxyMultiplierTier.high, true),
        ('尊享 IPLC 25x 香港', 25.0, ProxyMultiplierTier.high, true),
        ('尊享 IPLC 100x 香港', 100.0, ProxyMultiplierTier.high, true),
      ];

      for (final (name, expectedValue, expectedTier, shouldDisplay) in cases) {
        final parsed = parseProxyMultiplier(name);
        expect(parsed?.value, expectedValue, reason: name);
        expect(parsed?.tier, expectedTier, reason: name);
        expect(parsed?.shouldDisplay, shouldDisplay, reason: name);
      }
    });

    test('无倍率与易误伤节点返回 null', () {
      const noMultiplierNames = [
        '[Derlin]-[中转]新加坡·38',
        '山海-香港-IEPL-01',
        'SOLO | 🇯🇵 日本 01',
        'aws-x25519-tokyo-01',
        '香港 01 [02]',
        '🇭🇰 自建-香港-CN2',
        '',
      ];
      for (final name in noMultiplierNames) {
        expect(parseProxyMultiplier(name), isNull, reason: name);
      }
    });

    test('浅色与深色模式色值及 WCAG AA 对比度校验', () {
      for (final brightness in Brightness.values) {
        final isDark = brightness == Brightness.dark;
        final scheme = ColorScheme.fromSeed(
          seedColor: const Color(0xFF4F46E5),
          brightness: brightness,
        );
        expect(
          resolveMultiplierColors(ProxyMultiplierTier.standard, scheme),
          isNull,
        );

        final regular = resolveMultiplierColors(
          ProxyMultiplierTier.regular,
          scheme,
        )!;
        expect(regular.background, isNull);
        expect(
          regular.foreground,
          scheme.onSurface.withValues(alpha: isDark ? 0.6 : 0.65),
        );
        for (final surface in [scheme.surface, scheme.surfaceContainerLow]) {
          expect(
            _contrastRatio(
              Color.alphaBlend(regular.foreground, surface),
              surface,
            ),
            greaterThanOrEqualTo(4.5),
            reason: 'regular/$brightness contrast below WCAG AA',
          );
        }

        final high = resolveMultiplierColors(
          ProxyMultiplierTier.high,
          scheme,
        )!;
        expect(
          high.background,
          isDark ? const Color(0xFFBD5600) : const Color(0xFFB85408),
        );
        expect(high.foreground, Colors.white);
        expect(
          _contrastRatio(high.foreground, high.background!),
          greaterThanOrEqualTo(4.5),
          reason: 'high/$brightness contrast below WCAG AA',
        );
      }
    });

    test('占位宽度估算：1x 为 0，高倍率胶囊宽于常规灰字', () {
      expect(estimateMultiplierBadgeWidth(const ProxyMultiplier(1.0)), 0);
      final regularWidth = estimateMultiplierBadgeWidth(
        const ProxyMultiplier(5.0),
      );
      final highWidth = estimateMultiplierBadgeWidth(
        const ProxyMultiplier(10.0),
      );
      expect(regularWidth, greaterThan(0));
      expect(highWidth, greaterThan(regularWidth));
    });
  });

  group('stripProxyMultiplier & formatProxyDisplayName', () {
    test('Derlin 规整命名清洗倍率并拆两行（机场·类型 / 地区·编号）', () {
      expect(
        stripProxyMultiplier('[Derlin]-[中转0.1x]香港·41'),
        '[Derlin]-[中转]香港·41',
      );
      expect(
        formatProxyDisplayName('[Derlin]-[中转0.1x]香港·41'),
        const ProxyDisplayName(header: 'Derlin·中转', primary: '香港·41'),
      );
      expect(
        formatProxyDisplayName('[Derlin]-[直连0.5x]香港·33'),
        const ProxyDisplayName(header: 'Derlin·直连', primary: '香港·33'),
      );
      expect(
        formatProxyDisplayName('[Derlin]-[灵车专线2x]香港·50'),
        const ProxyDisplayName(header: 'Derlin·灵车专线', primary: '香港·50'),
      );
      expect(
        formatProxyDisplayName('[Derlin]-[中转]新加坡·38'),
        const ProxyDisplayName(header: 'Derlin·中转', primary: '新加坡·38'),
      );
      expect(
        formatProxyDisplayName('[Derlin]-[中转1x]香港·10'),
        const ProxyDisplayName(header: 'Derlin·中转', primary: '香港·10'),
      );
      expect(
        formatProxyDisplayName('[Derlin]-[极速15x]台湾·08'),
        const ProxyDisplayName(header: 'Derlin·极速', primary: '台湾·08'),
      );
    });

    test('山海 / SOLO / 自建节点名绝不误拆行，仅温和清洗倍率', () {
      // 山海式命名
      expect(
        formatProxyDisplayName('🇭🇰 山海-香港-IEPL-01 0.5x'),
        const ProxyDisplayName(primary: '🇭🇰 山海-香港-IEPL-01'),
      );
      expect(
        formatProxyDisplayName('[山海] 香港·IEPL·01 [2x]'),
        const ProxyDisplayName(primary: '[山海] 香港·IEPL·01'),
      );
      expect(
        formatProxyDisplayName('山海 | 日本 02 · 倍率1.5x'),
        const ProxyDisplayName(primary: '山海 | 日本 02'),
      );
      expect(
        formatProxyDisplayName('山海 | 香港 01 | 2x | IEPL'),
        const ProxyDisplayName(primary: '山海 | 香港 01 | IEPL'),
      );
      expect(
        formatProxyDisplayName('山海-新加坡-03'),
        const ProxyDisplayName(primary: '山海-新加坡-03'),
      );

      // SOLO 式命名
      expect(
        formatProxyDisplayName('SOLO | 🇯🇵 日本 01'),
        const ProxyDisplayName(primary: 'SOLO | 🇯🇵 日本 01'),
      );
      expect(
        formatProxyDisplayName('[SOLO] 🇸🇬 新加坡 02 (1.5x)'),
        const ProxyDisplayName(primary: '[SOLO] 🇸🇬 新加坡 02'),
      );

      // 自建节点名
      expect(
        formatProxyDisplayName('aws-tokyo-vless-x25519'),
        const ProxyDisplayName(primary: 'aws-tokyo-vless-x25519'),
      );
      expect(
        formatProxyDisplayName('自建-洛杉矶-CN2'),
        const ProxyDisplayName(primary: '自建-洛杉矶-CN2'),
      );
    });

    test('倍率在名尾、1x、>10x 与含国旗 emoji 场景', () {
      // 倍率在名尾
      expect(
        formatProxyDisplayName('香港-IEPL-01-2x'),
        const ProxyDisplayName(primary: '香港-IEPL-01'),
      );
      expect(
        formatProxyDisplayName('台湾 05 0.1x'),
        const ProxyDisplayName(primary: '台湾 05'),
      );
      // 1x 清洗后不留残留符号
      expect(
        formatProxyDisplayName('🇯🇵 日本-01 [1x]'),
        const ProxyDisplayName(primary: '🇯🇵 日本-01'),
      );
      // >10x 清洗
      expect(
        formatProxyDisplayName('🇺🇸 美国-IPLC-01 12x'),
        const ProxyDisplayName(primary: '🇺🇸 美国-IPLC-01'),
      );
      // 双括号 + 国旗 emoji
      expect(
        formatProxyDisplayName('[Derlin]-[中转0.1x]🇭🇰 香港·41'),
        const ProxyDisplayName(header: 'Derlin·中转', primary: '🇭🇰 香港·41'),
      );
      // 极端只含倍率的名称不清空，回退原名
      expect(
        formatProxyDisplayName('2x'),
        const ProxyDisplayName(primary: '2x'),
      );
    });
  });

  group('ProxyMultiplierBadge widget', () {
    for (final brightness in Brightness.values) {
      testWidgets(
        '${brightness.name} 模式：1x 隐藏、<10x 无底色灰字、>=10x 琥珀胶囊+警告图标',
        (tester) async {
          final scheme = ColorScheme.fromSeed(
            seedColor: const Color(0xFF4F46E5),
            brightness: brightness,
          );
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(colorScheme: scheme),
              home: const Scaffold(
                body: Column(
                  children: [
                    ProxyMultiplierBadge(
                      key: ValueKey('1x'),
                      multiplier: ProxyMultiplier(1.0),
                      height: 20,
                    ),
                    ProxyMultiplierBadge(
                      key: ValueKey('0.5x'),
                      multiplier: ProxyMultiplier(0.5),
                      height: 20,
                    ),
                    ProxyMultiplierBadge(
                      key: ValueKey('5x'),
                      multiplier: ProxyMultiplier(5.0),
                      height: 20,
                    ),
                    ProxyMultiplierBadge(
                      key: ValueKey('9.9x'),
                      multiplier: ProxyMultiplier(9.9),
                      height: 20,
                    ),
                    ProxyMultiplierBadge(
                      key: ValueKey('10x'),
                      multiplier: ProxyMultiplier(10.0),
                      height: 20,
                    ),
                    ProxyMultiplierBadge(
                      key: ValueKey('25x'),
                      multiplier: ProxyMultiplier(25.0),
                      height: 20,
                    ),
                  ],
                ),
              ),
            ),
          );

          Finder inside(String label, Type type) => find.descendant(
            of: find.byKey(ValueKey(label)),
            matching: find.byType(type),
          );

          expect(find.text('1x'), findsNothing);
          expect(tester.getSize(find.byKey(const ValueKey('1x'))), Size.zero);

          final isDark = brightness == Brightness.dark;
          final gray = scheme.onSurface.withValues(alpha: isDark ? 0.6 : 0.65);
          for (final label in ['0.5x', '5x', '9.9x']) {
            final text = tester.widget<Text>(find.text(label));
            expect(text.style?.color, gray, reason: label);
            expect(text.style?.fontSize, 11, reason: label);
            expect(text.style?.height, 1.0, reason: label);
            expect(text.style?.fontWeight, FontWeight.w400, reason: label);
            expect(
              text.style?.fontFeatures,
              contains(const FontFeature.tabularFigures()),
              reason: label,
            );
            expect(text.semanticsLabel, '倍率 $label');
            expect(inside(label, DecoratedBox), findsNothing, reason: label);
            expect(inside(label, Icon), findsNothing, reason: label);
          }

          final amber = isDark
              ? const Color(0xFFBD5600)
              : const Color(0xFFB85408);
          for (final label in ['10x', '25x']) {
            final text = tester.widget<Text>(find.text(label));
            expect(text.style?.color, Colors.white, reason: label);
            expect(text.style?.fontSize, 11, reason: label);
            expect(text.style?.height, 1.0, reason: label);
            expect(text.style?.fontWeight, FontWeight.w700, reason: label);
            expect(
              text.style?.fontFeatures,
              contains(const FontFeature.tabularFigures()),
              reason: label,
            );
            expect(text.semanticsLabel, '高倍率 $label');

            final box = tester.widget<DecoratedBox>(
              inside(label, DecoratedBox),
            );
            final decoration = box.decoration as ShapeDecoration;
            expect(decoration.color, amber, reason: label);
            expect(decoration.shape, const StadiumBorder(), reason: label);

            final icon = tester.widget<Icon>(inside(label, Icon));
            expect(icon.icon, Icons.warning_rounded, reason: label);
            expect(icon.size, 12.0, reason: label);
            expect(icon.color, Colors.white, reason: label);

            final pillRect = tester.getRect(inside(label, DecoratedBox));
            expect(pillRect.height, lessThanOrEqualTo(20), reason: label);
          }
        },
      );
    }
  });
}
