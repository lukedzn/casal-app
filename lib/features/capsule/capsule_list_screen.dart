import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../models/capsule_model.dart';
import '../../providers/providers.dart';
import 'capsule_create_screen.dart';

class CapsuleListScreen extends ConsumerStatefulWidget {
  const CapsuleListScreen({super.key});

  @override
  ConsumerState<CapsuleListScreen> createState() => _CapsuleListScreenState();
}

class _CapsuleListScreenState extends ConsumerState<CapsuleListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    // Atualiza a tela a cada 5 segundos para que envelopes com horário
    // destranquem automaticamente em tempo real sem precisar reabrir o app!
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final uid = ref.watch(authUidProvider);
    final allCapsulesAsync = ref.watch(coupleCapsulesProvider);
    final couple = ref.watch(coupleProvider).valueOrNull;
    final partner = ref.watch(partnerProvider).valueOrNull;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CapsuleCreateScreen()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Novo Envelope'),
      ),
      body: Column(
        children: [
          Material(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              labelColor: AppTheme.primaryColor,
              unselectedLabelColor: const Color(0xFF64748B),
              indicatorColor: AppTheme.primaryColor,
              indicatorWeight: 3,
              labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              tabs: const [
                Tab(text: 'Para Você 📬'),
                Tab(text: 'Enviados 💌'),
                Tab(text: 'Favoritas ⭐'),
              ],
            ),
          ),
          // Banner de Pareamento (se parceiro ainda não entrou)
          if (couple != null && partner == null)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF1F2),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFECDD3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.favorite, color: AppTheme.primaryColor, size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Aguardando seu amor conectar ❤️',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Color(0xFF9F1239)),
                        ),
                        Text(
                          'Envie o código ${couple.code} para ele(a)',
                          style: const TextStyle(fontSize: 12, color: Color(0xFFBE123C)),
                        ),
                      ],
                    ),
                  ),
                  FilledButton(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: couple.code));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Código "${couple.code}" copiado!')),
                      );
                    },
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                    child: const Text('Copiar'),
                  ),
                ],
              ),
            ),

          Expanded(
            child: allCapsulesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Erro: $e')),
              data: (all) {
                final recebidos = all.where((c) => c.idDestinatario == uid).toList();
                final enviados = all.where((c) => c.idRemetente == uid).toList();
                final favoritas = all.where((c) => c.isFavorite).toList();

                return TabBarView(
                  controller: _tabController,
                  children: [
                    // Aba 1: Recebidos
                    _buildCapsuleList(
                      list: recebidos,
                      isReceived: true,
                      emptyMessage: 'Você ainda não recebeu nenhum envelope.\nQue tal avisar seu amor? 💌',
                    ),
                    // Aba 2: Enviados
                    _buildCapsuleList(
                      list: enviados,
                      isReceived: false,
                      emptyMessage: 'Você ainda não enviou nenhum envelope surpresa.\nToque em "Novo Envelope" abaixo!',
                    ),
                    // Aba 3: Favoritas
                    _buildFavoritesList(
                      list: favoritas,
                      currentUid: uid,
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCapsuleList({
    required List<CapsuleModel> list,
    required bool isReceived,
    required String emptyMessage,
  }) {
    if (list.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.mail_outline, size: 56, color: Colors.grey.shade400),
              const SizedBox(height: 16),
              Text(
                emptyMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, color: Color(0xFF64748B), height: 1.4),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
      itemCount: list.length,
      itemBuilder: (_, i) => _CapsuleCard(
        capsule: list[i],
        isReceived: isReceived,
      ),
    );
  }

  Widget _buildFavoritesList({
    required List<CapsuleModel> list,
    required String currentUid,
  }) {
    if (list.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFFDE68A), width: 2),
                ),
                child: const Icon(Icons.star_rounded, size: 40, color: Color(0xFFD97706)),
              ),
              const SizedBox(height: 16),
              const Text(
                'Nenhuma mensagem favoritada ainda',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Toque na estrelinha ⭐ em qualquer envelope especial para salvá-lo aqui junto com a data e hora exata em que foi enviado!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.4),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
      itemCount: list.length,
      itemBuilder: (_, i) => _FavoriteCapsuleCard(
        capsule: list[i],
        currentUid: currentUid,
      ),
    );
  }
}

class _CapsuleCard extends ConsumerWidget {
  const _CapsuleCard({required this.capsule, required this.isReceived});

  final CapsuleModel capsule;
  final bool isReceived;

  String _formatTimeLeft(DateTime target) {
    final diff = target.difference(DateTime.now());
    if (diff.isNegative) return 'Chegou a hora!';
    if (diff.inDays > 0) {
      return '${diff.inDays}d ${diff.inHours % 24}h restantes';
    }
    if (diff.inHours > 0) {
      return '${diff.inHours}h ${diff.inMinutes % 60}m restantes';
    }
    if (diff.inMinutes > 0) {
      return '${diff.inMinutes} minuto${diff.inMinutes > 1 ? 's' : ''}';
    }
    return '${diff.inSeconds} segundos';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = capsule.statusEfetivo;
    final locked = status == CapsuleStatus.bloqueado;
    final isRead = status == CapsuleStatus.lido;
    final isDate = capsule.desbloqueioData != null;

    Color badgeColor;
    IconData leadingIcon;
    String statusTitle;
    String statusSubtitle;

    if (locked) {
      badgeColor = const Color(0xFFD97706); // Amber
      leadingIcon = Icons.lock_clock_outlined;
      statusTitle = 'Envelope Trancado 🔒';
      if (isDate) {
        statusSubtitle = 'Abre em ${DateFormat('dd/MM às HH:mm').format(capsule.desbloqueioData!)} • ${_formatTimeLeft(capsule.desbloqueioData!)}';
      } else {
        statusSubtitle = 'Condição: "${capsule.desbloqueioTag}"';
      }
    } else if (isRead) {
      badgeColor = const Color(0xFF10B981); // Emerald
      leadingIcon = Icons.mark_email_read_outlined;
      statusTitle = 'Envelope Aberto 💌';
      statusSubtitle = isDate
          ? 'Liberado em ${DateFormat('dd/MM/yyyy').format(capsule.desbloqueioData!)}'
          : 'Liberado na condição: "${capsule.desbloqueioTag}"';
    } else {
      // Liberado / Disponível para abrir!
      badgeColor = AppTheme.primaryColor;
      leadingIcon = Icons.mark_email_unread_outlined;
      statusTitle = 'Pronto para Abrir! ✨';
      statusSubtitle = isDate
          ? 'O momento chegou! Liberado às ${DateFormat('HH:mm').format(capsule.desbloqueioData!)}'
          : 'A condição "${capsule.desbloqueioTag}" foi liberada!';
    }

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: !locked && !isRead ? AppTheme.primaryColor.withOpacity(0.5) : const Color(0xFFE2E8F0),
          width: !locked && !isRead ? 1.8 : 1,
        ),
      ),
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          if (isReceived) {
            if (locked) {
              _showLockedDialog(context);
            } else {
              _abrir(context, ref);
            }
          } else {
            _showSentInfoDialog(context);
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: badgeColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Center(
                      child: Icon(leadingIcon, color: badgeColor, size: 24),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          statusTitle,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: badgeColor,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          statusSubtitle,
                          style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), height: 1.3),
                        ),
                      ],
                    ),
                  ),
                  // Botão de Favoritar
                  IconButton(
                    icon: Icon(
                      capsule.isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
                      color: capsule.isFavorite ? const Color(0xFFF59E0B) : const Color(0xFF94A3B8),
                      size: 26,
                    ),
                    tooltip: capsule.isFavorite ? 'Remover dos favoritos' : 'Favoritar mensagem ⭐',
                    onPressed: () async {
                      final novoValor = !capsule.isFavorite;
                      await ref.read(firestoreServiceProvider).toggleCapsuleFavorite(capsule.id, novoValor);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(novoValor ? 'Mensagem favoritada! ⭐' : 'Removida dos favoritos'),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(height: 1, color: Color(0xFFF1F5F9)),
              const SizedBox(height: 12),

              // Barra inferior de botões de ação
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Enviada em ${DateFormat('dd/MM/yyyy às HH:mm').format(capsule.timestampCriacao)}',
                    style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8), fontWeight: FontWeight.w500),
                  ),
                  if (isReceived) ...[
                    if (locked && !isDate)
                      FilledButton.tonal(
                        onPressed: () => _liberarTag(context, ref),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                        child: const Text('Liberar Agora'),
                      )
                    else if (locked && isDate)
                      OutlinedButton.icon(
                        onPressed: () => _showLockedDialog(context),
                        icon: const Icon(Icons.timer_outlined, size: 14),
                        label: const Text('Ver Horário'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          textStyle: const TextStyle(fontSize: 12),
                        ),
                      )
                    else
                      FilledButton.icon(
                        onPressed: () => _abrir(context, ref),
                        icon: const Icon(Icons.favorite, size: 14),
                        label: Text(isRead ? 'Ler de Novo' : 'Abrir Envelope 💌'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.primaryColor,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                        ),
                      ),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: isRead ? const Color(0xFFECFDF5) : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        isRead ? '✓ Seu amor já leu' : '⏳ Aguardando abertura',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isRead ? const Color(0xFF059669) : const Color(0xFF64748B),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showLockedDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Row(
          children: [
            Icon(Icons.lock_clock, color: Color(0xFFD97706)),
            SizedBox(width: 8),
            Text('Envelope Trancado'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Este envelope foi preparado com muito carinho pelo seu amor e está lacrado a sete chaves!',
              style: TextStyle(fontSize: 14, color: Color(0xFF334155), height: 1.4),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Data e Horário de Abertura:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF92400E))),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat('dd/MM/yyyy às HH:mm').format(capsule.desbloqueioData!),
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF78350F)),
                  ),
                  const SizedBox(height: 4),
                  Text('Faltam: ${_formatTimeLeft(capsule.desbloqueioData!)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFFB45309))),
                ],
              ),
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Vou esperar! ❤️'),
          ),
        ],
      ),
    );
  }

  void _showSentInfoDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('💌 Envelope que você enviou'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(capsule.regraTexto, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
            const SizedBox(height: 8),
            Text(
              'Enviado em ${DateFormat('dd/MM/yyyy às HH:mm').format(capsule.timestampCriacao)}',
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 12),
            Text(
              'Status: ${capsule.status == CapsuleStatus.lido ? "Seu amor já abriu e leu essa cartinha! ❤️" : "Ainda está guardado esperando o momento certo."}',
              style: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fechar')),
        ],
      ),
    );
  }

  Future<void> _liberarTag(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Liberar envelope?'),
        content: Text('"${capsule.desbloqueioTag}"\n\nEssa situação está acontecendo agora?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Ainda não')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Sim, abrir!')),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(firestoreServiceProvider).setCapsuleStatus(capsule.id, CapsuleStatus.disponivel);
    }
  }

  Future<void> _abrir(BuildContext context, WidgetRef ref) async {
    final fs = ref.read(firestoreServiceProvider);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            const Icon(Icons.mark_email_read, color: AppTheme.primaryColor),
            const SizedBox(width: 8),
            const Expanded(child: Text('💌 Para Você')),
            IconButton(
              icon: Icon(
                capsule.isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
                color: capsule.isFavorite ? const Color(0xFFF59E0B) : const Color(0xFF94A3B8),
                size: 26,
              ),
              tooltip: 'Favoritar',
              onPressed: () async {
                await fs.toggleCapsuleFavorite(capsule.id, !capsule.isFavorite);
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Enviada em ${DateFormat('dd/MM/yyyy às HH:mm').format(capsule.timestampCriacao)}',
                  style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8), fontStyle: FontStyle.italic),
                ),
              ),
              if (capsule.regraTexto.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    capsule.regraTexto,
                    style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontStyle: FontStyle.italic),
                  ),
                ),
              if (capsule.tipo == CapsuleType.imagem)
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: capsule.conteudo.startsWith('http')
                      ? Image.network(capsule.conteudo, fit: BoxFit.contain)
                      : Image.memory(
                          base64Decode(
                            capsule.conteudo.contains(',')
                                ? capsule.conteudo.split(',').last
                                : capsule.conteudo,
                          ),
                          fit: BoxFit.contain,
                        ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7F8),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFFFE4E6)),
                  ),
                  child: SelectableText(
                    capsule.conteudo,
                    style: const TextStyle(fontSize: 16, height: 1.5, color: Color(0xFF1E293B)),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Guardar no Coração ❤️'),
          ),
        ],
      ),
    );
    if (capsule.status != CapsuleStatus.lido) {
      await fs.setCapsuleStatus(capsule.id, CapsuleStatus.lido);
    }
  }
}

/// Card de exibição especial para a Aba de Mensagens Favoritadas ⭐
class _FavoriteCapsuleCard extends ConsumerWidget {
  const _FavoriteCapsuleCard({
    required this.capsule,
    required this.currentUid,
  });

  final CapsuleModel capsule;
  final String currentUid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isMe = capsule.idRemetente == currentUid;
    final isLocked = capsule.statusEfetivo == CapsuleStatus.bloqueado;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFFFDE68A), width: 1.5),
      ),
      margin: const EdgeInsets.only(bottom: 16),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFFBEB), Color(0xFFFFFFFF)],
          ),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cabeçalho da Favorita
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.star_rounded, color: Color(0xFFD97706), size: 16),
                      SizedBox(width: 4),
                      Text(
                        'Favorita',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFB45309),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isMe ? const Color(0xFFF1F5F9) : const Color(0xFFFFE4E6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    isMe ? 'De você' : 'Do seu Amor ❤️',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isMe ? const Color(0xFF475569) : const Color(0xFFBE123C),
                    ),
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 28),
                  tooltip: 'Remover dos favoritos',
                  onPressed: () async {
                    await ref.read(firestoreServiceProvider).toggleCapsuleFavorite(capsule.id, false);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Removida dos favoritos ⭐'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Data e Hora de Envio em destaque
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.calendar_month_outlined, size: 16, color: Color(0xFF64748B)),
                  const SizedBox(width: 8),
                  Text(
                    'Enviada em: ',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                  ),
                  Text(
                    DateFormat('dd/MM/yyyy às HH:mm').format(capsule.timestampCriacao),
                    style: const TextStyle(fontSize: 12, color: Color(0xFF0F172A), fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Conteúdo do envelope
            if (isLocked) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.lock_clock, color: Color(0xFFD97706), size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Envelope ainda lacrado 🔒',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF78350F)),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            capsule.regraTexto,
                            style: const TextStyle(fontSize: 12, color: Color(0xFF92400E)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (capsule.tipo == CapsuleType.imagem) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: capsule.conteudo.startsWith('http')
                    ? Image.network(capsule.conteudo, height: 180, width: double.infinity, fit: BoxFit.cover)
                    : Image.memory(
                        base64Decode(
                          capsule.conteudo.contains(',')
                              ? capsule.conteudo.split(',').last
                              : capsule.conteudo,
                        ),
                        height: 180,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
              ),
            ] else ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7F8),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFFFE4E6)),
                ),
                child: Text(
                  capsule.conteudo,
                  style: const TextStyle(fontSize: 15, height: 1.45, color: Color(0xFF1E293B)),
                ),
              ),
            ],

            const SizedBox(height: 12),

            // Rodapé com botão de abrir em tela cheia / reler
            if (!isLocked)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => _abrirVisualizacao(context),
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: const Text('Ver Cartinha Completa'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _abrirVisualizacao(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Row(
          children: [
            Icon(Icons.star_rounded, color: Color(0xFFF59E0B)),
            SizedBox(width: 8),
            Text('⭐ Mensagem Favorita'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Enviada em: ${DateFormat('dd/MM/yyyy às HH:mm').format(capsule.timestampCriacao)}',
                style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              if (capsule.tipo == CapsuleType.imagem)
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: capsule.conteudo.startsWith('http')
                      ? Image.network(capsule.conteudo, fit: BoxFit.contain)
                      : Image.memory(
                          base64Decode(
                            capsule.conteudo.contains(',')
                                ? capsule.conteudo.split(',').last
                                : capsule.conteudo,
                          ),
                          fit: BoxFit.contain,
                        ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7F8),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFFFE4E6)),
                  ),
                  child: SelectableText(
                    capsule.conteudo,
                    style: const TextStyle(fontSize: 16, height: 1.5, color: Color(0xFF1E293B)),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fechar'),
          ),
        ],
      ),
    );
  }
}
