import 'dart:convert';
import 'dart:io';
import '../../core/security/app_lock_policy.dart';

import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/app_info.dart';
import 'storage_service.dart';

/// A newer version published on GitHub Releases.
class UpdateInfo {
  const UpdateInfo({
    required this.version,
    required this.build,
    required this.apkUrl,
    required this.sizeBytes,
    required this.notes,
    required this.pageUrl,
  });

  final String version;
  final int build;
  final String apkUrl;
  final int sizeBytes;
  final String notes;
  final String pageUrl;

  /// User-facing name of the release, e.g. `v1.2.2` — the build number is an
  /// internal detail and is deliberately kept out of what people see.
  String get label => 'v$version';

  String get sizeLabel => sizeBytes <= 0
      ? ''
      : '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

enum UpdateState { unknown, checking, upToDate, available, failed }

/// Checks GitHub Releases for a newer APK, downloads it and opens Android's
/// installer.
///
/// Installing over the existing app keeps all data (wallets, prayer
/// reminders, wishes ...) as long as the new APK has a higher build number
/// and is signed with the same key - see CHANGELOG / README.
class UpdateService {
  UpdateService._();

  static const String owner = 'mahmudmaahi';
  static const String repo = 'Daylee';
  static const String _lastCheckKey = 'update_last_check_ms';
  static const String _lastResultKey = 'update_last_result';

  static DateTime? get lastChecked {
    final ms = StorageService.getInt(_lastCheckKey);
    return ms <= 0 ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  /// "upToDate" or "available:<label>" from the last check.
  static String get lastResult => StorageService.getString(_lastResultKey);

  /// Folder in the repository that holds installable APKs, e.g.
  /// `updates/daylee-1.2.0+5.apk`. Drop a newer file in and every phone sees
  /// it the next time it checks.
  static const String updatesFolder = 'updates';

  static int _buildOf(String name) =>
      int.tryParse(RegExp(r'\+(\d+)').firstMatch(name)?.group(1) ?? '') ?? 0;

  static String _versionOf(String name) {
    final m = RegExp(r'(\d+\.\d+\.\d+)').firstMatch(name);
    return m?.group(1) ?? '';
  }

  /// Newest APK in the `updates/` folder (by build number), or null.
  static Future<UpdateInfo?> _fromFolder() async {
    final uri = Uri.https(
      'api.github.com',
      '/repos/$owner/$repo/contents/$updatesFolder',
    );
    final response = await http
        .get(uri, headers: {'Accept': 'application/vnd.github+json'})
        .timeout(const Duration(seconds: 15));
    if (response.statusCode == 404) return null; // no such folder
    if (response.statusCode != 200) {
      throw HttpException('GitHub answered ${response.statusCode}');
    }
    final list = (jsonDecode(response.body) as List).cast<Map<String, dynamic>>();
    Map<String, dynamic>? best;
    var bestBuild = -1;
    for (final f in list) {
      final name = (f['name'] as String? ?? '');
      if (!name.toLowerCase().endsWith('.apk')) continue;
      final b = _buildOf(name);
      if (b > bestBuild) {
        bestBuild = b;
        best = f;
      }
    }
    if (best == null || bestBuild <= 0) return null;
    final name = best['name'] as String;
    return UpdateInfo(
      version: _versionOf(name),
      build: bestBuild,
      apkUrl: (best['download_url'] as String?) ??
          'https://raw.githubusercontent.com/$owner/$repo/HEAD/$updatesFolder/$name',
      sizeBytes: ((best['size'] as num?) ?? 0).toInt(),
      notes: '',
      pageUrl: (best['html_url'] as String?) ?? '',
    );
  }

  /// Latest GitHub Release with an APK attached, or null.
  static Future<UpdateInfo?> _fromRelease() async {
    final uri = Uri.https(
      'api.github.com',
      '/repos/$owner/$repo/releases/latest',
    );
    final response = await http
        .get(uri, headers: {'Accept': 'application/vnd.github+json'})
        .timeout(const Duration(seconds: 15));
    if (response.statusCode == 404) return null;
    if (response.statusCode != 200) {
      throw HttpException('GitHub answered ${response.statusCode}');
    }
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final tag = ((json['tag_name'] as String?) ?? '').replaceFirst(RegExp('^v'), '');
    final assets = (json['assets'] as List? ?? const [])
        .cast<Map<String, dynamic>>()
        .where((a) => ((a['name'] as String?) ?? '').toLowerCase().endsWith('.apk'))
        .toList();
    if (tag.isEmpty || assets.isEmpty) return null;
    final asset = assets.first;
    final name = (asset['name'] as String?) ?? '';
    return UpdateInfo(
      version: tag.split('+').first,
      build: _buildOf(name),
      apkUrl: asset['browser_download_url'] as String,
      sizeBytes: ((asset['size'] as num?) ?? 0).toInt(),
      notes: ((json['body'] as String?) ?? '').trim(),
      pageUrl: (json['html_url'] as String?) ?? '',
    );
  }

  static bool _isNewer(UpdateInfo i) {
    final installedBuild = int.tryParse(AppInfo.buildNumber) ?? 0;
    return i.build > 0
        ? i.build > installedBuild
        : _compareVersions(i.version, AppInfo.version) > 0;
  }

  /// Looks for an APK newer than the installed app: first in the repository's
  /// `updates/` folder, then in GitHub Releases; the higher build wins.
  /// Returns null when up to date. Throws only if every source failed.
  static Future<UpdateInfo?> check() async {
    final found = <UpdateInfo>[];
    Object? error;
    var answered = false;
    for (final source in [_fromFolder, _fromRelease]) {
      try {
        final i = await source();
        answered = true;
        if (i != null && _isNewer(i)) found.add(i);
      } catch (e) {
        error = e;
      }
    }
    if (!answered && error != null) throw error;

    await StorageService.setInt(
      _lastCheckKey,
      DateTime.now().millisecondsSinceEpoch,
    );
    if (found.isEmpty) {
      await StorageService.setString(_lastResultKey, 'upToDate');
      return null;
    }
    found.sort((a, b) => b.build.compareTo(a.build));
    final info = found.first;
    await StorageService.setString(_lastResultKey, 'available:${info.label}');
    return info;
  }

  static int _compareVersions(String a, String b) {
    List<int> parts(String v) => v
        .split('.')
        .map((e) => int.tryParse(e.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
        .toList();
    final x = parts(a);
    final y = parts(b);
    for (var i = 0; i < 3; i++) {
      final l = i < x.length ? x[i] : 0;
      final r = i < y.length ? y[i] : 0;
      if (l != r) return l.compareTo(r);
    }
    return 0;
  }

  /// Downloads the APK, reporting 0..1 progress.
  static Future<File> download(
    UpdateInfo info, {
    void Function(double progress)? onProgress,
  }) async {
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, 'daylee-update.apk'));
    if (await file.exists()) await file.delete();

    final client = http.Client();
    try {
      final request = http.Request('GET', Uri.parse(info.apkUrl))
        ..followRedirects = true // release assets redirect to a CDN host
        ..maxRedirects = 5;
      final response = await client.send(request).timeout(
        const Duration(seconds: 30),
      );
      if (response.statusCode != 200) {
        throw HttpException('Download failed (${response.statusCode})');
      }
      final total = response.contentLength ?? info.sizeBytes;
      var received = 0;
      final sink = file.openWrite();
      try {
        await for (final chunk in response.stream) {
          sink.add(chunk);
          received += chunk.length;
          if (total > 0) onProgress?.call((received / total).clamp(0.0, 1.0));
        }
      } finally {
        await sink.close();
      }

      // Guard the installer: never hand it a truncated download or an HTML
      // error page dressed up as an APK. A real APK is a ZIP, so it starts
      // with the bytes "PK".
      final length = await file.length();
      if (total > 0 && length < total) {
        await file.delete();
        throw const HttpException('Download was incomplete');
      }
      final head = await file.openRead(0, 2).first;
      if (head.length < 2 || head[0] != 0x50 || head[1] != 0x4B) {
        await file.delete();
        throw const HttpException('Downloaded file is not a valid APK');
      }
      return file;
    } finally {
      client.close();
    }
  }

  /// Hands the APK to Android's package installer. Android shows its own
  /// "Update this app?" prompt and keeps the app's data.
  static Future<bool> install(File apk) async {
    AppLockPolicy.expectExternal();
    final result = await OpenFilex.open(
      apk.path,
      type: 'application/vnd.android.package-archive',
    );
    return result.type == ResultType.done;
  }
}
