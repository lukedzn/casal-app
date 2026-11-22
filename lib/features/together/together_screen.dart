import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme.dart';
import '../../models/couple_event_model.dart';
import '../../models/couple_quiz_model.dart';
import '../../models/daily_question_model.dart';
import '../../providers/providers.dart';

class TogetherScreen extends ConsumerStatefulWidget {
  const TogetherScreen({super.key});

  @override
  ConsumerState<TogetherScreen> createState() => _TogetherScreenState();
}

class _TogetherScreenState extends ConsumerState<TogetherScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Material(
          color: Colors.white,
          child: TabBar(
            controller: _tabController,
            labelColor: AppTheme.primaryColor,
            unselectedLabelColor: const Color(0xFF64748B),
            indicatorColor: AppTheme.primaryColor,
            indicatorWeight: 3,
            labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
            tabs: const [
              Tab(text: 'Pergunta ❓'),
              Tab(text: 'Quiz 💘'),
              Tab(text: 'Datas & Planos 🗓️'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: const [
              _DailyQuestionTab(),
              _CoupleQuizTab(),
              _DatesAndBucketTab(),
            ],
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// SUB-ABA 1: PERGUNTA DO DIA (ESTILO SUMONE)
// ============================================================================
class _DailyQuestionTab extends ConsumerStatefulWidget {
  const _DailyQuestionTab();

  @override
  ConsumerState<_DailyQuestionTab> createState() => _DailyQuestionTabState();
}

class _DailyQuestionTabState extends ConsumerState<_DailyQuestionTab> {
  final TextEditingController _answerCtrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _answerCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitAnswer() async {
    final text = _answerCtrl.text.trim();
    if (text.isEmpty) return;
    final user = ref.read(currentUserProvider).valueOrNull;
    final couple = ref.read(coupleProvider).valueOrNull;
    if (user == null || couple == null) return;

    setState(() => _saving = true);
    try {
      final earnedBonus = await ref.read(firestoreServiceProvider).answerDailyQuestion(
            coupleId: couple.code,
            date: DateTime.now(),
            uid: user.id,
            userName: user.nome,
            answer: text,
          );
      _answerCtrl.clear();
      HapticFeedback.mediumImpact();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            earnedBonus
                ? '✨ Os dois responderam! Respostas reveladas e +35 XP +20 🪙 para o Pet!'
                : '💌 Resposta salva! Assim que seu amor responder, tudo será revelado.',
          ),
          backgroundColor: earnedBonus ? const Color(0xFF10B981) : AppTheme.primaryColor,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = ref.watch(authUidProvider);
    final questionsAsync = ref.watch(dailyQuestionsProvider);
    final today = DateTime.now();
    final todayKey = DailyQuestionsBank.dateKeyFor(today);
    final todayPrompt = DailyQuestionsBank.questionForDate(today);

    return questionsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Erro: $e')),
      data: (list) {
        final todayDoc = list.where((q) => q.dateKey == todayKey).firstOrNull;
        final history = list.where((q) => q.dateKey != todayKey).toList();
        final iAnswered = todayDoc?.hasAnswered(uid) ?? false;
        final bothAnswered = todayDoc?.bothAnswered ?? false;
        final partnerEntry = todayDoc?.answers.entries.where((e) => e.key != uid).firstOrNull;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
          children: [
            // Cartão da Pergunta de Hoje (SumOne)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFFFF1F2), Color(0xFFFFFBEB)],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFFECDD3), width: 1.6),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '❓ Pergunta de ${DateFormat('dd/MM').format(today)}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          '+35 XP • +20 🪙',
                          style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Color(0xFF92400E)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    todayDoc?.questionText ?? todayPrompt,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF1E293B),
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 16),

                  if (!iAnswered) ...[
                    TextField(
                      controller: _answerCtrl,
                      maxLines: 3,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'Escreva com o coração...',
                        labelText: 'Sua resposta de hoje',
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _saving ? null : _submitAnswer,
                      icon: _saving
                          ? const SizedBox(
                              height: 16,
                              width: 16,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : const Icon(Icons.send_rounded, size: 18),
                      label: const Text('Enviar Minha Resposta 💕'),
                    ),
                    if (partnerEntry != null)
                      const Padding(
                        padding: EdgeInsets.only(top: 10),
                        child: Text(
                          '🔒 Seu amor já respondeu! Envie a sua para revelar as duas.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFFBE123C)),
                        ),
                      ),
                  ] else ...[
                    // Minha resposta
                    _AnswerBubble(
                      author: 'Você',
                      text: todayDoc!.answers[uid]!,
                      isPartner: false,
                    ),
                    const SizedBox(height: 10),
                    // Resposta do parceiro (revelada ou trancada)
                    if (bothAnswered && partnerEntry != null)
                      _AnswerBubble(
                        author: todayDoc.answerNames[partnerEntry.key] ?? 'Seu Amor ❤️',
                        text: partnerEntry.value,
                        isPartner: true,
                      )
                    else
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.8),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.lock_outline_rounded, color: Color(0xFFD97706)),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Aguardando seu amor responder para revelar juntinhos! ✨',
                                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 20),
            const Text(
              'Livro de Memórias do Casal 📖',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF1E293B)),
            ),
            const SizedBox(height: 8),

            if (history.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(18),
                  child: Text(
                    'Cada Pergunta do Dia que vocês responderem ficará guardada aqui para sempre como um diário do casal! 💕',
                    style: TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.4),
                  ),
                ),
              )
            else
              for (final q in history)
                Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          q.dateKey,
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF94A3B8)),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          q.questionText,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF1E293B)),
                        ),
                        const SizedBox(height: 10),
                        if (q.bothAnswered)
                          for (final entry in q.answers.entries)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: _AnswerBubble(
                                author: entry.key == uid ? 'Você' : (q.answerNames[entry.key] ?? 'Seu Amor'),
                                text: entry.value,
                                isPartner: entry.key != uid,
                              ),
                            )
                        else
                          const Text(
                            '🔒 Incompleta (apenas 1 resposta)',
                            style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                          ),
                      ],
                    ),
                  ),
                ),
          ],
        );
      },
    );
  }
}

class _AnswerBubble extends StatelessWidget {
  const _AnswerBubble({required this.author, required this.text, required this.isPartner});

  final String author;
  final String text;
  final bool isPartner;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isPartner ? const Color(0xFFFFE4E6) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isPartner ? const Color(0xFFFDA4AF) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            author,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: isPartner ? const Color(0xFFBE123C) : const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 3),
          Text(text, style: const TextStyle(fontSize: 14, height: 1.4, color: Color(0xFF1E293B))),
        ],
      ),
    );
  }
}

// ============================================================================
// SUB-ABA 2: QUIZ DO CASAL (ESTILO PAIRED)
// ============================================================================
class _CoupleQuizTab extends ConsumerWidget {
  const _CoupleQuizTab();

  Future<void> _startPack(BuildContext context, WidgetRef ref, QuizPackTemplate pack) async {
    final user = ref.read(currentUserProvider).valueOrNull;
    final partner = ref.read(partnerProvider).valueOrNull;
    final couple = ref.read(coupleProvider).valueOrNull;

    if (user == null || couple == null || partner == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Conecte seu amor pelo código do casal para jogar o Quiz! 💕')),
      );
      return;
    }

    final id = await ref.read(firestoreServiceProvider).createQuiz(
          CoupleQuizModel(
            id: '',
            coupleId: couple.code,
            title: pack.title,
            emoji: pack.emoji,
            prompts: pack.prompts,
            participants: [user.id, partner.id],
            participantNames: {user.id: user.nome, partner.id: partner.nome},
            createdAt: DateTime.now(),
          ),
        );

    if (!context.mounted) return;
    _openQuizRunner(
      context,
      ref,
      CoupleQuizModel(
        id: id,
        coupleId: couple.code,
        title: pack.title,
        emoji: pack.emoji,
        prompts: pack.prompts,
        participants: [user.id, partner.id],
        participantNames: {user.id: user.nome, partner.id: partner.nome},
        createdAt: DateTime.now(),
      ),
    );
  }

  void _openQuizRunner(BuildContext context, WidgetRef ref, CoupleQuizModel quiz) {
    final uid = ref.read(authUidProvider);
    final user = ref.read(currentUserProvider).valueOrNull;
    final chosen = <String>[];
    int step = 0;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) {
          final p1 = quiz.participants[0];
          final p2 = quiz.participants[1];
          final name1 = p1 == uid ? 'Eu (${quiz.participantNames[p1] ?? "Você"})' : (quiz.participantNames[p1] ?? 'Amor');
          final name2 = p2 == uid ? 'Eu (${quiz.participantNames[p2] ?? "Você"})' : (quiz.participantNames[p2] ?? 'Amor');

          Future<void> pick(String pickedUid) async {
            HapticFeedback.lightImpact();
            chosen.add(pickedUid);
            if (step + 1 < quiz.prompts.length) {
              setDlgState(() => step++);
            } else {
              await ref.read(firestoreServiceProvider).submitQuizResponses(
                    quizId: quiz.id,
                    coupleId: quiz.coupleId,
                    uid: uid,
                    userName: user?.nome ?? 'Você',
                    answers: chosen,
                  );
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('💘 Quiz enviado! +20 XP e +12 🪙 para o Pet!'),
                    backgroundColor: AppTheme.primaryColor,
                  ),
                );
              }
            }
          }

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
            title: Row(
              children: [
                Text(quiz.emoji, style: const TextStyle(fontSize: 22)),
                const SizedBox(width: 8),
                Expanded(child: Text(quiz.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LinearProgressIndicator(
                  value: (step + 1) / quiz.prompts.length,
                  color: AppTheme.primaryColor,
                  backgroundColor: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(6),
                ),
                const SizedBox(height: 8),
                Text(
                  'Pergunta ${step + 1} de ${quiz.prompts.length}',
                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF94A3B8)),
                ),
                const SizedBox(height: 16),
                Text(
                  quiz.prompts[step],
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, height: 1.35),
                ),
                const SizedBox(height: 22),
                FilledButton(
                  onPressed: () => pick(p1),
                  child: Text(name1),
                ),
                const SizedBox(height: 10),
                FilledButton.tonal(
                  onPressed: () => pick(p2),
                  child: Text(name2),
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            ],
          );
        },
      ),
    );
  }

  void _showQuizResults(BuildContext context, CoupleQuizModel quiz) {
    final p1 = quiz.participants[0];
    final p2 = quiz.participants[1];
    final r1 = quiz.responses[p1] ?? [];
    final r2 = quiz.responses[p2] ?? [];
    final n1 = quiz.participantNames[p1] ?? 'Parceiro 1';
    final n2 = quiz.participantNames[p2] ?? 'Parceiro 2';

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        title: Column(
          children: [
            Text('${quiz.syncPercentage}% de Sintonia! 💘',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppTheme.primaryColor)),
            const SizedBox(height: 4),
            Text(quiz.title, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int i = 0; i < quiz.prompts.length; i++)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: (i < r1.length && i < r2.length && r1[i] == r2[i])
                        ? const Color(0xFFECFDF5)
                        : const Color(0xFFFFF7F8),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: (i < r1.length && i < r2.length && r1[i] == r2[i])
                          ? const Color(0xFFA7F3D0)
                          : const Color(0xFFFECDD3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(quiz.prompts[i], style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      Text(
                        '$n1 votou: ${i < r1.length ? (quiz.participantNames[r1[i]] ?? "-") : "-"}',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
                      ),
                      Text(
                        '$n2 votou: ${i < r2.length ? (quiz.participantNames[r2[i]] ?? "-") : "-"}',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fechar 💕')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(authUidProvider);
    final quizzesAsync = ref.watch(quizzesProvider);

    return quizzesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Erro: $e')),
      data: (list) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFDF2F8), Color(0xFFFAF5FF)],
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFFFBCFE8)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Iniciar Nova Rodada de Quiz 💘',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Color(0xFF9D174D)),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Descubra se vocês têm a mesma opinião! Cada rodada dá +20 XP e +12 🪙 no Pet.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: CoupleQuizBank.packs.map((pack) {
                      return ActionChip(
                        avatar: Text(pack.emoji),
                        label: Text(pack.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                        backgroundColor: Colors.white,
                        onPressed: () => _startPack(context, ref, pack),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Rodadas do Casal',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            if (list.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(18),
                  child: Text(
                    'Escolha um tema acima para jogar o primeiro Quiz de sintonia com seu amor! 😂💕',
                    style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                  ),
                ),
              )
            else
              for (final q in list)
                Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFFFFF1F2),
                      child: Text(q.emoji, style: const TextStyle(fontSize: 20)),
                    ),
                    title: Text(q.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                    subtitle: Text(
                      q.isComplete
                          ? '✨ Sintonia: ${q.syncPercentage}% (${q.matchesCount}/${q.prompts.length}) — toque para ver!'
                          : q.hasCompleted(uid)
                              ? '⏳ Você já respondeu! Aguardando seu amor...'
                              : '🔥 Sua vez de responder!',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: q.isComplete
                            ? const Color(0xFF059669)
                            : q.hasCompleted(uid)
                                ? const Color(0xFFD97706)
                                : AppTheme.primaryColor,
                      ),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, size: 18, color: Color(0xFF94A3B8)),
                      onPressed: () => ref.read(firestoreServiceProvider).deleteQuiz(q.id),
                    ),
                    onTap: () {
                      if (q.isComplete) {
                        _showQuizResults(context, q);
                      } else if (!q.hasCompleted(uid)) {
                        _openQuizRunner(context, ref, q);
                      }
                    },
                  ),
                ),
          ],
        );
      },
    );
  }
}

// ============================================================================
// SUB-ABA 3: DATAS ESPECIAIS & PLANOS (ESTILO BETWEEN)
// ============================================================================
class _DatesAndBucketTab extends ConsumerWidget {
  const _DatesAndBucketTab();

  void _openAddEventDialog(BuildContext context, WidgetRef ref) {
    final couple = ref.read(coupleProvider).valueOrNull;
    if (couple == null) return;
    final titleCtrl = TextEditingController();
    String selectedEmoji = '✈️';
    DateTime selectedDate = DateTime.now().add(const Duration(days: 7));
    bool isAnnual = false;

    const emojis = ['✈️', '💍', '🎂', '🏖️', '🎶', '🍽️', '❤️', '🎉'];

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text('Nova Contagem Regressiva 🗓️', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 6,
                  children: emojis
                      .map((e) => ChoiceChip(
                            label: Text(e, style: const TextStyle(fontSize: 18)),
                            selected: e == selectedEmoji,
                            onSelected: (_) => setDlgState(() => selectedEmoji = e),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Qual é o evento?',
                    hintText: 'Ex.: Nossa viagem, Aniversário...',
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: ctx,
                      initialDate: selectedDate,
                      firstDate: DateTime(2000),
                      lastDate: DateTime.now().add(const Duration(days: 3650)),
                    );
                    if (d != null) setDlgState(() => selectedDate = d);
                  },
                  icon: const Icon(Icons.calendar_today, size: 16),
                  label: Text('Data: ${DateFormat('dd/MM/yyyy').format(selectedDate)}'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Repetir todo ano', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                  value: isAnnual,
                  activeColor: AppTheme.primaryColor,
                  onChanged: (v) => setDlgState(() => isAnnual = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            FilledButton(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                await ref.read(firestoreServiceProvider).createEvent(
                      CoupleEventModel(
                        id: '',
                        coupleId: couple.code,
                        title: titleCtrl.text.trim(),
                        emoji: selectedEmoji,
                        targetDate: selectedDate,
                        isAnnual: isAnnual,
                        createdAt: DateTime.now(),
                      ),
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Salvar Data'),
            ),
          ],
        ),
      ),
    );
  }

  void _openAddBucketDialog(BuildContext context, WidgetRef ref) {
    final couple = ref.read(coupleProvider).valueOrNull;
    if (couple == null) return;
    final titleCtrl = TextEditingController();
    String category = 'Passeio';
    String emoji = '✨';

    const cats = [
      ('Viagem', '✈️'),
      ('Comida', '🍕'),
      ('Filme', '🎬'),
      ('Passeio', '🚗'),
      ('Em casa', '🛋️'),
    ];

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text('Novo Plano do Casal ✨', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: cats
                    .map((c) => ChoiceChip(
                          label: Text('${c.$2} ${c.$1}'),
                          selected: category == c.$1,
                          onSelected: (_) => setDlgState(() {
                            category = c.$1;
                            emoji = c.$2;
                          }),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'O que queremos fazer juntos?',
                  hintText: 'Ex.: Fazer piquenique no pôr do sol',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            FilledButton(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                await ref.read(firestoreServiceProvider).createBucketItem(
                      BucketItemModel(
                        id: '',
                        coupleId: couple.code,
                        title: titleCtrl.text.trim(),
                        category: category,
                        emoji: emoji,
                        createdAt: DateTime.now(),
                      ),
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Adicionar'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final couple = ref.watch(coupleProvider).valueOrNull;
    final events = ref.watch(coupleEventsProvider).valueOrNull ?? [];
    final bucket = ref.watch(bucketItemsProvider).valueOrNull ?? [];
    final doneCount = bucket.where((b) => b.completed).length;

    // Contagem automática para o próximo aniversário de namoro (se configurado)
    CoupleEventModel? autoAnniversary;
    if (couple?.anniversaryDate != null) {
      autoAnniversary = CoupleEventModel(
        id: 'auto_anniversary',
        coupleId: couple!.code,
        title: 'Aniversário de Namoro',
        emoji: '💍',
        targetDate: couple.anniversaryDate!,
        isAnnual: true,
        createdAt: couple.createdAt,
      );
    }

    final allEvents = [
      if (autoAnniversary != null) autoAnniversary,
      ...events,
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
      children: [
        // Seção 1: Contagens Regressivas
        Row(
          children: [
            const Text(
              'Contagens Regressivas 🗓️',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: () => _openAddEventDialog(context, ref),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Nova Data'),
            ),
          ],
        ),
        if (allEvents.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Adicione viagens, encontros ou aniversários para contar os dias juntinhos e receber aviso no dia! 🎉',
                style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
              ),
            ),
          )
        else
          for (final ev in allEvents)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFFFFF1F2),
                  child: Text(ev.emoji, style: const TextStyle(fontSize: 20)),
                ),
                title: Text(ev.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                subtitle: Text(
                  DateFormat('dd/MM/yyyy').format(ev.nextOccurrence) + (ev.isAnnual ? ' • Anual' : ''),
                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: ev.daysRemaining == 0 ? const Color(0xFF10B981) : const Color(0xFFFFE4E6),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        ev.daysRemaining == 0
                            ? 'HOJE! 🎉'
                            : ev.daysRemaining > 0
                                ? 'D-${ev.daysRemaining}'
                                : 'Há ${ev.daysRemaining.abs()}d',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 12.5,
                          color: ev.daysRemaining == 0 ? Colors.white : AppTheme.primaryColor,
                        ),
                      ),
                    ),
                    if (ev.id != 'auto_anniversary')
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 18, color: Color(0xFF94A3B8)),
                        onPressed: () => ref.read(firestoreServiceProvider).deleteEvent(ev.id),
                      ),
                  ],
                ),
              ),
            ),

        const SizedBox(height: 20),

        // Seção 2: Lista de Planos / Bucket List
        Row(
          children: [
            Text(
              'Nossos Planos ✨ ($doneCount/${bucket.length})',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: () => _openAddBucketDialog(context, ref),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Novo Plano'),
            ),
          ],
        ),
        if (bucket.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Anotem filmes para assistir, restaurantes para conhecer e viagens dos sonhos para riscar juntos! 💕',
                style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
              ),
            ),
          )
        else
          for (final item in bucket)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Checkbox(
                  value: item.completed,
                  activeColor: const Color(0xFF10B981),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  onChanged: (v) {
                    HapticFeedback.lightImpact();
                    ref.read(firestoreServiceProvider).toggleBucketItem(item.id, v ?? false);
                  },
                ),
                title: Text(
                  '${item.emoji} ${item.title}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    decoration: item.completed ? TextDecoration.lineThrough : null,
                    color: item.completed ? const Color(0xFF94A3B8) : const Color(0xFF1E293B),
                  ),
                ),
                subtitle: Text(
                  item.completed && item.completedAt != null
                      ? 'Realizado em ${DateFormat('dd/MM/yyyy').format(item.completedAt!)} ✅'
                      : item.category,
                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, size: 18, color: Color(0xFF94A3B8)),
                  onPressed: () => ref.read(firestoreServiceProvider).deleteBucketItem(item.id),
                ),
              ),
            ),
      ],
    );
  }
}
