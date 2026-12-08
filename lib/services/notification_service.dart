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
import '../models/couple_event_model.dart';
import '../models/daily_question_model.dart';
import '../models/match_model.dart';
import '../models/pet_model.dart';
import '../models/reminder_model.dart';
import '../models/user_model.dart';
import 'firestore_service.dart';

class NotificationService {
  static const String _channelId = 'casal_li_alerts_v1';
  static const String _channelName = 'CASAL L&I — Alertas do Casal';
  static const String _channelDesc = 'Avisos de envelopes, humor, Lembrei de Você, Tamagotchi, Pergunta do Dia e Match!';

  static const int _dailyReminderId = 90001;
  static const int _petCareReminderId = 90002;
  static const int _petCareCheckId = 90003;
  static const String _prefDailyEnabled = 'daily_reminder_enabled';

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _permissionGranted = false;

  String? _watchingCoupleId;
  String? _watchingPartnerId;
  StreamSubscription<List<CapsuleModel>>? _capsulesSub;
  StreamSubscription<List<ReminderModel>>? _remindersSub;
  StreamSubscription<List<MatchModel>>? _matchesSub;
  StreamSubscription<PetModel?>? _petSub;
  StreamSubscription<List<DailyQuestionModel>>? _questionsSub;
  StreamSubscription<List<CoupleEventModel>>? _eventsSub;
  StreamSubscription<UserModel?>? _partnerSub;
  StreamSubscription<RemoteMessage>? _fcmSub;

  final Set<String> _seenCapsuleIds = {};
  final Set<String> _seenReminderIds = {};
  final Set<String> _seenMatchIds = {};
  final Set<String> _seenConcludedMatches = {};
  final Map<String, int> _seenQuestionCounts = {};
  DateTime? _lastSeenPetActionAt;
  DateTime? _lastSeenPartnerMoodAt;
  DateTime? _lastSeenPartnerActivityAt;
  bool _capsulesBootstrapped = false;
  bool _remindersBootstrapped = false;
  bool _matchesBootstrapped = false;
  bool _petBootstrapped = false;
  bool _questionsBootstrapped = false;
  bool _partnerBootstrapped = false;

  bool get isPermissionGranted => _permissionGranted;

  /// Descobre o fuso horário do aparelho e o define como local do
  /// pacote `timezone`. Sem isso, `tz.local` é UTC e um lembrete
  /// marcado para as 20h disparava às 17h no Brasil (-03).
  /// `DateTime.now().timeZoneName` no Android costuma vir como
  /// "BRT" ou "-03:00", por isso o mapa de offsets mais comuns.
  void _initLocalTimezone() {
    try {
      final name = DateTime.now().timeZoneName;
      tz.Location? location;
      try {
        location = tz.getLocation(name);
      } catch (_) {
        location = null;
      }
      location ??= switch (DateTime.now().timeZoneOffset.inHours) {
        -5 => tz.getLocation('America/Lima'),
        -4 => tz.getLocation('America/Manaus'),
        -3 => tz.getLocation('America/Sao_Paulo'),
        -2 => tz.getLocation('America/Noronha'),
        0 => tz.getLocation('Europe/London'),
        1 => tz.getLocation('Europe/Lisbon'),
        _ => null,
      };
      if (location != null) tz.setLocalLocation(location);
    } catch (e) {
      debugPrint('Não foi possível definir o fuso local: $e');
    }
  }

  /// Constrói um horário agendado no fuso LOCAL do aparelho, a partir
  /// dos campos de parede (ano/mês/dia/hora) de um DateTime local.
  /// "20h" passa a significar 20h no relógio do usuário — inclusive
  /// nos lembretes diários com `matchDateTimeComponents`.
  tz.TZDateTime _toLocalTz(DateTime date) => tz.TZDateTime(
        tz.local,
        date.year,
        date.month,
        date.day,
        date.hour,
        date.minute,
        date.second,
      );

  Future<bool> init(String uid, FirestoreService fs) async {
    if (!_initialized) {
      tz.initializeTimeZones();
      _initLocalTimezone();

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

    final granted = await requestPermission();

    try {
      final prefs = await SharedPreferences.getInstance();
      final dailyEnabled = prefs.getBool(_prefDailyEnabled) ?? true;
      if (granted && dailyEnabled) {
        await scheduleDailyCareReminder(enabled: true);
      }
    } catch (_) {}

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
    } catch (_) {}

    return granted;
  }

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

  /// Aviso de nova versão do app (id fixo 90004 — mesmo valor de
  /// UpdateService.updateNotificationId; literal aqui para evitar
  /// import circular entre os dois serviços).
  Future<void> showUpdateNotification(String latestVersion) async {
    await showLocalNotification(
      id: 90004,
      title: 'Nova versão do CASAL L&I disponível 💕',
      body:
          'A versão $latestVersion já está pronta! Atualize para receber as novidades do app. ❤️',
    );
  }

  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    if (!_initialized) return;
    if (!scheduledDate.isAfter(DateTime.now())) return;
    try {
      final tzDate = _toLocalTz(scheduledDate);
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

  Future<void> cancelNotification(int id) async {
    if (!_initialized) return;
    try {
      await _plugin.cancel(id);
    } catch (_) {}
  }

  /// Lembrete do pet quando ele precisa de cuidado: agenda um aviso
  /// local para daqui a 1h se algum status estiver baixo e cancela o
  /// aviso quando os status se recuperarem.
  Future<void> schedulePetCareCheck(PetModel pet) async {
    if (!_initialized) return;
    try {
      if (!pet.needsAttention) {
        await _plugin.cancel(_petCareCheckId);
        return;
      }
      final lowest = [
        ('fome', pet.currentHunger),
        ('carinho', pet.currentHappiness),
        ('higiene', pet.currentHygiene),
        ('energia', pet.currentEnergy),
      ]..sort((a, b) => a.$2.compareTo(b.$2));
      final need = lowest.first.$1;
      await _plugin.cancel(_petCareCheckId);
      await scheduleNotification(
        id: _petCareCheckId,
        title: '🐾 ${pet.name} precisa de você!',
        body: 'O bichinho de vocês está precisando de $need. Abre o CASAL L&I e dá um carinho nele 💕',
        scheduledDate: DateTime.now().add(const Duration(hours: 1)),
      );
    } catch (_) {}
  }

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

      final tzDate = _toLocalTz(next20h);
      await _plugin.zonedSchedule(
        _dailyReminderId,
        'CASAL L&I 💕 Hora do carinho!',
        'Já respondeu a Pergunta do Dia ou mandou um "Lembrei de Você" hoje? 🐾',
        tzDate,
        _buildDetails(
          bigText:
              'Já respondeu a Pergunta do Dia, atualizou seu humor ou cuidou do bichinho hoje? Seu amor vai adorar! 💕🐾',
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

  /// Monitora humor do parceiro em tempo real
  void watchPartnerMood({
    required String? partnerId,
    required FirestoreService fs,
  }) {
    if (partnerId == null || partnerId.isEmpty || _watchingPartnerId == partnerId) return;
    _partnerSub?.cancel();
    _watchingPartnerId = partnerId;
    _partnerBootstrapped = false;

    _partnerSub = fs.streamUserById(partnerId).listen((partner) {
      if (partner == null) return;
      final updatedAt = partner.moodUpdatedAt;
      if (_partnerBootstrapped &&
          updatedAt != null &&
          partner.moodLabel != null &&
          (_lastSeenPartnerMoodAt == null || updatedAt.isAfter(_lastSeenPartnerMoodAt!))) {
        final notePart = (partner.moodNote != null && partner.moodNote!.isNotEmpty)
            ? ' — "${partner.moodNote}"'
            : '';
        showLocalNotification(
          id: 75000 + (updatedAt.millisecondsSinceEpoch % 5000),
          title: '${partner.moodEmoji ?? "💕"} Como ${partner.nome} está hoje',
          body: '${partner.moodLabel}$notePart',
        );
      }
      if (updatedAt != null) {
        _lastSeenPartnerMoodAt = updatedAt;
      }

      // Notifica também quando o parceiro atualiza o que está ouvindo ou assistindo!
      final actAt = partner.activityUpdatedAt;
      if (_partnerBootstrapped &&
          actAt != null &&
          partner.hasActiveMedia &&
          (_lastSeenPartnerActivityAt == null || actAt.isAfter(_lastSeenPartnerActivityAt!))) {
        final isListening = partner.activityType == 'ouvindo';
        showLocalNotification(
          id: 78000 + (actAt.millisecondsSinceEpoch % 2000),
          title: isListening
              ? '🎧 ${partner.nome} está ouvindo agora'
              : '🎬 ${partner.nome} está assistindo agora',
          body: partner.activitySubtitle != null
              ? '${partner.activityTitle} • ${partner.activitySubtitle}'
              : partner.activityTitle!,
        );
      }
      if (actAt != null) {
        _lastSeenPartnerActivityAt = actAt;
      }
      _partnerBootstrapped = true;
    });
  }

  /// Monitora em tempo real todos os eventos do casal no Firestore.
  void startRealtimeWatchers({
    required String coupleId,
    required String currentUid,
    required FirestoreService fs,
  }) {
    if (coupleId.isEmpty || _watchingCoupleId == coupleId) return;
    stopRealtimeWatchers();
    _watchingCoupleId = coupleId;

    // 1. Envelopes recebidos
    _capsulesSub = fs.streamReceivedCapsules(coupleId, currentUid).listen((list) {
      for (final c in list) {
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
          id: 70000 + (actionAt.millisecondsSinceEpoch % 5000),
          title: '🐾 Novidade com ${pet.name}!',
          body: '${pet.lastActionByName ?? "Seu amor"} ${pet.lastActionText ?? "cuidou do bichinho"} 💖',
        );
      }
      if (actionAt != null) {
        _lastSeenPetActionAt = actionAt;
      }
      // Aviso local em 1h se o pet estiver precisando de cuidado;
      // cancela o aviso se os status já se recuperaram.
      schedulePetCareCheck(pet);
      _petBootstrapped = true;
    });

    // 5. Pergunta do Dia (SumOne)
    _questionsSub = fs.streamDailyQuestions(coupleId).listen((list) {
      for (final q in list) {
        final prevCount = _seenQuestionCounts[q.id] ?? 0;
        if (_questionsBootstrapped && q.answers.length > prevCount) {
          final partnerAnswered = q.answers.keys.any((k) => k != currentUid);
          if (partnerAnswered) {
            showLocalNotification(
              id: 80000 + (q.id.hashCode.abs() % 5000),
              title: q.bothAnswered ? '✨ Pergunta do Dia Revelada!' : '❓ Pergunta do Dia!',
              body: q.bothAnswered
                  ? 'Vocês dois responderam! Abre o app para ler e ver o bônus no Pet 💕'
                  : 'Seu amor já respondeu a Pergunta do Dia! Responda para desbloquear 🔒',
            );
          }
        }
        _seenQuestionCounts[q.id] = q.answers.length;
      }
      _questionsBootstrapped = true;
    });

    // 6. Contagens regressivas de datas especiais (Between) — agenda notificação às 9h do dia!
    _eventsSub = fs.streamEvents(coupleId).listen((list) {
      for (final ev in list) {
        final next = ev.nextOccurrence;
        final alertAt = DateTime(next.year, next.month, next.day, 9, 0);
        if (alertAt.isAfter(DateTime.now())) {
          scheduleNotification(
            id: 85000 + (ev.id.hashCode.abs() % 4000),
            title: '${ev.emoji} Chegou o grande dia!',
            body: 'Hoje é dia de "${ev.title}"! Aproveitem muito juntinhos ❤️',
            scheduledDate: alertAt,
          );
        }
      }
    });
  }

  void stopRealtimeWatchers() {
    _capsulesSub?.cancel();
    _remindersSub?.cancel();
    _matchesSub?.cancel();
    _petSub?.cancel();
    _questionsSub?.cancel();
    _eventsSub?.cancel();
    _watchingCoupleId = null;
    _capsulesBootstrapped = false;
    _remindersBootstrapped = false;
    _matchesBootstrapped = false;
    _petBootstrapped = false;
    _questionsBootstrapped = false;
    _seenCapsuleIds.clear();
    _seenReminderIds.clear();
    _seenMatchIds.clear();
    _seenConcludedMatches.clear();
    _seenQuestionCounts.clear();
  }

  Future<void> sendWhatsApp({required UserModel? to, required String text}) async {
    await notifyPartnerViaWhatsApp(to: to, message: text);
  }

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
