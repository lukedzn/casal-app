import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String id;
  final String nome;
  final String? coupleId; // Código ou ID do casal
  final String? fcmToken;
  final String? whatsappPhone; // ex.: +5511999999999
  final String? whatsappApiKey; // chave legada do CallMeBot
  // Status / Humor do Dia
  final String? moodEmoji;
  final String? moodLabel;
  final String? moodNote;
  final int? moodEnergy; // 1..5
  final DateTime? moodUpdatedAt;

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
  });

  bool get hasMoodToday {
    if (moodUpdatedAt == null || moodLabel == null || moodLabel!.isEmpty) return false;
    final now = DateTime.now();
    return moodUpdatedAt!.year == now.year &&
        moodUpdatedAt!.month == now.month &&
        moodUpdatedAt!.day == now.day;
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
      };

  UserModel copyWith({
    String? id,
    String? nome,
    String? coupleId,
    String? fcmToken,
    String? whatsappPhone,
    String? whatsappApiKey,
    String? moodEmoji,
    String? moodLabel,
    String? moodNote,
    int? moodEnergy,
    DateTime? moodUpdatedAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      nome: nome ?? this.nome,
      coupleId: coupleId ?? this.coupleId,
      fcmToken: fcmToken ?? this.fcmToken,
      whatsappPhone: whatsappPhone ?? this.whatsappPhone,
      whatsappApiKey: whatsappApiKey ?? this.whatsappApiKey,
      moodEmoji: moodEmoji ?? this.moodEmoji,
      moodLabel: moodLabel ?? this.moodLabel,
      moodNote: moodNote ?? this.moodNote,
      moodEnergy: moodEnergy ?? this.moodEnergy,
      moodUpdatedAt: moodUpdatedAt ?? this.moodUpdatedAt,
    );
  }
}
