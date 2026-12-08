import 'package:cloud_firestore/cloud_firestore.dart';

/// Uma mensagem do chat com o Pet IA.
/// Fica em `pets/{coupleId}/ai_messages` — o histórico é compartilhado
/// pelo casal, como o próprio pet.
class PetAiMessageModel {
  final String id;
  final String role; // 'user' | 'pet'
  final String text;
  final String? byName;
  final String? suggestedAction; // 'feed' | 'play' | 'bath' | 'sleep' | null
  final DateTime timestamp;

  const PetAiMessageModel({
    required this.id,
    required this.role,
    required this.text,
    this.byName,
    this.suggestedAction,
    required this.timestamp,
  });

  bool get isFromPet => role == 'pet';

  factory PetAiMessageModel.fromMap(String id, Map<String, dynamic> map) {
    return PetAiMessageModel(
      id: id,
      role: map['role'] as String? ?? 'pet',
      text: map['text'] as String? ?? '',
      byName: map['by_name'] as String?,
      suggestedAction: map['suggested_action'] as String?,
      timestamp: (map['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'role': role,
        'text': text,
        'by_name': byName,
        'suggested_action': suggestedAction,
        'timestamp': Timestamp.fromDate(timestamp),
      };
}
