import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';

class PetFoodItem {
  const PetFoodItem({
    required this.id,
    required this.name,
    required this.emoji,
    required this.cost,
    required this.hungerGain,
    required this.happinessGain,
    required this.xpGain,
    required this.reactionText,
  });

  final String id;
  final String name;
  final String emoji;
  final int cost;
  final double hungerGain;
  final double happinessGain;
  final int xpGain;
  final String reactionText;
}

const petFoodMenu = [
  PetFoodItem(
    id: 'morango',
    name: 'Moranguinho',
    emoji: '🍓',
    cost: 0,
    hungerGain: 28,
    happinessGain: 6,
    xpGain: 15,
    reactionText: 'Nham nham! Docinho demais! 😋',
  ),
  PetFoodItem(
    id: 'leite',
    name: 'Leite Quentinho',
    emoji: '🥛',
    cost: 10,
    hungerGain: 35,
    happinessGain: 15,
    xpGain: 20,
    reactionText: 'Miau! Leite quentinho aquece o coração 💛',
  ),
  PetFoodItem(
    id: 'bolo',
    name: 'Bolo de Morango',
    emoji: '🍰',
    cost: 20,
    hungerGain: 45,
    happinessGain: 25,
    xpGain: 30,
    reactionText: 'OBA!! Meu bolo favorito! Amo vocês! 🎂💕',
  ),
  PetFoodItem(
    id: 'sorvete',
    name: 'Sorvete Duplo',
    emoji: '🍨',
    cost: 25,
    hungerGain: 40,
    happinessGain: 35,
    xpGain: 32,
    reactionText: 'Gelaaadinho e perfeito! 🥰✨',
  ),
  PetFoodItem(
    id: 'sushi',
    name: 'Combinado Sushi',
    emoji: '🍣',
    cost: 35,
    hungerGain: 65,
    happinessGain: 30,
    xpGain: 45,
    reactionText: 'Banquete de luxo!! Tô no paraíso! 👑🍣',
  ),
];

class PetLogEntry {
  final String byName;
  final String action;
  final String emoji;
  final DateTime timestamp;

  const PetLogEntry({
    required this.byName,
    required this.action,
    required this.emoji,
    required this.timestamp,
  });

  factory PetLogEntry.fromMap(Map<String, dynamic> map) {
    return PetLogEntry(
      byName: map['by_name'] as String? ?? 'Amor',
      action: map['action'] as String? ?? 'cuidou do bichinho',
      emoji: map['emoji'] as String? ?? '❤️',
      timestamp: (map['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'by_name': byName,
        'action': action,
        'emoji': emoji,
        'timestamp': Timestamp.fromDate(timestamp),
      };
}

class PetModel {
  final String id;
  final String coupleId;
  final String name;
  final PetSpecies species;
  final PetAccessory accessory;
  final PetRoomTheme roomTheme;
  final List<String> ownedAccessories;
  final List<String> ownedRooms;
  final double hunger;
  final double happiness;
  final double energy;
  final double hygiene;
  final int xp;
  final int coins;
  final bool isSleeping;
  final DateTime lastUpdated;
  final String? lastActionByUid;
  final String? lastActionByName;
  final String? lastActionText;
  final DateTime? lastActionAt;
  final List<PetLogEntry> history;

  const PetModel({
    required this.id,
    required this.coupleId,
    required this.name,
    required this.species,
    this.accessory = PetAccessory.nenhum,
    this.roomTheme = PetRoomTheme.quarto,
    this.ownedAccessories = const ['nenhum', 'lacinho'],
    this.ownedRooms = const ['quarto'],
    required this.hunger,
    required this.happiness,
    required this.energy,
    required this.hygiene,
    required this.xp,
    required this.coins,
    required this.isSleeping,
    required this.lastUpdated,
    this.lastActionByUid,
    this.lastActionByName,
    this.lastActionText,
    this.lastActionAt,
    this.history = const [],
  });

  factory PetModel.initial(String coupleId, {String name = 'Mochi', PetSpecies species = PetSpecies.gatinho}) {
    final now = DateTime.now();
    return PetModel(
      id: coupleId,
      coupleId: coupleId,
      name: name,
      species: species,
      accessory: PetAccessory.lacinho,
      roomTheme: PetRoomTheme.quarto,
      ownedAccessories: const ['nenhum', 'lacinho'],
      ownedRooms: const ['quarto'],
      hunger: 88,
      happiness: 92,
      energy: 95,
      hygiene: 92,
      xp: 0,
      coins: 30,
      isSleeping: false,
      lastUpdated: now,
      lastActionText: 'acabou de nascer! 🥚✨',
      lastActionAt: now,
      history: [
        PetLogEntry(
          byName: 'CASAL L&I',
          action: 'adotou $name!',
          emoji: '🥚',
          timestamp: now,
        ),
      ],
    );
  }

  double get _hoursElapsed {
    final mins = DateTime.now().difference(lastUpdated).inMinutes;
    if (mins <= 0) return 0;
    return mins / 60.0;
  }

  double get currentHunger {
    final decay = _hoursElapsed * (isSleeping ? 2.0 : 4.5);
    return (hunger - decay).clamp(0.0, 100.0);
  }

  double get currentHappiness {
    final decay = _hoursElapsed * (isSleeping ? 1.0 : 3.5);
    return (happiness - decay).clamp(0.0, 100.0);
  }

  double get currentEnergy {
    if (isSleeping) {
      return (energy + _hoursElapsed * 18.0).clamp(0.0, 100.0);
    }
    return (energy - _hoursElapsed * 2.5).clamp(0.0, 100.0);
  }

  double get currentHygiene {
    final decay = _hoursElapsed * (isSleeping ? 0.8 : 2.5);
    return (hygiene - decay).clamp(0.0, 100.0);
  }

  double get averageWellbeing => (currentHunger + currentHappiness + currentEnergy + currentHygiene) / 4.0;

  int get level => (xp ~/ 100) + 1;

  double get levelProgress => (xp % 100) / 100.0;

  int get xpToNextLevel => 100 - (xp % 100);

  String get stageName {
    if (level <= 2) return 'Bebê Fofo 🥚';
    if (level <= 5) return 'Filhotinho 🐾';
    if (level <= 9) return 'Companheiro 🌟';
    return 'Guardião do Amor 👑';
  }

  String get moodKey {
    if (isSleeping) return 'dormindo';
    if (currentHunger < 35) return 'faminto';
    if (currentHygiene < 35) return 'sujinho';
    if (currentEnergy < 25) return 'cansado';
    if (currentHappiness < 40) return 'carente';
    if (averageWellbeing >= 80) return 'radiante';
    return 'feliz';
  }

  String get moodMessage {
    switch (moodKey) {
      case 'dormindo':
        return currentEnergy >= 98
            ? 'Já dormi bastante! Pode me acordar ☀️'
            : 'Zzz... sonhando com vocês dois 💕';
      case 'faminto':
        return 'Minha barriguinha tá roncando! Quero comidinha 🍓';
      case 'sujinho':
        return 'Preciso de um banho quentinho com espuma! 🛁';
      case 'cansado':
        return 'Tô com soninho... me coloca pra dormir? 😴';
      case 'carente':
        return 'Tô com saudade! Faz um cafuné na minha cabeça? 🥺';
      case 'radiante':
        return 'Tô radiante! O amor de vocês me faz crescer ✨';
      default:
        return 'Toca na minha barriguinha ou faz cafuné! 💖';
    }
  }

  bool get needsAttention =>
      currentHunger < 40 ||
      currentHappiness < 40 ||
      currentHygiene < 35 ||
      (currentEnergy < 25 && !isSleeping);

  bool ownsAccessory(PetAccessory acc) {
    if (acc == PetAccessory.nenhum || acc == PetAccessory.lacinho) return true;
    return ownedAccessories.contains(acc.name) || level >= requiredLevelForAccessory(acc);
  }

  bool ownsRoom(PetRoomTheme room) {
    if (room == PetRoomTheme.quarto) return true;
    return ownedRooms.contains(room.name);
  }

  static int requiredLevelForAccessory(PetAccessory acc) {
    switch (acc) {
      case PetAccessory.nenhum:
      case PetAccessory.lacinho:
        return 1;
      case PetAccessory.cachecol:
        return 2;
      case PetAccessory.festa:
        return 3;
      case PetAccessory.fone:
        return 4;
      case PetAccessory.oculos:
        return 5;
      case PetAccessory.coroa:
        return 6;
      case PetAccessory.aureola:
        return 8;
    }
  }

  static int coinCostForAccessory(PetAccessory acc) {
    switch (acc) {
      case PetAccessory.nenhum:
      case PetAccessory.lacinho:
        return 0;
      case PetAccessory.cachecol:
        return 25;
      case PetAccessory.festa:
        return 30;
      case PetAccessory.fone:
        return 40;
      case PetAccessory.oculos:
        return 45;
      case PetAccessory.coroa:
        return 60;
      case PetAccessory.aureola:
        return 80;
    }
  }

  static String accessoryLabel(PetAccessory acc) {
    switch (acc) {
      case PetAccessory.nenhum:
        return 'Nenhum';
      case PetAccessory.lacinho:
        return 'Lacinho 🎀';
      case PetAccessory.cachecol:
        return 'Cachecol 🧣';
      case PetAccessory.fone:
        return 'Fone Gamer 🎧';
      case PetAccessory.oculos:
        return 'Óculos Cool 😎';
      case PetAccessory.festa:
        return 'Chapéu Festa 🎉';
      case PetAccessory.coroa:
        return 'Coroa Real 👑';
      case PetAccessory.aureola:
        return 'Auréola 😇';
    }
  }

  static int coinCostForRoom(PetRoomTheme room) {
    switch (room) {
      case PetRoomTheme.quarto:
        return 0;
      case PetRoomTheme.jardim:
        return 40;
      case PetRoomTheme.cafeteria:
        return 50;
      case PetRoomTheme.praia:
        return 65;
      case PetRoomTheme.noite:
        return 80;
    }
  }

  static String roomLabel(PetRoomTheme room) {
    switch (room) {
      case PetRoomTheme.quarto:
        return 'Quartinho 🏠';
      case PetRoomTheme.jardim:
        return 'Jardim 🌸';
      case PetRoomTheme.cafeteria:
        return 'Cafeteria ☕';
      case PetRoomTheme.praia:
        return 'Praia 🌅';
      case PetRoomTheme.noite:
        return 'Céu Cósmico 🌌';
    }
  }

  static String speciesLabel(PetSpecies s) {
    switch (s) {
      case PetSpecies.gatinho:
        return 'Gatinho 🐱';
      case PetSpecies.cachorrinho:
        return 'Cachorrinho 🐶';
      case PetSpecies.pandinha:
        return 'Pandinha 🐼';
      case PetSpecies.coelhinho:
        return 'Coelhinho 🐰';
    }
  }

  factory PetModel.fromMap(String id, Map<String, dynamic> map) {
    final rawHistory = (map['history'] as List? ?? []);
    return PetModel(
      id: id,
      coupleId: map['couple_id'] as String? ?? id,
      name: map['name'] as String? ?? 'Mochi',
      species: enumFromName(PetSpecies.values, map['species'] as String?, PetSpecies.gatinho),
      accessory: enumFromName(PetAccessory.values, map['accessory'] as String?, PetAccessory.nenhum),
      roomTheme: enumFromName(PetRoomTheme.values, map['room_theme'] as String?, PetRoomTheme.quarto),
      ownedAccessories: List<String>.from(map['owned_accessories'] as List? ?? const ['nenhum', 'lacinho']),
      ownedRooms: List<String>.from(map['owned_rooms'] as List? ?? const ['quarto']),
      hunger: (map['hunger'] as num?)?.toDouble() ?? 85.0,
      happiness: (map['happiness'] as num?)?.toDouble() ?? 90.0,
      energy: (map['energy'] as num?)?.toDouble() ?? 95.0,
      hygiene: (map['hygiene'] as num?)?.toDouble() ?? 90.0,
      xp: (map['xp'] as num?)?.toInt() ?? 0,
      coins: (map['coins'] as num?)?.toInt() ?? 30,
      isSleeping: map['is_sleeping'] as bool? ?? false,
      lastUpdated: (map['last_updated'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lastActionByUid: map['last_action_by_uid'] as String?,
      lastActionByName: map['last_action_by_name'] as String?,
      lastActionText: map['last_action_text'] as String?,
      lastActionAt: (map['last_action_at'] as Timestamp?)?.toDate(),
      history: rawHistory
          .whereType<Map>()
          .map((e) => PetLogEntry.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }

  Map<String, dynamic> toMap() => {
        'couple_id': coupleId,
        'name': name,
        'species': species.name,
        'accessory': accessory.name,
        'room_theme': roomTheme.name,
        'owned_accessories': ownedAccessories,
        'owned_rooms': ownedRooms,
        'hunger': hunger,
        'happiness': happiness,
        'energy': energy,
        'hygiene': hygiene,
        'xp': xp,
        'coins': coins,
        'is_sleeping': isSleeping,
        'last_updated': Timestamp.fromDate(lastUpdated),
        'last_action_by_uid': lastActionByUid,
        'last_action_by_name': lastActionByName,
        'last_action_text': lastActionText,
        'last_action_at': lastActionAt != null ? Timestamp.fromDate(lastActionAt!) : null,
        'history': history.take(12).map((e) => e.toMap()).toList(),
      };

  PetModel copyWith({
    String? name,
    PetSpecies? species,
    PetAccessory? accessory,
    PetRoomTheme? roomTheme,
    List<String>? ownedAccessories,
    List<String>? ownedRooms,
    double? hunger,
    double? happiness,
    double? energy,
    double? hygiene,
    int? xp,
    int? coins,
    bool? isSleeping,
    DateTime? lastUpdated,
    String? lastActionByUid,
    String? lastActionByName,
    String? lastActionText,
    DateTime? lastActionAt,
    List<PetLogEntry>? history,
  }) {
    return PetModel(
      id: id,
      coupleId: coupleId,
      name: name ?? this.name,
      species: species ?? this.species,
      accessory: accessory ?? this.accessory,
      roomTheme: roomTheme ?? this.roomTheme,
      ownedAccessories: ownedAccessories ?? this.ownedAccessories,
      ownedRooms: ownedRooms ?? this.ownedRooms,
      hunger: hunger ?? this.hunger,
      happiness: happiness ?? this.happiness,
      energy: energy ?? this.energy,
      hygiene: hygiene ?? this.hygiene,
      xp: xp ?? this.xp,
      coins: coins ?? this.coins,
      isSleeping: isSleeping ?? this.isSleeping,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      lastActionByUid: lastActionByUid ?? this.lastActionByUid,
      lastActionByName: lastActionByName ?? this.lastActionByName,
      lastActionText: lastActionText ?? this.lastActionText,
      lastActionAt: lastActionAt ?? this.lastActionAt,
      history: history ?? this.history,
    );
  }
}
