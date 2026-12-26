import 'package:bett_box/views/proxies/multiplier_badge.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('parseProxyMultiplier & tier', () {
    test('解析常见倍率并归入正确的蓝→靛→紫分档', () {
      final cases = <(String, double?, ProxyMultiplierTier?, bool)>[
        ('[Derlin]-[中转0.1x]香港·41', 0.1, ProxyMultiplierTier.mistBlue, true),
        ('[Derlin]-[中转0.2x]香港·42', 0.2, ProxyMultiplierTier.mistBlue, true),
        ('[Derlin]-[直连0.5x]香港·33', 0.5, ProxyMultiplierTier.cobaltBlue, true),
        ('香港 01 0.8倍', 0.8, ProxyMultiplierTier.cobaltBlue, true),
        ('[Derlin]-[中转1x]香港·10', 1.0, ProxyMultiplierTier.standard, false),
        ('香港 IEPL 1.0x', 1.0, ProxyMultiplierTier.standard, false),
        ('山海 | 香港 01 1.5x', 1.5, ProxyMultiplierTier.softIndigo, true),
        ('[Derlin]-[灵车专线2x]香港·50', 2.0, ProxyMultiplierTier.indigoPurple, true),
        ('专线 4x 香港', 4.0, ProxyMultiplierTier.indigoPurple, true),
        ('专线 5x 日本', 5.0, ProxyMultiplierTier.deepPurple, true),
        ('专线 8x 新加坡', 8.0, ProxyMultiplierTier.deepPurple, true),
        ('专线 9x 台湾', 9.0, ProxyMultiplierTier.deepPlum, true),
        ('专线 10x 韩国', 10.0, ProxyMultiplierTier.deepPlum, true),
        ('极速专线 12x 英国', 12.0, ProxyMultiplierTier.deepPlum, true),
        ('尊享 IPLC 25x 香港', 25.0, ProxyMultiplierTier.deepPlum, true),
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

    test('浅色与深色模式色值：1x 返回 null，>10x 与 9~10x 同色封顶', () {
      expect(
        resolveMultiplierColor(ProxyMultiplierTier.standard, Brightness.light),
        isNull,
      );
      expect(
        resolveMultiplierColor(ProxyMultiplierTier.standard, Brightness.dark),
        isNull,
      );

      final lightColors = [
        for (final tier in ProxyMultiplierTier.values)
          if (tier != ProxyMultiplierTier.standard)
            resolveMultiplierColor(tier, Brightness.light),
      ];
      final darkColors = [
        for (final tier in ProxyMultiplierTier.values)
          if (tier != ProxyMultiplierTier.standard)
            resolveMultiplierColor(tier, Brightness.dark),
      ];

      expect(lightColors.every((c) => c != null), isTrue);
      expect(darkColors.every((c) => c != null), isTrue);
      expect(lightColors.toSet().length, 6);
      expect(darkColors.toSet().length, 6);

      // 9x、10x、15x 均封顶为 deepPlum
      expect(
        parseProxyMultiplier('专线 15x 香港')!.tier,
        equals(parseProxyMultiplier('专线 9x 香港')!.tier),
      );
      expect(
        resolveMultiplierColor(
          parseProxyMultiplier('专线 15x 香港')!.tier,
          Brightness.light,
        ),
        equals(const Color(0xFF4E1D6E)),
      );
      expect(
        resolveMultiplierColor(
          parseProxyMultiplier('专线 15x 香港')!.tier,
          Brightness.dark,
        ),
        equals(const Color(0xFFCD86EA)),
      );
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
    testWidgets('1x 隐藏，低/高倍率渲染圆点与数字且同色', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                ProxyMultiplierBadge(multiplier: ProxyMultiplier(1.0)),
                ProxyMultiplierBadge(multiplier: ProxyMultiplier(0.5)),
                ProxyMultiplierBadge(multiplier: ProxyMultiplier(15.0)),
              ],
            ),
          ),
        ),
      );

      expect(find.text('1x'), findsNothing);
      expect(find.text('0.5x'), findsOneWidget);
      expect(find.text('15x'), findsOneWidget);

      final text05 = tester.widget<Text>(find.text('0.5x'));
      expect(text05.style?.color, const Color(0xFF3B62A8));

      final text15 = tester.widget<Text>(find.text('15x'));
      expect(text15.style?.color, const Color(0xFF4E1D6E));
    });
  });
}
