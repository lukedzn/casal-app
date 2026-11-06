import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';

class MatchOption {
  final String nome;

  /// uid -> true (sim) | false (não) | null (ainda não votou)
  final Map<String, bool?> votos;

  const MatchOption({required this.nome, required this.votos});

  factory MatchOption.fromMap(Map<String, dynamic> map) {
    final raw = (map['votos'] as Map?) ?? {};
    return MatchOption(
      nome: map['nome'] as String? ?? '',
      votos: raw.map((k, v) => MapEntry(k as String, v as bool?)),
    );
  }

  Map<String, dynamic> toMap() => {'nome': nome, 'votos': votos};
}

class MatchModel {
  final String id;
  final String coupleId;
  final String titulo;
  final String criadoPor;
  final List<String> participantes; // os 2 uids
  final List<MatchOption> opcoes;
  final MatchStatus status;
  final String? resultadoVencedor;
  final DateTime timestampCriacao;

  const MatchModel({
    required this.id,
    this.coupleId = '',
    required this.titulo,
    required this.criadoPor,
    required this.participantes,
    required this.opcoes,
    required this.status,
    this.resultadoVencedor,
    required this.timestampCriacao,
  });

  /// Índice da próxima opção sem voto deste usuário (-1 se já votou em tudo).
  int proximaOpcaoPendente(String uid) =>
      opcoes.indexWhere((o) => o.votos[uid] == null);

  int votosFeitos(String uid) => opcoes.where((o) => o.votos[uid] != null).length;

  factory MatchModel.fromMap(String id, Map<String, dynamic> map) {
    return MatchModel(
      id: id,
      coupleId: map['couple_id'] as String? ?? '',
      titulo: map['titulo'] as String? ?? '',
      criadoPor: map['criado_por'] as String? ?? '',
      participantes: List<String>.from(map['participantes'] ?? const []),
      opcoes: ((map['opcoes'] as List?) ?? const [])
          .map((e) => MatchOption.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList(),
      status: enumFromName(MatchStatus.values, map['status'] as String?, MatchStatus.votando),
      resultadoVencedor: map['resultado_vencedor'] as String?,
      timestampCriacao:
          (map['timestamp_criacao'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'couple_id': coupleId,
        'titulo': titulo,
        'criado_por': criadoPor,
        'participantes': participantes,
        'opcoes': opcoes.map((o) => o.toMap()).toList(),
        'status': status.name,
        'resultado_vencedor': resultadoVencedor,
        'timestamp_criacao': Timestamp.fromDate(timestampCriacao),
      };
}
