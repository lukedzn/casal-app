import 'package:cloud_firestore/cloud_firestore.dart';

class DailyQuestionsBank {
  static const List<String> questions = [
    'Qual foi o momento em que você mais riu comigo até hoje?',
    'O que eu faço sem perceber que deixa o seu dia melhor?',
    'Se pudéssemos teletransportar para qualquer lugar do mundo agora, para onde iríamos?',
    'Qual música toca e faz você lembrar imediatamente da nossa história?',
    'Qual foi a primeira coisa que chamou sua atenção em mim?',
    'Qual é o seu programa de fim de semana perfeito ao meu lado?',
    'Qual mania minha você acha mais fofa (ou engraçada)?',
    'Qual memória nossa você gostaria de reviver em câmera lenta?',
    'O que você mais admira na forma como eu trato as pessoas?',
    'Se nossa história virasse um filme, qual seria o título?',
    'Qual comida tem "gosto de nós dois" para você?',
    'Qual pequeno gesto meu faz você se sentir mais amado(a)?',
    'Como você imagina nossa casa dos sonhos no futuro?',
    'Qual foi o abraço nosso que você nunca vai esquecer?',
    'Que aventura maluca você quer muito fazer comigo um dia?',
    'O que eu te ensinei (mesmo sem querer) desde que estamos juntos?',
    'Qual elogio meu você guardou no coração?',
    'Se ganhássemos 1 semana livre sem celular, como passaríamos os dias?',
    'Qual hábito novo gostaria que começássemos juntos este mês?',
    'Qual foi a maior surpresa boa que você teve comigo?',
    'Em que momento você pensou: "É com essa pessoa que eu quero estar"?',
    'Qual cheiro lembra você de mim?',
    'O que você acha que fazemos melhor quando estamos juntos?',
    'Se pudesse congelar uma fase nossa num porta-retratos mágico, qual seria?',
    'Qual é a coisa mais carinhosa que eu posso fazer quando você está cansado(a)?',
    'Qual viagem dos sonhos precisa estar no topo da nossa lista?',
    'O que você sente falta quando passamos um dia inteiro longe?',
    'Qual apelido carinhoso você mais gosta que eu use com você?',
    'Qual filme ou série você quer muito maratonar agarradinho comigo?',
    'Que qualidade nossa como casal você tem mais orgulho?',
    'Qual foto nossa é a sua favorita de todos os tempos?',
    'O que nunca pode faltar num encontro perfeito nosso?',
    'Se escrevêssemos uma carta para nós daqui a 5 anos, o que você colocaria lá?',
    'Qual frase minha você lembra e sorri sozinho(a)?',
    'Quando você percebe que o dia vai ser bom só por estar comigo?',
    'Qual sobremesa a gente devia dividir esta semana?',
    'Qual foi o dia mais tranquilo e feliz que passamos juntos?',
    'O que você gostaria de me agradecer hoje?',
    'Se tivéssemos um superpoder juntos como casal, qual seria?',
    'Qual lugar simples da nossa cidade ficou especial por nossa causa?',
    'Como você gosta de ser consolado(a) num dia difícil?',
    'Qual tradição de casal você quer criar e repetir todo ano?',
    'O que te faz sentir mais seguro(a) comigo?',
    'Qual presente (mesmo sem gastar nada) você amaria ganhar de mim?',
    'Qual conversa nossa durou horas e passou voando?',
    'Se hoje fosse um dia livre só para nós dois, qual seria o roteiro da manhã até a noite?',
    'O que você mais gosta no nosso jeito de demonstrar amor?',
    'Qual meta pessoal sua eu posso te ajudar a conquistar?',
    'Qual foi a última vez que eu te fiz sorrir de verdade?',
    'Em 3 palavras, como você descreveria a gente hoje?',
  ];

  static String dateKeyFor(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String questionForDate(DateTime dt) {
    final daysSinceEpoch = DateTime.utc(dt.year, dt.month, dt.day).millisecondsSinceEpoch ~/ 86400000;
    return questions[daysSinceEpoch.abs() % questions.length];
  }
}

class DailyQuestionModel {
  final String id; // coupleId_yyyy-MM-dd
  final String coupleId;
  final String dateKey;
  final String questionText;
  final Map<String, String> answers; // uid -> texto
  final Map<String, String> answerNames; // uid -> nome
  final bool rewarded;
  final DateTime updatedAt;

  const DailyQuestionModel({
    required this.id,
    required this.coupleId,
    required this.dateKey,
    required this.questionText,
    this.answers = const {},
    this.answerNames = const {},
    this.rewarded = false,
    required this.updatedAt,
  });

  bool get bothAnswered => answers.length >= 2;

  bool hasAnswered(String uid) => answers.containsKey(uid) && (answers[uid]?.trim().isNotEmpty ?? false);

  factory DailyQuestionModel.fromMap(String id, Map<String, dynamic> map) {
    final rawAns = map['answers'] as Map? ?? {};
    final rawNames = map['answer_names'] as Map? ?? {};
    return DailyQuestionModel(
      id: id,
      coupleId: map['couple_id'] as String? ?? '',
      dateKey: map['date_key'] as String? ?? '',
      questionText: map['question_text'] as String? ?? '',
      answers: rawAns.map((k, v) => MapEntry(k.toString(), v.toString())),
      answerNames: rawNames.map((k, v) => MapEntry(k.toString(), v.toString())),
      rewarded: map['rewarded'] as bool? ?? false,
      updatedAt: (map['updated_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'couple_id': coupleId,
        'date_key': dateKey,
        'question_text': questionText,
        'answers': answers,
        'answer_names': answerNames,
        'rewarded': rewarded,
        'updated_at': Timestamp.fromDate(updatedAt),
      };
}
