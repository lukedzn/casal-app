class Collections {
  static const users = 'users';
  static const couples = 'couples';
  static const capsules = 'capsules';
  static const matches = 'matches';
  static const pets = 'pets';
  static const reminders = 'reminders';
  static const dailyQuestions = 'daily_questions';
  static const coupleQuizzes = 'couple_quizzes';
  static const coupleEvents = 'couple_events';
  static const bucketItems = 'bucket_items';
  static const customQuestions = 'custom_questions';
}

enum CapsuleStatus { bloqueado, disponivel, lido }

enum CapsuleType { texto, imagem }

enum MatchStatus { votando, concluido }

enum PetSpecies { gatinho, cachorrinho, pandinha, coelhinho }

enum PetAccessory { nenhum, lacinho, cachecol, fone, oculos, festa, coroa, aureola }

enum PetRoomTheme { quarto, jardim, cafeteria, praia, noite }

T enumFromName<T extends Enum>(List<T> values, String? name, T fallback) {
  return values.firstWhere((e) => e.name == name, orElse: () => fallback);
}
