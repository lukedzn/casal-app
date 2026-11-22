import 'package:cloud_firestore/cloud_firestore.dart';

class ReminderModel {
  final String id;
  final String coupleId;
  final String senderId;
  final String senderName;
  final String category;
  final String emoji;
  final String message;
  final String? photoBase64;
  final Map<String, String> reactions; // uid -> emoji
  final DateTime createdAt;

  const ReminderModel({
    required this.id,
    required this.coupleId,
    required this.senderId,
    required this.senderName,
    required this.category,
    required this.emoji,
    required this.message,
    this.photoBase64,
    this.reactions = const {},
    required this.createdAt,
  });

  factory ReminderModel.fromMap(String id, Map<String, dynamic> map) {
    final rawReactions = map['reactions'] as Map? ?? {};
    return ReminderModel(
      id: id,
      coupleId: map['couple_id'] as String? ?? '',
      senderId: map['sender_id'] as String? ?? '',
      senderName: map['sender_name'] as String? ?? 'Seu Amor',
      category: map['category'] as String? ?? 'pensamento',
      emoji: map['emoji'] as String? ?? '💭',
      message: map['message'] as String? ?? '',
      photoBase64: map['photo_base64'] as String?,
      reactions: rawReactions.map((k, v) => MapEntry(k.toString(), v.toString())),
      createdAt: (map['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'couple_id': coupleId,
        'sender_id': senderId,
        'sender_name': senderName,
        'category': category,
        'emoji': emoji,
        'message': message,
        'photo_base64': photoBase64,
        'reactions': reactions,
        'created_at': Timestamp.fromDate(createdAt),
      };
}
