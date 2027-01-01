import 'package:material_ui/material_ui.dart';

/// 节点倍率分档（与 FlClash Fork 定版样式一致，五档彩色胶囊）：
/// - standard（1x）：隐藏不占位；
/// - regular（<10x，含 <1x）：彩色胶囊，颜色随倍率升高由蓝渐至橙；
/// - high（>=10x）：红色胶囊 + 警告图标。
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

typedef ProxyMultiplierColors = ({Color fill, Color border, Color foreground, Color shadow});

const _badgeHeight = 18.0;
const _badgePadding = EdgeInsets.symmetric(horizontal: 6);
const _lightFillAlpha = 0.82;
const _lightBorderAlpha = 0.3;
const _shadowAlpha = 0.12;
const _textShadow = Shadow(color: Color(0x1A000000), offset: Offset(0.5, 0.5));

({Color light, Color darkFill, double darkFillAlpha, double darkBorderAlpha, Color darkText})
_paletteOf(double value) {
  if (value < 1) {
    return (light: const Color(0xFF2B8AE2), darkFill: const Color(0xFF2B8AE2), darkFillAlpha: 0.24, darkBorderAlpha: 0.35, darkText: const Color(0xFF7CC4FF));
  }
  if (value <= 3) {
    return (light: const Color(0xFFEAB823), darkFill: const Color(0xFFF2C430), darkFillAlpha: 0.24, darkBorderAlpha: 0.35, darkText: const Color(0xFFFFE066));
  }
  if (value <= 5) {
    return (light: const Color(0xFFF29F18), darkFill: const Color(0xFFF5AD27), darkFillAlpha: 0.24, darkBorderAlpha: 0.35, darkText: const Color(0xFFFFC266));
  }
  if (value < 10) {
    return (light: const Color(0xFFF27B1A), darkFill: const Color(0xFFF5891F), darkFillAlpha: 0.24, darkBorderAlpha: 0.35, darkText: const Color(0xFFFF9A66));
  }
  return (light: const Color(0xFFEF533B), darkFill: const Color(0xFFF15A42), darkFillAlpha: 0.26, darkBorderAlpha: 0.38, darkText: const Color(0xFFFF7A66));
}

/// 与 FlClash Fork 五档彩色胶囊一致；1x 隐藏。
ProxyMultiplierColors? resolveMultiplierColors(ProxyMultiplier multiplier, ColorScheme colorScheme) {
  if (!multiplier.shouldDisplay) return null;
  final palette = _paletteOf(multiplier.value);
  if (colorScheme.brightness == Brightness.dark) {
    return (
      fill: palette.darkFill.withValues(alpha: palette.darkFillAlpha),
      border: palette.darkFill.withValues(alpha: palette.darkBorderAlpha),
      foreground: palette.darkText,
      shadow: palette.darkFill.withValues(alpha: _shadowAlpha),
    );
  }
  return (
    fill: palette.light.withValues(alpha: _lightFillAlpha),
    border: const Color(0xFFFFFFFF).withValues(alpha: _lightBorderAlpha),
    foreground: const Color(0xFFFFFFFF),
    shadow: palette.light.withValues(alpha: _shadowAlpha),
  );
}

double estimateMultiplierBadgeWidth(ProxyMultiplier multiplier) {
  if (!multiplier.shouldDisplay) return 0;
  return 20.0 + multiplier.label.length * 7.2;
}

class ProxyMultiplierBadge extends StatelessWidget {
  final ProxyMultiplier multiplier;
  final double? height;
  const ProxyMultiplierBadge({super.key, required this.multiplier, this.height});

  @override
  Widget build(BuildContext context) {
    final colors = resolveMultiplierColors(multiplier, Theme.of(context).colorScheme);
    if (colors == null) return const SizedBox.shrink();
    final baseStyle = Theme.of(context).textTheme.labelSmall ?? const TextStyle();
    final pill = SizedBox(
      height: _badgeHeight,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: colors.fill,
          shadows: [BoxShadow(color: colors.shadow, blurRadius: 5)],
          shape: StadiumBorder(side: BorderSide(color: colors.border, width: 0.5)),
        ),
        child: Padding(
          padding: _badgePadding,
          child: Center(
            widthFactor: 1,
            child: Text(
              multiplier.label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.visible,
              semanticsLabel: multiplier.tier == ProxyMultiplierTier.high ? '高倍率 ${multiplier.label}' : '倍率 ${multiplier.label}',
              style: baseStyle.copyWith(fontSize: 11, height: 1.0, fontWeight: FontWeight.w700, color: colors.foreground, shadows: const [_textShadow], fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
        ),
      ),
    );
    if (height == null) return pill;
    return SizedBox(height: height, child: Center(widthFactor: 1, child: pill));
  }
}
