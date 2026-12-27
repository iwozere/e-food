import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'providers.dart';

/// The installed build and the bundled data versions, shown in Settings so a
/// screenshot tells which build a user runs (CR-11-F).
@immutable
class AppVersionInfo {
  final String version;
  final String buildNumber;
  final String? blsVersion;

  const AppVersionInfo({
    required this.version,
    required this.buildNumber,
    this.blsVersion,
  });

  /// "Platewise 1.1.0 (2) · BLS 4.0". Not translated: it is meant to be read
  /// back the same way whatever the app language.
  String get label {
    final build = buildNumber.isEmpty ? '' : ' ($buildNumber)';
    final bls = blsVersion == null ? '' : ' · BLS $blsVersion';
    return 'Platewise $version$build$bls';
  }
}

final appVersionProvider = FutureProvider<AppVersionInfo>((ref) async {
  final info = await PackageInfo.fromPlatform();
  final bls = await ref.watch(blsServiceProvider).sourceVersion();
  return AppVersionInfo(
    version: info.version,
    buildNumber: info.buildNumber,
    blsVersion: bls,
  );
});
