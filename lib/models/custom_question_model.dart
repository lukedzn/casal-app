import 'package:cloud_firestore/cloud_firestore.dart';

/// Pergunta personalizada criada pelo casal com Tags temáticas para ser sorteada!
class CustomQuestionModel {
  final String id;
  final String coupleId;
  final String text;
  final List<String> tags; // ex.: ['Romântico', 'Profundo']
  final String createdByUid;
  final String createdByName;
  final Map<String, String> answers; // uid -> resposta
  final Map<String, String> answerNames; // uid -> nome
  final bool drawn; // true se já foi sorteada/ativa para responder
  final DateTime? drawnAt;
  final DateTime createdAt;

  const CustomQuestionModel({
    required this.id,
    required this.coupleId,
    required this.text,
    required this.tags,
    required this.createdByUid,
    required this.createdByName,
    this.answers = const {},
    this.answerNames = const {},
    this.drawn = false,
    this.drawnAt,
    required this.createdAt,
  });

  bool hasAnswered(String uid) =>
      answers.containsKey(uid) && (answers[uid]?.trim().isNotEmpty ?? false);

  bool get bothAnswered => answers.length >= 2;

  factory CustomQuestionModel.fromMap(String id, Map<String, dynamic> map) {
    final rawAns = map['answers'] as Map? ?? {};
    final rawNames = map['answer_names'] as Map? ?? {};
    return CustomQuestionModel(
      id: id,
      coupleId: map['couple_id'] as String? ?? '',
      text: map['text'] as String? ?? '',
      tags: List<String>.from(map['tags'] as List? ?? const ['Aleatório']),
      createdByUid: map['created_by_uid'] as String? ?? '',
      createdByName: map['created_by_name'] as String? ?? 'Amor',
      answers: rawAns.map((k, v) => MapEntry(k.toString(), v.toString())),
      answerNames: rawNames.map((k, v) => MapEntry(k.toString(), v.toString())),
      drawn: map['drawn'] as bool? ?? false,
      drawnAt: (map['drawn_at'] as Timestamp?)?.toDate(),
      createdAt: (map['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'couple_id': coupleId,
        'text': text,
        'tags': tags,
        'created_by_uid': createdByUid,
        'created_by_name': createdByName,
        'answers': answers,
        'answer_names': answerNames,
        'drawn': drawn,
        'drawn_at': drawnAt != null ? Timestamp.fromDate(drawnAt!) : null,
        'created_at': Timestamp.fromDate(createdAt),
      };
}

class DefaultQuestionTags {
  static const List<(String tag, String emoji)> presets = [
    ('Romântico', '💕'),
    ('Engraçado', '😂'),
    ('Picante', '🔥'),
    ('Profundo', '🌙'),
    ('Futuro', '🔮'),
    ('Confissões', '🤫'),
    ('Música & Filmes', '🎬'),
    ('Aleatório', '🎲'),
  ];

  static String emojiFor(String tag) {
    for (final p in presets) {
      if (p.$1.toLowerCase() == tag.toLowerCase()) return p.$2;
    }
    return '🏷️';
  }

  /// Pacote inicial de perguntas prontas caso o casal queira popular o pote em 1 toque
  static const List<(String text, List<String> tags)> starterQuestions = [
    ('Qual foi o momento em que você sentiu mais frio na barriga comigo?', ['Romântico', 'Profundo']),
    ('Se a gente ganhasse na loteria hoje, qual seria a primeira loucura que faríamos?', ['Engraçado', 'Futuro']),
    ('Qual detalhe meu te deixa mais atraído(a) sem eu nem perceber?', ['Picante', 'Romântico']),
    ('Tem alguma confissão fofa ou engraçada do começo do nosso namoro que você nunca contou?', ['Confissões', 'Engraçado']),
    ('Qual cena de filme ou música define perfeitamente a nossa vibe?', ['Música & Filmes', 'Romântico']),
    ('O que você faria comigo se ficássemos trancados num hotel luxuoso por 24h?', ['Picante', 'Aleatório']),
    ('Qual medo seu diminuiu desde que a gente ficou junto?', ['Profundo']),
    ('Se pudéssemos morar em qualquer cidade do mundo por 1 ano, qual seria?', ['Futuro', 'Aleatório']),
  ];
}
