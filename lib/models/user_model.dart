import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String id;
  final String nome;
  final String? coupleId;
  final String? fcmToken;
  final String? whatsappPhone;
  final String? whatsappApiKey;
  // Status / Humor do Dia
  final String? moodEmoji;
  final String? moodLabel;
  final String? moodNote;
  final int? moodEnergy; // 1..5
  final DateTime? moodUpdatedAt;
  // O que está ouvindo ou assistindo no momento
  final String? activityType; // 'ouvindo' | 'assistindo'
  final String? activityTitle; // Ex: "Die With A Smile - Bruno Mars" ou "Stranger Things"
  final String? activitySubtitle; // Ex: artista / episódio / plataforma
  final String? activityLink; // Link opcional (Spotify, YouTube, etc.)
  final DateTime? activityUpdatedAt;

  const UserModel({
    required this.id,
    required this.nome,
    this.coupleId,
    this.fcmToken,
    this.whatsappPhone,
    this.whatsappApiKey,
    this.moodEmoji,
    this.moodLabel,
    this.moodNote,
    this.moodEnergy,
    this.moodUpdatedAt,
    this.activityType,
    this.activityTitle,
    this.activitySubtitle,
    this.activityLink,
    this.activityUpdatedAt,
  });

  bool get hasMoodToday {
    if (moodUpdatedAt == null || moodLabel == null || moodLabel!.isEmpty) return false;
    final now = DateTime.now();
    return moodUpdatedAt!.year == now.year &&
        moodUpdatedAt!.month == now.month &&
        moodUpdatedAt!.day == now.day;
  }

  /// Considera atividade "ao vivo / recente" se atualizada nas últimas 12 horas
  bool get hasActiveMedia {
    if (activityType == null || activityTitle == null || activityTitle!.trim().isEmpty) return false;
    if (activityUpdatedAt == null) return false;
    return DateTime.now().difference(activityUpdatedAt!).inHours < 12;
  }

  factory UserModel.fromMap(String id, Map<String, dynamic> map) {
    return UserModel(
      id: id,
      nome: map['nome'] as String? ?? '',
      coupleId: map['couple_id'] as String?,
      fcmToken: map['fcm_token'] as String?,
      whatsappPhone: map['whatsapp_phone'] as String?,
      whatsappApiKey: map['whatsapp_apikey'] as String?,
      moodEmoji: map['mood_emoji'] as String?,
      moodLabel: map['mood_label'] as String?,
      moodNote: map['mood_note'] as String?,
      moodEnergy: (map['mood_energy'] as num?)?.toInt(),
      moodUpdatedAt: (map['mood_updated_at'] as Timestamp?)?.toDate(),
      activityType: map['activity_type'] as String?,
      activityTitle: map['activity_title'] as String?,
      activitySubtitle: map['activity_subtitle'] as String?,
      activityLink: map['activity_link'] as String?,
      activityUpdatedAt: (map['activity_updated_at'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() => {
        'nome': nome,
        'couple_id': coupleId,
        'fcm_token': fcmToken,
        'whatsapp_phone': whatsappPhone,
        'whatsapp_apikey': whatsappApiKey,
        'mood_emoji': moodEmoji,
        'mood_label': moodLabel,
        'mood_note': moodNote,
        'mood_energy': moodEnergy,
        'mood_updated_at': moodUpdatedAt != null ? Timestamp.fromDate(moodUpdatedAt!) : null,
        'activity_type': activityType,
        'activity_title': activityTitle,
        'activity_subtitle': activitySubtitle,
        'activity_link': activityLink,
        'activity_updated_at': activityUpdatedAt != null ? Timestamp.fromDate(activityUpdatedAt!) : null,
      };
}
