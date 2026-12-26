import 'package:material_ui/material_ui.dart';

/// 节点倍率色阶档位（蓝 → 靛 → 紫，避开红/黄/绿）。
enum ProxyMultiplierTier {
  /// ≤ 0.2x：雾蓝
  mistBlue,

  /// 0.2x < v < 1x：钴蓝
  cobaltBlue,

  /// = 1x：标准倍率，隐藏不显示
  standard,

  /// 1x < v < 2x：柔靛蓝（1~2x 独立过渡档）
  softIndigo,

  /// 2x ≤ v ≤ 4x：靛紫
  indigoPurple,

  /// 4x < v ≤ 8x：深紫
  deepPurple,

  /// > 8x（含 9~10x 及 >10x 统一封顶）：深梅紫
  deepPlum,
}

/// 节点倍率解析结果。
@immutable
class ProxyMultiplier {
  final double value;

  const ProxyMultiplier(this.value);

  static const _epsilon = 1e-6;

  /// 是否为标准 1x 倍率。
  bool get isStandard => (value - 1.0).abs() <= _epsilon;

  /// 是否应在卡片上显示（1x 隐藏不显示）。
  bool get shouldDisplay => !isStandard;

  /// 对应蓝→靛→紫分档。
  ProxyMultiplierTier get tier {
    if (value <= 0.2 + _epsilon) return ProxyMultiplierTier.mistBlue;
    if (value < 1.0 - _epsilon) return ProxyMultiplierTier.cobaltBlue;
    if (isStandard) return ProxyMultiplierTier.standard;
    if (value < 2.0 - _epsilon) return ProxyMultiplierTier.softIndigo;
    if (value <= 4.0 + _epsilon) return ProxyMultiplierTier.indigoPurple;
    if (value <= 8.0 + _epsilon) return ProxyMultiplierTier.deepPurple;
    return ProxyMultiplierTier.deepPlum;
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

/// 放宽上限至 100x，覆盖高倍专线（>10x 统一按最深档封顶）并过滤年份/加密套件等大数。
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

/// 按蓝→靛→紫单一色阶解析圆点与文字同色（1x 返回 `null`）。
/// 深色模式保持同一色相递进并抬高明度，确保在暗色卡片上清晰可读。
Color? resolveMultiplierColor(
  ProxyMultiplierTier tier,
  Brightness brightness,
) {
  final isDark = brightness == Brightness.dark;
  return switch (tier) {
    ProxyMultiplierTier.mistBlue =>
      isDark ? const Color(0xFF8FAEC9) : const Color(0xFF6382A6),
    ProxyMultiplierTier.cobaltBlue =>
      isDark ? const Color(0xFF7EA4E6) : const Color(0xFF3B62A8),
    ProxyMultiplierTier.standard => null,
    ProxyMultiplierTier.softIndigo =>
      isDark ? const Color(0xFF939AE8) : const Color(0xFF4C56B0),
    ProxyMultiplierTier.indigoPurple =>
      isDark ? const Color(0xFFA38DF0) : const Color(0xFF5642A6),
    ProxyMultiplierTier.deepPurple =>
      isDark ? const Color(0xFFB886F2) : const Color(0xFF5B2E91),
    ProxyMultiplierTier.deepPlum =>
      isDark ? const Color(0xFFCD86EA) : const Color(0xFF4E1D6E),
  };
}

/// 估算右上角倍率角标水平占位宽度，用于标题首行避让。
double estimateMultiplierBadgeWidth(ProxyMultiplier multiplier) {
  if (!multiplier.shouldDisplay) return 0;
  // 圆点 5.5 + 间距 3.5 + 等宽数字/x（约 6.8/字符）+ 右侧微调余量 6
  final estimated = 5.5 + 3.5 + multiplier.label.length * 6.8 + 6.0;
  return estimated < 34.0 ? 34.0 : estimated;
}

/// 节点卡右上角倍率角标：小圆点 + 同色倍率数字，无底框，1x 自动隐藏。
class ProxyMultiplierBadge extends StatelessWidget {
  final ProxyMultiplier multiplier;

  const ProxyMultiplierBadge({super.key, required this.multiplier});

  @override
  Widget build(BuildContext context) {
    if (!multiplier.shouldDisplay) {
      return const SizedBox.shrink();
    }
    final color = resolveMultiplierColor(
      multiplier.tier,
      Theme.of(context).brightness,
    );
    if (color == null) {
      return const SizedBox.shrink();
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 5.5,
          height: 5.5,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 3.5),
        Text(
          multiplier.label,
          maxLines: 1,
          softWrap: false,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            fontSize: 11,
            height: 1.1,
            fontWeight: FontWeight.w600,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
