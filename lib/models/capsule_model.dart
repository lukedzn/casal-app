import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import '../core/constants.dart';

class CapsuleModel {
  final String id;
  final String coupleId;
  final String idRemetente;
  final String idDestinatario;
  final CapsuleType tipo;
  final String conteudo; // mensagem ou URL da imagem
  final DateTime? desbloqueioData; // regra_desbloqueio (data)
  final String? desbloqueioTag; // regra_desbloqueio (tag de texto)
  final CapsuleStatus status;
  final DateTime timestampCriacao;

  const CapsuleModel({
    required this.id,
    this.coupleId = '',
    required this.idRemetente,
    required this.idDestinatario,
    required this.tipo,
    required this.conteudo,
    this.desbloqueioData,
    this.desbloqueioTag,
    required this.status,
    required this.timestampCriacao,
  });

  CapsuleStatus get statusEfetivo {
    if (status != CapsuleStatus.bloqueado) return status;
    if (desbloqueioData != null && DateTime.now().isAfter(desbloqueioData!)) {
      return CapsuleStatus.disponivel;
    }
    return CapsuleStatus.bloqueado;
  }

  String get regraTexto {
    if (desbloqueioData != null) {
      return 'Abre em ${DateFormat('dd/MM/yyyy HH:mm').format(desbloqueioData!)}';
    }
    return desbloqueioTag ?? '';
  }

  factory CapsuleModel.fromMap(String id, Map<String, dynamic> map) {
    final regra = map['regra_desbloqueio'];
    return CapsuleModel(
      id: id,
      coupleId: map['couple_id'] as String? ?? '',
      idRemetente: map['id_remetente'] as String? ?? '',
      idDestinatario: map['id_destinatario'] as String? ?? '',
      tipo: enumFromName(CapsuleType.values, map['tipo'] as String?, CapsuleType.texto),
      conteudo: map['conteudo'] as String? ?? '',
      desbloqueioData: regra is Timestamp ? regra.toDate() : null,
      desbloqueioTag: regra is String ? regra : null,
      status: enumFromName(CapsuleStatus.values, map['status'] as String?, CapsuleStatus.bloqueado),
      timestampCriacao:
          (map['timestamp_criacao'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'couple_id': coupleId,
        'id_remetente': idRemetente,
        'id_destinatario': idDestinatario,
        'tipo': tipo.name,
        'conteudo': conteudo,
        'regra_desbloqueio': desbloqueioData != null
            ? Timestamp.fromDate(desbloqueioData!)
            : desbloqueioTag,
        'status': status.name,
        'timestamp_criacao': Timestamp.fromDate(timestampCriacao),
      };
}
