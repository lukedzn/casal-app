import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../models/capsule_model.dart';
import '../../providers/providers.dart';
import 'capsule_create_screen.dart';

class CapsuleListScreen extends ConsumerWidget {
  const CapsuleListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final capsules = ref.watch(capsulesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Seus envelopes')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CapsuleCreateScreen()),
        ),
        icon: const Icon(Icons.edit_outlined),
        label: const Text('Novo envelope'),
      ),
      body: capsules.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Erro: $e')),
        data: (list) {
          if (list.isEmpty) {
            return const Center(child: Text('Nenhum envelope ainda 💌'));
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
            itemCount: list.length,
            itemBuilder: (_, i) => _CapsuleTile(capsule: list[i]),
          );
        },
      ),
    );
  }
}

class _CapsuleTile extends ConsumerWidget {
  const _CapsuleTile({required this.capsule});

  final CapsuleModel capsule;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = capsule.statusEfetivo;
    final locked = status == CapsuleStatus.bloqueado;

    return Card(
      child: ListTile(
        leading: Icon(
          locked
              ? Icons.lock
              : status == CapsuleStatus.lido
                  ? Icons.mark_email_read_outlined
                  : Icons.mail_outline,
        ),
        title: Text(locked
            ? 'Envelope bloqueado'
            : status == CapsuleStatus.lido
                ? 'Envelope aberto'
                : 'Envelope liberado'),
        subtitle: Text(capsule.regraTexto), // nunca mostra o conteúdo se bloqueado
        trailing: locked && capsule.desbloqueioTag != null
            ? TextButton(onPressed: () => _liberar(context, ref), child: const Text('Liberar'))
            : null,
        onTap: locked ? null : () => _abrir(context, ref),
      ),
    );
  }

  Future<void> _liberar(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Liberar envelope?'),
        content: Text('"${capsule.desbloqueioTag}"\n\nEssa situação está acontecendo agora?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Ainda não')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Sim, abrir')),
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
        title: const Text('💌 Para você'),
        content: SingleChildScrollView(
          child: capsule.tipo == CapsuleType.imagem
              ? Image.network(capsule.conteudo, fit: BoxFit.contain)
              : SelectableText(capsule.conteudo),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fechar'))],
      ),
    );
    if (capsule.statusEfetivo != CapsuleStatus.lido) {
      await fs.setCapsuleStatus(capsule.id, CapsuleStatus.lido);
    }
  }
}
