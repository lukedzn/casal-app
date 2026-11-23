import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../models/couple_quiz_model.dart';
import '../../providers/providers.dart';
import '../../services/notification_service.dart';

/// Aba de Quizzes inspirada no Lovify: categorias coloridas, múltiplos modos
/// (Linguagem do Amor, Você Preferiria, Picante, Quem é Mais Provável, Futuro)
/// + criação de Quiz personalizado + tela de compatibilidade com % de Sintonia!
class LovifyQuizTab extends ConsumerWidget {
  const LovifyQuizTab({super.key});

  Future<void> _startPack(BuildContext context, WidgetRef ref, QuizPackTemplate pack) async {
    final user = ref.read(currentUserProvider).valueOrNull;
    final partner = ref.read(partnerProvider).valueOrNull;
    final couple = ref.read(coupleProvider).valueOrNull;

    if (user == null || couple == null || partner == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Conecte seu amor pelo código do casal para jogar os Quizzes! 💕')),
      );
      return;
    }

    final quizObj = CoupleQuizModel(
      id: '',
      coupleId: couple.code,
      title: pack.title,
      category: pack.category,
      emoji: pack.emoji,
      mode: pack.mode,
      items: pack.items,
      participants: [user.id, partner.id],
      participantNames: {user.id: user.nome, partner.id: partner.nome},
      createdAt: DateTime.now(),
    );

    final id = await ref.read(firestoreServiceProvider).createQuiz(quizObj);
    if (!context.mounted) return;
    _openQuizRunner(
      context,
      ref,
      CoupleQuizModel(
        id: id,
        coupleId: quizObj.coupleId,
        title: quizObj.title,
        category: quizObj.category,
        emoji: quizObj.emoji,
        mode: quizObj.mode,
        items: quizObj.items,
        participants: quizObj.participants,
        participantNames: quizObj.participantNames,
        createdAt: quizObj.createdAt,
      ),
    );
  }

  void _openCreateCustomQuiz(BuildContext context, WidgetRef ref) {
    final user = ref.read(currentUserProvider).valueOrNull;
    final partner = ref.read(partnerProvider).valueOrNull;
    final couple = ref.read(coupleProvider).valueOrNull;
    if (user == null || couple == null || partner == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Conecte seu amor pelo código do casal primeiro! 💕')),
      );
      return;
    }

    final titleCtrl = TextEditingController(text: 'Quiz Especial de Nós Dois');
    final qCtrls = List.generate(3, (_) => TextEditingController());
    String mode = 'most_likely';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(color: const Color(0xFFCBD5E1), borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Criar Quiz Personalizado 💘',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                const Text(
                  'Monte perguntas sobre vocês no estilo "Quem é mais provável?"',
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Nome do Quiz'),
                ),
                const SizedBox(height: 12),
                for (int i = 0; i < qCtrls.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TextField(
                      controller: qCtrls[i],
                      decoration: InputDecoration(
                        labelText: 'Pergunta ${i + 1}',
                        hintText: 'Ex.: Quem sempre acorda de bom humor?',
                      ),
                    ),
                  ),
                if (qCtrls.length < 5)
                  TextButton.icon(
                    onPressed: () => setModalState(() => qCtrls.add(TextEditingController())),
                    icon: const Icon(Icons.add),
                    label: const Text('Adicionar pergunta'),
                  ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () async {
                    final prompts = qCtrls.map((c) => c.text.trim()).where((t) => t.isNotEmpty).toList();
                    if (prompts.length < 2) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        const SnackBar(content: Text('Escreva pelo menos 2 perguntas!')),
                      );
                      return;
                    }
                    final quiz = CoupleQuizModel(
                      id: '',
                      coupleId: couple.code,
                      title: titleCtrl.text.trim().isEmpty ? 'Quiz do Casal' : titleCtrl.text.trim(),
                      category: 'Personalizado',
                      emoji: '✨',
                      mode: mode,
                      items: prompts.map((p) => QuizQuestionItem(prompt: p)).toList(),
                      participants: [user.id, partner.id],
                      participantNames: {user.id: user.nome, partner.id: partner.nome},
                      createdAt: DateTime.now(),
                    );
                    final id = await ref.read(firestoreServiceProvider).createQuiz(quiz);
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (context.mounted) {
                      _openQuizRunner(
                        context,
                        ref,
                        CoupleQuizModel(
                          id: id,
                          coupleId: quiz.coupleId,
                          title: quiz.title,
                          category: quiz.category,
                          emoji: quiz.emoji,
                          mode: quiz.mode,
                          items: quiz.items,
                          participants: quiz.participants,
                          participantNames: quiz.participantNames,
                          createdAt: quiz.createdAt,
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Criar e Jogar Agora!'),
                ),
              ],
            ),
          ),
        ),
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
          final currentItem = quiz.items[step];
          final p1 = quiz.participants[0];
          final p2 = quiz.participants[1];

          Future<void> pick(String value) async {
            HapticFeedback.lightImpact();
            chosen.add(value);
            if (step + 1 < quiz.items.length) {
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
                    content: Text('💘 Respostas enviadas! +20 XP e +12 🪙 para o Pet!'),
                    backgroundColor: AppTheme.primaryColor,
                  ),
                );
              }
            }
          }

          return Dialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
            insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Text(quiz.emoji, style: const TextStyle(fontSize: 24)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(quiz.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                            Text(
                              '${quiz.category} • Pergunta ${step + 1} de ${quiz.items.length}',
                              style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 20),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: (step + 1) / quiz.items.length,
                      minHeight: 7,
                      color: AppTheme.primaryColor,
                      backgroundColor: const Color(0xFFFFE4E6),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFF1F2), Color(0xFFFDF2F8)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFFECDD3)),
                    ),
                    child: Text(
                      currentItem.prompt,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF1E293B),
                        height: 1.35,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  if (quiz.mode == 'most_likely' || currentItem.options.isEmpty) ...[
                    FilledButton(
                      onPressed: () => pick(p1),
                      style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 15)),
                      child: Text(
                        p1 == uid ? '🙋 Eu (${quiz.participantNames[p1] ?? "Você"})' : '❤️ ${quiz.participantNames[p1] ?? "Amor"}',
                      ),
                    ),
                    const SizedBox(height: 10),
                    FilledButton.tonal(
                      onPressed: () => pick(p2),
                      style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 15)),
                      child: Text(
                        p2 == uid ? '🙋 Eu (${quiz.participantNames[p2] ?? "Você"})' : '❤️ ${quiz.participantNames[p2] ?? "Amor"}',
                      ),
                    ),
                  ] else ...[
                    for (int i = 0; i < currentItem.options.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: OutlinedButton(
                          onPressed: () => pick(currentItem.options[i]),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            backgroundColor: i.isEven ? const Color(0xFFFFF7F8) : Colors.white,
                            side: const BorderSide(color: Color(0xFFFDA4AF), width: 1.3),
                            foregroundColor: const Color(0xFF1E293B),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          child: Text(
                            currentItem.options[i],
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showQuizResults(BuildContext context, WidgetRef ref, CoupleQuizModel quiz) {
    final partner = ref.read(partnerProvider).valueOrNull;
    final p1 = quiz.participants[0];
    final p2 = quiz.participants[1];
    final r1 = quiz.responses[p1] ?? [];
    final r2 = quiz.responses[p2] ?? [];
    final n1 = quiz.participantNames[p1] ?? 'Parceiro 1';
    final n2 = quiz.participantNames[p2] ?? 'Parceiro 2';

    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Medidor estilo Lovify!
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: quiz.syncPercentage / 100.0),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (_, val, __) => Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 104,
                      height: 104,
                      child: CircularProgressIndicator(
                        value: val,
                        strokeWidth: 10,
                        backgroundColor: const Color(0xFFFFE4E6),
                        color: AppTheme.primaryColor,
                        strokeCap: StrokeCap.round,
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${(val * 100).round()}%',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                        const Text('Sintonia', style: TextStyle(fontSize: 10.5, color: Color(0xFF64748B))),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                quiz.syncTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF9F1239)),
              ),
              Text(
                '${quiz.title} • ${quiz.matchesCount}/${quiz.items.length} em sintonia',
                style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 14),

              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      for (int i = 0; i < quiz.items.length; i++) ...[
                        () {
                          final matched = i < r1.length && i < r2.length && r1[i] == r2[i];
                          return Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: matched ? const Color(0xFFECFDF5) : const Color(0xFFFFF7F8),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: matched ? const Color(0xFFA7F3D0) : const Color(0xFFFECDD3),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        quiz.items[i].prompt,
                                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                                      ),
                                    ),
                                    Text(
                                      matched ? '✓ Match' : '✗ Diferente',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: matched ? const Color(0xFF059669) : const Color(0xFFBE123C),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '$n1: ${i < r1.length ? quiz.labelForAnswer(r1[i]) : "-"}',
                                  style: const TextStyle(fontSize: 12, color: Color(0xFF334155)),
                                ),
                                Text(
                                  '$n2: ${i < r2.length ? quiz.labelForAnswer(r2[i]) : "-"}',
                                  style: const TextStyle(fontSize: 12, color: Color(0xFF334155)),
                                ),
                              ],
                            ),
                          );
                        }(),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Fechar'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        NotificationService.notifyPartnerViaWhatsApp(
                          to: partner,
                          message:
                              'Olha nosso resultado no Quiz "${quiz.title}" do CASAL L&I: ${quiz.syncPercentage}% de sintonia (${quiz.syncTitle})! 💘',
                        );
                      },
                      icon: const Icon(Icons.share, size: 16),
                      label: const Text('WhatsApp'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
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
        final completed = list.where((q) => q.isComplete).toList();
        final avgSync = completed.isEmpty
            ? 0
            : (completed.map((q) => q.syncPercentage).reduce((a, b) => a + b) / completed.length).round();

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
          children: [
            // Banner Lovify de Sintonia Geral
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFE11D48), Color(0xFF9333EA)],
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryColor.withOpacity(0.22),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 62,
                    height: 62,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        completed.isEmpty ? '💘' : '$avgSync%',
                        style: TextStyle(
                          fontSize: completed.isEmpty ? 28 : 20,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Quizzes de Sintonia 💘',
                          style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900, color: Colors.white),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          completed.isEmpty
                              ? 'Escolham uma categoria abaixo e descubram o nível de sintonia de vocês!'
                              : '${completed.length} quizzes concluídos • Média de $avgSync% de sintonia ✨',
                          style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.92), height: 1.3),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Cabeçalho de Categorias + Criar Personalizado
            Row(
              children: [
                const Text(
                  'Categorias',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Color(0xFF1E293B)),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () => _openCreateCustomQuiz(context, ref),
                  icon: const Icon(Icons.add_circle_outline, size: 18),
                  label: const Text('Criar Meu Quiz'),
                ),
              ],
            ),

            // Grade 2 colunas estilo Lovify
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: CoupleQuizBank.packs.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.18,
              ),
              itemBuilder: (_, i) {
                final pack = CoupleQuizBank.packs[i];
                final bg = Color(pack.colorHex);
                final accent = Color(pack.accentHex);

                return Material(
                  color: bg,
                  borderRadius: BorderRadius.circular(22),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () => _startPack(context, ref, pack),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: accent.withOpacity(0.22), width: 1.5),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(pack.emoji, style: const TextStyle(fontSize: 26)),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.85),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  pack.category,
                                  style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: accent),
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          Text(
                            pack.title,
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: accent),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            pack.subtitle,
                            style: const TextStyle(fontSize: 10.5, color: Color(0xFF475569), height: 1.25),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 20),
            const Text(
              'Rodadas do Casal',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Color(0xFF1E293B)),
            ),
            const SizedBox(height: 8),

            if (list.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Toque em qualquer card colorido acima para iniciar uma rodada estilo Lovify! 💕',
                    style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                  ),
                ),
              )
            else
              for (final q in list)
                Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(
                      color: (!q.isComplete && !q.hasCompleted(uid))
                          ? AppTheme.primaryColor.withOpacity(0.55)
                          : const Color(0xFFE2E8F0),
                      width: (!q.isComplete && !q.hasCompleted(uid)) ? 1.8 : 1,
                    ),
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFFFFF1F2),
                      child: Text(q.emoji, style: const TextStyle(fontSize: 20)),
                    ),
                    title: Text(q.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                    subtitle: Text(
                      q.isComplete
                          ? '✨ ${q.syncPercentage}% • ${q.syncTitle}'
                          : q.hasCompleted(uid)
                              ? '⏳ Você já respondeu! Aguardando seu amor...'
                              : '🔥 Sua vez de responder!',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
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
                        _showQuizResults(context, ref, q);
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
