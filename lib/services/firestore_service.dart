import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../models/capsule_model.dart';
import '../models/couple_event_model.dart';
import '../models/couple_model.dart';
import '../models/couple_quiz_model.dart';
import '../models/custom_question_model.dart';
import '../models/daily_question_model.dart';
import '../models/match_model.dart';
import '../models/pet_ai_message_model.dart';
import '../models/pet_model.dart';
import '../models/reminder_model.dart';
import '../models/user_model.dart';
import 'pet_ai_service.dart';

class FirestoreService {
  FirestoreService([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  /// Guarda anti-farm da recompensa do chat com o Pet IA (só nesta
  /// sessão do app): +5 XP / +2 moedas no máximo 1x por minuto.
  DateTime? _lastAiRewardAt;

  final PetAiService _petAi = const PetAiService();

  CollectionReference<Map<String, dynamic>> get _users => _db.collection(Collections.users);
  CollectionReference<Map<String, dynamic>> get _couples => _db.collection(Collections.couples);
  CollectionReference<Map<String, dynamic>> get _capsules => _db.collection(Collections.capsules);
  CollectionReference<Map<String, dynamic>> get _matches => _db.collection(Collections.matches);
  CollectionReference<Map<String, dynamic>> get _pets => _db.collection(Collections.pets);
  CollectionReference<Map<String, dynamic>> get _reminders => _db.collection(Collections.reminders);
  CollectionReference<Map<String, dynamic>> get _dailyQuestions =>
      _db.collection(Collections.dailyQuestions);
  CollectionReference<Map<String, dynamic>> get _quizzes => _db.collection(Collections.coupleQuizzes);
  CollectionReference<Map<String, dynamic>> get _events => _db.collection(Collections.coupleEvents);
  CollectionReference<Map<String, dynamic>> get _bucket => _db.collection(Collections.bucketItems);
  CollectionReference<Map<String, dynamic>> get _customQuestions =>
      _db.collection(Collections.customQuestions);

  // ---------------- USERS & STATUS DO DIA ----------------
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

  Future<void> updateUserMood({
    required String uid,
    required String emoji,
    required String label,
    String? note,
    required int energy,
  }) =>
      _users.doc(uid).set({
        'mood_emoji': emoji,
        'mood_label': label,
        'mood_note': (note == null || note.trim().isEmpty) ? null : note.trim(),
        'mood_energy': energy.clamp(1, 5),
        'mood_updated_at': Timestamp.fromDate(DateTime.now()),
      }, SetOptions(merge: true));

  Future<void> updateUserActivity({
    required String uid,
    required String? type, // 'ouvindo' | 'assistindo' | null (limpar)
    String? title,
    String? subtitle,
    String? link,
  }) =>
      _users.doc(uid).set({
        'activity_type': type,
        'activity_title': (title == null || title.trim().isEmpty) ? null : title.trim(),
        'activity_subtitle': (subtitle == null || subtitle.trim().isEmpty) ? null : subtitle.trim(),
        'activity_link': (link == null || link.trim().isEmpty) ? null : link.trim(),
        'activity_updated_at': type != null ? Timestamp.fromDate(DateTime.now()) : null,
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

    if (couple.partner1Id == uid) return;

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

  // ---------------- TAMAGOTCHI (PET DO CASAL + LOJINHA FINCH) ----------------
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
    PetRoomTheme? roomTheme,
  }) =>
      _pets.doc(coupleId).set({
        'name': name.trim().isEmpty ? 'Mochi' : name.trim(),
        'species': species.name,
        'accessory': accessory.name,
        if (roomTheme != null) 'room_theme': roomTheme.name,
      }, SetOptions(merge: true));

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
    int coinsDelta = 5,
    bool? setSleeping,
  }) async {
    final ref = _pets.doc(coupleId);
    return _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final current = snap.exists
          ? PetModel.fromMap(snap.id, snap.data()!)
          : PetModel.initial(coupleId);

      if (coinsDelta < 0 && current.coins < coinsDelta.abs()) {
        throw Exception('Moedinhas insuficientes!');
      }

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
        coins: max(0, current.coins + coinsDelta),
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

  Future<void> buyOrEquipAccessory({
    required String coupleId,
    required PetAccessory accessory,
  }) async {
    final ref = _pets.doc(coupleId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final pet = PetModel.fromMap(snap.id, snap.data()!);
      if (pet.ownsAccessory(accessory)) {
        tx.update(ref, {'accessory': accessory.name});
        return;
      }
      final cost = PetModel.coinCostForAccessory(accessory);
      if (pet.coins < cost) {
        throw Exception('Você precisa de $cost moedinhas 🪙 para comprar ${PetModel.accessoryLabel(accessory)}.');
      }
      final owned = {...pet.ownedAccessories, accessory.name}.toList();
      tx.update(ref, {
        'coins': pet.coins - cost,
        'owned_accessories': owned,
        'accessory': accessory.name,
      });
    });
  }

  Future<void> buyOrEquipRoom({
    required String coupleId,
    required PetRoomTheme room,
  }) async {
    final ref = _pets.doc(coupleId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final pet = PetModel.fromMap(snap.id, snap.data()!);
      if (pet.ownsRoom(room)) {
        tx.update(ref, {'room_theme': room.name});
        return;
      }
      final cost = PetModel.coinCostForRoom(room);
      if (pet.coins < cost) {
        throw Exception('Você precisa de $cost moedinhas 🪙 para liberar ${PetModel.roomLabel(room)}.');
      }
      final owned = {...pet.ownedRooms, room.name}.toList();
      tx.update(ref, {
        'coins': pet.coins - cost,
        'owned_rooms': owned,
        'room_theme': room.name,
      });
    });
  }

  Future<void> grantPetReward({
    required String coupleId,
    required int xp,
    required int coins,
    required String byName,
    required String reason,
    required String emoji,
  }) async {
    final ref = _pets.doc(coupleId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final current = PetModel.fromMap(snap.id, snap.data()!);
      final now = DateTime.now();
      final entry = PetLogEntry(byName: byName, action: reason, emoji: emoji, timestamp: now);
      final updated = current.copyWith(
        xp: current.xp + xp,
        coins: current.coins + coins,
        happiness: (current.currentHappiness + 12).clamp(0.0, 100.0),
        lastUpdated: now,
        history: [entry, ...current.history].take(12).toList(),
      );
      tx.set(ref, updated.toMap());
    });
  }

  // ---------------- PET IA — CHAT COM O BICHINHO ----------------
  /// Histórico do chat com o Pet IA (compartilhado pelo casal).
  Stream<List<PetAiMessageModel>> streamPetAiMessages(String coupleId) {
    if (coupleId.isEmpty) return Stream.value([]);
    return _pets
        .doc(coupleId)
        .collection('ai_messages')
        .orderBy('timestamp')
        .limit(100)
        .snapshots()
        .map((q) => q.docs
            .map((d) => PetAiMessageModel.fromMap(d.id, d.data()))
            .toList());
  }

  /// Salva a mensagem do usuário, gera a resposta do Pet IA (offline,
  /// via [PetAiService]) e a salva em seguida. Concede +5 XP / +2
  /// moedas no máximo 1x por minuto (guarda em memória, nesta sessão).
  Future<PetAiReply> sendPetAiMessage({
    required String coupleId,
    required String uid,
    required String userName,
    required String text,
  }) async {
    final cleanText = text.trim();
    if (cleanText.isEmpty) {
      throw Exception('Escreva uma mensagem para o bichinho primeiro!');
    }

    final petSnap = await _pets.doc(coupleId).get();
    final pet = petSnap.exists
        ? PetModel.fromMap(petSnap.id, petSnap.data()!)
        : PetModel.initial(coupleId);

    final reply = _petAi.reply(pet: pet, userName: userName, userText: cleanText);
    final now = DateTime.now();
    final messages = _pets.doc(coupleId).collection('ai_messages');

    await messages.add(PetAiMessageModel(
      id: '',
      role: 'user',
      text: cleanText,
      byName: userName,
      timestamp: now,
    ).toMap());
    await messages.add(PetAiMessageModel(
      id: '',
      role: 'pet',
      text: reply.text,
      byName: pet.name,
      suggestedAction: reply.suggestedAction,
      timestamp: now.add(const Duration(milliseconds: 1)),
    ).toMap());

    final lastReward = _lastAiRewardAt;
    if (lastReward == null || now.difference(lastReward).inMinutes >= 1) {
      _lastAiRewardAt = now;
      try {
        await grantPetReward(
          coupleId: coupleId,
          xp: 5,
          coins: 2,
          byName: pet.name,
          reason: 'conversou com ${pet.name} 🤖',
          emoji: '🤖',
        );
      } catch (_) {
        // A conversa já foi salva; a recompensa é bônus e não pode
        // quebrar o chat se a transação falhar.
      }
    }

    return reply;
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

  // ---------------- PERGUNTA DO DIA (SUMONE) ----------------
  Stream<List<DailyQuestionModel>> streamDailyQuestions(String coupleId) {
    if (coupleId.isEmpty) return Stream.value([]);
    return _dailyQuestions
        .where('couple_id', isEqualTo: coupleId)
        .snapshots()
        .map((q) {
      final list = q.docs.map((d) => DailyQuestionModel.fromMap(d.id, d.data())).toList();
      list.sort((a, b) => b.dateKey.compareTo(a.dateKey));
      return list;
    });
  }

  /// Salva resposta da Pergunta do Dia. Retorna true se ambos completaram e ganharam bônus!
  Future<bool> answerDailyQuestion({
    required String coupleId,
    required DateTime date,
    required String uid,
    required String userName,
    required String answer,
  }) async {
    final dateKey = DailyQuestionsBank.dateKeyFor(date);
    final docId = '${coupleId}_$dateKey';
    final ref = _dailyQuestions.doc(docId);

    final rewardedNow = await _db.runTransaction<bool>((tx) async {
      final snap = await tx.get(ref);
      final existing = snap.exists
          ? DailyQuestionModel.fromMap(snap.id, snap.data()!)
          : DailyQuestionModel(
              id: docId,
              coupleId: coupleId,
              dateKey: dateKey,
              questionText: DailyQuestionsBank.questionForDate(date),
              updatedAt: DateTime.now(),
            );

      final answers = Map<String, String>.from(existing.answers)..[uid] = answer.trim();
      final names = Map<String, String>.from(existing.answerNames)..[uid] = userName;
      final shouldReward = answers.length >= 2 && !existing.rewarded;

      tx.set(
        ref,
        DailyQuestionModel(
          id: docId,
          coupleId: coupleId,
          dateKey: dateKey,
          questionText: existing.questionText,
          answers: answers,
          answerNames: names,
          rewarded: existing.rewarded || shouldReward,
          updatedAt: DateTime.now(),
        ).toMap(),
      );
      return shouldReward;
    });

    if (rewardedNow) {
      await grantPetReward(
        coupleId: coupleId,
        xp: 35,
        coins: 20,
        byName: 'CASAL L&I',
        reason: 'completou a Pergunta do Dia (+35 XP, +20 🪙)',
        emoji: '❓',
      );
    }
    return rewardedNow;
  }

  // ---------------- QUIZ DO CASAL (PAIRED) ----------------
  Stream<List<CoupleQuizModel>> streamQuizzes(String coupleId) {
    if (coupleId.isEmpty) return Stream.value([]);
    return _quizzes
        .where('couple_id', isEqualTo: coupleId)
        .snapshots()
        .map((q) {
      final list = q.docs.map((d) => CoupleQuizModel.fromMap(d.id, d.data())).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<String> createQuiz(CoupleQuizModel quiz) async {
    final ref = await _quizzes.add(quiz.toMap());
    return ref.id;
  }

  Future<void> submitQuizResponses({
    required String quizId,
    required String coupleId,
    required String uid,
    required String userName,
    required List<String> answers,
  }) async {
    await _quizzes.doc(quizId).update({'responses.$uid': answers});
    await grantPetReward(
      coupleId: coupleId,
      xp: 20,
      coins: 12,
      byName: userName,
      reason: 'respondeu um Quiz do Casal (+20 XP, +12 🪙)',
      emoji: '💘',
    );
  }

  Future<void> deleteQuiz(String id) => _quizzes.doc(id).delete();

  // ---------------- DATAS & PLANOS (BETWEEN) ----------------
  Stream<List<CoupleEventModel>> streamEvents(String coupleId) {
    if (coupleId.isEmpty) return Stream.value([]);
    return _events
        .where('couple_id', isEqualTo: coupleId)
        .snapshots()
        .map((q) {
      final list = q.docs.map((d) => CoupleEventModel.fromMap(d.id, d.data())).toList();
      list.sort((a, b) => a.daysRemaining.compareTo(b.daysRemaining));
      return list;
    });
  }

  Future<String> createEvent(CoupleEventModel event) async {
    final ref = await _events.add(event.toMap());
    return ref.id;
  }

  Future<void> deleteEvent(String id) => _events.doc(id).delete();

  Stream<List<BucketItemModel>> streamBucketItems(String coupleId) {
    if (coupleId.isEmpty) return Stream.value([]);
    return _bucket
        .where('couple_id', isEqualTo: coupleId)
        .snapshots()
        .map((q) {
      final list = q.docs.map((d) => BucketItemModel.fromMap(d.id, d.data())).toList();
      list.sort((a, b) {
        if (a.completed != b.completed) return a.completed ? 1 : -1;
        return b.createdAt.compareTo(a.createdAt);
      });
      return list;
    });
  }

  Future<String> createBucketItem(BucketItemModel item) async {
    final ref = await _bucket.add(item.toMap());
    return ref.id;
  }

  Future<void> toggleBucketItem(String id, bool completed) => _bucket.doc(id).update({
        'completed': completed,
        'completed_at': completed ? Timestamp.fromDate(DateTime.now()) : null,
      });

  Future<void> deleteBucketItem(String id) => _bucket.doc(id).delete();

  // ---------------- POTE DE PERGUNTAS COM TAGS ----------------
  Stream<List<CustomQuestionModel>> streamCustomQuestions(String coupleId) {
    if (coupleId.isEmpty) return Stream.value([]);
    return _customQuestions
        .where('couple_id', isEqualTo: coupleId)
        .snapshots()
        .map((q) {
      final list = q.docs.map((d) => CustomQuestionModel.fromMap(d.id, d.data())).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<String> createCustomQuestion(CustomQuestionModel question) async {
    final ref = await _customQuestions.add(question.toMap());
    return ref.id;
  }

  Future<void> markCustomQuestionDrawn(String id) => _customQuestions.doc(id).update({
        'drawn': true,
        'drawn_at': Timestamp.fromDate(DateTime.now()),
      });

  Future<void> resetCustomQuestionToJar(String id) => _customQuestions.doc(id).update({
        'drawn': false,
        'drawn_at': null,
      });

  Future<void> answerCustomQuestion({
    required String questionId,
    required String coupleId,
    required String uid,
    required String userName,
    required String answer,
  }) async {
    await _customQuestions.doc(questionId).update({
      'answers.$uid': answer.trim(),
      'answer_names.$uid': userName,
      'drawn': true,
      'drawn_at': Timestamp.fromDate(DateTime.now()),
    });
    await grantPetReward(
      coupleId: coupleId,
      xp: 15,
      coins: 10,
      byName: userName,
      reason: 'respondeu uma pergunta sorteada (+15 XP, +10 🪙)',
      emoji: '🏺',
    );
  }

  Future<void> deleteCustomQuestion(String id) => _customQuestions.doc(id).delete();
}
