import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'notification_service.dart';

/// Versão `X.Y.Z+BUILD`, como a linha `version:` do pubspec.yaml.
class AppVersion implements Comparable<AppVersion> {
  const AppVersion(this.major, this.minor, this.patch, this.build);

  factory AppVersion.parse(String raw) {
    final match = RegExp(r'^(\d+)\.(\d+)\.(\d+)\+(\d+)$').firstMatch(raw.trim());
    if (match == null) throw FormatException('Versão inválida: $raw');
    return AppVersion(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
      int.parse(match.group(4)!),
    );
  }

  final int major;
  final int minor;
  final int patch;
  final int build;

  @override
  int compareTo(AppVersion other) {
    for (final pair in [
      [major, other.major],
      [minor, other.minor],
      [patch, other.patch],
      [build, other.build],
    ]) {
      if (pair[0] != pair[1]) return pair[0].compareTo(pair[1]);
    }
    return 0;
  }

  bool operator >(AppVersion other) => compareTo(other) > 0;

  @override
  String toString() => '$major.$minor.$patch+$build';
}

class UpdateInfo {
  const UpdateInfo({
    required this.current,
    required this.latest,
  });

  final AppVersion current;
  final AppVersion latest;

  bool get isUpdateAvailable => latest > current;
}

/// Verifica se há uma versão nova do app publicada no GitHub.
///
/// Fonte da verdade: o `pubspec.yaml` da branch `main` no repositório
/// público — a mesma versão que o GitHub Actions usa para gerar o APK.
/// Sem servidor próprio e sem custo: publicar uma versão nova é só subir
/// o pubspec com a versão maior e rodar a Action; o app instalado
/// compara a versão dele com a de lá.
///
/// Regras: no máximo 1 verificação por dia (salva em SharedPreferences),
/// exceto quando forçado pelo botão "Verificar atualização". Offline,
/// erro de rede ou pubspec sem versão: falha silenciosa, sem notificação
/// e sem travar o app.
class UpdateService {
  static const String remotePubspecUrl =
      'https://raw.githubusercontent.com/lukedzn/casal-app/main/pubspec.yaml';
  static const String actionsUrl =
      'https://github.com/lukedzn/casal-app/actions';

  static const int updateNotificationId = 90004;

  static const String _prefLastCheck = 'update_last_check_ms';
  static const String _prefLastNotifiedVersion = 'update_last_notified_version';

  static final RegExp _versionLine =
      RegExp(r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+\+[0-9]+)\s*$', multiLine: true);

  /// Versão instalada, ex.: "2.2.0+11". Retorna '' se não der para ler.
  static Future<String> currentVersionLabel() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return '${info.version}+${info.buildNumber}';
    } catch (_) {
      return '';
    }
  }

  Future<UpdateInfo?> checkForUpdate({
    required NotificationService notifications,
    bool force = false,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now().millisecondsSinceEpoch;
      final lastCheck = prefs.getInt(_prefLastCheck) ?? 0;
      if (!force &&
          lastCheck > 0 &&
          now - lastCheck < const Duration(days: 1).inMilliseconds) {
        return null; // Já verificado hoje: não enche o usuário.
      }
      await prefs.setInt(_prefLastCheck, now);

      final info = await PackageInfo.fromPlatform();
      final current = AppVersion.parse('${info.version}+${info.buildNumber}');

      final response = await http
          .get(Uri.parse(remotePubspecUrl))
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return null;

      final match = _versionLine.firstMatch(utf8.decode(response.bodyBytes));
      if (match == null) return null;
      final latest = AppVersion.parse(match.group(1)!);

      final result = UpdateInfo(current: current, latest: latest);
      if (result.isUpdateAvailable) {
        // Não repete a notificação da mesma versão todo dia.
        final lastNotified = prefs.getString(_prefLastNotifiedVersion);
        if (lastNotified != latest.toString()) {
          await prefs.setString(_prefLastNotifiedVersion, latest.toString());
          await notifications.showUpdateNotification(latest.toString());
        }
      }
      return result;
    } catch (e) {
      // Offline, sem internet ou pubspec inválido: silêncio, sem crash.
      debugPrint('Verificação de atualização falhou (silenciosa): $e');
      return null;
    }
  }

  /// Abre a página de Actions do GitHub, onde fica o APK novo.
  static Future<void> openActionsPage() async {
    final uri = Uri.parse(actionsUrl);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }
}
