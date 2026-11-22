import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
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
      appBar: AppBar(title: const Text('Decisor de Rolês 🎲')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const MatchCreateScreen()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Nova Decisão'),
      ),
      body: matches.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Erro: $e')),
        data: (list) {
          if (list.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF1F2),
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFFFECDD3), width: 2),
                      ),
                      child: const Center(child: Text('🍕', style: TextStyle(fontSize: 36))),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Nenhuma decisão ainda!',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF1E293B)),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Em dúvida sobre o que comer, qual filme assistir ou onde passear?\nCrie uma rodada e descubra o Match do casal! 💕',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13.5, color: Color(0xFF64748B), height: 1.4),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
            itemCount: list.length,
            itemBuilder: (_, i) {
              final m = list[i];
              final done = m.status == MatchStatus.concluido;
              final waiting = !done && m.proximaOpcaoPendente(uid) == -1;
              final hasWinner = done && m.resultadoVencedor != null;

              Color accentColor;
              String statusBadge;
              IconData icon;

              if (hasWinner) {
                accentColor = const Color(0xFF10B981);
                statusBadge = '💕 Match: ${m.resultadoVencedor}';
                icon = Icons.favorite_rounded;
              } else if (done) {
                accentColor = const Color(0xFF64748B);
                statusBadge = 'Sem match dessa vez';
                icon = Icons.heart_broken_outlined;
              } else if (waiting) {
                accentColor = const Color(0xFFD97706);
                statusBadge = '⏳ Aguardando seu amor votar';
                icon = Icons.hourglass_top_rounded;
              } else {
                accentColor = AppTheme.primaryColor;
                statusBadge = '🔥 Sua vez de votar!';
                icon = Icons.how_to_vote_rounded;
              }

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: (!done && !waiting)
                        ? AppTheme.primaryColor.withOpacity(0.5)
                        : const Color(0xFFE2E8F0),
                    width: (!done && !waiting) ? 1.8 : 1,
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => MatchVoteScreen(matchId: m.id)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: accentColor.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(icon, color: accentColor, size: 24),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                m.titulo,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                statusBadge,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: accentColor,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${m.opcoes.length} opções • ${DateFormat('dd/MM às HH:mm').format(m.timestampCriacao)}',
                                style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 20, color: Color(0xFF94A3B8)),
                          tooltip: 'Excluir',
                          onPressed: () async {
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('Excluir decisão?'),
                                content: Text('Deseja remover "${m.titulo}"?'),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
                                  FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Excluir')),
                                ],
                              ),
                            );
                            if (ok == true) {
                              await ref.read(firestoreServiceProvider).deleteMatch(m.id);
                            }
                          },
                        ),
                      ],
                    ),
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
