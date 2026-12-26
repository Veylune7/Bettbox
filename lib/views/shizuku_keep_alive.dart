import 'dart:async';

import 'package:bett_box/common/common.dart';
import 'package:bett_box/plugins/shizuku.dart';
import 'package:bett_box/providers/providers.dart';
import 'package:bett_box/widgets/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 设置 → 增强工具中的单行入口（仅 Android 显示）。
class ShizukuKeepAliveEntryItem extends StatefulWidget {
  const ShizukuKeepAliveEntryItem({super.key});

  @override
  State<ShizukuKeepAliveEntryItem> createState() =>
      _ShizukuKeepAliveEntryItemState();
}

class _ShizukuKeepAliveEntryItemState extends State<ShizukuKeepAliveEntryItem>
    with WidgetsBindingObserver {
  ShizukuEnvironment? _env;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    shizuku?.addStatusListener(_handleStatusChanged);
    unawaited(_refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    shizuku?.removeStatusListener(_handleStatusChanged);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refresh());
    }
  }

  void _handleStatusChanged(ShizukuEnvironment env) {
    if (!mounted) return;
    setState(() => _env = env);
  }

  Future<void> _refresh() async {
    final bridge = shizuku;
    if (bridge == null) return;
    try {
      final env = await bridge.getEnvironment();
      if (!mounted) return;
      setState(() => _env = env);
    } catch (e) {
      commonPrint.warn('读取 Shizuku 状态失败: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final subtitle = _env?.entrySubtitle ?? 'Shizuku 四项保活与系统后台防杀引导';
    return ListItem.next(
      title: const Text('Shizuku 后台保活'),
      subtitle: Text(subtitle),
      delegate: NextDelegate(
        title: 'Shizuku 后台保活',
        builder: (_) => const ShizukuKeepAliveView(),
      ),
    );
  }
}

/// 独立二级页：Shizuku 四项保活 + 逐项回读 + OriginOS / 系统保活补齐引导。
class ShizukuKeepAliveView extends ConsumerStatefulWidget {
  const ShizukuKeepAliveView({super.key});

  @override
  ConsumerState<ShizukuKeepAliveView> createState() =>
      _ShizukuKeepAliveViewState();
}

class _ShizukuKeepAliveViewState extends ConsumerState<ShizukuKeepAliveView>
    with WidgetsBindingObserver {
  ShizukuEnvironment _env = ShizukuEnvironment.empty;
  KeepAliveReport? _report;
  bool _loadingEnv = true;
  bool _busy = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    shizuku?.addStatusListener(_onNativeStatusChanged);
    unawaited(_refreshAll(queryItemsIfReady: true));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    shizuku?.removeStatusListener(_onNativeStatusChanged);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refreshAll(queryItemsIfReady: true));
    }
  }

  void _onNativeStatusChanged(ShizukuEnvironment env) {
    if (!mounted) return;
    final wasReady = _env.isReady;
    setState(() {
      _env = env;
      if (!env.isReady) {
        _statusMessage = wasReady
            ? 'Shizuku 连接已断开或授权被撤销，已自动降级（不影响 VPN 代理）'
            : null;
      }
    });
    if (!wasReady && env.isReady && !_busy) {
      unawaited(_queryKeepAliveItems());
    }
  }

  Future<void> _refreshAll({
    required bool queryItemsIfReady,
    bool manual = false,
  }) async {
    final bridge = shizuku;
    if (bridge == null) {
      if (mounted) {
        setState(() => _loadingEnv = false);
        if (manual) {
          context.showSnackBar('当前平台不支持 Shizuku 检测');
        }
      }
      return;
    }
    if (manual && _busy) return;
    if (manual) {
      setState(() {
        _busy = true;
        _statusMessage = null;
      });
    }
    try {
      final minDelay = manual
          ? Future<void>.delayed(const Duration(milliseconds: 180))
          : Future<void>.value();
      final env = await bridge.getEnvironment();
      await minDelay;
      if (!mounted) return;
      setState(() {
        _env = env;
        _loadingEnv = false;
      });
      if (queryItemsIfReady && env.isReady) {
        await _queryKeepAliveItems(manageBusy: !manual);
      }
      if (manual && mounted) {
        context.showSnackBar('已重新检测：当前 Shizuku 状态为「${_env.stateLabel}」');
      }
    } catch (e) {
      commonPrint.warn('刷新 Shizuku 环境失败: $e');
      if (mounted) {
        setState(() {
          _loadingEnv = false;
          _statusMessage = '检测 Shizuku 状态异常：$e';
        });
        if (manual) {
          context.showSnackBar('检测 Shizuku 状态异常：$e');
        }
      }
    } finally {
      if (manual && mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _requestPermission() async {
    final bridge = shizuku;
    if (bridge == null || _busy) return;
    setState(() {
      _busy = true;
      _statusMessage = null;
    });
    try {
      final res = await bridge.requestPermission();
      if (!mounted) return;
      setState(() {
        if (res.environment != null) _env = res.environment!;
        _statusMessage = res.granted
            ? 'Shizuku 授权成功，正在回读四项保活状态…'
            : (res.error.isNotEmpty ? res.error : '未获得 Shizuku 授权');
      });
      if (res.granted) {
        await _queryKeepAliveItems(manageBusy: false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _statusMessage = '请求授权失败：$e');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _queryKeepAliveItems({bool manageBusy = true}) async {
    final bridge = shizuku;
    if (bridge == null || (manageBusy && _busy)) return;
    if (manageBusy) {
      setState(() {
        _busy = true;
        _statusMessage = null;
      });
    }
    try {
      final report = await bridge.queryKeepAliveStatus();
      if (!mounted) return;
      setState(() {
        _report = report;
        if (report.environment != null) _env = report.environment!;
        _statusMessage = report.ok ? null : report.error;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _statusMessage = '回读状态失败：$e');
      }
    } finally {
      if (manageBusy && mounted) setState(() => _busy = false);
    }
  }

  Future<void> _applyKeepAlive() async {
    final bridge = shizuku;
    if (bridge == null || _busy) return;
    setState(() {
      _busy = true;
      _statusMessage = null;
    });
    try {
      final report = await bridge.applyKeepAlive();
      if (!mounted) return;
      setState(() {
        _report = report;
        if (report.environment != null) _env = report.environment!;
        _statusMessage = report.ok
            ? (report.allVerified
                  ? '四项保活已全部生效（${report.verifiedCount}/${report.totalCount}）'
                  : '已执行保活，当前 ${report.verifiedCount}/${report.totalCount} 项生效，请查看失败详情')
            : report.error;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _statusMessage = '执行一键保活失败：$e');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleSettingsJump(
    Future<SettingsJumpResult> Function() action,
  ) async {
    try {
      final result = await action();
      if (!mounted) return;
      if (result.message.isNotEmpty && (result.fallback || !result.opened)) {
        context.showSnackBar(result.message);
      }
    } catch (e) {
      if (!mounted) return;
      context.showSnackBar('打开系统设置失败：$e');
    }
  }

  Color _stateColor(ColorScheme scheme) => switch (_env.state) {
    ShizukuConnectionState.ready => scheme.primary,
    ShizukuConnectionState.unauthorized => scheme.tertiary,
    ShizukuConnectionState.notRunning => scheme.error,
    ShizukuConnectionState.notInstalled => scheme.onSurfaceVariant,
  };

  IconData _stateIcon() => switch (_env.state) {
    ShizukuConnectionState.ready => Icons.verified_outlined,
    ShizukuConnectionState.unauthorized => Icons.lock_open_outlined,
    ShizukuConnectionState.notRunning => Icons.power_off_outlined,
    ShizukuConnectionState.notInstalled => Icons.info_outline,
  };

  Widget _buildStatusCard(BuildContext context) {
    final scheme = context.colorScheme;
    final accent = _stateColor(scheme);
    final pkgText = _env.packageName.isNotEmpty
        ? _env.packageName
        : 'com.appshub.bettbox.fork';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(_stateIcon(), color: accent, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Shizuku 状态：${_env.stateLabel}',
                  style: context.textTheme.titleSmall?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (_busy)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _env.stateDescription,
            style: context.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '作用范围：仅限自身包名 $pkgText（无任意命令执行，用完即退出服务进程）',
            style: context.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant.opacity80,
            ),
          ),
          if (_statusMessage != null && _statusMessage!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              _statusMessage!,
              style: context.textTheme.bodySmall?.copyWith(
                color: _report?.ok == false || !_env.isReady
                    ? scheme.error
                    : scheme.primary,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (_env.state == ShizukuConnectionState.unauthorized)
                FilledButton.icon(
                  onPressed: _busy ? null : _requestPermission,
                  icon: const Icon(Icons.key_outlined, size: 18),
                  label: const Text('一键授权 Shizuku'),
                ),
              if (_env.state == ShizukuConnectionState.ready) ...[
                FilledButton.icon(
                  onPressed: _busy ? null : _applyKeepAlive,
                  icon: const Icon(Icons.shield_outlined, size: 18),
                  label: const Text('一键应用四项保活'),
                ),
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _queryKeepAliveItems(),
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('重新回读'),
                ),
              ] else
                OutlinedButton.icon(
                  onPressed: _busy
                      ? null
                      : () => unawaited(
                          _refreshAll(queryItemsIfReady: true, manual: true),
                        ),
                  icon: _busy
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh, size: 18),
                  label: Text(_busy ? '检测中…' : '重新检测'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKeepAliveItemRow(BuildContext context, KeepAliveItemId id) {
    final scheme = context.colorScheme;
    final meta = keepAliveItemMetas[id]!;
    final result = _report?.itemOf(id);

    final String detailText;
    final Widget trailing;
    if (result == null) {
      detailText = _env.isReady
          ? '${meta.commandHint} · 目标 ${meta.expected}'
          : '${meta.commandHint} · 需 Shizuku 就绪后回读';
      trailing = Text(
        '待检测',
        style: context.textTheme.labelMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      );
    } else {
      final raw = result.rawValue.isNotEmpty ? '当前：${result.rawValue}' : '';
      final err = result.error.isNotEmpty ? '失败：${result.error}' : '';
      detailText = [
        meta.commandHint,
        if (raw.isNotEmpty) raw,
        if (err.isNotEmpty) err,
      ].join(' · ');
      trailing = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            result.verified ? Icons.check_circle : Icons.error_outline,
            size: 18,
            color: result.verified ? scheme.primary : scheme.error,
          ),
          const SizedBox(width: 4),
          Text(
            result.verified ? '已生效' : '未生效',
            style: context.textTheme.labelMedium?.copyWith(
              color: result.verified ? scheme.primary : scheme.error,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      );
    }

    return ListItem(
      title: Text(meta.title),
      subtitle: Text(detailText),
      trailing: trailing,
    );
  }

  Widget _buildDozeSuspendCheckItem(BuildContext context) {
    final scheme = context.colorScheme;
    final dozeSuspend = ref.watch(
      vpnSettingProvider.select((state) => state.dozeSuspend),
    );
    return ListItem(
      leading: Icon(
        dozeSuspend ? Icons.warning_amber_rounded : Icons.check_circle_outline,
        color: dozeSuspend ? scheme.error : scheme.primary,
      ),
      title: const Text('休眠支持（Doze Suspend）'),
      subtitle: Text(
        dozeSuspend
            ? '当前已开启：息屏进入 Doze 时会主动挂起内核导致断流，保活建议关闭'
            : '当前已关闭（推荐），息屏时不会主动暂停代理内核',
      ),
      trailing: dozeSuspend
          ? FilledButton.tonal(
              onPressed: () {
                ref
                    .read(vpnSettingProvider.notifier)
                    .updateState((state) => state.copyWith(dozeSuspend: false));
                context.showSnackBar('已关闭「休眠支持」，重新连接 VPN 后生效');
              },
              child: const Text('立即关闭'),
            )
          : Text(
              '已关闭',
              style: context.textTheme.labelMedium?.copyWith(
                color: scheme.primary,
              ),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingEnv) {
      return const Center(child: CircularProgressIndicator());
    }
    final scheme = context.colorScheme;
    final bridge = shizuku;
    final report = _report;
    final fourItemsTitle = report != null && report.ok
        ? '四项保活逐项回读（${report.verifiedCount}/${report.totalCount}）'
        : '四项保活逐项回读';
    final systemSectionTitle = _env.isVivoOrIqoo
        ? 'OriginOS / 系统保活补齐（无需 Shizuku）'
        : '系统保活补齐（无需 Shizuku）';

    return generateListView([
      ...generateSection(
        isFirst: true,
        title: 'Shizuku 服务',
        items: [_buildStatusCard(context)],
      ),
      ...generateSection(
        title: fourItemsTitle,
        items: [
          for (final id in KeepAliveItemId.values)
            _buildKeepAliveItemRow(context, id),
          ListItem(
            title: Text(
              '说明：待机桶（standby-bucket）可能随系统调度或重启重置，可随时回来重新一键应用。',
              style: context.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
      ...generateSection(
        title: systemSectionTitle,
        items: [
          ListItem(
            leading: const Icon(Icons.battery_saver_outlined),
            title: const Text('忽略电池优化（系统白名单）'),
            subtitle: Text(
              _env.isIgnoringBatteryOptimizations
                  ? '系统 PowerManager 检测已加入白名单'
                  : '当前未忽略电池优化，点击弹出系统白名单确认窗',
            ),
            trailing: Text(
              _env.isIgnoringBatteryOptimizations ? '已忽略' : '去开启',
              style: context.textTheme.labelMedium?.copyWith(
                color: _env.isIgnoringBatteryOptimizations
                    ? scheme.primary
                    : scheme.error,
              ),
            ),
            onTap: bridge == null
                ? null
                : () => _handleSettingsJump(
                    () => bridge.openBatteryOptimizationDialog(),
                  ),
          ),
          ListItem(
            leading: const Icon(Icons.vpn_lock_outlined),
            title: const Text('始终开启 VPN（强烈推荐）'),
            subtitle: const Text(
              '在系统 VPN 设置中为 Bettbox Fork 开启「始终开启的 VPN」（请勿勾选屏蔽未使用 VPN 的连接）',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: bridge == null
                ? null
                : () => _handleSettingsJump(() => bridge.openVpnSettings()),
          ),
          ListItem(
            leading: const Icon(Icons.bolt_outlined),
            title: const Text('允许后台高耗电（OriginOS 必配）'),
            subtitle: const Text(
              'AOSP 四项不包含 OriginOS 私有耗电白名单；若跳转回退到应用详情，请进入「耗电管理 → 允许后台高耗电」',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: bridge == null
                ? null
                : () => _handleSettingsJump(
                    () => bridge.openOriginOsPowerSettings(),
                  ),
          ),
          ListItem(
            leading: const Icon(Icons.rocket_launch_outlined),
            title: const Text('自启动与关联启动（OriginOS）'),
            subtitle: const Text(
              '允许后台与开机自启动；若跳转回退到应用详情，请进入「权限 → 自启动」开启',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: bridge == null
                ? null
                : () => _handleSettingsJump(
                    () => bridge.openOriginOsAutoStartSettings(),
                  ),
          ),
          _buildDozeSuspendCheckItem(context),
        ],
      ),
      ...generateSection(
        title: '多任务加锁与保活检查清单',
        items: [
          const ListItem(
            leading: Icon(Icons.lock_outline),
            title: Text('1. 最近任务卡片加锁'),
            subtitle: Text(
              '打开多任务界面，下拉或点菜单锁定 Bettbox Fork 卡片；未加锁被划掉时系统会直接强停进程，四项保活无法拦截',
            ),
          ),
          const ListItem(
            leading: Icon(Icons.checklist_outlined),
            title: Text('2. 四项 + OriginOS 组合核对'),
            subtitle: Text(
              '① Shizuku 四项全绿  ② 允许后台高耗电  ③ 始终开启 VPN  ④ 关闭「休眠支持」  ⑤ 建议开启增强工具中的「高优先级通知」',
            ),
          ),
          ListItem(
            leading: const Icon(Icons.settings_outlined),
            title: const Text('打开系统应用详情'),
            subtitle: const Text('手动核对耗电管理、自启动与通知权限'),
            trailing: const Icon(Icons.chevron_right),
            onTap: bridge == null
                ? null
                : () => _handleSettingsJump(() => bridge.openAppDetails()),
          ),
        ],
      ),
    ]);
  }
}
