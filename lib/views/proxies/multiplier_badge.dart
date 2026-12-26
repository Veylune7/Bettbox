import 'package:bett_box/common/common.dart';
import 'package:material_ui/material_ui.dart';

/// 节点倍率解析结果。
@immutable
class ProxyMultiplier {
  final double value;

  const ProxyMultiplier(this.value);

  /// 标准化展示文案，例如 `0.5x`、`1.5x`、`2x`。
  String get label {
    final rounded = value.roundToDouble();
    if ((value - rounded).abs() < 1e-6) {
      return '${rounded.toInt()}x';
    }
    final trimmed = value
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'\.?0+$'), '');
    return '${trimmed}x';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProxyMultiplier && (other.value - value).abs() < 1e-6;

  @override
  int get hashCode => (value * 100).round().hashCode;
}

/// 常见节点命名倍率正则（按明确程度从高到低匹配，避免误伤节点编号与协议名）。
final _multiplierPatterns = <RegExp>[
  // 显式中文前缀：倍率0.8 / 倍率:1.5 / 倍率 2
  RegExp(r'倍率\s*[:：]?\s*(\d+(?:\.\d+)?)'),
  // 数字后置单位：2x / 0.5X / 1.5× / 0.8倍 / 0.5倍率
  RegExp(r'(?<![A-Za-z0-9.])(\d+(?:\.\d+)?)\s*(?:[xX×]|倍率?)(?![A-Za-z0-9])'),
  // 符号前置：x0.5 / X2 / ×1.5（排除字母紧贴如 x25519、mx1）
  RegExp(r'(?<![A-Za-z0-9])(?:[xX×])\s*(\d+(?:\.\d+)?)(?![A-Za-z0-9.])'),
  // 括号内小数：[0.5] / (0.8) / 【1.5】 / （0.25）（仅匹配小数，避免把 [01] 编号当倍率）
  RegExp(r'[\[\(（【]\s*(\d+\.\d+)\s*[\]\)）】]'),
];

const _maxValidMultiplier = 20.0;

/// 从节点名称解析流量倍率；未匹配或超出合理区间返回 `null`。
ProxyMultiplier? parseProxyMultiplier(String name) {
  if (name.isEmpty) return null;
  for (final pattern in _multiplierPatterns) {
    final match = pattern.firstMatch(name);
    if (match == null) continue;
    final raw = match.group(1);
    if (raw == null) continue;
    final parsed = double.tryParse(raw);
    if (parsed == null || parsed.isNaN || parsed.isInfinite) continue;
    if (parsed >= 0 && parsed <= _maxValidMultiplier) {
      return ProxyMultiplier(parsed);
    }
  }
  return null;
}

/// 节点卡倍率小徽章：按倍率档位使用低饱和多色区分，不抢占标题与延迟空间。
class ProxyMultiplierBadge extends StatelessWidget {
  final ProxyMultiplier multiplier;

  const ProxyMultiplierBadge({super.key, required this.multiplier});

  ({Color background, Color foreground}) _resolveColors(BuildContext context) {
    final colorScheme = context.colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    final value = multiplier.value;

    // 低倍率 (< 1x)：低饱和鼠尾草绿
    if (value < 1.0 - 1e-6) {
      return isDark
          ? (
              background: const Color(0xFF6BC49C).withValues(alpha: 0.16),
              foreground: const Color(0xFF8BD8B4),
            )
          : (
              background: const Color(0xFF2E7D5B).withValues(alpha: 0.12),
              foreground: const Color(0xFF286B50),
            );
    }

    // 标准倍率 (= 1x)：低饱和中性灰，贴合系统次级文字色
    if ((value - 1.0).abs() <= 1e-6) {
      return (
        background: colorScheme.onSurfaceVariant.withValues(
          alpha: isDark ? 0.16 : 0.10,
        ),
        foreground: colorScheme.onSurfaceVariant,
      );
    }

    // 中高倍率 (1x < v <= 2x)：低饱和暖琥珀
    if (value <= 2.0 + 1e-6) {
      return isDark
          ? (
              background: const Color(0xFFE5B567).withValues(alpha: 0.16),
              foreground: const Color(0xFFECC582),
            )
          : (
              background: const Color(0xFFB7791F).withValues(alpha: 0.12),
              foreground: const Color(0xFF8C5A14),
            );
    }

    // 高倍率 (> 2x)：低饱和陶土玫瑰红
    return isDark
        ? (
            background: const Color(0xFFE68A8A).withValues(alpha: 0.16),
            foreground: const Color(0xFFF0A6A6),
          )
        : (
            background: const Color(0xFFB84A4A).withValues(alpha: 0.12),
            foreground: const Color(0xFF9B3B3B),
          );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.colorScheme.brightness == Brightness.dark;
    final colors = _resolveColors(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: colors.foreground.withValues(alpha: isDark ? 0.24 : 0.18),
          width: 0.5,
        ),
      ),
      child: Text(
        multiplier.label,
        maxLines: 1,
        softWrap: false,
        style: context.textTheme.labelSmall?.copyWith(
          fontSize: 10,
          height: 1.15,
          fontWeight: FontWeight.w600,
          color: colors.foreground,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
