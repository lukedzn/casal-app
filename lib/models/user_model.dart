class UserModel {
  final String id;
  final String nome;
  final String? coupleId; // Código ou ID do casal
  final String? fcmToken;
  final String? whatsappPhone; // ex.: +5511999999999
  final String? whatsappApiKey; // chave do CallMeBot

  const UserModel({
    required this.id,
    required this.nome,
    this.coupleId,
    this.fcmToken,
    this.whatsappPhone,
    this.whatsappApiKey,
  });

  factory UserModel.fromMap(String id, Map<String, dynamic> map) {
    return UserModel(
      id: id,
      nome: map['nome'] as String? ?? '',
      coupleId: map['couple_id'] as String?,
      fcmToken: map['fcm_token'] as String?,
      whatsappPhone: map['whatsapp_phone'] as String?,
      whatsappApiKey: map['whatsapp_apikey'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
        'nome': nome,
        'couple_id': coupleId,
        'fcm_token': fcmToken,
        'whatsapp_phone': whatsappPhone,
        'whatsapp_apikey': whatsappApiKey,
      };

  UserModel copyWith({
    String? id,
    String? nome,
    String? coupleId,
    String? fcmToken,
    String? whatsappPhone,
    String? whatsappApiKey,
  }) {
    return UserModel(
      id: id ?? this.id,
      nome: nome ?? this.nome,
      coupleId: coupleId ?? this.coupleId,
      fcmToken: fcmToken ?? this.fcmToken,
      whatsappPhone: whatsappPhone ?? this.whatsappPhone,
      whatsappApiKey: whatsappApiKey ?? this.whatsappApiKey,
    );
  }
}
