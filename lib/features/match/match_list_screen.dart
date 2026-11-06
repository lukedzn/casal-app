import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../providers/providers.dart';
import 'match_create_screen.dart';
import 'match_vote_screen.dart';

class MatchListScreen extends ConsumerWidget {
  const MatchListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final matches = ref.watch(matchesProvider);
    final uid = ref.watch(authUidProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Decisor de rolês')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const MatchCreateScreen()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Nova decisão'),
      ),
      body: matches.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Erro: $e')),
        data: (list) {
          if (list.isEmpty) return const Center(child: Text('Nenhuma decisão ainda 🍕'));
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
            itemCount: list.length,
            itemBuilder: (_, i) {
              final m = list[i];
              final done = m.status == MatchStatus.concluido;
              final waiting = !done && m.proximaOpcaoPendente(uid) == -1;
              return Card(
                child: ListTile(
                  leading: Icon(done
                      ? (m.resultadoVencedor != null ? Icons.favorite : Icons.heart_broken_outlined)
                      : Icons.how_to_vote_outlined),
                  title: Text(m.titulo),
                  subtitle: Text(done
                      ? (m.resultadoVencedor != null ? 'Match: ${m.resultadoVencedor}' : 'Sem match')
                      : waiting
                          ? 'Aguardando o outro votar'
                          : 'Sua vez de votar'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => MatchVoteScreen(matchId: m.id)),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
