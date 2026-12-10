import 'package:flutter_test/flutter_test.dart';
import 'package:vietsage_khachsan/core/update/auto_update_service.dart';

void main() {
  group('AutoUpdateService version comparison', () {
    test('detects newer buildNumber even when versionName is identical', () {
      expect(
        AutoUpdateService.isRemoteNewer(
          currentVersion: '1.0.0',
          currentBuild: 1,
          remoteVersion: '1.0.0',
          remoteBuild: 101,
        ),
        isTrue,
      );
    });

    test('returns false when buildNumber is equal or older', () {
      expect(
        AutoUpdateService.isRemoteNewer(
          currentVersion: '1.0.0',
          currentBuild: 105,
          remoteVersion: '1.0.0',
          remoteBuild: 105,
        ),
        isFalse,
      );
      expect(
        AutoUpdateService.isRemoteNewer(
          currentVersion: '1.0.0',
          currentBuild: 106,
          remoteVersion: '1.0.0',
          remoteBuild: 105,
        ),
        isFalse,
      );
    });

    test('parses UpdateInfo from manifest JSON', () {
      final info = UpdateInfo.fromManifestJson({
        'versionName': '1.0.0',
        'buildNumber': 102,
        'tagName': 'v1.0.0-build.102',
        'apkUrl':
            'https://github.com/ThanhHongA001/vietsage_khachsan/releases/download/v1.0.0-build.102/app.apk',
        'changelog': 'Fix UI layout',
      });

      expect(info.versionName, '1.0.0');
      expect(info.buildNumber, 102);
      expect(info.displayVersion, 'v1.0.0 (Build 102)');
      expect(info.changelog, 'Fix UI layout');
    });

    test('parses tag formats from GitHub Release JSON', () {
      final parsed = UpdateInfo.parseVersionFromTag('v1.2.3-build.109');
      expect(parsed.versionName, '1.2.3');
      expect(parsed.buildNumber, 109);
    });
  });
}
