import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../core/theme.dart';
import '../../models/reminder_model.dart';
import '../../providers/providers.dart';
import '../../services/notification_service.dart';

class _QuickPrompt {
  const _QuickPrompt({
    required this.category,
    required this.emoji,
    required this.label,
    required this.defaultMessage,
    required this.bgColor,
    required this.fgColor,
  });

  final String category;
  final String emoji;
  final String label;
  final String defaultMessage;
  final Color bgColor;
  final Color fgColor;
}

const _quickPrompts = [
  _QuickPrompt(
    category: 'pensamento',
    emoji: '💭',
    label: 'Pensei em você',
    defaultMessage: 'Acabei de parar tudo só para pensar em você 💕',
    bgColor: Color(0xFFFFE4E6),
    fgColor: Color(0xFFBE123C),
  ),
  _QuickPrompt(
    category: 'saudade',
    emoji: '🥺',
    label: 'Tô com saudade',
    defaultMessage: 'Bateu uma saudade apertada do seu abraço agora 🥺❤️',
    bgColor: Color(0xFFF3E8FF),
    fgColor: Color(0xFF7E22CE),
  ),
  _QuickPrompt(
    category: 'musica',
    emoji: '🎵',
    label: 'Ouvi uma música',
    defaultMessage: 'Tocou uma música que me fez lembrar da gente na hora! 🎶',
    bgColor: Color(0xFFE0F2FE),
    fgColor: Color(0xFF0369A1),
  ),
  _QuickPrompt(
    category: 'comida',
    emoji: '🍔',
    label: 'Vi sua comida',
    defaultMessage: 'Vi uma comida que é a sua cara e lembrei de você 😋',
    bgColor: Color(0xFFFEF3C7),
    fgColor: Color(0xFFB45309),
  ),
  _QuickPrompt(
    category: 'risada',
    emoji: '😂',
    label: 'Só você ia rir',
    defaultMessage: 'Vi uma coisa agora que só você ia entender e rir comigo 😂',
    bgColor: Color(0xFFDCFCE7),
    fgColor: Color(0xFF15803D),
  ),
  _QuickPrompt(
    category: 'lugar',
    emoji: '🌅',
    label: 'Queria você aqui',
    defaultMessage: 'Olhei em volta e pensei: queria você aqui do meu lado agora ✨',
    bgColor: Color(0xFFFFEDD5),
    fgColor: Color(0xFFC2410C),
  ),
  _QuickPrompt(
    category: 'beijo',
    emoji: '😘',
    label: 'Beijinho surpresa',
    defaultMessage: 'Passando só para deixar um beijinho surpresa no seu dia 😘💋',
    bgColor: Color(0xFFFCE7F3),
    fgColor: Color(0xFFBE185D),
  ),
];

const _reactionChoices = ['❤️', '🥰', '🥺', '😂', '💋'];

class RemindersScreen extends ConsumerStatefulWidget {
  const RemindersScreen({super.key});

  @override
  ConsumerState<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends ConsumerState<RemindersScreen> {
  String _filter = 'all'; // all, partner, mine
  bool _sending = false;
  bool _showPulse = false;

  Future<void> _sendReminder({
    required String category,
    required String emoji,
    required String message,
    String? photoBase64,
  }) async {
    if (_sending) return;
    final user = ref.read(currentUserProvider).valueOrNull;
    final couple = ref.read(coupleProvider).valueOrNull;
    final partner = ref.read(partnerProvider).valueOrNull;
    if (user == null || couple == null) return;

    setState(() => _sending = true);
    try {
      await ref.read(firestoreServiceProvider).createReminder(
            ReminderModel(
              id: '',
              coupleId: couple.code,
              senderId: user.id,
              senderName: user.nome,
              category: category,
              emoji: emoji,
              message: message.trim(),
              photoBase64: photoBase64,
              createdAt: DateTime.now(),
            ),
          );

      HapticFeedback.mediumImpact();
      if (!mounted) return;
      setState(() => _showPulse = true);
      Future.delayed(const Duration(milliseconds: 1100), () {
        if (mounted) setState(() => _showPulse = false);
      });

      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$emoji Enviado para o mural do casal!'),
          backgroundColor: AppTheme.primaryColor,
          duration: const Duration(seconds: 4),
          action: SnackBarAction(
            label: 'WhatsApp 💬',
            textColor: Colors.white,
            onPressed: () {
              NotificationService.notifyPartnerViaWhatsApp(
                to: partner,
                message: '$emoji Lembrei de você no CASAL L&I: "$message" ❤️',
              );
            },
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao enviar: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _openCustomComposer() {
    final msgCtrl = TextEditingController();
    var selected = _quickPrompts.first;
    File? pickedPhoto;
    bool saving = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          Future<void> pickPhoto(ImageSource source) async {
            final x = await ImagePicker().pickImage(
              source: source,
              imageQuality: 65,
              maxWidth: 960,
              maxHeight: 960,
            );
            if (x != null) {
              setModalState(() => pickedPhoto = File(x.path));
            }
          }

          return Padding(
            padding: EdgeInsets.fromLTRB(20, 18, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFCBD5E1),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Lembrei de Você! 💭❤️',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Conte o que fez seu coração lembrar do seu amor agora',
                    style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),

                  // Categorias
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _quickPrompts.map((p) {
                      final active = p.category == selected.category;
                      return ChoiceChip(
                        label: Text('${p.emoji} ${p.label}'),
                        selected: active,
                        selectedColor: p.bgColor,
                        onSelected: (_) => setModalState(() => selected = p),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),

                  TextField(
                    controller: msgCtrl,
                    maxLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: 'O que te fez lembrar?',
                      hintText: selected.defaultMessage,
                    ),
                  ),
                  const SizedBox(height: 12),

                  if (pickedPhoto != null) ...[
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.file(
                            pickedPhoto!,
                            height: 160,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: CircleAvatar(
                            radius: 16,
                            backgroundColor: Colors.black54,
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              icon: const Icon(Icons.close, size: 18, color: Colors.white),
                              onPressed: () => setModalState(() => pickedPhoto = null),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                  ],

                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => pickPhoto(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library_outlined, size: 18),
                          label: const Text('Galeria'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => pickPhoto(ImageSource.camera),
                          icon: const Icon(Icons.camera_alt_outlined, size: 18),
                          label: const Text('Câmera'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  FilledButton.icon(
                    onPressed: saving
                        ? null
                        : () async {
                            setModalState(() => saving = true);
                            String? photoB64;
                            if (pickedPhoto != null) {
                              final bytes = await pickedPhoto!.readAsBytes();
                              photoB64 = base64Encode(bytes);
                            }
                            final finalMsg = msgCtrl.text.trim().isEmpty
                                ? selected.defaultMessage
                                : msgCtrl.text.trim();
                            if (ctx.mounted) Navigator.pop(ctx);
                            await _sendReminder(
                              category: selected.category,
                              emoji: selected.emoji,
                              message: finalMsg,
                              photoBase64: photoB64,
                            );
                          },
                    icon: saving
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Icon(Icons.favorite),
                    label: const Text('Enviar "Lembrei de Você" 💭'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _formatRelativeTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inSeconds < 60) return 'Agora mesmo';
    if (diff.inMinutes < 60) return 'Há ${diff.inMinutes} min';
    if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
      return 'Hoje às ${DateFormat('HH:mm').format(dt)}';
    }
    final yesterday = now.subtract(const Duration(days: 1));
    if (dt.year == yesterday.year && dt.month == yesterday.month && dt.day == yesterday.day) {
      return 'Ontem às ${DateFormat('HH:mm').format(dt)}';
    }
    return DateFormat('dd/MM/yyyy às HH:mm').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final uid = ref.watch(authUidProvider);
    final remindersAsync = ref.watch(remindersProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Lembrei de Você 💭')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _sending ? null : _openCustomComposer,
        icon: const Icon(Icons.edit_note_rounded),
        label: const Text('Escrever / Foto'),
      ),
      body: Stack(
        children: [
          remindersAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Erro: $e')),
            data: (all) {
              final now = DateTime.now();
              final todayCount = all
                  .where((r) =>
                      r.createdAt.year == now.year &&
                      r.createdAt.month == now.month &&
                      r.createdAt.day == now.day)
                  .length;

              final filtered = all.where((r) {
                if (_filter == 'partner') return r.senderId != uid;
                if (_filter == 'mine') return r.senderId == uid;
                return true;
              }).toList();

              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
                children: [
                  // Banner de Resumo + Botão Gigante de 1 Toque
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFFFF1F2), Color(0xFFFFE4E6)],
                      ),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: const Color(0xFFFECDD3), width: 1.5),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: const Text('💞', style: TextStyle(fontSize: 22)),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    todayCount == 0
                                        ? 'Ainda ninguém mandou hoje!'
                                        : 'Hoje vocês lembraram um do outro $todayCount ${todayCount == 1 ? 'vez' : 'vezes'}!',
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF9F1239),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Total no mural do amor: ${all.length} lembranças ✨',
                                    style: const TextStyle(fontSize: 12, color: Color(0xFFBE123C)),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Toque rápido para avisar agora:',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF9F1239),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _quickPrompts.map((p) {
                            return ActionChip(
                              avatar: Text(p.emoji, style: const TextStyle(fontSize: 15)),
                              label: Text(
                                p.label,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: p.fgColor,
                                ),
                              ),
                              backgroundColor: Colors.white,
                              side: BorderSide(color: p.fgColor.withOpacity(0.25)),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              onPressed: _sending
                                  ? null
                                  : () => _sendReminder(
                                        category: p.category,
                                        emoji: p.emoji,
                                        message: p.defaultMessage,
                                      ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Filtros do mural
                  Row(
                    children: [
                      const Text(
                        'Mural de Lembranças',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF1E293B)),
                      ),
                      const Spacer(),
                      _FilterPill(
                        label: 'Todas',
                        selected: _filter == 'all',
                        onTap: () => setState(() => _filter = 'all'),
                      ),
                      const SizedBox(width: 6),
                      _FilterPill(
                        label: 'Do Amor ❤️',
                        selected: _filter == 'partner',
                        onTap: () => setState(() => _filter = 'partner'),
                      ),
                      const SizedBox(width: 6),
                      _FilterPill(
                        label: 'Minhas',
                        selected: _filter == 'mine',
                        onTap: () => setState(() => _filter = 'mine'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  if (filtered.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(32),
                      alignment: Alignment.center,
                      child: Column(
                        children: [
                          Icon(Icons.cloud_queue_rounded, size: 54, color: Colors.grey.shade400),
                          const SizedBox(height: 12),
                          const Text(
                            'Nenhuma lembrança por aqui ainda.\nToque em um dos botões acima ou escreva com foto para surpreender seu amor! 💭❤️',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13.5, color: Color(0xFF64748B), height: 1.4),
                          ),
                        ],
                      ),
                    )
                  else
                    for (final r in filtered)
                      _ReminderCard(
                        reminder: r,
                        currentUid: uid,
                        timeLabel: _formatRelativeTime(r.createdAt),
                      ),
                ],
              );
            },
          ),

          // Animação sutil de pulso de corações ao enviar
          if (_showPulse)
            IgnorePointer(
              child: Center(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.4, end: 1.3),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.elasticOut,
                  builder: (_, val, child) => Opacity(
                    opacity: (1.35 - val).clamp(0.0, 1.0),
                    child: Transform.scale(scale: val, child: child),
                  ),
                  child: const Text('💭❤️', style: TextStyle(fontSize: 72)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primaryColor : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : const Color(0xFF475569),
          ),
        ),
      ),
    );
  }
}

class _ReminderCard extends ConsumerWidget {
  const _ReminderCard({
    required this.reminder,
    required this.currentUid,
    required this.timeLabel,
  });

  final ReminderModel reminder;
  final String currentUid;
  final String timeLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isMe = reminder.senderId == currentUid;
    final myReaction = reminder.reactions[currentUid];

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: isMe ? const Color(0xFFE2E8F0) : const Color(0xFFFECDD3),
          width: isMe ? 1 : 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cabeçalho
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: isMe ? const Color(0xFFF1F5F9) : const Color(0xFFFFF1F2),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Center(
                    child: Text(reminder.emoji, style: const TextStyle(fontSize: 22)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isMe ? 'Você lembrou do seu amor' : '${reminder.senderName} lembrou de você ❤️',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: isMe ? const Color(0xFF334155) : const Color(0xFFBE123C),
                        ),
                      ),
                      Text(
                        timeLabel,
                        style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                      ),
                    ],
                  ),
                ),
                if (isMe)
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 19, color: Color(0xFF94A3B8)),
                    tooltip: 'Excluir lembrança',
                    onPressed: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Apagar lembrança?'),
                          content: const Text('Ela será removida do mural do casal.'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
                            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Apagar')),
                          ],
                        ),
                      );
                      if (confirm == true) {
                        await ref.read(firestoreServiceProvider).deleteReminder(reminder.id);
                      }
                    },
                  ),
              ],
            ),

            const SizedBox(height: 12),

            // Mensagem
            if (reminder.message.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: isMe ? const Color(0xFFF8FAFC) : const Color(0xFFFFF7F8),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  reminder.message,
                  style: const TextStyle(fontSize: 14.5, height: 1.45, color: Color(0xFF1E293B)),
                ),
              ),

            // Foto opcional
            if (reminder.photoBase64 != null && reminder.photoBase64!.isNotEmpty) ...[
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () => _showPhotoModal(context, reminder.photoBase64!),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.memory(
                    base64Decode(
                      reminder.photoBase64!.contains(',')
                          ? reminder.photoBase64!.split(',').last
                          : reminder.photoBase64!,
                    ),
                    height: 190,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ],

            const SizedBox(height: 12),

            // Reações em 1 toque
            Row(
              children: [
                for (final emoji in _reactionChoices)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        ref.read(firestoreServiceProvider).reactToReminder(
                              reminderId: reminder.id,
                              uid: currentUid,
                              emoji: emoji,
                            );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: myReaction == emoji
                              ? const Color(0xFFFFE4E6)
                              : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: myReaction == emoji
                                ? AppTheme.primaryColor
                                : const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: Text(emoji, style: const TextStyle(fontSize: 15)),
                      ),
                    ),
                  ),
                const Spacer(),
                if (reminder.reactions.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF1F2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      reminder.reactions.values.join(' '),
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showPhotoModal(BuildContext context, String b64) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            InteractiveViewer(
              child: Image.memory(
                base64Decode(b64.contains(',') ? b64.split(',').last : b64),
                fit: BoxFit.contain,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, color: Colors.white, size: 28),
              onPressed: () => Navigator.pop(ctx),
            ),
          ],
        ),
      ),
    );
  }
}
