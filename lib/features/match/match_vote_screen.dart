import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../models/match_model.dart';
import '../../providers/providers.dart';

class MatchVoteScreen extends ConsumerStatefulWidget {
  const MatchVoteScreen({super.key, required this.matchId});

  final String matchId;

  @override
  ConsumerState<MatchVoteScreen> createState() => _MatchVoteScreenState();
}

class _MatchVoteScreenState extends ConsumerState<MatchVoteScreen> {
  late final Stream<MatchModel?> _stream;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // Stream criado uma única vez (evita reassinar a cada rebuild).
    _stream = ref.read(firestoreServiceProvider).streamMatch(widget.matchId);
  }

  Future<void> _vote(int index, bool value) async {
    setState(() => _busy = true);
    try {
      await ref.read(firestoreServiceProvider).vote(
            matchId: widget.matchId,
            optionIndex: index,
            uid: ref.read(authUidProvider),
            value: value,
          );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = ref.watch(authUidProvider);
    return StreamBuilder<MatchModel?>(
      stream: _stream,
      builder: (context, snap) {
        if (snap.hasError) {
          return Scaffold(appBar: AppBar(), body: Center(child: Text('Erro: ${snap.error}')));
        }
        final match = snap.data;
        if (match == null) {
          return Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator()));
        }

        // Match aparece para os dois ao mesmo tempo (status vem do Firestore).
        if (match.status == MatchStatus.concluido) {
          return _ResultView(winner: match.resultadoVencedor, titulo: match.titulo);
        }

        final idx = match.proximaOpcaoPendente(uid);
        return Scaffold(
          appBar: AppBar(title: Text(match.titulo)),
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: idx == -1
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text('Você já votou em tudo.\nAguardando o outro votar...',
                            textAlign: TextAlign.center),
                      ],
                    ),
                  )
                : Column(
                    children: [
                      LinearProgressIndicator(value: match.votosFeitos(uid) / match.opcoes.length),
                      const SizedBox(height: 8),
                      Text('${match.votosFeitos(uid) + 1} de ${match.opcoes.length}'),
                      Expanded(
                        child: Center(
                          child: Text(
                            match.opcoes[idx].nome,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineLarge,
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _busy ? null : () => _vote(idx, false),
                              icon: const Icon(Icons.close),
                              label: const Text('Não'),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _busy ? null : () => _vote(idx, true),
                              icon: const Icon(Icons.favorite),
                              label: const Text('Sim'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }
}

class _ResultView extends StatelessWidget {
  const _ResultView({required this.winner, required this.titulo});

  final String? winner;
  final String titulo;

  @override
  Widget build(BuildContext context) {
    final matched = winner != null;
    return Scaffold(
      appBar: AppBar(title: Text(titulo)),
      body: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.6, end: 1),
          duration: const Duration(milliseconds: 600),
          curve: Curves.elasticOut,
          builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  matched ? Icons.favorite : Icons.heart_broken_outlined,
                  size: 96,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  matched ? 'É um Match!' : 'Sem match dessa vez',
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 12),
                Text(
                  matched ? winner! : 'Vocês não curtiram a mesma opção. Criem outra rodada!',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 32),
                FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Voltar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
