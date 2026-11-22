import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../models/match_model.dart';
import '../../providers/providers.dart';
import 'match_vote_screen.dart';

class _MatchTemplate {
  const _MatchTemplate(this.label, this.title, this.options);
  final String label;
  final String title;
  final List<String> options;
}

const _templates = [
  _MatchTemplate('🍕 Comida', 'O que vamos comer hoje?', ['Pizza 🍕', 'Hambúrguer 🍔', 'Sushi 🍣', 'Massas 🍝']),
  _MatchTemplate('🎬 Filme', 'Qual filme ou série ver?', ['Comédia Romântica 💕', 'Suspense / Mistério 🔍', 'Animação fofa ✨', 'Ação / Aventura 🍿']),
  _MatchTemplate('🚗 Passeio', 'Onde vamos passear?', ['Cinema 🎬', 'Sorveteria 🍦', 'Parque / Caminhada 🌳', 'Ficar agarradinhos em casa 🛋️']),
];

class MatchCreateScreen extends ConsumerStatefulWidget {
  const MatchCreateScreen({super.key});

  @override
  ConsumerState<MatchCreateScreen> createState() => _MatchCreateScreenState();
}

class _MatchCreateScreenState extends ConsumerState<MatchCreateScreen> {
  static const _min = 3;
  static const _max = 5;

  final _titulo = TextEditingController(text: 'O que fazer hoje?');
  final List<TextEditingController> _opts = List.generate(_min, (_) => TextEditingController());
  bool _saving = false;

  @override
  void dispose() {
    _titulo.dispose();
    for (final c in _opts) {
      c.dispose();
    }
    super.dispose();
  }

  void _applyTemplate(_MatchTemplate tpl) {
    setState(() {
      _titulo.text = tpl.title;
      for (final c in _opts) {
        c.dispose();
      }
      _opts.clear();
      for (final opt in tpl.options) {
        _opts.add(TextEditingController(text: opt));
      }
    });
  }

  void _snack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _save() async {
    final partner = ref.read(partnerProvider).valueOrNull;
    if (partner == null) return _snack('Seu par ainda não criou o perfil no app.');
    final nomes = _opts.map((c) => c.text.trim()).where((t) => t.isNotEmpty).toList();
    if (_titulo.text.trim().isEmpty) return _snack('Dê um título.');
    if (nomes.length < _min) return _snack('Preencha de $_min a $_max opções.');

    setState(() => _saving = true);
    final uid = ref.read(authUidProvider);
    final couple = ref.read(coupleProvider).valueOrNull;
    try {
      final id = await ref.read(firestoreServiceProvider).createMatch(MatchModel(
            id: '',
            coupleId: couple?.code ?? '',
            titulo: _titulo.text.trim(),
            criadoPor: uid,
            participantes: [uid, partner.id],
            opcoes: [
              for (final n in nomes) MatchOption(nome: n, votos: {uid: null, partner.id: null}),
            ],
            status: MatchStatus.votando,
            timestampCriacao: DateTime.now(),
          ));

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => MatchVoteScreen(matchId: id)),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        _snack('Erro ao salvar: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nova Decisão 🎲')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Modelos rápidos:',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _templates
                .map((t) => ActionChip(
                      label: Text(t.label, style: const TextStyle(fontWeight: FontWeight.w700)),
                      onPressed: () => _applyTemplate(t),
                    ))
                .toList(),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _titulo,
            decoration: const InputDecoration(labelText: 'Título da votação'),
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < _opts.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _opts[i],
                      decoration: InputDecoration(
                        labelText: 'Opção ${i + 1}',
                      ),
                    ),
                  ),
                  if (_opts.length > _min)
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline),
                      onPressed: () => setState(() => _opts.removeAt(i).dispose()),
                    ),
                ],
              ),
            ),
          if (_opts.length < _max)
            TextButton.icon(
              onPressed: () => setState(() => _opts.add(TextEditingController())),
              icon: const Icon(Icons.add),
              label: const Text('Adicionar opção'),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.favorite),
            label: const Text('Começar a Votar ❤️'),
          ),
        ],
      ),
    );
  }
}
