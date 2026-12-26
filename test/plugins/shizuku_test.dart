import 'package:bett_box/plugins/shizuku.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ShizukuEnvironment', () {
    test('状态字符串正确映射为四种连接状态与中文标签', () {
      final cases = <(Object?, ShizukuConnectionState, String, bool)>[
        ('notInstalled', ShizukuConnectionState.notInstalled, '未安装', false),
        ('notRunning', ShizukuConnectionState.notRunning, '未运行', false),
        ('unauthorized', ShizukuConnectionState.unauthorized, '未授权', false),
        ('ready', ShizukuConnectionState.ready, '已就绪', true),
        ('unknown_state', ShizukuConnectionState.notInstalled, '未安装', false),
        (null, ShizukuConnectionState.notInstalled, '未安装', false),
      ];

      for (final (rawState, expectedState, expectedLabel, expectedReady)
          in cases) {
        final env = ShizukuEnvironment.fromMap(<Object?, Object?>{
          'state': rawState,
          'installed': rawState != 'notInstalled' && rawState != null,
          'binderAlive': rawState == 'unauthorized' || rawState == 'ready',
          'permissionGranted': rawState == 'ready',
          'shizukuUid': rawState == 'ready' ? 2000 : -1,
          'shizukuVersion': rawState == 'ready' ? 13 : -1,
          'packageName': 'com.appshub.bettbox.fork',
          'isIgnoringBatteryOptimizations': true,
          'manufacturer': 'vivo',
          'brand': 'iQOO',
          'model': 'iQOO Neo10',
          'sdkInt': 35,
        });

        expect(env.state, expectedState, reason: '$rawState');
        expect(env.stateLabel, expectedLabel, reason: '$rawState');
        expect(env.isReady, expectedReady, reason: '$rawState');
        expect(env.isVivoOrIqoo, isTrue);
        expect(env.packageName, 'com.appshub.bettbox.fork');
        expect(env.isIgnoringBatteryOptimizations, isTrue);
        expect(env.entrySubtitle, isNotEmpty);
        expect(env.stateDescription, isNotEmpty);
      }
    });

    test('非 vivo/iQOO 设备 isVivoOrIqoo 返回 false', () {
      final env = ShizukuEnvironment.fromMap(const <Object?, Object?>{
        'state': 'ready',
        'manufacturer': 'Google',
        'brand': 'google',
        'model': 'Pixel 9',
      });
      expect(env.isVivoOrIqoo, isFalse);
      expect(env.shizukuUid, -1);
    });
  });

  group('KeepAliveReport & KeepAliveItemResult', () {
    test('四项全通过时统计 4/4 且 allVerified 为 true', () {
      final report = KeepAliveReport.fromMap(const <Object?, Object?>{
        'ok': true,
        'error': '',
        'uid': 2000,
        'packageName': 'com.appshub.bettbox.fork',
        'items': <Object?>[
          <Object?, Object?>{
            'id': 'deviceidle',
            'applied': true,
            'verified': true,
            'rawValue': '已加入白名单',
            'error': '',
          },
          <Object?, Object?>{
            'id': 'runInBackground',
            'applied': true,
            'verified': true,
            'rawValue': 'allow',
            'error': '',
          },
          <Object?, Object?>{
            'id': 'runAnyInBackground',
            'applied': true,
            'verified': true,
            'rawValue': 'allow',
            'error': '',
          },
          <Object?, Object?>{
            'id': 'standbyBucket',
            'applied': true,
            'verified': true,
            'rawValue': 'active (10)',
            'error': '',
          },
        ],
        'environment': <Object?, Object?>{
          'state': 'ready',
          'installed': true,
          'binderAlive': true,
          'permissionGranted': true,
          'shizukuUid': 2000,
        },
      });

      expect(report.ok, isTrue);
      expect(report.uid, 2000);
      expect(report.totalCount, 4);
      expect(report.verifiedCount, 4);
      expect(report.allVerified, isTrue);
      expect(report.summaryLabel, '全部生效（4/4）');
      expect(
        report.itemOf(KeepAliveItemId.standbyBucket)?.rawValue,
        'active (10)',
      );
      expect(report.environment?.isReady, isTrue);
    });

    test('部分生效时正确统计并过滤未知项 ID', () {
      final report = KeepAliveReport.fromMap(const <Object?, Object?>{
        'ok': true,
        'error': '',
        'uid': 2000,
        'packageName': 'com.appshub.bettbox.fork',
        'items': <Object?>[
          <Object?, Object?>{
            'id': 'deviceidle',
            'applied': true,
            'verified': true,
            'rawValue': '已加入白名单',
            'error': '',
          },
          <Object?, Object?>{
            'id': 'runInBackground',
            'applied': true,
            'verified': true,
            'rawValue': 'allow',
            'error': '',
          },
          <Object?, Object?>{
            'id': 'runAnyInBackground',
            'applied': false,
            'verified': false,
            'rawValue': 'ignore',
            'error': '退出码 1',
          },
          <Object?, Object?>{
            'id': 'standbyBucket',
            'applied': true,
            'verified': false,
            'rawValue': 'rare (40)',
            'error': '',
          },
          <Object?, Object?>{
            'id': 'unexpected_future_item',
            'applied': true,
            'verified': true,
            'rawValue': 'ok',
            'error': '',
          },
        ],
      });

      expect(report.items.length, 4);
      expect(report.verifiedCount, 2);
      expect(report.allVerified, isFalse);
      expect(report.summaryLabel, '部分生效（2/4）');
      expect(
        report.itemOf(KeepAliveItemId.runAnyInBackground)?.error,
        '退出码 1',
      );
      expect(
        report.itemOf(KeepAliveItemId.standbyBucket)?.rawValue,
        'rare (40)',
      );
    });

    test('Shizuku 停止或撤权失败返回降级错误信息', () {
      final report = KeepAliveReport.fromMap(const <Object?, Object?>{
        'ok': false,
        'error': 'Shizuku 未授权或授权已被撤销，请重新授权',
        'uid': -1,
        'packageName': 'com.appshub.bettbox.fork',
        'items': <Object?>[],
        'environment': <Object?, Object?>{
          'state': 'unauthorized',
          'installed': true,
          'binderAlive': true,
          'permissionGranted': false,
        },
      });

      expect(report.ok, isFalse);
      expect(report.verifiedCount, 0);
      expect(report.allVerified, isFalse);
      expect(report.summaryLabel, 'Shizuku 未授权或授权已被撤销，请重新授权');
      expect(report.environment?.state, ShizukuConnectionState.unauthorized);
    });
  });

  group('ShizukuPermissionResult & SettingsJumpResult', () {
    test('权限与系统设置跳转回退结果解析', () {
      final perm = ShizukuPermissionResult.fromMap(const <Object?, Object?>{
        'granted': false,
        'error': '等待 Shizuku 授权超时',
        'environment': <Object?, Object?>{'state': 'unauthorized'},
      });
      expect(perm.granted, isFalse);
      expect(perm.error, '等待 Shizuku 授权超时');
      expect(perm.environment?.state, ShizukuConnectionState.unauthorized);

      final jump = SettingsJumpResult.fromMap(const <Object?, Object?>{
        'opened': true,
        'fallback': true,
        'message': '当前 OriginOS 版本限制直达耗电页，已回退打开应用详情',
      });
      expect(jump.opened, isTrue);
      expect(jump.fallback, isTrue);
      expect(jump.message, contains('回退打开应用详情'));
    });
  });
}
