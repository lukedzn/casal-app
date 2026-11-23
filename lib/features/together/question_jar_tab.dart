import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../models/custom_question_model.dart';
import '../../providers/providers.dart';

/// Pote de Perguntas Aleatórias com Tags + Sorteador Animado por Tema!
/// Cada um pode criar perguntas personalizadas com quantas tags quiser,
/// escolher o tema desejado, sortear com animação de roleta e responder juntos!
class QuestionJarTab extends ConsumerStatefulWidget {
  const QuestionJarTab({super.key});

  @override
  ConsumerState<QuestionJarTab> createState() => _QuestionJarTabState();
}

class _QuestionJarTabState extends ConsumerState<QuestionJarTab> {
  String _selectedTag = 'Todos';
  bool _includeAlreadyDrawn = false;
  bool _isRolling = false;
  String? _rollingPreviewText;
  String? _highlightedId;

  Future<void> _loadStarterQuestions() async {
    final user = ref.read(currentUserProvider).valueOrNull;
    final couple = ref.read(coupleProvider).valueOrNull;
    if (user == null || couple == null) return;
    final fs = ref.read(firestoreServiceProvider);
    for (final item in DefaultQuestionTags.starterQuestions) {
      await fs.createCustomQuestion(
        CustomQuestionModel(
          id: '',
          coupleId: couple.code,
          text: item.$1,
          tags: item.$2,
          createdByUid: user.id,
          createdByName: user.nome,
          createdAt: DateTime.now(),
        ),
      );
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🏺 8 perguntas iniciais colocadas no pote! Agora é só sortear 🎲'),
          backgroundColor: AppTheme.primaryColor,
        ),
      );
    }
  }

  void _openCreateQuestionSheet(List<String> existingCustomTags) {
    final user = ref.read(currentUserProvider).valueOrNull;
    final couple = ref.read(coupleProvider).valueOrNull;
    if (user == null || couple == null) return;

    final qCtrl = TextEditingController();
    final customTagCtrl = TextEditingController();
    final selectedTags = <String>{'Romântico'};
    final allTags = <String>{
      ...DefaultQuestionTags.presets.map((e) => e.$1),
      ...existingCustomTags,
    }.toList();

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
                  'Colocar Pergunta no Pote 🏺',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                const Text(
                  'Escreva qualquer pergunta e marque os temas (tags) para sortear depois!',
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: qCtrl,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Sua pergunta',
                    hintText: 'Ex.: Qual música a gente TEM que ouvir numa viagem de carro?',
                  ),
                ),
                const SizedBox(height: 14),
                const Text('Escolha uma ou mais Tags:', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: allTags.map((tag) {
                    final active = selectedTags.contains(tag);
                    return FilterChip(
                      label: Text('${DefaultQuestionTags.emojiFor(tag)} $tag'),
                      selected: active,
                      selectedColor: const Color(0xFFFFE4E6),
                      onSelected: (v) {
                        setModalState(() {
                          if (v) {
                            selectedTags.add(tag);
                          } else if (selectedTags.length > 1) {
                            selectedTags.remove(tag);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: customTagCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Criar nova tag (opcional)',
                          hintText: 'Ex.: Viagens, Madrugada...',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonal(
                      onPressed: () {
                        final t = customTagCtrl.text.trim();
                        if (t.isEmpty) return;
                        setModalState(() {
                          if (!allTags.contains(t)) allTags.add(t);
                          selectedTags.add(t);
                          customTagCtrl.clear();
                        });
                      },
                      child: const Text('+ Tag'),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: () async {
                    final text = qCtrl.text.trim();
                    if (text.isEmpty) return;
                    await ref.read(firestoreServiceProvider).createCustomQuestion(
                          CustomQuestionModel(
                            id: '',
                            coupleId: couple.code,
                            text: text,
                            tags: selectedTags.toList(),
                            createdByUid: user.id,
                            createdByName: user.nome,
                            createdAt: DateTime.now(),
                          ),
                        );
                    HapticFeedback.lightImpact();
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('🏺 Pergunta guardada no pote com sucesso!'),
                          backgroundColor: AppTheme.primaryColor,
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.add_task_rounded),
                  label: const Text('Guardar no Pote 🏺'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Sorteia aleatoriamente com animação de roleta dentro do tema escolhido!
  Future<void> _drawRandomQuestion(List<CustomQuestionModel> pool) async {
    if (_isRolling) return;
    if (pool.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _selectedTag == 'Todos'
                ? 'Nenhuma pergunta disponível no pote! Crie novas ou marque "Incluir já sorteadas".'
                : 'Nenhuma pergunta disponível no tema "$_selectedTag"! Crie uma ou mude o tema.',
          ),
        ),
      );
      return;
    }

    setState(() => _isRolling = true);
    final rnd = Random();

    // Animação de roleta passando pelas perguntas!
    for (int i = 0; i < 11; i++) {
      if (!mounted) return;
      HapticFeedback.selectionClick();
      final preview = pool[rnd.nextInt(pool.length)];
      setState(() => _rollingPreviewText = preview.text);
      await Future.delayed(Duration(milliseconds: 65 + i * 18));
    }

    final winner = pool[rnd.nextInt(pool.length)];
    await ref.read(firestoreServiceProvider).markCustomQuestionDrawn(winner.id);
    HapticFeedback.heavyImpact();

    if (!mounted) return;
    setState(() {
      _isRolling = false;
      _rollingPreviewText = null;
      _highlightedId = winner.id;
    });

    _openAnswerDialog(winner);
  }

  void _openAnswerDialog(CustomQuestionModel question) {
    final uid = ref.read(authUidProvider);
    final user = ref.read(currentUserProvider).valueOrNull;
    final ctrl = TextEditingController(text: question.answers[uid] ?? '');

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: question.tags
                  .map((t) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFE4E6),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${DefaultQuestionTags.emojiFor(t)} $t',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppTheme.primaryColor),
                        ),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 10),
            Text(
              question.text,
              style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900, height: 1.3),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Criada por ${question.createdByName}',
                style: const TextStyle(fontSize: 11.5, color: Color(0xFF94A3B8)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Sua resposta',
                  hintText: 'Responda com sinceridade e carinho...',
                ),
              ),
              if (question.bothAnswered) ...[
                const SizedBox(height: 14),
                const Text('Respostas do Casal 💕', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                const SizedBox(height: 6),
                for (final entry in question.answers.entries)
                  Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: entry.key == uid ? const Color(0xFFF8FAFC) : const Color(0xFFFFF1F2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.key == uid ? 'Você' : (question.answerNames[entry.key] ?? 'Seu Amor'),
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF64748B)),
                        ),
                        const SizedBox(height: 2),
                        Text(entry.value, style: const TextStyle(fontSize: 13.5)),
                      ],
                    ),
                  ),
              ] else if (question.answers.keys.any((k) => k != uid)) ...[
                const SizedBox(height: 10),
                const Text(
                  '🔒 Seu amor já respondeu! Salve a sua resposta para revelar as duas.',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFFBE123C)),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fechar')),
          FilledButton(
            onPressed: () async {
              if (ctrl.text.trim().isEmpty || user == null) return;
              await ref.read(firestoreServiceProvider).answerCustomQuestion(
                    questionId: question.id,
                    coupleId: question.coupleId,
                    uid: uid,
                    userName: user.nome,
                    answer: ctrl.text.trim(),
                  );
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('✨ Resposta salva! +15 XP e +10 🪙 no Pet!'),
                    backgroundColor: Color(0xFF10B981),
                  ),
                );
              }
            },
            child: const Text('Salvar Resposta 💕'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = ref.watch(authUidProvider);
    final questionsAsync = ref.watch(customQuestionsProvider);

    return questionsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Erro: $e')),
      data: (all) {
        // Coleta todas as tags existentes
        final tagSet = <String>{};
        for (final q in all) {
          tagSet.addAll(q.tags);
        }
        final availableTags = ['Todos', ...tagSet];
        if (!availableTags.contains(_selectedTag)) {
          _selectedTag = 'Todos';
        }

        // Pool elegível para sorteio
        final filteredByTag = _selectedTag == 'Todos'
            ? all
            : all.where((q) => q.tags.contains(_selectedTag)).toList();

        final drawablePool = _includeAlreadyDrawn
            ? filteredByTag
            : filteredByTag.where((q) => !q.drawn).toList();

        // Perguntas sorteadas recentes (ordenadas pela mais recente)
        final drawnList = all.where((q) => q.drawn).toList()
          ..sort((a, b) => (b.drawnAt ?? b.createdAt).compareTo(a.drawnAt ?? a.createdAt));

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 36),
          children: [
            // Card Principal do Sorteador por Tema 🏺🎲
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFFFF1F2), Color(0xFFFEF3C7)],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFFDA4AF), width: 1.6),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Text('🏺', style: TextStyle(fontSize: 28)),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pote de Perguntas por Tema',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF9F1239)),
                            ),
                            Text(
                              'Criem perguntas com tags e sorteiem na hora!',
                              style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                            ),
                          ],
                        ),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: () => _openCreateQuestionSheet(tagSet.toList()),
                        icon: const Icon(Icons.add, size: 17),
                        label: const Text('Criar'),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Escolha de Tema / Tag
                  const Text(
                    'Escolha o tema para sortear:',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF78350F)),
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: availableTags.map((tag) {
                        final active = tag == _selectedTag;
                        final countInTag = tag == 'Todos'
                            ? (_includeAlreadyDrawn ? all.length : all.where((q) => !q.drawn).length)
                            : all
                                .where((q) => q.tags.contains(tag) && (_includeAlreadyDrawn || !q.drawn))
                                .length;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(
                              '${tag == "Todos" ? "🎲" : DefaultQuestionTags.emojiFor(tag)} $tag ($countInTag)',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: active ? AppTheme.primaryColor : const Color(0xFF334155),
                              ),
                            ),
                            selected: active,
                            selectedColor: Colors.white,
                            side: BorderSide(color: active ? AppTheme.primaryColor : const Color(0xFFE2E8F0)),
                            onSelected: (_) => setState(() => _selectedTag = tag),
                          ),
                        );
                      }).toList(),
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Preview da roleta girando
                  if (_isRolling && _rollingPreviewText != null)
                    Container(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.primaryColor, width: 2),
                      ),
                      child: Text(
                        '🎲 $_rollingPreviewText',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppTheme.primaryColor),
                      ),
                    ),

                  Row(
                    children: [
                      Checkbox(
                        value: _includeAlreadyDrawn,
                        activeColor: AppTheme.primaryColor,
                        onChanged: (v) => setState(() => _includeAlreadyDrawn = v ?? false),
                      ),
                      const Expanded(
                        child: Text(
                          'Permitir re-sortear perguntas já tiradas',
                          style: TextStyle(fontSize: 12, color: Color(0xFF475569)),
                        ),
                      ),
                    ],
                  ),

                  FilledButton.icon(
                    onPressed: _isRolling ? null : () => _drawRandomQuestion(drawablePool),
                    icon: const Icon(Icons.casino_rounded),
                    label: Text(
                      _isRolling
                          ? 'Sorteando...'
                          : 'Sortear Pergunta (${_selectedTag == "Todos" ? "Qualquer Tema" : _selectedTag}) 🎲',
                    ),
                  ),

                  if (all.isEmpty) ...[
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _loadStarterQuestions,
                      icon: const Icon(Icons.auto_awesome, size: 18),
                      label: const Text('Carregar 8 Perguntas Prontas no Pote ✨'),
                    ),
                  ],
                ],
              ),
            ),

            // Seção: Perguntas Sorteadas (prontas para responder / respondidas)
            if (drawnList.isNotEmpty) ...[
              const SizedBox(height: 20),
              const Text(
                'Sorteadas para Responder 🃏',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Color(0xFF1E293B)),
              ),
              const SizedBox(height: 8),
              for (final q in drawnList)
                Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(
                      color: (q.id == _highlightedId || !q.hasAnswered(uid))
                          ? AppTheme.primaryColor.withOpacity(0.55)
                          : const Color(0xFFE2E8F0),
                      width: (q.id == _highlightedId || !q.hasAnswered(uid)) ? 1.8 : 1,
                    ),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => _openAnswerDialog(q),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: q.tags
                                .map((t) => Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFF1F2),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '${DefaultQuestionTags.emojiFor(t)} $t',
                                        style: const TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFFBE123C),
                                        ),
                                      ),
                                    ))
                                .toList(),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            q.text,
                            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: Color(0xFF1E293B)),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Text(
                                q.bothAnswered
                                    ? '✨ Os dois responderam! Toque para ler'
                                    : q.hasAnswered(uid)
                                        ? '⏳ Você respondeu — aguardando seu amor'
                                        : '🔥 Toque para responder!',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: q.bothAnswered
                                      ? const Color(0xFF059669)
                                      : q.hasAnswered(uid)
                                          ? const Color(0xFFD97706)
                                          : AppTheme.primaryColor,
                                ),
                              ),
                              const Spacer(),
                              IconButton(
                                icon: const Icon(Icons.replay_rounded, size: 18, color: Color(0xFF64748B)),
                                tooltip: 'Devolver ao pote',
                                onPressed: () => ref.read(firestoreServiceProvider).resetCustomQuestionToJar(q.id),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],

            // Seção: Todas as Perguntas no Pote
            const SizedBox(height: 18),
            Text(
              'Dentro do Pote (${filteredByTag.length})',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Color(0xFF1E293B)),
            ),
            const SizedBox(height: 8),
            if (filteredByTag.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'O pote está vazio neste tema! Clique em "+ Criar" para escrever perguntas divertidas, românticas ou picantes para sortear 🏺',
                    style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                  ),
                ),
              )
            else
              for (final q in filteredByTag)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text(q.text, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '${q.tags.map((t) => "${DefaultQuestionTags.emojiFor(t)} $t").join("  ")} • por ${q.createdByName}',
                        style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                      ),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, size: 18, color: Color(0xFF94A3B8)),
                      onPressed: () => ref.read(firestoreServiceProvider).deleteCustomQuestion(q.id),
                    ),
                    onTap: () => _openAnswerDialog(q),
                  ),
                ),
          ],
        );
      },
    );
  }
}
