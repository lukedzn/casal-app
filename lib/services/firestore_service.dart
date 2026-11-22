import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../models/capsule_model.dart';
import '../models/couple_model.dart';
import '../models/match_model.dart';
import '../models/pet_model.dart';
import '../models/reminder_model.dart';
import '../models/user_model.dart';

class FirestoreService {
  FirestoreService([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _users => _db.collection(Collections.users);
  CollectionReference<Map<String, dynamic>> get _couples => _db.collection(Collections.couples);
  CollectionReference<Map<String, dynamic>> get _capsules => _db.collection(Collections.capsules);
  CollectionReference<Map<String, dynamic>> get _matches => _db.collection(Collections.matches);
  CollectionReference<Map<String, dynamic>> get _pets => _db.collection(Collections.pets);
  CollectionReference<Map<String, dynamic>> get _reminders => _db.collection(Collections.reminders);

  // ---------------- USERS ----------------
  Future<void> saveUser(UserModel user) =>
      _users.doc(user.id).set(user.toMap(), SetOptions(merge: true));

  Future<void> updateUserProfile({
    required String uid,
    required String nome,
    String? whatsappPhone,
  }) =>
      _users.doc(uid).set({
        'nome': nome,
        'whatsapp_phone': (whatsappPhone == null || whatsappPhone.trim().isEmpty) ? null : whatsappPhone.trim(),
      }, SetOptions(merge: true));

  Future<void> updateFcmToken(String uid, String token) =>
      _users.doc(uid).set({'fcm_token': token}, SetOptions(merge: true));

  Stream<UserModel?> streamUser(String uid) => _users
      .doc(uid)
      .snapshots()
      .map((s) => s.exists ? UserModel.fromMap(s.id, s.data()!) : null);

  Stream<UserModel?> streamUserById(String uid) => _users
      .doc(uid)
      .snapshots()
      .map((s) => s.exists ? UserModel.fromMap(s.id, s.data()!) : null);

  // ---------------- COUPLES (SALA DO CASAL) ----------------
  String _generateCoupleCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random();
    return List.generate(6, (_) => chars[random.nextInt(chars.length)]).join();
  }

  /// Cria um novo casal e vincula o usuário criador como partner1.
  Future<String> createCouple({
    required String uid,
    DateTime? anniversaryDate,
  }) async {
    final code = _generateCoupleCode();
    final couple = CoupleModel(
      id: code,
      code: code,
      partner1Id: uid,
      partner2Id: null,
      anniversaryDate: anniversaryDate,
      createdAt: DateTime.now(),
    );

    final batch = _db.batch();
    batch.set(_couples.doc(code), couple.toMap());
    batch.set(_users.doc(uid), {'couple_id': code}, SetOptions(merge: true));
    await batch.commit();

    return code;
  }

  /// Pareia o segundo parceiro através do código de casal informado.
  Future<void> joinCouple({
    required String uid,
    required String code,
  }) async {
    final cleanCode = code.trim().toUpperCase();
    final doc = await _couples.doc(cleanCode).get();

    if (!doc.exists) {
      throw Exception('Código de casal "$cleanCode" não foi encontrado. Verifique com seu amor!');
    }

    final couple = CoupleModel.fromMap(doc.id, doc.data()!);

    if (couple.partner1Id == uid) {
      return;
    }

    if (couple.partner2Id != null && couple.partner2Id != uid) {
      throw Exception('Este casal já possui duas pessoas conectadas!');
    }

    final batch = _db.batch();
    batch.update(_couples.doc(cleanCode), {'partner_2_id': uid});
    batch.set(_users.doc(uid), {'couple_id': cleanCode}, SetOptions(merge: true));
    await batch.commit();
  }

  Future<void> updateCoupleAnniversary(String coupleId, DateTime? date) =>
      _couples.doc(coupleId).update({
        'anniversary_date': date != null ? Timestamp.fromDate(date) : null,
      });

  Stream<CoupleModel?> streamCouple(String? coupleId) {
    if (coupleId == null || coupleId.isEmpty) return Stream.value(null);
    return _couples.doc(coupleId).snapshots().map(
          (s) => s.exists ? CoupleModel.fromMap(s.id, s.data()!) : null,
        );
  }

  // ---------------- CAPSULES ----------------
  Future<String> createCapsule(CapsuleModel capsule) async {
    final ref = await _capsules.add(capsule.toMap());
    return ref.id;
  }

  /// Todos os envelopes do casal (para filtrar entre recebidos, enviados e favoritos)
  Stream<List<CapsuleModel>> streamCoupleCapsules(String coupleId) {
    if (coupleId.isEmpty) return Stream.value([]);
    return _capsules
        .where('couple_id', isEqualTo: coupleId)
        .snapshots()
        .map((q) {
      final list = q.docs.map((d) => CapsuleModel.fromMap(d.id, d.data())).toList();
      list.sort((a, b) => b.timestampCriacao.compareTo(a.timestampCriacao));
      return list;
    });
  }

  /// Envelopes recebidos por [uid] dentro do casal.
  Stream<List<CapsuleModel>> streamReceivedCapsules(String coupleId, String uid) {
    if (coupleId.isEmpty) return Stream.value([]);
    return _capsules
        .where('couple_id', isEqualTo: coupleId)
        .where('id_destinatario', isEqualTo: uid)
        .snapshots()
        .map((q) {
      final list = q.docs.map((d) => CapsuleModel.fromMap(d.id, d.data())).toList();
      list.sort((a, b) => b.timestampCriacao.compareTo(a.timestampCriacao));
      return list;
    });
  }

  Future<void> setCapsuleStatus(String id, CapsuleStatus status) =>
      _capsules.doc(id).update({'status': status.name});

  Future<void> toggleCapsuleFavorite(String id, bool isFavorite) =>
      _capsules.doc(id).update({'is_favorite': isFavorite});

  Future<void> deleteCapsule(String id) => _capsules.doc(id).delete();

  // ---------------- MATCHES ----------------
  Future<String> createMatch(MatchModel match) async {
    final ref = await _matches.add(match.toMap());
    return ref.id;
  }

  Future<void> deleteMatch(String id) => _matches.doc(id).delete();

  Stream<MatchModel?> streamMatch(String id) => _matches.doc(id).snapshots().map(
        (s) => s.exists ? MatchModel.fromMap(s.id, s.data()!) : null,
      );

  Stream<List<MatchModel>> streamMatches(String coupleId) {
    if (coupleId.isEmpty) return Stream.value([]);
    return _matches.where('couple_id', isEqualTo: coupleId).snapshots().map((q) {
      final list = q.docs.map((d) => MatchModel.fromMap(d.id, d.data())).toList();
      list.sort((a, b) => b.timestampCriacao.compareTo(a.timestampCriacao));
      return list;
    });
  }

  /// Registra o voto e avalia o match na MESMA transação:
  /// se todos os participantes votaram "sim" numa opção, a sessão vira
  /// "concluido" na hora e os dois aparelhos recebem pelo stream.
  Future<void> vote({
    required String matchId,
    required int optionIndex,
    required String uid,
    required bool value,
  }) {
    final ref = _matches.doc(matchId);
    return _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final match = MatchModel.fromMap(snap.id, snap.data()!);
      if (match.status == MatchStatus.concluido) return;

      final opcoes = [...match.opcoes];
      final votos = Map<String, bool?>.from(opcoes[optionIndex].votos)..[uid] = value;
      opcoes[optionIndex] = MatchOption(nome: opcoes[optionIndex].nome, votos: votos);

      String? vencedor;
      for (final o in opcoes) {
        if (match.participantes.every((p) => o.votos[p] == true)) {
          vencedor = o.nome;
          break;
        }
      }
      final todosVotaram = opcoes.every(
        (o) => match.participantes.every((p) => o.votos[p] != null),
      );

      tx.update(ref, {
        'opcoes': opcoes.map((o) => o.toMap()).toList(),
        if (vencedor != null || todosVotaram) ...{
          'status': MatchStatus.concluido.name,
          'resultado_vencedor': vencedor,
        },
      });
    });
  }

  // ---------------- TAMAGOTCHI (PET DO CASAL) ----------------
  Stream<PetModel?> streamPet(String coupleId) {
    if (coupleId.isEmpty) return Stream.value(null);
    return _pets.doc(coupleId).snapshots().map(
          (s) => s.exists ? PetModel.fromMap(s.id, s.data()!) : null,
        );
  }

  Future<void> createOrResetPet(PetModel pet) => _pets.doc(pet.coupleId).set(pet.toMap());

  Future<void> customizePet({
    required String coupleId,
    required String name,
    required PetSpecies species,
    required PetAccessory accessory,
  }) =>
      _pets.doc(coupleId).set({
        'name': name.trim().isEmpty ? 'Mochi' : name.trim(),
        'species': species.name,
        'accessory': accessory.name,
      }, SetOptions(merge: true));

  /// Aplica uma interação no bichinho (alimentar, carinho, banho, brincar, dormir/acordar)
  /// de forma atômica preservando o decaimento atual e somando XP e moedas.
  Future<PetModel> interactWithPet({
    required String coupleId,
    required String uid,
    required String userName,
    required String actionText,
    required String emoji,
    double hungerDelta = 0,
    double happinessDelta = 0,
    double energyDelta = 0,
    double hygieneDelta = 0,
    int xpGain = 15,
    int coinsGain = 5,
    bool? setSleeping,
  }) async {
    final ref = _pets.doc(coupleId);
    return _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final current = snap.exists
          ? PetModel.fromMap(snap.id, snap.data()!)
          : PetModel.initial(coupleId);

      final now = DateTime.now();
      final newHunger = (current.currentHunger + hungerDelta).clamp(0.0, 100.0);
      final newHappiness = (current.currentHappiness + happinessDelta).clamp(0.0, 100.0);
      final newEnergy = (current.currentEnergy + energyDelta).clamp(0.0, 100.0);
      final newHygiene = (current.currentHygiene + hygieneDelta).clamp(0.0, 100.0);
      final newSleeping = setSleeping ?? current.isSleeping;

      final entry = PetLogEntry(
        byName: userName,
        action: actionText,
        emoji: emoji,
        timestamp: now,
      );
      final updatedHistory = [entry, ...current.history].take(12).toList();

      final updated = current.copyWith(
        hunger: newHunger,
        happiness: newHappiness,
        energy: newEnergy,
        hygiene: newHygiene,
        xp: current.xp + xpGain,
        coins: current.coins + coinsGain,
        isSleeping: newSleeping,
        lastUpdated: now,
        lastActionByUid: uid,
        lastActionByName: userName,
        lastActionText: actionText,
        lastActionAt: now,
        history: updatedHistory,
      );

      tx.set(ref, updated.toMap());
      return updated;
    });
  }

  // ---------------- LEMBREI DE VOCÊ (REMINDERS) ----------------
  Stream<List<ReminderModel>> streamReminders(String coupleId) {
    if (coupleId.isEmpty) return Stream.value([]);
    return _reminders
        .where('couple_id', isEqualTo: coupleId)
        .snapshots()
        .map((q) {
      final list = q.docs.map((d) => ReminderModel.fromMap(d.id, d.data())).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<String> createReminder(ReminderModel reminder) async {
    final ref = await _reminders.add(reminder.toMap());
    return ref.id;
  }

  Future<void> reactToReminder({
    required String reminderId,
    required String uid,
    required String emoji,
  }) =>
      _reminders.doc(reminderId).update({'reactions.$uid': emoji});

  Future<void> deleteReminder(String id) => _reminders.doc(id).delete();
}
