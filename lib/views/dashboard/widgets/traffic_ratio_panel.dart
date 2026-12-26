import 'dart:math' as math;

import 'package:bett_box/clash/clash.dart';
import 'package:bett_box/common/common.dart';
import 'package:bett_box/models/models.dart';
import 'package:bett_box/providers/providers.dart';
import 'package:bett_box/state.dart';
import 'package:bett_box/widgets/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 仪表盘今日流量统计拉取容器（复用内核 `getTrafficStats`，30 秒节流缓存）。
class TrafficTodayStatsScope extends ConsumerStatefulWidget {
  final Widget Function(BuildContext context, TrafficStatsResult? today)
  builder;

  const TrafficTodayStatsScope({super.key, required this.builder});

  /// 从详情页返回或清空统计后主动失效缓存并触发所有存活实例立即刷新。
  static void requestRefresh() {
    _TrafficTodayStatsScopeState._cachedAt = null;
    _TrafficTodayStatsScopeState._refreshSignal.value++;
  }

  @override
  ConsumerState<TrafficTodayStatsScope> createState() =>
      _TrafficTodayStatsScopeState();
}

class _TrafficTodayStatsScopeState
    extends ConsumerState<TrafficTodayStatsScope> {
  static const _refreshInterval = Duration(seconds: 30);
  static final ValueNotifier<int> _refreshSignal = ValueNotifier<int>(0);
  static TrafficStatsResult? _cachedToday;
  static DateTime? _cachedAt;
  static String _cachedDay = '';

  bool _isUpdating = false;

  bool get _enabled => ref.read(trafficStatsSettingProvider).enable;

  static String _dayKey(DateTime date) =>
      date.toIso8601String().substring(0, 10);

  @override
  void initState() {
    super.initState();
    dashboardRefreshManager.tick5s.addListener(_handleTick);
    _refreshSignal.addListener(_handleExternalRefresh);
    ref.listenManual(
      trafficStatsSettingProvider.select((state) => state.enable),
      (_, enable) {
        if (enable) _update(force: true);
      },
    );
    if (_enabled) _update();
  }

  @override
  void dispose() {
    dashboardRefreshManager.tick5s.removeListener(_handleTick);
    _refreshSignal.removeListener(_handleExternalRefresh);
    super.dispose();
  }

  void _handleExternalRefresh() {
    if (!mounted || !_enabled) return;
    _update(force: true);
  }

  void _handleTick() {
    if (!mounted || !_enabled) return;
    if (!TickerMode.getValuesNotifier(context).value.enabled) return;
    _update();
  }

  Future<void> _update({bool force = false}) async {
    if (_isUpdating) return;
    final now = DateTime.now();
    final day = _dayKey(now);
    final cachedAt = _cachedAt;
    if (_cachedDay.isNotEmpty && _cachedDay != day) {
      // 跨午夜立即清除昨日缓存，避免拉取完成前或失败时展示过期数据。
      _cachedToday = null;
      _cachedAt = null;
      _cachedDay = day;
      if (mounted) setState(() {});
    }
    if (!force &&
        _cachedDay == day &&
        cachedAt != null &&
        now.difference(cachedAt) < _refreshInterval) {
      return;
    }
    _isUpdating = true;
    try {
      final result = await clashCore.getTrafficStats(
        start: day,
        end: day,
        top: 5,
      );
      _cachedToday = result;
      _cachedDay = day;
      _cachedAt = DateTime.now();
      if (mounted) setState(() {});
    } catch (e) {
      commonPrint.warn('Update dashboard traffic ratio stats failed: $e');
    } finally {
      _isUpdating = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final todayKey = _dayKey(DateTime.now());
    final effectiveToday = _cachedDay == todayKey ? _cachedToday : null;
    if (_cachedDay.isNotEmpty && _cachedDay != todayKey && _enabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _update(force: true);
      });
    }
    return widget.builder(context, effectiveToday);
  }
}

/// 格式化百分比文案，与详情页口径一致（`<1%` / 1 位小数 / 整数）。
String formatTrafficSharePercent(double ratio) {
  if (ratio <= 0 || ratio.isNaN || ratio.isInfinite) return '0%';
  final value = (ratio * 100).clamp(0.0, 100.0);
  if (value > 0 && value < 1) return '<1%';
  return '${value >= 10 ? value.round() : value.toStringAsFixed(1)}%';
}

/// 计算代理与直连拆分数据（严格复用内核 `TrafficStatsResult` 字段）。
({int total, int proxy, int direct, double proxyRatio, double directRatio})
_splitProxyDirect(TrafficStatsResult? today) {
  if (today == null || today.total <= 0) {
    return (total: 0, proxy: 0, direct: 0, proxyRatio: 0, directRatio: 0);
  }
  final total = today.total;
  final proxy = math.min(math.max(today.proxyTotal, 0), total);
  final direct = math.max(total - proxy, 0);
  return (
    total: total,
    proxy: proxy,
    direct: direct,
    proxyRatio: proxy / total,
    directRatio: direct / total,
  );
}

/// 大尺寸流量卡（2x2）：左侧代理/直连占比环与图例，右侧 Top 主机/IP 行。
class TrafficRatioLargePanel extends StatelessWidget {
  final TrafficStatsResult? today;

  const TrafficRatioLargePanel({super.key, required this.today});

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final proxyColor = globalState.theme.darken3PrimaryContainer;
    final directColor = globalState.theme.darken2SecondaryContainer;
    final split = _splitProxyDirect(today);
    final hosts = today?.hosts.take(3).toList() ?? const <TrafficStatsItem>[];
    final muted = context.textTheme.labelSmall?.copyWith(
      color: colorScheme.onSurfaceVariant,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return Row(
      children: [
        Expanded(
          flex: 9,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _ProxyDirectRing(
                    size: 58,
                    strokeWidth: 6.2,
                    split: split,
                    proxyColor: proxyColor,
                    directColor: directColor,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(appLocalizations.today, style: muted),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            split.total > 0
                                ? TrafficValue(value: split.total).show
                                : '—',
                            style: context.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              height: 1.1,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Spacer(),
              _RatioLegendRow(
                color: proxyColor,
                label: appLocalizations.proxies,
                value: split.total > 0
                    ? TrafficValue(value: split.proxy).shortShow
                    : '—',
                percent: split.total > 0
                    ? formatTrafficSharePercent(split.proxyRatio)
                    : '',
              ),
              const SizedBox(height: 4),
              _RatioLegendRow(
                color: directColor,
                label: appLocalizations.direct,
                value: split.total > 0
                    ? TrafficValue(value: split.direct).shortShow
                    : '—',
                percent: split.total > 0
                    ? formatTrafficSharePercent(split.directRatio)
                    : '',
              ),
            ],
          ),
        ),
        Container(
          width: 0.75,
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          color: colorScheme.outlineVariant.withValues(alpha: 0.45),
        ),
        Expanded(
          flex: 11,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Top 主机 / IP',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: muted?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: hosts.isEmpty || split.total <= 0
                    ? const _TrafficTopEmptyState()
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          for (final (index, item) in hosts.indexed)
                            _TopHostRow(
                              rank: index + 1,
                              item: item,
                              totalBytes: split.total,
                              barColor: proxyColor,
                            ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 宽尺寸流量卡（2x1，Android 默认）：左侧占比环+图例，右侧 Top 2 主机/IP 行。
class TrafficRatioWidePanel extends StatelessWidget {
  final TrafficStatsResult? today;

  const TrafficRatioWidePanel({super.key, required this.today});

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final proxyColor = globalState.theme.darken3PrimaryContainer;
    final directColor = globalState.theme.darken2SecondaryContainer;
    final split = _splitProxyDirect(today);
    final hosts = today?.hosts.take(2).toList() ?? const <TrafficStatsItem>[];

    return Row(
      children: [
        _ProxyDirectRing(
          size: 52,
          strokeWidth: 5.5,
          split: split,
          proxyColor: proxyColor,
          directColor: directColor,
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 9,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _RatioLegendRow(
                color: proxyColor,
                label: appLocalizations.proxies,
                value: split.total > 0
                    ? TrafficValue(value: split.proxy).shortShow
                    : '—',
                percent: split.total > 0
                    ? formatTrafficSharePercent(split.proxyRatio)
                    : '',
              ),
              const SizedBox(height: 4),
              _RatioLegendRow(
                color: directColor,
                label: appLocalizations.direct,
                value: split.total > 0
                    ? TrafficValue(value: split.direct).shortShow
                    : '—',
                percent: split.total > 0
                    ? formatTrafficSharePercent(split.directRatio)
                    : '',
              ),
            ],
          ),
        ),
        Container(
          width: 0.75,
          height: 44,
          margin: const EdgeInsets.symmetric(horizontal: 10),
          color: colorScheme.outlineVariant.withValues(alpha: 0.45),
        ),
        Expanded(
          flex: 11,
          child: hosts.isEmpty || split.total <= 0
              ? const _TrafficTopEmptyState(compact: true)
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final (index, item) in hosts.indexed) ...[
                      if (index > 0) const SizedBox(height: 5),
                      _TopHostRow(
                        rank: index + 1,
                        item: item,
                        totalBytes: split.total,
                        barColor: proxyColor,
                        compact: true,
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

/// 竖尺寸流量卡（1x2）：上方占比环+代理/直连，下方 Top 2 主机/IP 行。
class TrafficRatioTallPanel extends StatelessWidget {
  final TrafficStatsResult? today;

  const TrafficRatioTallPanel({super.key, required this.today});

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final proxyColor = globalState.theme.darken3PrimaryContainer;
    final directColor = globalState.theme.darken2SecondaryContainer;
    final split = _splitProxyDirect(today);
    final hosts = today?.hosts.take(2).toList() ?? const <TrafficStatsItem>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _ProxyDirectRing(
              size: 48,
              strokeWidth: 5.2,
              split: split,
              proxyColor: proxyColor,
              directColor: directColor,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _RatioLegendRow(
                    color: proxyColor,
                    label: appLocalizations.proxies,
                    value: split.total > 0
                        ? formatTrafficSharePercent(split.proxyRatio)
                        : '—',
                  ),
                  const SizedBox(height: 4),
                  _RatioLegendRow(
                    color: directColor,
                    label: appLocalizations.direct,
                    value: split.total > 0
                        ? formatTrafficSharePercent(split.directRatio)
                        : '—',
                  ),
                ],
              ),
            ),
          ],
        ),
        Container(
          height: 0.75,
          margin: const EdgeInsets.symmetric(vertical: 8),
          color: colorScheme.outlineVariant.withValues(alpha: 0.45),
        ),
        Expanded(
          child: hosts.isEmpty || split.total <= 0
              ? const _TrafficTopEmptyState(compact: true)
              : Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final (index, item) in hosts.indexed)
                      _TopHostRow(
                        rank: index + 1,
                        item: item,
                        totalBytes: split.total,
                        barColor: proxyColor,
                        compact: true,
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _ProxyDirectRing extends StatelessWidget {
  final double size;
  final double strokeWidth;
  final ({
    int total,
    int proxy,
    int direct,
    double proxyRatio,
    double directRatio,
  })
  split;
  final Color proxyColor;
  final Color directColor;

  const _ProxyDirectRing({
    required this.size,
    required this.strokeWidth,
    required this.split,
    required this.proxyColor,
    required this.directColor,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final hasData = split.total > 0;
    return RingChart(
      size: size,
      strokeWidth: strokeWidth,
      total: math.max(split.total, 1).toDouble(),
      trackColor: colorScheme.onSurface.withValues(alpha: 0.08),
      segments: [
        if (split.proxy > 0)
          RingSegment(value: split.proxy.toDouble(), color: proxyColor),
        if (split.direct > 0)
          RingSegment(value: split.direct.toDouble(), color: directColor),
      ],
      centerChild: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            hasData ? formatTrafficSharePercent(split.proxyRatio) : '—',
            maxLines: 1,
            style: context.textTheme.labelMedium?.copyWith(
              fontSize: size < 52 ? 10 : 11,
              fontWeight: FontWeight.w700,
              height: 1.05,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (hasData && size >= 54)
            Text(
              appLocalizations.proxies,
              maxLines: 1,
              style: context.textTheme.labelSmall?.copyWith(
                fontSize: 9,
                height: 1.1,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}

class _RatioLegendRow extends StatelessWidget {
  final Color color;
  final String label;
  final String value;
  final String percent;

  const _RatioLegendRow({
    required this.color,
    required this.label,
    required this.value,
    this.percent = '',
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    return Row(
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textTheme.labelSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          percent.isEmpty ? value : '$value · $percent',
          maxLines: 1,
          style: context.textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _TopHostRow extends StatelessWidget {
  final int rank;
  final TrafficStatsItem item;
  final int totalBytes;
  final Color barColor;
  final bool compact;

  const _TopHostRow({
    required this.rank,
    required this.item,
    required this.totalBytes,
    required this.barColor,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final ratio = totalBytes > 0
        ? (item.total / totalBytes).clamp(0.0, 1.0)
        : 0.0;
    final barFill = ratio > 0 ? math.max(ratio, 0.04) : 0.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              '$rank',
              style: context.textTheme.labelSmall?.copyWith(
                fontSize: compact ? 10 : 11,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                item.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.textTheme.labelSmall?.copyWith(
                  fontSize: compact ? 10.5 : 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '${TrafficValue(value: item.total).shortShow} ${formatTrafficSharePercent(ratio)}',
              maxLines: 1,
              style: context.textTheme.labelSmall?.copyWith(
                fontSize: compact ? 10 : 10.5,
                color: colorScheme.onSurfaceVariant,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: SizedBox(
            height: compact ? 2.5 : 3,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(
                  color: colorScheme.onSurface.withValues(alpha: 0.06),
                ),
                FractionallySizedBox(
                  alignment: AlignmentDirectional.centerStart,
                  widthFactor: barFill,
                  child: ColoredBox(color: barColor.withValues(alpha: 0.72)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TrafficTopEmptyState extends StatelessWidget {
  final bool compact;

  const _TrafficTopEmptyState({this.compact = false});

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    return Center(
      child: Text(
        compact ? appLocalizations.noData : '暂无主机 / IP 流量记录',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.textTheme.labelSmall?.copyWith(
          color: colorScheme.onSurfaceVariant.withValues(alpha: 0.75),
        ),
      ),
    );
  }
}
