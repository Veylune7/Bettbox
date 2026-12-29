import 'package:material_ui/material_ui.dart';

/// 节点倍率分档（与 FlClash Fork 定版样式一致）：
/// - `standard`（1x）：隐藏不占位；
/// - `regular`（<10x，含 <1x）：无底色灰字；
/// - `high`（>=10x）：实心琥珀/深橙胶囊 + 警告图标 + 白色加粗。
enum ProxyMultiplierTier { standard, regular, high }

/// 节点倍率解析结果。
@immutable
class ProxyMultiplier {
  final double value;

  const ProxyMultiplier(this.value);

  static const _epsilon = 1e-6;
  static const _highThreshold = 10.0;

  /// 是否为标准 1x 倍率。
  bool get isStandard => (value - 1.0).abs() <= _epsilon;

  /// 是否应在卡片上显示（1x 隐藏不显示）。
  bool get shouldDisplay => !isStandard;

  /// 对应倍率分档。
  ProxyMultiplierTier get tier {
    if (isStandard) return ProxyMultiplierTier.standard;
    if (value >= _highThreshold - _epsilon) return ProxyMultiplierTier.high;
    return ProxyMultiplierTier.regular;
  }

  /// 标准化展示文案，例如 `0.1x`、`0.5x`、`1.5x`、`2x`、`12x`。
  String get label {
    final rounded = value.roundToDouble();
    if ((value - rounded).abs() < _epsilon) {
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
      other is ProxyMultiplier && (other.value - value).abs() < _epsilon;

  @override
  int get hashCode => (value * 100).round().hashCode;
}

/// 节点显示名称（仅用于 UI 渲染，不改动底层 `proxy.name`）。
@immutable
class ProxyDisplayName {
  /// 规整双标签命名拆出的顶行（如 `Derlin·中转`），未拆行时为 `null`。
  final String? header;

  /// 主行（拆行时如 `香港·41`；未拆行时为清洗倍率后的完整展示名）。
  final String primary;

  const ProxyDisplayName({this.header, required this.primary});

  bool get isSplit => header != null && header!.isNotEmpty;

  /// 单行模式（`ProxyCardType.min`）拼接展示文本。
  String get singleLine => isSplit ? '$header $primary' : primary;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProxyDisplayName &&
          other.header == header &&
          other.primary == primary;

  @override
  int get hashCode => Object.hash(header, primary);

  @override
  String toString() =>
      isSplit ? 'ProxyDisplayName($header / $primary)' : 'ProxyDisplayName($primary)';
}

/// 常见节点命名倍率正则（按明确程度从高到低匹配，避免误伤节点编号与协议名）。
final _multiplierPatterns = <RegExp>[
  // 显式中文前缀：倍率0.8 / 倍率:1.5 / 倍率 2 / 倍率1.5x
  RegExp(r'倍率\s*[:：]?\s*(\d+(?:\.\d+)?)\s*(?:[xX×]|倍率?)?(?![A-Za-z0-9])'),
  // 数字后置单位：2x / 0.5X / 1.5× / 0.8倍 / 0.5倍率
  RegExp(r'(?<![A-Za-z0-9.])(\d+(?:\.\d+)?)\s*(?:[xX×]|倍率?)(?![A-Za-z0-9])'),
  // 符号前置：x0.5 / X2 / ×1.5（排除字母紧贴如 x25519、mx1）
  RegExp(r'(?<![A-Za-z0-9])(?:[xX×])\s*(\d+(?:\.\d+)?)(?![A-Za-z0-9.])'),
  // 括号内小数：[0.5] / (0.8) / 【1.5】 / （0.25）（仅匹配小数，避免把 [01] 编号当倍率）
  RegExp(r'[\[\(（【]\s*(\d+\.\d+)\s*[\]\)）】]'),
];

/// 放宽上限至 100x，覆盖高倍专线并过滤年份/加密套件等大数。
const _maxValidMultiplier = 100.0;

({ProxyMultiplier multiplier, RegExpMatch match})? _matchMultiplier(
  String name,
) {
  if (name.isEmpty) return null;
  for (final pattern in _multiplierPatterns) {
    for (final match in pattern.allMatches(name)) {
      final raw = match.group(1);
      if (raw == null) continue;
      final parsed = double.tryParse(raw);
      if (parsed == null || parsed.isNaN || parsed.isInfinite) continue;
      if (parsed >= 0 && parsed <= _maxValidMultiplier) {
        return (multiplier: ProxyMultiplier(parsed), match: match);
      }
    }
  }
  return null;
}

/// 从节点名称解析流量倍率；未匹配或超出合理区间返回 `null`。
ProxyMultiplier? parseProxyMultiplier(String name) {
  return _matchMultiplier(name)?.multiplier;
}

final _emptyBracketsPattern = RegExp(
  r'[\[\(（【]\s*[-_|·/,:：]*\s*[\]\)）】]',
);
final _openBracketLeadingSepPattern = RegExp(
  r'([\[\(（【])\s*[-_|·/,:：]+\s*',
);
final _closeBracketTrailingSepPattern = RegExp(
  r'\s*[-_|·/,:：]+\s*([\]\)）】])',
);
final _openBracketLeadingSpacePattern = RegExp(r'([\[\(（【])\s+');
final _closeBracketTrailingSpacePattern = RegExp(r'\s+([\]\)）】])');
final _duplicateSepPattern = RegExp(r'\s*([|·/])\s*(?:\1\s*)+');
final _duplicateDashPattern = RegExp(r'(?:\s*-\s*){2,}');
final _multiSpacePattern = RegExp(r'\s{2,}');
final _edgeSepPattern = RegExp(r'^[\s\-_|·/,:：]+|[\s\-_|·/,:：]+$');

final _alnumEndPattern = RegExp(r'[A-Za-z0-9]$');
final _alnumStartPattern = RegExp(r'^[A-Za-z0-9]');

/// 清洗节点展示名中的倍率片段（仅作用于显示层，不改动底层节点名）。
/// 例如：`[Derlin]-[中转0.1x]香港·41` → `[Derlin]-[中转]香港·41`，
/// `香港 01 [2x]` → `香港 01`，`🇭🇰 香港 0.5x` → `🇭🇰 香港`。
String stripProxyMultiplier(String name) {
  final matched = _matchMultiplier(name);
  if (matched == null) return name;

  final match = matched.match;
  final before = name.substring(0, match.start);
  final after = name.substring(match.end);
  final needJoinSpace =
      _alnumEndPattern.hasMatch(before) && _alnumStartPattern.hasMatch(after);
  var cleaned = needJoinSpace ? '$before $after' : '$before$after';

  // 先清除因移除倍率而变空的成对括号（如 `[2x]`、`(0.5x)`、`【1.5】`）。
  cleaned = cleaned.replaceAll(_emptyBracketsPattern, ' ');
  // 清理括号内部首尾残留分隔符（如 `[中转 0.1x]` → `[中转]`、`[中转·]` → `[中转]`）。
  cleaned = cleaned.replaceAllMapped(
    _openBracketLeadingSepPattern,
    (m) => m.group(1)!,
  );
  cleaned = cleaned.replaceAllMapped(
    _closeBracketTrailingSepPattern,
    (m) => m.group(1)!,
  );
  // 还原 `[中转 ]` → `[中转]`（清除括号内残留空白）。
  cleaned = cleaned.replaceAllMapped(
    _openBracketLeadingSpacePattern,
    (m) => m.group(1)!,
  );
  cleaned = cleaned.replaceAllMapped(
    _closeBracketTrailingSpacePattern,
    (m) => m.group(1)!,
  );
  // 折叠因移除中间/尾部倍率产生的连续分隔符与首尾孤立符号。
  cleaned = cleaned.replaceAllMapped(
    _duplicateSepPattern,
    (m) => ' ${m.group(1)!} ',
  );
  cleaned = cleaned.replaceAll(_duplicateDashPattern, '-');
  cleaned = cleaned.replaceAll(_multiSpacePattern, ' ');
  cleaned = cleaned.replaceAll(_edgeSepPattern, '');

  return cleaned.isEmpty ? name : cleaned;
}

/// 严格匹配双括号规整命名，如 `[Derlin]-[中转]香港·41`、`【Derlin】-【灵车专线】台湾·51`。
/// 拆不准一律回退未拆行，避免误伤山海 / SOLO / 自建节点名。
final _structuredDoubleTagPattern = RegExp(
  r'^\s*[\[【]\s*([^\[\]【】]{1,16}?)\s*[\]】]\s*[-_|·/]?\s*[\[【]\s*([^\[\]【】]{1,16}?)\s*[\]】]\s*[-_|·/]?\s*(.+?)\s*$',
);

final _punctuationOnlyPattern = RegExp(r'^[\s\-_|·/,:：.0-9]+$');

/// 生成节点卡片展示名：先做倍率显示层清洗，再对规整双标签命名拆「机场·类型 / 地区·编号」两行。
ProxyDisplayName formatProxyDisplayName(String rawName) {
  final cleaned = stripProxyMultiplier(rawName);
  final match = _structuredDoubleTagPattern.firstMatch(cleaned);
  if (match == null) {
    return ProxyDisplayName(primary: cleaned);
  }

  final provider = match.group(1)?.trim() ?? '';
  final lineType = match.group(2)?.trim() ?? '';
  final body = match.group(3)?.trim() ?? '';

  if (provider.isEmpty ||
      lineType.isEmpty ||
      body.length < 2 ||
      _punctuationOnlyPattern.hasMatch(body)) {
    return ProxyDisplayName(primary: cleaned);
  }

  return ProxyDisplayName(
    header: '$provider·$lineType',
    primary: body,
  );
}

typedef ProxyMultiplierColors = ({Color? background, Color foreground});

const _highBadgePadding = EdgeInsets.symmetric(horizontal: 6, vertical: 3);
const _highIconSize = 12.0;
const _highIconGap = 3.0;

// 与 FlClash Fork 一致：浅色 65%、深色 60%，确保在卡片表面满足 WCAG AA（≥4.5:1）。
const _lightRegularAlpha = 0.65;
const _darkRegularAlpha = 0.6;

/// 解析倍率徽章配色：
/// - `standard`（1x）：返回 `null`，隐藏不占位；
/// - `regular`（<10x）：无底色灰字（主题 `onSurface` 浅色 65% / 深色 60%）；
/// - `high`（>=10x）：实心琥珀/深橙底（浅色 `#B85408` / 深色 `#BD5600`）+ 白色前景。
ProxyMultiplierColors? resolveMultiplierColors(
  ProxyMultiplierTier tier,
  ColorScheme colorScheme,
) {
  final isDark = colorScheme.brightness == Brightness.dark;
  return switch (tier) {
    ProxyMultiplierTier.standard => null,
    ProxyMultiplierTier.regular => (
      background: null,
      foreground: colorScheme.onSurface.withValues(
        alpha: isDark ? _darkRegularAlpha : _lightRegularAlpha,
      ),
    ),
    ProxyMultiplierTier.high => (
      background: isDark ? const Color(0xFFBD5600) : const Color(0xFFB85408),
      foreground: Colors.white,
    ),
  };
}

/// 估算右上角倍率徽章水平占位宽度，用于标题首行避让。
double estimateMultiplierBadgeWidth(ProxyMultiplier multiplier) {
  if (!multiplier.shouldDisplay) return 0;
  if (multiplier.tier == ProxyMultiplierTier.high) {
    // 胶囊左右内边距 12 + 警告图标 12 + 间距 3 + 加粗等宽字符（约 7.2/字）+ 左侧避让余量 8
    return 35.0 + multiplier.label.length * 7.2;
  }
  // 无底色灰字：等宽字符（约 6.8/字）+ 左侧避让余量 8
  final estimated = multiplier.label.length * 6.8 + 8.0;
  return estimated < 24.0 ? 24.0 : estimated;
}

/// 节点卡右上角倍率徽章（与 FlClash Fork 定版样式一致）：
/// - `1x`：隐藏不占位；
/// - `<10x`：无底色灰字（11dp 常规字重等宽数字）；
/// - `>=10x`：实心琥珀/深橙胶囊 + 警告图标 + 白色加粗等宽数字。
class ProxyMultiplierBadge extends StatelessWidget {
  final ProxyMultiplier multiplier;

  /// 用于与标题首行垂直居中对齐的高度；未指定时按自身紧凑尺寸渲染。
  final double? height;

  const ProxyMultiplierBadge({
    super.key,
    required this.multiplier,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final tier = multiplier.tier;
    final colors = resolveMultiplierColors(
      tier,
      Theme.of(context).colorScheme,
    );
    if (colors == null) {
      return const SizedBox.shrink();
    }
    final isHigh = tier == ProxyMultiplierTier.high;
    final baseStyle =
        Theme.of(context).textTheme.labelSmall ?? const TextStyle();
    final label = Text(
      multiplier.label,
      maxLines: 1,
      softWrap: false,
      semanticsLabel: isHigh
          ? '高倍率 ${multiplier.label}'
          : '倍率 ${multiplier.label}',
      style: baseStyle.copyWith(
        fontSize: 11,
        height: 1.0,
        fontWeight: isHigh ? FontWeight.w700 : FontWeight.w400,
        color: colors.foreground,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    final Widget badge = isHigh
        ? DecoratedBox(
            decoration: ShapeDecoration(
              color: colors.background,
              shape: const StadiumBorder(),
            ),
            child: Padding(
              padding: _highBadgePadding,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                spacing: _highIconGap,
                children: [
                  Icon(
                    Icons.warning_rounded,
                    size: _highIconSize,
                    color: colors.foreground,
                  ),
                  label,
                ],
              ),
            ),
          )
        : label;
    if (height == null) {
      return badge;
    }
    return SizedBox(
      height: height,
      child: Center(widthFactor: 1, child: badge),
    );
  }
}
