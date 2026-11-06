import 'package:cloud_firestore/cloud_firestore.dart';

class CoupleModel {
  final String id;
  final String code; // Código de 6 dígitos em maiúsculas (ex: AMOR24)
  final String partner1Id;
  final String? partner2Id;
  final DateTime? anniversaryDate;
  final DateTime createdAt;

  const CoupleModel({
    required this.id,
    required this.code,
    required this.partner1Id,
    this.partner2Id,
    this.anniversaryDate,
    required this.createdAt,
  });

  bool get isPaired => partner2Id != null && partner2Id!.isNotEmpty;

  int? get daysTogether {
    if (anniversaryDate == null) return null;
    return DateTime.now().difference(anniversaryDate!).inDays;
  }

  factory CoupleModel.fromMap(String id, Map<String, dynamic> map) {
    return CoupleModel(
      id: id,
      code: (map['code'] as String?)?.toUpperCase() ?? id.toUpperCase(),
      partner1Id: map['partner_1_id'] as String? ?? '',
      partner2Id: map['partner_2_id'] as String?,
      anniversaryDate: (map['anniversary_date'] as Timestamp?)?.toDate(),
      createdAt: (map['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'code': code.toUpperCase(),
        'partner_1_id': partner1Id,
        'partner_2_id': partner2Id,
        'anniversary_date': anniversaryDate != null ? Timestamp.fromDate(anniversaryDate!) : null,
        'created_at': Timestamp.fromDate(createdAt),
      };
}
