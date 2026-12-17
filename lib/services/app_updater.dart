import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:package_info_plus/package_info_plus.dart';

class AppUpdater {
  static const _versionUrl = 'https://warungku-brown.vercel.app/api/app-version';
  static const _apkUrl = 'https://warungku-brown.vercel.app/updates/warungku-arm64.apk';

  static Future<bool> check(BuildContext context, {bool showCurrent = false}) async {
    try {
      final response = await http.get(Uri.parse(_versionUrl)).timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) throw Exception('HTTP ${response.statusCode}');
      final remote = jsonDecode(response.body) as Map<String, dynamic>;
      final info = await PackageInfo.fromPlatform();
      final remoteBuild = (remote['build'] as num).toInt();
      final currentBuild = int.tryParse(info.buildNumber) ?? 0;
      if (remoteBuild <= currentBuild) {
        if (showCurrent && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Aplikasi sudah versi terbaru.')));
        }
        return false;
      }
      if (!context.mounted) return false;
      final install = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Pembaruan tersedia'),
          content: Text('Versi ${remote['version']} tersedia. Unduh dan pasang sekarang?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Nanti')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Unduh')),
          ],
        ),
      );
      if (install != true || !context.mounted) return false;
      await _downloadAndOpen(context);
      return true;
    } catch (e) {
      if (showCurrent && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Pengecekan update gagal: $e')));
      }
      return false;
    }
  }

  static Future<void> _downloadAndOpen(BuildContext context) async {
    final client = http.Client();
    final request = http.Request('GET', Uri.parse(_apkUrl));
    final response = await client.send(request).timeout(const Duration(minutes: 3));
    if (response.statusCode != 200) throw Exception('Unduh APK gagal: HTTP ${response.statusCode}');
    if (!context.mounted) return;
    showDialog<void>(context: context, barrierDismissible: false, builder: (_) => const AlertDialog(content: Row(children: [CircularProgressIndicator(), SizedBox(width: 20), Text('Mengunduh pembaruan…')])));
    try {
      final bytes = await response.stream.toBytes();
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/warungku-update.apk');
      await file.writeAsBytes(bytes, flush: true);
      client.close();
      if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
    } catch (_) {
      client.close();
      if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
      rethrow;
    }
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/warungku-update.apk');
    final result = await OpenFilex.open(file.path, type: 'application/vnd.android.package-archive');
    if (result.type.name != 'done' && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Android tidak membuka pemasang: ${result.message}')));
    }
  }
}
