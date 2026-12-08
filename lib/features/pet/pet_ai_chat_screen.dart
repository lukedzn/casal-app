import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme.dart';
import '../../models/pet_ai_message_model.dart';
import '../../models/pet_model.dart';
import '../../providers/providers.dart';

/// Chat com o Pet IA — conversa offline (cérebro por regras, sem API
/// externa) e botões rápidos que executam o cuidado de verdade.
class PetAiChatScreen extends ConsumerStatefulWidget {
  const PetAiChatScreen({super.key, required this.pet});

  final PetModel pet;

  @override
  ConsumerState<PetAiChatScreen> createState() => _PetAiChatScreenState();
}

class _PetAiChatScreenState extends ConsumerState<PetAiChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _typing = false;
  bool _busyCare = false;

  static const _suggestions = [
    'Tô com fome? 🍓',
    'Vamos brincar? 🎮',
    'Me dá uma ideia de encontro 💡',
    'Me conta uma piada 😂',
    'Como você está? 🐾',
  ];

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _controller.text).trim();
    if (text.isEmpty || _typing) return;
    final user = ref.read(currentUserProvider).valueOrNull;
    final couple = ref.read(coupleProvider).valueOrNull;
    if (user == null || couple == null) return;

    _controller.clear();
    setState(() => _typing = true);
    _scrollToBottom();
    try {
      // Pausa dramática: o pet "digita" antes de responder.
      await Future.delayed(const Duration(milliseconds: 700));
      await ref.read(firestoreServiceProvider).sendPetAiMessage(
            coupleId: couple.code,
            uid: user.id,
            userName: user.nome,
            text: text,
          );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _typing = false);
      _scrollToBottom();
    }
  }

  /// Executa um cuidado sugerido pelo pet, reutilizando exatamente
  /// a mesma assinatura de `interactWithPet` da tela do pet.
  Future<void> _quickCare(String action) async {
    if (_busyCare) return;
    final user = ref.read(currentUserProvider).valueOrNull;
    final couple = ref.read(coupleProvider).valueOrNull;
    if (user == null || couple == null) return;
    final pet = widget.pet;

    setState(() => _busyCare = true);
    try {
      switch (action) {
        case 'feed':
          await ref.read(firestoreServiceProvider).interactWithPet(
                coupleId: couple.code,
                uid: user.id,
                userName: user.nome,
                actionText: 'deu um moranguinho via chat',
                emoji: '🍓',
                hungerDelta: 28,
                happinessDelta: 6,
                hygieneDelta: -4,
                xpGain: 15,
                coinsDelta: 5,
              );
          break;
        case 'play':
          await ref.read(firestoreServiceProvider).interactWithPet(
                coupleId: couple.code,
                uid: user.id,
                userName: user.nome,
                actionText: 'brincou com ${pet.name} no chat',
                emoji: '🎮',
                happinessDelta: 25,
                energyDelta: -5,
                xpGain: 15,
                coinsDelta: 5,
              );
          break;
        case 'bath':
          await ref.read(firestoreServiceProvider).interactWithPet(
                coupleId: couple.code,
                uid: user.id,
                userName: user.nome,
                actionText: 'deu um banho cheiroso via chat',
                emoji: '🫧',
                hygieneDelta: 42,
                happinessDelta: 10,
                energyDelta: -4,
                xpGain: 15,
                coinsDelta: 5,
              );
          break;
        case 'sleep':
          await ref.read(firestoreServiceProvider).interactWithPet(
                coupleId: couple.code,
                uid: user.id,
                userName: user.nome,
                actionText: 'colocou ${pet.name} para dormir',
                emoji: '💤',
                energyDelta: 10,
                xpGain: 10,
                coinsDelta: 3,
                setSleeping: true,
              );
          break;
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${pet.name} adorou! 💕 +XP e +moedinhas')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _busyCare = false);
    }
  }

  String _careLabel(String action) {
    switch (action) {
      case 'feed':
        return 'Alimentar 🍓';
      case 'play':
        return 'Brincar 🎮';
      case 'bath':
        return 'Dar banho 🛁';
      case 'sleep':
        return 'Colocar pra dormir 😴';
      default:
        return 'Cuidar 💕';
    }
  }

  @override
  Widget build(BuildContext context) {
    final pet = widget.pet;
    final couple = ref.watch(coupleProvider).valueOrNull;
    final coupleId = couple?.code ?? '';

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Text(PetModel.speciesLabel(pet.species).split(' ').last,
                style: const TextStyle(fontSize: 26)),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Conversar com ${pet.name} 🤖',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '${pet.stageName} • Nv. ${pet.level} • ${pet.moodKey}',
                    style: const TextStyle(fontSize: 11.5, color: Colors.white70),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF1F2),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.primaryColor.withOpacity(0.25)),
            ),
            child: Text(
              pet.moodMessage,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF881337)),
            ),
          ),
          Expanded(
            child: coupleId.isEmpty
                ? const Center(child: Text('Conecte-se ao casal para conversar com o pet.'))
                : Builder(
                    builder: (context) {
                      final messages = ref.watch(petAiMessagesProvider).valueOrNull ?? [];
                      if (messages.isEmpty && !_typing) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              'Oi! Eu sou ${pet.name}! 🐾\nPergunta qualquer coisa ou toca numa sugestão aqui embaixo!',
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 14, color: Color(0xFF64748B)),
                            ),
                          ),
                        );
                      }
                      _scrollToBottom();
                      return ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                        itemCount: messages.length + (_typing ? 1 : 0),
                        itemBuilder: (context, i) {
                          if (_typing && i == messages.length) {
                            return const Align(
                              alignment: Alignment.centerLeft,
                              child: _TypingBubble(),
                            );
                          }
                          final m = messages[i];
                          return _ChatBubble(
                            message: m,
                            isMine: !m.isFromPet,
                            onCare: m.isFromPet && m.suggestedAction != null
                                ? () => _quickCare(m.suggestedAction!)
                                : null,
                            careLabel: m.suggestedAction != null
                                ? _careLabel(m.suggestedAction!)
                                : null,
                          );
                        },
                      );
                    },
                  ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                for (final s in _suggestions)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ActionChip(
                      label: Text(s, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      onPressed: () => _send(s),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFF1F5F9))),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: 'Fala com ${pet.name}...',
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                    onSubmitted: (_) => _send(),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _typing ? null : () => _send(),
                  style: FilledButton.styleFrom(
                    shape: const CircleBorder(),
                    padding: const EdgeInsets.all(12),
                  ),
                  child: const Icon(Icons.send_rounded, size: 20),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({
    required this.message,
    required this.isMine,
    this.onCare,
    this.careLabel,
  });

  final PetAiMessageModel message;
  final bool isMine;
  final VoidCallback? onCare;
  final String? careLabel;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isMine ? AppTheme.primaryColor : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isMine ? 16 : 4),
            bottomRight: Radius.circular(isMine ? 4 : 16),
          ),
          border: isMine ? null : Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message.text,
              style: TextStyle(
                fontSize: 14,
                color: isMine ? Colors.white : const Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              DateFormat('HH:mm').format(message.timestamp),
              style: TextStyle(
                fontSize: 10,
                color: isMine ? Colors.white70 : const Color(0xFF94A3B8),
              ),
            ),
            if (onCare != null && careLabel != null) ...[
              const SizedBox(height: 8),
              FilledButton.tonalIcon(
                onPressed: onCare,
                icon: const Icon(Icons.pets, size: 16),
                label: Text(careLabel!, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
          bottomRight: Radius.circular(16),
          bottomLeft: Radius.circular(4),
        ),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: const Text('🐾 digitando...', style: TextStyle(fontSize: 13, color: Color(0xFF64748B))),
    );
  }
}
