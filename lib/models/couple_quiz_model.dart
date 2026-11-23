import 'package:cloud_firestore/cloud_firestore.dart';

class QuizQuestionItem {
  final String prompt;
  /// Se vazio, o quiz é "Quem é mais provável?" (usa os 2 parceiros como opções).
  /// Se tiver 2 opções -> "Você Preferiria...".
  /// Se tiver 3-4 opções -> "Múltipla Escolha / Sintonia".
  final List<String> options;

  const QuizQuestionItem({
    required this.prompt,
    this.options = const [],
  });

  factory QuizQuestionItem.fromMap(Map<String, dynamic> map) {
    return QuizQuestionItem(
      prompt: map['prompt'] as String? ?? '',
      options: List<String>.from(map['options'] as List? ?? const []),
    );
  }

  Map<String, dynamic> toMap() => {
        'prompt': prompt,
        'options': options,
      };
}

class QuizPackTemplate {
  const QuizPackTemplate({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.emoji,
    required this.colorHex,
    required this.accentHex,
    required this.mode, // 'most_likely' | 'would_you_rather' | 'multiple_choice'
    required this.items,
  });

  final String id;
  final String title;
  final String subtitle;
  final String category;
  final String emoji;
  final int colorHex;
  final int accentHex;
  final String mode;
  final List<QuizQuestionItem> items;
}

class CoupleQuizBank {
  static const List<QuizPackTemplate> packs = [
    QuizPackTemplate(
      id: 'romance_lovify',
      title: 'Linguagem do Amor',
      subtitle: 'Descubram o quanto estão conectados no romance',
      category: 'Romance',
      emoji: '💕',
      colorHex: 0xFFFFE4E6,
      accentHex: 0xFFE11D48,
      mode: 'multiple_choice',
      items: [
        QuizQuestionItem(
          prompt: 'Qual é o encontro perfeito de sexta à noite para vocês?',
          options: ['Jantar romântico 🍝', 'Filme + cobertor 🎬', 'Passeio surpresa 🚗', 'Cozinhar juntos 👩‍🍳'],
        ),
        QuizQuestionItem(
          prompt: 'O que derrete o coração mais rápido?',
          options: ['Abraço inesperado 🤗', 'Mensagem fofa do nada 💌', 'Presentinho simbólico 🎁', 'Tempo sem celular 📵'],
        ),
        QuizQuestionItem(
          prompt: 'Se pudessem viajar amanhã de manhã, qual destino?',
          options: ['Praia paradisíaca 🏖️', 'Chalé frio com lareira 🏔️', 'Cidade europeia ✈️', 'Resort all-inclusive 🍹'],
        ),
        QuizQuestionItem(
          prompt: 'Qual gesto mostra mais "eu te amo" no dia a dia?',
          options: ['Cuidar quando tá cansado 💛', 'Fazer rir até doer 😂', 'Lembrar de detalhes ✨', 'Apoiar nos sonhos 🌟'],
        ),
      ],
    ),
    QuizPackTemplate(
      id: 'would_you_rather_fun',
      title: 'Você Preferiria...',
      subtitle: 'Escolhas difíceis e divertidas estilo Lovify!',
      category: 'Dilemas',
      emoji: '⚖️',
      colorHex: 0xFFE0F2FE,
      accentHex: 0xFF0284C7,
      mode: 'would_you_rather',
      items: [
        QuizQuestionItem(
          prompt: 'O que vocês preferem para um feriado inteiro?',
          options: ['Viajar de carro sem destino 🚗', 'Ficar 3 dias num chalé isolado 🏡'],
        ),
        QuizQuestionItem(
          prompt: 'Numa noite especial, o que vale mais?',
          options: ['Um jantar chique à luz de velas 🕯️', 'Piquenique sob as estrelas 🌌'],
        ),
        QuizQuestionItem(
          prompt: 'Se pudessem ter um superpoder como casal:',
          options: ['Ler a mente um do outro 🧠', 'Teletransportar juntos pro mundo todo 🌍'],
        ),
        QuizQuestionItem(
          prompt: 'Qual surpresa deixaria o dia inesquecível?',
          options: ['Uma carta escrita à mão 💌', 'Um passeio secreto sem saber pra onde vai 🎁'],
        ),
      ],
    ),
    QuizPackTemplate(
      id: 'spicy_lovify',
      title: 'Clima Quente',
      subtitle: 'Perguntas apimentadas e de intimidade do casal',
      category: 'Picante',
      emoji: '🔥',
      colorHex: 0xFFFFEDD5,
      accentHex: 0xFFEA580C,
      mode: 'would_you_rather',
      items: [
        QuizQuestionItem(
          prompt: 'Qual clima deixa a noite mais irresistível?',
          options: ['Luz baixa + música lenta 🎶', 'Surpresa inesperada no meio do dia ⚡'],
        ),
        QuizQuestionItem(
          prompt: 'O que chama mais atenção no outro primeiro?',
          options: ['O olhar e o sorriso 👀', 'O toque e o cheiro ✨'],
        ),
        QuizQuestionItem(
          prompt: 'Qual cenário de filme romântico vocês escolheriam?',
          options: ['Beijo apaixonado na chuva 🌧️', 'Hotel com vista incrível e vinho 🥂'],
        ),
        QuizQuestionItem(
          prompt: 'Para começar uma noite especial a dois:',
          options: ['Massagem relaxante demorada 💆', 'Jogos e provocações divertidas 😏'],
        ),
      ],
    ),
    QuizPackTemplate(
      id: 'most_likely_chaos',
      title: 'Quem é Mais Provável?',
      subtitle: 'Riam muito votando em quem faz cada mania!',
      category: 'Divertido',
      emoji: '😂',
      colorHex: 0xFFFEF3C7,
      accentHex: 0xFFD97706,
      mode: 'most_likely',
      items: [
        QuizQuestionItem(prompt: 'Quem demora mais para se arrumar antes de sair?'),
        QuizQuestionItem(prompt: 'Quem dorme primeiro no meio do filme?'),
        QuizQuestionItem(prompt: 'Quem diz "tanto faz" mas na verdade já sabe o que quer comer?'),
        QuizQuestionItem(prompt: 'Quem manda mensagem fofa do nada no meio do dia?'),
      ],
    ),
    QuizPackTemplate(
      id: 'most_likely_romance',
      title: 'Coração Mole',
      subtitle: 'Quem é mais romântico, ciumento ou carinhoso?',
      category: 'Carinho',
      emoji: '🥰',
      colorHex: 0xFFFCE7F3,
      accentHex: 0xFFDB2777,
      mode: 'most_likely',
      items: [
        QuizQuestionItem(prompt: 'Quem é mais ciumento(a) — mesmo tentando disfarçar?'),
        QuizQuestionItem(prompt: 'Quem chora primeiro assistindo algo emocionante?'),
        QuizQuestionItem(prompt: 'Quem pede cafuné e abraço mais vezes no dia?'),
        QuizQuestionItem(prompt: 'Quem planeja as melhores surpresas?'),
      ],
    ),
    QuizPackTemplate(
      id: 'future_dreams',
      title: 'Nosso Futuro',
      subtitle: 'Alinhando sonhos, casa e aventuras dos próximos anos',
      category: 'Futuro',
      emoji: '🔮',
      colorHex: 0xFFF3E8FF,
      accentHex: 0xFF7E22CE,
      mode: 'multiple_choice',
      items: [
        QuizQuestionItem(
          prompt: 'Como é a casa dos sonhos de vocês dois?',
          options: ['Casa com quintal e pets 🏡', 'Apartamento moderno com vista 🏙️', 'Casa perto da praia 🌊', 'Sítio tranquilo na natureza 🌿'],
        ),
        QuizQuestionItem(
          prompt: 'Qual tradição anual vocês precisam criar?',
          options: ['Viajar no aniversário de namoro ✈️', 'Álbum de fotos todo ano 📸', 'Carta do ano novo 💌', 'Jantar no mesmo lugar especial 🥂'],
        ),
        QuizQuestionItem(
          prompt: 'Se adotassem um bichinho real juntos hoje:',
          options: ['Gatinho manhoso 🐱', 'Cachorrinho companheiro 🐶', 'Os dois logo! 🐾', 'Primeiro várias plantinhas 🪴'],
        ),
        QuizQuestionItem(
          prompt: 'O que mais querem conquistar juntos nos próximos 2 anos?',
          options: ['Uma viagem inesquecível 🌍', 'Nosso cantinho juntos 🔑', 'Crescer na carreira/estudos 🚀', 'Viver mil momentos simples 💕'],
        ),
      ],
    ),
  ];
}

class CoupleQuizModel {
  final String id;
  final String coupleId;
  final String title;
  final String category;
  final String emoji;
  final String mode; // 'most_likely' | 'would_you_rather' | 'multiple_choice'
  final List<QuizQuestionItem> items;
  final List<String> participants; // [uid1, uid2]
  final Map<String, String> participantNames; // uid -> nome
  /// responses[uid] = lista de respostas (UID escolhido no most_likely, ou texto da opção escolhida!)
  final Map<String, List<String>> responses;
  final DateTime createdAt;

  const CoupleQuizModel({
    required this.id,
    required this.coupleId,
    required this.title,
    this.category = 'Casal',
    required this.emoji,
    this.mode = 'most_likely',
    required this.items,
    required this.participants,
    required this.participantNames,
    this.responses = const {},
    required this.createdAt,
  });

  List<String> get prompts => items.map((e) => e.prompt).toList();

  bool hasCompleted(String uid) => (responses[uid]?.length ?? 0) >= items.length;

  bool get isComplete =>
      participants.length >= 2 && participants.every((p) => hasCompleted(p));

  int get matchesCount {
    if (!isComplete) return 0;
    final p1 = responses[participants[0]] ?? [];
    final p2 = responses[participants[1]] ?? [];
    int count = 0;
    for (int i = 0; i < items.length && i < p1.length && i < p2.length; i++) {
      if (p1[i] == p2[i]) count++;
    }
    return count;
  }

  int get syncPercentage {
    if (items.isEmpty || !isComplete) return 0;
    return ((matchesCount / items.length) * 100).round();
  }

  String get syncTitle {
    final pct = syncPercentage;
    if (pct >= 100) return 'Almas Gêmeas Absolutas! 💍';
    if (pct >= 75) return 'Sintonia de Milhões! 🔥';
    if (pct >= 50) return 'Casal em Harmonia! 💕';
    return 'Opostos que se Atraem! 😂';
  }

  String labelForAnswer(String rawAnswer) {
    if (mode == 'most_likely') {
      return participantNames[rawAnswer] ?? rawAnswer;
    }
    return rawAnswer;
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

    // Retrocompatibilidade com quizzes antigos que salvavam só 'prompts'
    List<QuizQuestionItem> parsedItems;
    if (map['items'] is List && (map['items'] as List).isNotEmpty) {
      parsedItems = (map['items'] as List)
          .whereType<Map>()
          .map((e) => QuizQuestionItem.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    } else {
      final oldPrompts = List<String>.from(map['prompts'] as List? ?? []);
      parsedItems = oldPrompts.map((p) => QuizQuestionItem(prompt: p)).toList();
    }

    return CoupleQuizModel(
      id: id,
      coupleId: map['couple_id'] as String? ?? '',
      title: map['title'] as String? ?? 'Quiz do Casal',
      category: map['category'] as String? ?? 'Casal',
      emoji: map['emoji'] as String? ?? '💘',
      mode: map['mode'] as String? ?? 'most_likely',
      items: parsedItems,
      participants: List<String>.from(map['participants'] as List? ?? []),
      participantNames: rawNames.map((k, v) => MapEntry(k.toString(), v.toString())),
      responses: parsedResp,
      createdAt: (map['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'couple_id': coupleId,
        'title': title,
        'category': category,
        'emoji': emoji,
        'mode': mode,
        'items': items.map((e) => e.toMap()).toList(),
        'prompts': prompts,
        'participants': participants,
        'participant_names': participantNames,
        'responses': responses,
        'created_at': Timestamp.fromDate(createdAt),
      };
}
