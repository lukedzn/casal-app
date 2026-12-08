import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
import '../services/firestore_service.dart';
import '../services/notification_service.dart';

final firestoreServiceProvider = Provider<FirestoreService>((ref) => FirestoreService());
final notificationServiceProvider = Provider<NotificationService>((ref) => NotificationService());

/// UID do usuário logado (login anônimo feito no main).
final authUidProvider = Provider<String>((ref) => FirebaseAuth.instance.currentUser!.uid);

final currentUserProvider = StreamProvider<UserModel?>((ref) {
  return ref.watch(firestoreServiceProvider).streamUser(ref.watch(authUidProvider));
});

/// Informações da sala/casal atual
final coupleProvider = StreamProvider<CoupleModel?>((ref) {
  final user = ref.watch(currentUserProvider).valueOrNull;
  final coupleId = user?.coupleId;
  if (coupleId == null || coupleId.isEmpty) return Stream.value(null);
  return ref.watch(firestoreServiceProvider).streamCouple(coupleId);
});

/// O parceiro/parceira conectado ao casal
final partnerProvider = StreamProvider<UserModel?>((ref) {
  final uid = ref.watch(authUidProvider);
  final couple = ref.watch(coupleProvider).valueOrNull;
  if (couple == null) return Stream.value(null);

  final partnerId = couple.partner1Id == uid ? couple.partner2Id : couple.partner1Id;
  if (partnerId == null || partnerId.isEmpty) return Stream.value(null);

  return ref.watch(firestoreServiceProvider).streamUserById(partnerId);
});

final capsulesProvider = StreamProvider<List<CapsuleModel>>((ref) {
  final user = ref.watch(currentUserProvider).valueOrNull;
  final uid = ref.watch(authUidProvider);
  final coupleId = user?.coupleId;
  if (coupleId == null || coupleId.isEmpty) return Stream.value([]);
  return ref.watch(firestoreServiceProvider).streamReceivedCapsules(coupleId, uid);
});

final coupleCapsulesProvider = StreamProvider<List<CapsuleModel>>((ref) {
  final user = ref.watch(currentUserProvider).valueOrNull;
  final coupleId = user?.coupleId;
  if (coupleId == null || coupleId.isEmpty) return Stream.value([]);
  return ref.watch(firestoreServiceProvider).streamCoupleCapsules(coupleId);
});

final matchesProvider = StreamProvider<List<MatchModel>>((ref) {
  final user = ref.watch(currentUserProvider).valueOrNull;
  final coupleId = user?.coupleId;
  if (coupleId == null || coupleId.isEmpty) return Stream.value([]);
  return ref.watch(firestoreServiceProvider).streamMatches(coupleId);
});

/// Bichinho Tamagotchi compartilhado do casal
final petProvider = StreamProvider<PetModel?>((ref) {
  final user = ref.watch(currentUserProvider).valueOrNull;
  final coupleId = user?.coupleId;
  if (coupleId == null || coupleId.isEmpty) return Stream.value(null);
  return ref.watch(firestoreServiceProvider).streamPet(coupleId);
});

/// Histórico do chat com o Pet IA (compartilhado pelo casal)
final petAiMessagesProvider = StreamProvider<List<PetAiMessageModel>>((ref) {
  final user = ref.watch(currentUserProvider).valueOrNull;
  final coupleId = user?.coupleId;
  if (coupleId == null || coupleId.isEmpty) return Stream.value([]);
  return ref.watch(firestoreServiceProvider).streamPetAiMessages(coupleId);
});

/// Mural "Lembrei de Você" do casal
final remindersProvider = StreamProvider<List<ReminderModel>>((ref) {  final user = ref.watch(currentUserProvider).valueOrNull;
  final coupleId = user?.coupleId;
  if (coupleId == null || coupleId.isEmpty) return Stream.value([]);
  return ref.watch(firestoreServiceProvider).streamReminders(coupleId);
});

/// Perguntas do Dia (estilo SumOne)
final dailyQuestionsProvider = StreamProvider<List<DailyQuestionModel>>((ref) {
  final user = ref.watch(currentUserProvider).valueOrNull;
  final coupleId = user?.coupleId;
  if (coupleId == null || coupleId.isEmpty) return Stream.value([]);
  return ref.watch(firestoreServiceProvider).streamDailyQuestions(coupleId);
});

/// Quizzes do Casal (estilo Paired)
final quizzesProvider = StreamProvider<List<CoupleQuizModel>>((ref) {
  final user = ref.watch(currentUserProvider).valueOrNull;
  final coupleId = user?.coupleId;
  if (coupleId == null || coupleId.isEmpty) return Stream.value([]);
  return ref.watch(firestoreServiceProvider).streamQuizzes(coupleId);
});

/// Contagens regressivas de datas especiais (estilo Between)
final coupleEventsProvider = StreamProvider<List<CoupleEventModel>>((ref) {
  final user = ref.watch(currentUserProvider).valueOrNull;
  final coupleId = user?.coupleId;
  if (coupleId == null || coupleId.isEmpty) return Stream.value([]);
  return ref.watch(firestoreServiceProvider).streamEvents(coupleId);
});

/// Lista de Planos / Bucket List do casal (estilo Between)
final bucketItemsProvider = StreamProvider<List<BucketItemModel>>((ref) {
  final user = ref.watch(currentUserProvider).valueOrNull;
  final coupleId = user?.coupleId;
  if (coupleId == null || coupleId.isEmpty) return Stream.value([]);
  return ref.watch(firestoreServiceProvider).streamBucketItems(coupleId);
});

/// Pote de Perguntas personalizadas com Tags para sorteio
final customQuestionsProvider = StreamProvider<List<CustomQuestionModel>>((ref) {
  final user = ref.watch(currentUserProvider).valueOrNull;
  final coupleId = user?.coupleId;
  if (coupleId == null || coupleId.isEmpty) return Stream.value([]);
  return ref.watch(firestoreServiceProvider).streamCustomQuestions(coupleId);
});
