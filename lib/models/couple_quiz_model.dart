import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

class QuizPackTemplate {
  const QuizPackTemplate({
    required this.title,
    required this.emoji,
    required this.prompts,
  });

  final String title;
  final String emoji;
  final List<String> prompts;
}

class CoupleQuizBank {
  static const List<QuizPackTemplate> packs = [
    QuizPackTemplate(
      title: 'Quem é mais provável? 😂',
      emoji: '😂',
      prompts: [
        'Quem demora mais para se arrumar antes de sair?',
        'Quem dorme primeiro no meio do filme?',
        'Quem sente fome 10 minutos depois de comer?',
        'Quem manda mais mensagens fofas do nada?',
      ],
    ),
    QuizPackTemplate(
      title: 'Modo Romântico 💕',
      emoji: '💕',
      prompts: [
        'Quem é mais ciumento(a) — mesmo tentando disfarçar?',
        'Quem chora primeiro vendo filme emocionante?',
        'Quem pede abraço e cafuné com mais frequência?',
        'Quem planeja as melhores surpresas?',
      ],
    ),
    QuizPackTemplate(
      title: 'Rolês & Rotina 🍕',
      emoji: '🍕',
      prompts: [
        'Quem sempre diz "tanto faz" na hora de escolher comida?',
        'Quem gasta mais dinheiro com besteirinhas?',
        'Quem canta mais alto no carro ou no banho?',
        'Quem sempre esquece onde colocou o celular?',
      ],
    ),
    QuizPackTemplate(
      title: 'Futuro & Viagens ✈️',
      emoji: '✈️',
      prompts: [
        'Quem vai querer adotar 5 cachorros ou gatos?',
        'Quem faz a mala faltando 10 minutos para viajar?',
        'Quem tira mais fotos nos passeios?',
        'Quem topa qualquer aventura maluca sem pensar duas vezes?',
      ],
    ),
  ];

  static QuizPackTemplate randomPack() => packs[Random().nextInt(packs.length)];
}

class CoupleQuizModel {
  final String id;
  final String coupleId;
  final String title;
  final String emoji;
  final List<String> prompts;
  final List<String> participants; // [uid1, uid2]
  final Map<String, String> participantNames; // uid -> nome
  /// responses[uid] = lista de UIDs escolhidos para cada prompt (ex: [uid1, uid2, uid1, uid1])
  final Map<String, List<String>> responses;
  final DateTime createdAt;

  const CoupleQuizModel({
    required this.id,
    required this.coupleId,
    required this.title,
    required this.emoji,
    required this.prompts,
    required this.participants,
    required this.participantNames,
    this.responses = const {},
    required this.createdAt,
  });

  bool hasCompleted(String uid) => (responses[uid]?.length ?? 0) >= prompts.length;

  bool get isComplete =>
      participants.length >= 2 && participants.every((p) => hasCompleted(p));

  int get matchesCount {
    if (!isComplete) return 0;
    final p1 = responses[participants[0]] ?? [];
    final p2 = responses[participants[1]] ?? [];
    int count = 0;
    for (int i = 0; i < prompts.length && i < p1.length && i < p2.length; i++) {
      if (p1[i] == p2[i]) count++;
    }
    return count;
  }

  int get syncPercentage {
    if (prompts.isEmpty || !isComplete) return 0;
    return ((matchesCount / prompts.length) * 100).round();
  }

  factory CoupleQuizModel.fromMap(String id, Map<String, dynamic> map) {
    final rawResp = map['responses'] as Map? ?? {};
    final parsedResp = <String, List<String>>{};
    rawResp.forEach((k, v) {
      if (v is List) {
        parsedResp[k.toString()] = v.map((e) => e.toString()).toList();
      }
    });
    final rawNames = map['participant_names'] as Map? ?? {};
    return CoupleQuizModel(
      id: id,
      coupleId: map['couple_id'] as String? ?? '',
      title: map['title'] as String? ?? 'Quiz do Casal',
      emoji: map['emoji'] as String? ?? '💘',
      prompts: List<String>.from(map['prompts'] as List? ?? []),
      participants: List<String>.from(map['participants'] as List? ?? []),
      participantNames: rawNames.map((k, v) => MapEntry(k.toString(), v.toString())),
      responses: parsedResp,
      createdAt: (map['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'couple_id': coupleId,
        'title': title,
        'emoji': emoji,
        'prompts': prompts,
        'participants': participants,
        'participant_names': participantNames,
        'responses': responses,
        'created_at': Timestamp.fromDate(createdAt),
      };
}
