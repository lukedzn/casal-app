import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme.dart';
import '../../models/couple_event_model.dart';
import '../../models/daily_question_model.dart';
import '../../providers/providers.dart';
import 'lovify_quiz_tab.dart';
import 'question_jar_tab.dart';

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
    _tabController = TabController(length: 4, vsync: this);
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
            isScrollable: false,
            labelColor: AppTheme.primaryColor,
            unselectedLabelColor: const Color(0xFF64748B),
            indicatorColor: AppTheme.primaryColor,
            indicatorWeight: 3,
            labelPadding: EdgeInsets.zero,
            labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5),
            tabs: const [
              Tab(text: 'Hoje ❓'),
              Tab(text: 'Pote 🏺'),
              Tab(text: 'Quizzes 💘'),
              Tab(text: 'Datas 🗓️'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: const [
              _DailyQuestionTab(),
              QuestionJarTab(),
              LovifyQuizTab(),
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
