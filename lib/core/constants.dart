class Collections {
  static const users = 'users';
  static const couples = 'couples';
  static const capsules = 'capsules';
  static const matches = 'matches';
}

enum CapsuleStatus { bloqueado, disponivel, lido }

enum CapsuleType { texto, imagem }

enum MatchStatus { votando, concluido }

T enumFromName<T extends Enum>(List<T> values, String? name, T fallback) {
  return values.firstWhere((e) => e.name == name, orElse: () => fallback);
}
