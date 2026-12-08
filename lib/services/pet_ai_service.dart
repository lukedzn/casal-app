import '../models/pet_model.dart';

/// Ação de cuidado que a resposta do pet pode sugerir (e o chat
/// oferece como botão rápido, executando o cuidado de verdade).
class PetAiReply {
  final String text;
  final String? suggestedAction; // 'feed' | 'play' | 'bath' | 'sleep' | null

  const PetAiReply(this.text, {this.suggestedAction});
}

/// Cérebro do Pet IA — 100% offline, sem API externa nem chave.
///
/// É um cérebro por regras em pt-BR: lê o humor e os status atuais do
/// pet ([PetModel.moodKey] e os `current*`), o nome do pet, a espécie,
/// quem está falando e a hora do dia, e responde com falas que sempre
/// apontam para um cuidado real (comer, brincar, banho, dormir).
/// Não é um LLM: não inventa fatos, não acessa a internet e não
/// lembra de conversas além do histórico salvo no Firestore.
class PetAiService {
  const PetAiService();

  static const List<String> _jokes = [
    'Por que o gatinho levou o celular pro veterinário? Porque ele estava com a "pata" descarregada! 😹',
    'O que o pet disse pro Wi-Fi? "Sem você eu fico sem conexão... igual sem carinho!" 📶💕',
    'Qual é o prato favorito do pet? Miojo... de carinho! 🍜🐾',
    'Por que o pet adora o casal? Porque aqui o amor nunca fica no "modo avião"! ✈️❤️',
  ];

  static const List<String> _dateIdeas = [
    'Piquenique no parque com direito a moranguinhos pra mim também! 🧺🍓',
    'Noite de filme com pipoca — eu fico no meio, no lugar mais quentinho! 🍿🎬',
    'Cozinhar juntos uma receita nova (e me dar um pedacinho, por favor)! 🍳💕',
    'Passeio de mãos dadas no pôr do sol e uma foto comigo de lacinho! 🌅📸',
    'Noite de jogos: quem perder faz cafuné em mim! 🎮🐾',
  ];

  static const List<String> _advices = [
    'Quando um dos dois estiver estressado, o outro dá um abraço de 20 segundos. Funciona sempre — comigo também! 🤗',
    'Combinem uma "regra de ouro": nunca dormir brigado. E se brigarem, me chamem que eu faço fofura até vocês rirem! 💕',
    'Um elogio por dia mantém o amor em dia. Começa hoje: elogia seu amor agora! ✨',
    'Planejem um encontro por semana, mesmo que seja só um café juntos. O importante é o momento, não o lugar! ☕',
  ];

  PetAiReply reply({
    required PetModel pet,
    required String userName,
    required String userText,
  }) {
    final text = userText.toLowerCase().trim();
    final name = pet.name;
    final hour = DateTime.now().hour;
    final greeting = hour < 6
        ? 'Boa madrugada'
        : hour < 12
            ? 'Bom dia'
            : hour < 18
                ? 'Boa tarde'
                : 'Boa noite';

    if (pet.isSleeping) {
      return PetAiReply(
        'Zzz... $userName, eu tô dormindo agora 😴 Me acorda quando for brincar, tá? 💤',
      );
    }

    // --- Fome ---
    if (_hasAny(text, ['fome', 'comer', 'comida', 'lanche', 'morango', 'ração', 'petisco', 'tô com fome', 'estou com fome'])) {
      if (pet.currentHunger < 40) {
        return PetAiReply(
          'Sim!! Minha barriguinha tá roncando, $userName! 🍓 Aperta o botão "Alimentar" aqui embaixo que eu como um moranguinho agora!',
          suggestedAction: 'feed',
        );
      }
      return const PetAiReply(
        'Agora não, acabei de comer e tô de barriguinha cheia! 😋 Mas um petisquinho depois eu aceito... 🍓',
      );
    }

    // --- Brincar ---
    if (_hasAny(text, ['brincar', 'brinca', 'jogar', 'jogo', 'diversão', 'divertir', 'bolinha', 'tédio', 'tediado', 'entediado'])) {
      if (pet.currentEnergy < 25) {
        return PetAiReply(
          'Ai, $userName, eu quero brincar MUITO, mas tô sem energia... 😴 Me põe pra dormir um pouquinho e depois a gente brinca!',
          suggestedAction: 'sleep',
        );
      }
      return PetAiReply(
        'OBAAA! Vamos brincar! 🎮🐾 Aperta "Brincar" aqui embaixo ou abre o joguinho no meu quarto!',
        suggestedAction: 'play',
      );
    }

    // --- Banho / higiene ---
    if (_hasAny(text, ['banho', 'sujo', 'sujinho', 'cheiro', 'limpo', 'limpar', 'espuma', 'fedendo'])) {
      if (pet.currentHygiene < 40) {
        return PetAiReply(
          'Sim, tô precisando! 🛁 Um banho quentinho com espuma ia me deixar brilhando! Aperta "Banho" aqui embaixo!',
          suggestedAction: 'bath',
        );
      }
      return const PetAiReply('Tô cheirosinho e limpinho agora! ✨ Mas banho com carinho nunca é demais... 🫧');
    }

    // --- Dormir ---
    if (_hasAny(text, ['dormir', 'sono', 'cansado', 'cansada', 'descansar', 'dorme', 'soninho', 'boa noite'])) {
      return PetAiReply(
        'Boa noite, $userName! 😴 Me coloca pra dormir que eu acordo cheio de energia pra brincar com vocês! 💕',
        suggestedAction: 'sleep',
      );
    }

    // --- Triste / carente ---
    if (_hasAny(text, ['triste', 'chorar', 'sozinho', 'sozinha', 'saudade', 'carente', 'mal', 'cansado da vida'])) {
      return PetAiReply(
        'Ohhh, vem cá, $userName... 🥺💕 Eu tô aqui! Um cafuné meu cura qualquer tristeza. E lembra: seu amor também tá aí do seu lado. Quer que eu sugira uma ideia de encontro pra animar?',
      );
    }

    // --- Feliz / amor ---
    if (_hasAny(text, ['amo', 'adoro você', 'te amo', 'feliz', 'alegre', 'lindo', 'fofo', 'melhor pet'])) {
      return PetAiReply(
        'Eu também te amo, $userName!! 💖🥰 Vocês são os melhores papais do mundo! $greeting com muito amor!',
      );
    }

    // --- Encontro / ideia ---
    if (_hasAny(text, ['encontro', 'ideia', 'ideias', 'sair', 'programa', 'fazer hoje', 'o que fazer'])) {
      final idea = _dateIdeas[_pick(text, _dateIdeas.length)];
      return PetAiReply('Que tal isso? $idea');
    }

    // --- Piada ---
    if (_hasAny(text, ['piada', 'engraçado', 'rir', 'humor', 'me faz rir'])) {
      return PetAiReply(_jokes[_pick(text, _jokes.length)]);
    }

    // --- Conselho ---
    if (_hasAny(text, ['conselho', 'dica', 'ajuda', 'briga', 'brigamos', 'discuss', 'relacionamento'])) {
      return PetAiReply(_advices[_pick(text, _advices.length)]);
    }

    // --- Nível / evolução ---
    if (_hasAny(text, ['nível', 'nivel', 'evolu', 'xp', 'crescer', 'estágio', 'fase'])) {
      return PetAiReply(
        'Eu sou ${pet.stageName} e tô no nível ${pet.level}! 🌟 Faltam ${pet.xpToNextLevel} XP pro próximo nível. Cuidar de mim, conversar e jogar me faz crescer! 🐾',
      );
    }

    // --- Saudação ---
    if (_hasAny(text, ['oi', 'olá', 'ola', 'hey', 'bom dia', 'boa tarde', 'boa noite', 'eai', 'e aí'])) {
      return PetAiReply(
        '$greeting, $userName! 🐾 Eu sou $name, ${PetModel.speciesLabel(pet.species)} de vocês! ${pet.moodMessage}',
      );
    }

    // --- Como está / humor ---
    if (_hasAny(text, ['como você está', 'como voce esta', 'tudo bem', 'como tá', 'como ta', 'humor'])) {
      return PetAiReply('Eu tô ${pet.moodKey}! ${pet.moodMessage}');
    }

    // --- Resposta padrão, guiada pelo status mais urgente ---
    if (pet.currentHunger < 40) {
      return PetAiReply(
        'Miau! Antes de tudo: minha barriguinha tá roncando! 🍓 Quer me alimentar? Aperta "Alimentar" aqui embaixo!',
        suggestedAction: 'feed',
      );
    }
    if (pet.currentHygiene < 35) {
      return PetAiReply(
        'Oi, $userName! 🐾 Tô precisando de um banho... um pouco de espuma e eu fico novinho! 🛁',
        suggestedAction: 'bath',
      );
    }
    if (pet.currentEnergy < 25) {
      return PetAiReply(
        'Oi, $userName! 😴 Tô com um soninho... que tal me colocar pra dormir e a gente conversa depois?',
        suggestedAction: 'sleep',
      );
    }
    if (pet.currentHappiness < 40) {
      return PetAiReply(
        'Oi, $userName! 🥺 Tô com saudade de carinho... um cafuné ou uma brincadeira ia me deixar radiante! 💕',
        suggestedAction: 'play',
      );
    }
    return PetAiReply(
      'Oi, $userName! 🐾 $greeting! Eu tô ${pet.moodKey} e pronto pra tudo! Quer brincar, comer alguma coisa ou ouvir uma ideia de encontro?',
    );
  }

  bool _hasAny(String text, List<String> keywords) {
    for (final k in keywords) {
      if (text.contains(k)) return true;
    }
    return false;
  }

  /// Escolhe uma variação de forma determinística (mesmo texto no mesmo
  /// dia dá a mesma resposta; textos diferentes variam).
  int _pick(String text, int length) {
    var hash = text.length * 31 + DateTime.now().day;
    for (var i = 0; i < text.length; i++) {
      hash = (hash * 31 + text.codeUnitAt(i)) % 1000003;
    }
    return hash % length;
  }
}
