// In-app updates from GitHub Releases.
//
// CI publishes every version as a GitHub Release on shakib-mehrab/patheek-app with a signed
// `pathik.apk` asset and a tag like `v1.2.0+7` (versionName+versionCode). The app asks the public
// GitHub API for the latest release, compares the build number, and — when newer — downloads the
// APK and hands it to Android's package installer (the user taps "Install"; Android requires that).
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:ota_update/ota_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:device_info_plus/device_info_plus.dart';

import '../core/i18n.dart';

const repo = 'shakib-mehrab/patheek-app';

class Release {
  final String tag, name, notes, apkUrl;
  final int build;
  final String version;
  Release(this.tag, this.name, this.notes, this.apkUrl, this.version, this.build);
}

class Updater {
  static bool get supported => !kIsWeb && Platform.isAndroid;

  /// Parses "v1.2.0+7" → ("1.2.0", 7).
  static (String, int)? parseTag(String tag) {
    final m = RegExp(r'^v?(\d+\.\d+\.\d+)\+(\d+)$').firstMatch(tag.trim());
    return m == null ? null : (m[1]!, int.parse(m[2]!));
  }

  static Future<Release?> latest() async {
    final res = await http.get(Uri.parse('https://api.github.com/repos/$repo/releases/latest'), headers: {'Accept': 'application/vnd.github+json'}).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) return null;
    final j = jsonDecode(res.body) as Map;
    final v = parseTag(j['tag_name'] ?? '');
    final apks = ((j['assets'] as List?) ?? []).cast<Map>().where((a) => (a['name'] as String).endsWith('.apk')).toList();
    final apk = await pickApk(apks.map((a) => a['name'] as String).toList()).then((n) => apks.where((a) => a['name'] == n).firstOrNull);
    if (v == null || apk == null) return null;
    return Release(j['tag_name'], j['name'] ?? j['tag_name'], j['body'] ?? '', apk['browser_download_url'], v.$1, v.$2);
  }

  /// Releases carry one APK per CPU type (pathik-arm64-v8a.apk, …); take the best match for this phone,
  /// falling back to a universal pathik.apk or whatever is there.
  static Future<String?> pickApk(List<String> names) async {
    if (names.isEmpty) return null;
    var abis = <String>[];
    if (supported) {
      try { abis = (await DeviceInfoPlugin().androidInfo).supportedAbis; } catch (_) {}
    }
    for (final abi in abis) {
      final n = 'pathik-$abi.apk';
      if (names.contains(n)) return n;
    }
    return names.contains('pathik.apk') ? 'pathik.apk' : names.first;
  }

  /// Split APKs get versionCode = 1000 × CPU type + build (arm64 build 3 → 2003), so compare the build part.
  static int buildOf(String versionCode) => (int.tryParse(versionCode) ?? 0) % 1000;

  static Future<Release?> newer() async {
    final info = await PackageInfo.fromPlatform();
    final r = await latest();
    final mine = buildOf(info.buildNumber);
    return (r != null && r.build > mine) ? r : null;
  }

  static Future<void> checkOnLaunch(GlobalKey<NavigatorState> nav) async {
    if (!supported) return;
    try {
      final r = await newer();
      if (r == null) return;
      final p = await SharedPreferences.getInstance();
      if (p.getString('update.skipped') == r.tag) return;
      final ctx = nav.currentContext;
      if (ctx == null || !ctx.mounted) return;
      final ok = await _ask(ctx, r);
      if (ok == false) await p.setString('update.skipped', r.tag);
    } catch (_) {/* offline: try next launch */}
  }

  static Future<void> checkManually(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!supported) {
      messenger.showSnackBar(SnackBar(content: Text(tx('অ্যাপের ভেতরে আপডেট শুধু অ্যান্ড্রয়েডে চলে।', 'In-app updates work on Android only.'))));
      return;
    }
    messenger.showSnackBar(SnackBar(content: Text(tx('নতুন ভার্সন খোঁজা হচ্ছে…', 'Looking for a new version…')), duration: const Duration(seconds: 1)));
    try {
      final r = await newer();
      if (!context.mounted) return;
      if (r == null) {
        messenger.showSnackBar(SnackBar(content: Text(tx('আপনি সর্বশেষ ভার্সনেই আছেন 👍', 'You\'re on the latest version 👍'))));
      } else {
        await _ask(context, r);
      }
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(tx('চেক করা যায়নি — ইন্টারনেট দেখুন', 'Couldn\'t check — check your connection'))));
    }
  }

  static Future<bool?> _ask(BuildContext context, Release r) => showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(tx('নতুন ভার্সন ${r.version} এসেছে', 'Version ${r.version} is out')),
          content: SingleChildScrollView(child: Text(r.notes.isEmpty ? tx('কিছু উন্নতি ও ঠিকঠাক।', 'Improvements and fixes.') : r.notes)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tx('পরে', 'Later'))),
            FilledButton(
              onPressed: () {
                Navigator.pop(c, true);
                _install(context, r);
              },
              child: Text(tx('আপডেট করুন', 'Update')),
            ),
          ],
        ),
      );

  static void _install(BuildContext context, Release r) {
    final progress = ValueNotifier<String>(tx('ডাউনলোড শুরু হচ্ছে…', 'Starting download…'));
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        content: ValueListenableBuilder(valueListenable: progress, builder: (_, v, _) => Row(children: [const CircularProgressIndicator(), const SizedBox(width: 16), Expanded(child: Text(v))])),
      ),
    );
    void close() {
      if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
    }

    OtaUpdate().execute(r.apkUrl, destinationFilename: 'pathik-${r.version}.apk').listen((e) {
      switch (e.status) {
        case OtaStatus.DOWNLOADING:
          progress.value = '${tx('ডাউনলোড হচ্ছে', 'Downloading')} ${bn(e.value ?? '0')}%';
        case OtaStatus.INSTALLING:
          close();
        default:
          close();
          if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${tx('আপডেট হয়নি', 'Update failed')}: ${e.status.name}')));
      }
    }, onError: (_) {
      close();
    });
  }
}
