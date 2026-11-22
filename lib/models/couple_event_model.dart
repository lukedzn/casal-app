import 'package:cloud_firestore/cloud_firestore.dart';

class CoupleEventModel {
  final String id;
  final String coupleId;
  final String title;
  final String emoji;
  final DateTime targetDate;
  final bool isAnnual;
  final DateTime createdAt;

  const CoupleEventModel({
    required this.id,
    required this.coupleId,
    required this.title,
    required this.emoji,
    required this.targetDate,
    this.isAnnual = false,
    required this.createdAt,
  });

  /// Próxima ocorrência (se for anual e já passou este ano, projeta para o próximo ano)
  DateTime get nextOccurrence {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (!isAnnual) {
      return DateTime(targetDate.year, targetDate.month, targetDate.day);
    }
    var next = DateTime(today.year, targetDate.month, targetDate.day);
    if (next.isBefore(today)) {
      next = DateTime(today.year + 1, targetDate.month, targetDate.day);
    }
    return next;
  }

  int get daysRemaining {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return nextOccurrence.difference(today).inDays;
  }

  factory CoupleEventModel.fromMap(String id, Map<String, dynamic> map) {
    return CoupleEventModel(
      id: id,
      coupleId: map['couple_id'] as String? ?? '',
      title: map['title'] as String? ?? '',
      emoji: map['emoji'] as String? ?? '🗓️',
      targetDate: (map['target_date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isAnnual: map['is_annual'] as bool? ?? false,
      createdAt: (map['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'couple_id': coupleId,
        'title': title,
        'emoji': emoji,
        'target_date': Timestamp.fromDate(targetDate),
        'is_annual': isAnnual,
        'created_at': Timestamp.fromDate(createdAt),
      };
}

class BucketItemModel {
  final String id;
  final String coupleId;
  final String title;
  final String category;
  final String emoji;
  final bool completed;
  final DateTime? completedAt;
  final DateTime createdAt;

  const BucketItemModel({
    required this.id,
    required this.coupleId,
    required this.title,
    required this.category,
    required this.emoji,
    this.completed = false,
    this.completedAt,
    required this.createdAt,
  });

  factory BucketItemModel.fromMap(String id, Map<String, dynamic> map) {
    return BucketItemModel(
      id: id,
      coupleId: map['couple_id'] as String? ?? '',
      title: map['title'] as String? ?? '',
      category: map['category'] as String? ?? 'Passeio',
      emoji: map['emoji'] as String? ?? '✨',
      completed: map['completed'] as bool? ?? false,
      completedAt: (map['completed_at'] as Timestamp?)?.toDate(),
      createdAt: (map['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'couple_id': coupleId,
        'title': title,
        'category': category,
        'emoji': emoji,
        'completed': completed,
        'completed_at': completedAt != null ? Timestamp.fromDate(completedAt!) : null,
        'created_at': Timestamp.fromDate(createdAt),
      };
}
