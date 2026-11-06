import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../models/capsule_model.dart';
import '../models/couple_model.dart';
import '../models/match_model.dart';
import '../models/user_model.dart';

class FirestoreService {
  FirestoreService([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _users => _db.collection(Collections.users);
  CollectionReference<Map<String, dynamic>> get _couples => _db.collection(Collections.couples);
  CollectionReference<Map<String, dynamic>> get _capsules => _db.collection(Collections.capsules);
  CollectionReference<Map<String, dynamic>> get _matches => _db.collection(Collections.matches);

  // ---------------- USERS ----------------
  Future<void> saveUser(UserModel user) =>
      _users.doc(user.id).set(user.toMap(), SetOptions(merge: true));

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
      // Já é o criador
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

  /// Todos os envelopes do casal (para filtrar entre recebidos e enviados)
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
}
