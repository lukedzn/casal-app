import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:url_launcher/url_launcher.dart';

import '../core/constants.dart';
import '../models/capsule_model.dart';
import '../models/match_model.dart';
import '../models/pet_model.dart';
import '../models/reminder_model.dart';
import '../models/user_model.dart';
import 'firestore_service.dart';

class NotificationService {
  static const String _channelId = 'casal_li_alerts_v1';
  static const String _channelName = 'CASAL L&I — Alertas do Casal';
  static const String _channelDesc = 'Avisos de envelopes, Lembrei de Você, Tamagotchi e Match!';

  static const int _dailyReminderId = 90001;
  static const int _petCareReminderId = 90002;
  static const String _prefDailyEnabled = 'daily_reminder_enabled';

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _permissionGranted = false;

  String? _watchingCoupleId;
  StreamSubscription<List<CapsuleModel>>? _capsulesSub;
  StreamSubscription<List<ReminderModel>>? _remindersSub;
  StreamSubscription<List<MatchModel>>? _matchesSub;
  StreamSubscription<PetModel?>? _petSub;
  StreamSubscription<RemoteMessage>? _fcmSub;

  final Set<String> _seenCapsuleIds = {};
  final Set<String> _seenReminderIds = {};
  final Set<String> _seenMatchIds = {};
  final Set<String> _seenConcludedMatches = {};
  DateTime? _lastSeenPetActionAt;
  bool _capsulesBootstrapped = false;
  bool _remindersBootstrapped = false;
  bool _matchesBootstrapped = false;
  bool _petBootstrapped = false;

  bool get isPermissionGranted => _permissionGranted;

  /// Inicializa notificações locais (Android), solicita permissão nativa
  /// e configura FCM (best-effort).
  Future<bool> init(String uid, FirestoreService fs) async {
    if (!_initialized) {
      tz.initializeTimeZones();

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidInit);

      try {
        await _plugin.initialize(initSettings);

        final androidImpl = _plugin
            .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

        if (androidImpl != null) {
          await androidImpl.createNotificationChannel(
            const AndroidNotificationChannel(
              _channelId,
              _channelName,
              description: _channelDesc,
              importance: Importance.max,
              playSound: true,
              enableVibration: true,
            ),
          );
        }
      } catch (e) {
        debugPrint('Erro ao inicializar FlutterLocalNotifications: $e');
      }

      _initialized = true;
    }

    // Solicita permissão real de notificações no Android 13+
    final granted = await requestPermission();

    // Configura lembrete diário caso o usuário tenha ativado (padrão: ativado na 1ª vez)
    try {
      final prefs = await SharedPreferences.getInstance();
      final dailyEnabled = prefs.getBool(_prefDailyEnabled) ?? true;
      if (granted && dailyEnabled) {
        await scheduleDailyCareReminder(enabled: true);
      }
    } catch (_) {}

    // Configura Firebase Cloud Messaging (best-effort)
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);
      final token = await messaging.getToken();
      if (token != null) {
        await fs.updateFcmToken(uid, token);
      }
      messaging.onTokenRefresh.listen((t) => fs.updateFcmToken(uid, t));

      await _fcmSub?.cancel();
      _fcmSub = FirebaseMessaging.onMessage.listen((msg) {
        final title = msg.notification?.title ?? 'CASAL L&I ❤️';
        final body = msg.notification?.body ?? 'Você tem uma novidade do seu amor!';
        showLocalNotification(
          id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
          title: title,
          body: body,
        );
      });
    } catch (_) {
      // FCM é opcional; notificações locais funcionam independentemente
    }

    return granted;
  }

  /// Verifica se o sistema Android está com notificações habilitadas para o app.
  Future<bool> areNotificationsEnabled() async {
    try {
      final androidImpl = _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      final enabled = await androidImpl?.areNotificationsEnabled();
      _permissionGranted = enabled ?? _permissionGranted;
      return _permissionGranted;
    } catch (_) {
      return _permissionGranted;
    }
  }

  /// Dispara o diálogo nativo do Android pedindo permissão de notificações (Android 13+).
  Future<bool> requestPermission() async {
    try {
      final androidImpl = _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      if (androidImpl != null) {
        final granted = await androidImpl.requestNotificationsPermission();
        final enabled = await androidImpl.areNotificationsEnabled();
        _permissionGranted = (granted ?? false) || (enabled ?? false);
        return _permissionGranted;
      }
    } catch (e) {
      debugPrint('Erro ao pedir permissão de notificação: $e');
    }
    return _permissionGranted;
  }

  NotificationDetails _buildDetails({String? bigText}) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDesc,
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        icon: '@mipmap/ic_launcher',
        styleInformation: bigText != null ? BigTextStyleInformation(bigText) : null,
      ),
    );
  }

  /// Exibe uma notificação real imediatamente na barra de notificações do Android.
  Future<void> showLocalNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    if (!_initialized) return;
    try {
      await _plugin.show(id, title, body, _buildDetails(bigText: body));
    } catch (e) {
      debugPrint('Erro ao exibir notificação local: $e');
    }
  }

  /// Agenda uma notificação local para uma data/hora futura (dispara mesmo com o app fechado).
  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    if (!_initialized) return;
    if (!scheduledDate.isAfter(DateTime.now())) return;
    try {
      final tzDate = tz.TZDateTime.from(scheduledDate.toUtc(), tz.UTC);
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        tzDate,
        _buildDetails(bigText: body),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint('Erro ao agendar notificação: $e');
    }
  }

  /// Agenda lembrete para o bichinho Tamagotchi (daqui a 6 horas).
  Future<void> schedulePetCareReminder(String petName) async {
    if (!_initialized) return;
    try {
      await _plugin.cancel(_petCareReminderId);
      await scheduleNotification(
        id: _petCareReminderId,
        title: '🐾 $petName está com saudade!',
        body: 'Passa lá no CASAL L&I para dar comidinha e carinho no bichinho de vocês 💕',
        scheduledDate: DateTime.now().add(const Duration(hours: 6)),
      );
    } catch (_) {}
  }

  /// Ativa ou desativa o lembrete diário carinhoso às 20h.
  Future<void> scheduleDailyCareReminder({required bool enabled}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefDailyEnabled, enabled);

    if (!_initialized) return;
    try {
      await _plugin.cancel(_dailyReminderId);
      if (!enabled) return;

      final now = DateTime.now();
      var next20h = DateTime(now.year, now.month, now.day, 20, 0);
      if (!next20h.isAfter(now)) {
        next20h = next20h.add(const Duration(days: 1));
      }

      final tzDate = tz.TZDateTime.from(next20h.toUtc(), tz.UTC);
      await _plugin.zonedSchedule(
        _dailyReminderId,
        'CASAL L&I 💕 Hora do carinho!',
        'Já mandou um "Lembrei de Você" para o seu amor hoje? E o bichinho quer atenção 🐾',
        tzDate,
        _buildDetails(
          bigText:
              'Já mandou um "Lembrei de Você" para o seu amor hoje? E o bichinho de vocês está esperando carinho 🐾❤️',
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (e) {
      debugPrint('Erro ao agendar lembrete diário: $e');
    }
  }

  Future<bool> isDailyReminderEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_prefDailyEnabled) ?? true;
    } catch (_) {
      return true;
    }
  }

  /// Monitora em tempo real os eventos do casal no Firestore e dispara notificações locais
  /// sempre que o parceiro enviar envelope, "Lembrei de Você", cuidar do Pet ou dar Match!
  void startRealtimeWatchers({
    required String coupleId,
    required String currentUid,
    required FirestoreService fs,
  }) {
    if (coupleId.isEmpty || _watchingCoupleId == coupleId) return;
    stopRealtimeWatchers();
    _watchingCoupleId = coupleId;

    // 1. Envelopes recebidos (alerta instantâneo + agendamento para hora de abrir!)
    _capsulesSub = fs.streamReceivedCapsules(coupleId, currentUid).listen((list) {
      for (final c in list) {
        // Agenda notificação para data de abertura futura
        if (c.desbloqueioData != null &&
            c.desbloqueioData!.isAfter(DateTime.now()) &&
            c.status == CapsuleStatus.bloqueado) {
          final notifId = 10000 + (c.id.hashCode.abs() % 20000);
          scheduleNotification(
            id: notifId,
            title: '🔓 Envelope Destrancado! 💌',
            body: 'Chegou a hora! Um envelope especial do seu amor acabou de liberar no CASAL L&I ❤️',
            scheduledDate: c.desbloqueioData!,
          );
        }

        if (_capsulesBootstrapped && !_seenCapsuleIds.contains(c.id)) {
          showLocalNotification(
            id: 30000 + (c.id.hashCode.abs() % 10000),
            title: '💌 Novo Envelope do Amor!',
            body: c.desbloqueioData != null
                ? 'Seu amor guardou um envelope surpresa para abrir em breve ✨'
                : 'Seu amor enviou um envelope especial para você! Abre lá ❤️',
          );
        }
        _seenCapsuleIds.add(c.id);
      }
      _capsulesBootstrapped = true;
    });

    // 2. "Lembrei de Você"
    _remindersSub = fs.streamReminders(coupleId).listen((list) {
      for (final r in list) {
        if (_remindersBootstrapped &&
            !_seenReminderIds.contains(r.id) &&
            r.senderId != currentUid) {
          showLocalNotification(
            id: 40000 + (r.id.hashCode.abs() % 10000),
            title: '${r.emoji} ${r.senderName} lembrou de você!',
            body: r.message.isNotEmpty ? r.message : 'Passou por você no pensamento agora há pouco 💕',
          );
        }
        _seenReminderIds.add(r.id);
      }
      _remindersBootstrapped = true;
    });

    // 3. Decisor / Match
    _matchesSub = fs.streamMatches(coupleId).listen((list) {
      for (final m in list) {
        if (_matchesBootstrapped && !_seenMatchIds.contains(m.id) && m.criadoPor != currentUid) {
          showLocalNotification(
            id: 50000 + (m.id.hashCode.abs() % 10000),
            title: '🎲 Nova decisão para votar!',
            body: 'Seu amor criou "${m.titulo}". Vota lá para ver se dá Match! 💕',
          );
        }
        if (_matchesBootstrapped &&
            m.status == MatchStatus.concluido &&
            !_seenConcludedMatches.contains(m.id) &&
            m.resultadoVencedor != null) {
          showLocalNotification(
            id: 60000 + (m.id.hashCode.abs() % 10000),
            title: '💕 É UM MATCH!',
            body: 'Vocês concordaram em "${m.resultadoVencedor}" (${m.titulo})! 🥂',
          );
        }
        _seenMatchIds.add(m.id);
        if (m.status == MatchStatus.concluido) {
          _seenConcludedMatches.add(m.id);
        }
      }
      _matchesBootstrapped = true;
    });

    // 4. Tamagotchi (Pet do Casal)
    _petSub = fs.streamPet(coupleId).listen((pet) {
      if (pet == null) return;
      final actionAt = pet.lastActionAt;
      if (_petBootstrapped &&
          actionAt != null &&
          pet.lastActionByUid != null &&
          pet.lastActionByUid != currentUid &&
          (_lastSeenPetActionAt == null || actionAt.isAfter(_lastSeenPetActionAt!))) {
        showLocalNotification(
          id: 70000 + (actionAt.millisecondsSinceEpoch % 10000),
          title: '🐾 Novidade com ${pet.name}!',
          body: '${pet.lastActionByName ?? "Seu amor"} ${pet.lastActionText ?? "cuidou do bichinho"} 💖',
        );
      }
      if (actionAt != null) {
        _lastSeenPetActionAt = actionAt;
      }
      _petBootstrapped = true;
    });
  }

  void stopRealtimeWatchers() {
    _capsulesSub?.cancel();
    _remindersSub?.cancel();
    _matchesSub?.cancel();
    _petSub?.cancel();
    _watchingCoupleId = null;
    _capsulesBootstrapped = false;
    _remindersBootstrapped = false;
    _matchesBootstrapped = false;
    _petBootstrapped = false;
    _seenCapsuleIds.clear();
    _seenReminderIds.clear();
    _seenMatchIds.clear();
    _seenConcludedMatches.clear();
  }

  /// Atalho de compatibilidade para envio via WhatsApp
  Future<void> sendWhatsApp({required UserModel? to, required String text}) async {
    await notifyPartnerViaWhatsApp(to: to, message: text);
  }

  /// Abre o WhatsApp oficial diretamente na conversa com o parceiro,
  /// com a mensagem romântica pré-preenchida.
  static Future<bool> notifyPartnerViaWhatsApp({
    required UserModel? to,
    required String message,
  }) async {
    final rawPhone = to?.whatsappPhone;
    String? cleanPhone;

    if (rawPhone != null && rawPhone.trim().isNotEmpty) {
      final digits = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
      if (digits.isNotEmpty) {
        if (digits.length == 10 || digits.length == 11) {
          cleanPhone = '55$digits';
        } else {
          cleanPhone = digits;
        }
      }
    }

    Uri targetUri;
    if (cleanPhone != null && cleanPhone.isNotEmpty) {
      targetUri = Uri.parse('https://wa.me/$cleanPhone?text=${Uri.encodeComponent(message)}');
    } else {
      targetUri = Uri.parse('https://api.whatsapp.com/send?text=${Uri.encodeComponent(message)}');
    }

    try {
      if (await canLaunchUrl(targetUri)) {
        return await launchUrl(targetUri, mode: LaunchMode.externalApplication);
      } else {
        return await launchUrl(targetUri, mode: LaunchMode.platformDefault);
      }
    } catch (_) {
      try {
        final genericUri = Uri.parse('whatsapp://send?text=${Uri.encodeComponent(message)}');
        return await launchUrl(genericUri, mode: LaunchMode.externalApplication);
      } catch (_) {
        return false;
      }
    }
  }
}
