import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../models/pet_model.dart';
import '../../providers/providers.dart';
import 'pet_ai_chat_screen.dart';
import 'pet_avatar_painter.dart';
import 'pet_minigame_dialog.dart';
import 'pet_room_painter.dart';

class PetScreen extends ConsumerStatefulWidget {
  const PetScreen({super.key});

  @override
  ConsumerState<PetScreen> createState() => _PetScreenState();
}

class _PetScreenState extends ConsumerState<PetScreen> with TickerProviderStateMixin {
  late final AnimationController _breathController;
  late final AnimationController _bounceController;
  // Progresso da animação de comer (morango): 0..1, dura o tempo da reação.
  late final AnimationController _eatController;
  // Mistura suave da expressão da reação (0 = rosto base, 1 = expressão
  // cheia): as expressões "acendem" e "apagam" aos poucos, sem cortes.
  late final AnimationController _faceController;
  // Última ação do pet já vista: quando o PARCEIRO cuida dele, a bolinha
  // fica apaixonada (olhinhos de coração).
  DateTime? _lastSeenActionAt;
  Timer? _refreshTimer;
  bool _isBlinking = false;
  bool _busy = false;
  String? _floatingEmoji;
  String? _customBubbleText;
  String _interactionMode = 'idle'; // idle, purring, laughing, eating
  DateTime? _lastRubTime;

  final TextEditingController _adoptNameController = TextEditingController(text: 'Mochi');
  PetSpecies _adoptSpecies = PetSpecies.gatinho;

  static const _headQuotes = [
    'Mrrr... que cafuné gostoso! 🥰',
    'Ronronando de tanto amor 💕',
    'Faz mais carinho na minha orelhinha! ✨',
  ];

  static const _bellyQuotes = [
    'Hihihi para!! Faz cócegas! 😂',
    'Ahaha minha barriguinha! 😆💕',
    'Paraa que eu não aguento rir! 🤣',
  ];

  static const _pawQuotes = [
    'Ebaaa! Vamos brincar juntos? 🐾',
    'Toca aqui, papais! ✋💖',
    'CASAL L&I é o melhor do mundo! ✨',
  ];

  @override
  void initState() {
    super.initState();
    // Respiração lenta e suave (2,8s por ciclo) com curva easeInOut aplicada
    // no valor que chega ao painter — o movimento desacelera nos extremos,
    // como uma respiração de verdade.
    _breathController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat();

    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );

    // Animação do morango (comer): a duração é ajustada a cada reação para
    // acompanhar o tempo do modo 'eating' (ex.: 2600ms no menu de comidas).
    _eatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );

    // Transição suave de expressão: 350ms para "acender" ou "apagar" o rosto
    // da reação (olhos ^ ^, blush, corações).
    _faceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );

    _scheduleNextBlink();

    _refreshTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() {});
    });
  }

  /// Respiração com easeInOut: transforma a fase linear do controller numa
  /// curva suave (lenta no começo/fim da inspiração e da expiração).
  double get _breathEased => Curves.easeInOutSine.transform(_breathController.value);

  /// Piscar com intervalo natural e aleatório (2,8s–5,2s) e fechamento rápido
  /// (~120ms), como um piscar de verdade — em vez de um timer fixo de 3,6s.
  /// Sonolento ('cansado'): piscadas lentas e longas (350ms); dormindo: nem
  /// pisca, porque o olho já está fechado.
  void _scheduleNextBlink() {
    final mood = ref.read(petProvider).valueOrNull?.moodKey;
    if (mood == 'dormindo') {
      Future.delayed(const Duration(seconds: 3), () {
        if (!mounted) return;
        _scheduleNextBlink();
      });
      return;
    }
    final sleepy = mood == 'cansado';
    final delay = sleepy ? 1600 + Random().nextInt(1000) : 2800 + Random().nextInt(2400);
    final closeMs = sleepy ? 350 : 120;
    Future.delayed(Duration(milliseconds: delay), () {
      if (!mounted) return;
      setState(() => _isBlinking = true);
      Future.delayed(Duration(milliseconds: closeMs), () {
        if (mounted) setState(() => _isBlinking = false);
      });
      _scheduleNextBlink();
    });
  }

  @override
  void dispose() {
    _breathController.dispose();
    _bounceController.dispose();
    _eatController.dispose();
    _faceController.dispose();
    _refreshTimer?.cancel();
    _adoptNameController.dispose();
    super.dispose();
  }

  void _triggerReaction(
    String emoji, {
    String? bubbleText,
    String mode = 'purring',
    bool jump = true,
    int durationMs = 1600,
  }) {
    HapticFeedback.lightImpact();
    if (jump) _bounceController.forward(from: 0);
    if (mode == 'excited') {
      // Animado: pulinho duplo de alegria.
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) _bounceController.forward(from: 0);
      });
    }
    // A expressão da reação "acende" aos poucos (350ms) em vez de trocar
    // de repente.
    if (mode != 'idle') _faceController.forward(from: 0);
    // Comendo: roda a animação do morango do início ao fim da reação.
    if (mode == 'eating') {
      _eatController.duration = Duration(milliseconds: durationMs);
      _eatController.forward(from: 0);
    }
    setState(() {
      _floatingEmoji = emoji;
      _interactionMode = mode;
      if (bubbleText != null) _customBubbleText = bubbleText;
    });
    Future.delayed(Duration(milliseconds: durationMs), () {
      if (mounted && _floatingEmoji == emoji) {
        // A expressão "apaga" aos poucos antes de voltar ao rosto base.
        _faceController.reverse().then((_) {
          if (mounted && _floatingEmoji == emoji) {
            setState(() {
              _floatingEmoji = null;
              _interactionMode = 'idle';
            });
          }
        });
      }
    });
    if (bubbleText != null) {
      Future.delayed(const Duration(seconds: 3), () {
        if (mounted && _customBubbleText == bubbleText) {
          setState(() => _customBubbleText = null);
        }
      });
    }
  }

  /// Interação estilo Talking Tom por zona tocada no corpinho do bichinho!
  /// A pandinha estilo Pou é só uma bolota: qualquer toque nela é carinho.
  void _handlePetTap(TapUpDetails details, double boxHeight, PetModel pet) {
    if (pet.isSleeping) {
      _triggerReaction('💤', bubbleText: 'Zzz... só mais 5 minutinhos... 😴', mode: 'idle', jump: false);
      return;
    }
    final rnd = Random();
    if (pet.species == PetSpecies.pandinha) {
      _triggerReaction('💖', bubbleText: _headQuotes[rnd.nextInt(_headQuotes.length)], mode: 'purring', jump: true);
      return;
    }
    final relY = details.localPosition.dy / boxHeight;
    if (relY < 0.45) {
      // Cabeça / orelhinhas = cafuné ronronando!
      _triggerReaction('💖', bubbleText: _headQuotes[rnd.nextInt(_headQuotes.length)], mode: 'purring', jump: false);
    } else if (relY < 0.78) {
      // Barriguinha = cócegas rindo!
      HapticFeedback.mediumImpact();
      _triggerReaction('😂', bubbleText: _bellyQuotes[rnd.nextInt(_bellyQuotes.length)], mode: 'laughing', jump: true);
    } else {
      // Patinhas = pulinho feliz!
      _triggerReaction('🐾', bubbleText: _pawQuotes[rnd.nextInt(_pawQuotes.length)], mode: 'purring', jump: true);
    }
  }

  /// Arrastar o dedo no Pet faz carinho contínuo estilo Talking Tom!
  void _handlePetRub(PetModel pet) {
    if (pet.isSleeping) return;
    final now = DateTime.now();
    if (_lastRubTime != null && now.difference(_lastRubTime!).inMilliseconds < 500) return;
    _lastRubTime = now;
    _triggerReaction('✨', bubbleText: 'Aiii que carinho gostoso! Ronronando... 🥰', mode: 'purring', jump: false);
  }

  Future<void> _adoptPet() async {
    final couple = ref.read(coupleProvider).valueOrNull;
    if (couple == null) return;
    final name = _adoptNameController.text.trim().isEmpty ? 'Mochi' : _adoptNameController.text.trim();
    setState(() => _busy = true);
    try {
      final pet = PetModel.initial(couple.code, name: name, species: _adoptSpecies);
      await ref.read(firestoreServiceProvider).createOrResetPet(pet);
      await ref.read(notificationServiceProvider).schedulePetCareReminder(name);
      _triggerReaction('🎉', bubbleText: 'Oi papais! Eu sou $name! 💕', mode: 'laughing');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _doAction({
    required PetModel pet,
    required String actionText,
    required String emoji,
    required String bubbleText,
    String mode = 'purring',
    int reactionMs = 1600,
    double hungerDelta = 0,
    double happinessDelta = 0,
    double energyDelta = 0,
    double hygieneDelta = 0,
    int xpGain = 15,
    int coinsDelta = 5,
    bool? setSleeping,
  }) async {
    if (_busy) return;
    final user = ref.read(currentUserProvider).valueOrNull;
    final couple = ref.read(coupleProvider).valueOrNull;
    if (user == null || couple == null) return;

    final wakingUp = pet.isSleeping && setSleeping == null;

    setState(() => _busy = true);
    try {
      final oldLevel = pet.level;
      final updated = await ref.read(firestoreServiceProvider).interactWithPet(
            coupleId: couple.code,
            uid: user.id,
            userName: user.nome,
            actionText: actionText,
            emoji: emoji,
            hungerDelta: hungerDelta,
            happinessDelta: happinessDelta,
            energyDelta: energyDelta,
            hygieneDelta: hygieneDelta,
            xpGain: xpGain,
            coinsDelta: coinsDelta,
            setSleeping: wakingUp ? false : setSleeping,
          );

      _triggerReaction(emoji, bubbleText: bubbleText, mode: mode, durationMs: reactionMs);
      await ref.read(notificationServiceProvider).schedulePetCareReminder(updated.name);
      await ref.read(notificationServiceProvider).schedulePetCareCheck(updated);

      if (updated.level > oldLevel && mounted) {
        HapticFeedback.heavyImpact();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('🎉 ${updated.name} subiu para o Nível ${updated.level}! Confira a Lojinha 🛍️'),
            backgroundColor: const Color(0xFFD97706),
            duration: const Duration(seconds: 4),
          ),
        );
        // Subiu de nível: pulinhos de alegria (só a pandinha tem o modo
        // "animado"; as outras espécies riem como antes).
        if (updated.species == PetSpecies.pandinha) {
          _triggerReaction('🎉', bubbleText: 'Subi de nível! Ebaaa! 🎉', mode: 'excited', durationMs: 2000);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openFoodMenu(PetModel pet) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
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
            const SizedBox(height: 12),
            Row(
              children: [
                Text('Cardápio de ${pet.name} 🍽️', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: const Color(0xFFFEF3C7), borderRadius: BorderRadius.circular(12)),
                  child: Text('🪙 ${pet.coins}', style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF92400E))),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (final food in petFoodMenu)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: Text(food.emoji, style: const TextStyle(fontSize: 28)),
                  title: Text(food.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                  subtitle: Text(
                    '+${food.hungerGain.round()}% Fome • +${food.happinessGain.round()}% Carinho • +${food.xpGain} XP',
                    style: const TextStyle(fontSize: 11.5),
                  ),
                  trailing: FilledButton(
                    onPressed: pet.coins >= food.cost
                        ? () {
                            Navigator.pop(ctx);
                            _doAction(
                              pet: pet,
                              actionText: 'deu ${food.name.toLowerCase()}',
                              emoji: food.emoji,
                              bubbleText: food.reactionText,
                              mode: 'eating',
                              reactionMs: 2600,
                              hungerDelta: food.hungerGain,
                              happinessDelta: food.happinessGain,
                              hygieneDelta: -4,
                              xpGain: food.xpGain,
                              coinsDelta: food.cost == 0 ? 5 : -food.cost,
                            );
                          }
                        : null,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                    ),
                    child: Text(food.cost == 0 ? 'Grátis' : '🪙 ${food.cost}'),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _playMiniGame(PetModel pet) async {
    if (pet.currentEnergy < 12) {
      _triggerReaction('😴', bubbleText: 'Tô muito cansadinho... me põe pra dormir primeiro! 💤', mode: 'idle');
      return;
    }
    final score = await showDialog<int>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PetMiniGameDialog(petName: pet.name),
    );
    if (score == null || !mounted) return;
    await _doAction(
      pet: pet,
      actionText: 'jogou com ${pet.name} ($score pts)',
      emoji: '🎮',
      bubbleText: 'Amei brincar! Fizemos $score pontos! 🏆',
      mode: pet.species == PetSpecies.pandinha ? 'excited' : 'laughing',
      happinessDelta: 26,
      energyDelta: -14,
      hygieneDelta: -8,
      xpGain: 15 + score,
      coinsDelta: 5 + (score ~/ 2),
      setSleeping: false,
    );
  }

  /// Lojinha estilo Finch: Quartinhos, Acessórios (por nível ou moedas) e Personalização!
  void _openShopSheet(PetModel pet) {
    final nameCtrl = TextEditingController(text: pet.name);
    var selectedSpecies = pet.species;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Consumer(
        builder: (ctx, modalRef, _) {
          final livePet = modalRef.watch(petProvider).valueOrNull ?? pet;
          return DefaultTabController(
            length: 3,
            child: SizedBox(
              height: MediaQuery.of(ctx).size.height * 0.78,
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(color: const Color(0xFFCBD5E1), borderRadius: BorderRadius.circular(2)),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                    child: Row(
                      children: [
                        const Text('Lojinha do Pet 🛍️', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFFDE68A)),
                          ),
                          child: Text(
                            '🪙 ${livePet.coins} • Nv.${livePet.level}',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: Color(0xFF92400E)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const TabBar(
                    labelColor: AppTheme.primaryColor,
                    indicatorColor: AppTheme.primaryColor,
                    tabs: [
                      Tab(text: 'Acessórios 👑'),
                      Tab(text: 'Quartos 🏠'),
                      Tab(text: 'Perfil 🐾'),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        // Aba 1: Acessórios
                        ListView(
                          padding: const EdgeInsets.all(16),
                          children: PetAccessory.values.map((acc) {
                            final owned = livePet.ownsAccessory(acc);
                            final equipped = livePet.accessory == acc;
                            final cost = PetModel.coinCostForAccessory(acc);
                            final reqLv = PetModel.requiredLevelForAccessory(acc);

                            return Card(
                              child: ListTile(
                                title: Text(
                                  PetModel.accessoryLabel(acc),
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                                ),
                                subtitle: Text(
                                  owned
                                      ? (equipped ? 'Equipado agora ✨' : 'Liberado! Toque para vestir')
                                      : 'Compre por 🪙 $cost ou alcance o Nível $reqLv',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                trailing: equipped
                                    ? const Icon(Icons.check_circle, color: Color(0xFF10B981))
                                    : FilledButton(
                                        onPressed: (owned || livePet.coins >= cost)
                                            ? () async {
                                                try {
                                                  await ref.read(firestoreServiceProvider).buyOrEquipAccessory(
                                                        coupleId: livePet.coupleId,
                                                        accessory: acc,
                                                      );
                                                } catch (e) {
                                                  if (ctx.mounted) {
                                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                                      SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
                                                    );
                                                  }
                                                }
                                              }
                                            : null,
                                        style: FilledButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                          textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                                        ),
                                        child: Text(owned ? 'Vestir' : '🪙 $cost'),
                                      ),
                              ),
                            );
                          }).toList(),
                        ),

                        // Aba 2: Quartinhos (Finch)
                        ListView(
                          padding: const EdgeInsets.all(16),
                          children: PetRoomTheme.values.map((room) {
                            final owned = livePet.ownsRoom(room);
                            final equipped = livePet.roomTheme == room;
                            final cost = PetModel.coinCostForRoom(room);

                            return Card(
                              child: ListTile(
                                leading: ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: SizedBox(
                                    width: 52,
                                    height: 44,
                                    child: CustomPaint(
                                      painter: PetRoomPainter(
                                        roomTheme: room,
                                        isSleeping: false,
                                        animValue: 0.2,
                                      ),
                                    ),
                                  ),
                                ),
                                title: Text(
                                  PetModel.roomLabel(room),
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                                ),
                                subtitle: Text(
                                  owned
                                      ? (equipped ? 'Cenário atual ✨' : 'Desbloqueado! Toque para usar')
                                      : 'Desbloqueie com 🪙 $cost moedinhas',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                trailing: equipped
                                    ? const Icon(Icons.check_circle, color: Color(0xFF10B981))
                                    : FilledButton(
                                        onPressed: (owned || livePet.coins >= cost)
                                            ? () async {
                                                try {
                                                  await ref.read(firestoreServiceProvider).buyOrEquipRoom(
                                                        coupleId: livePet.coupleId,
                                                        room: room,
                                                      );
                                                } catch (e) {
                                                  if (ctx.mounted) {
                                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                                      SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
                                                    );
                                                  }
                                                }
                                              }
                                            : null,
                                        style: FilledButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                          textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                                        ),
                                        child: Text(owned ? 'Usar' : '🪙 $cost'),
                                      ),
                              ),
                            );
                          }).toList(),
                        ),

                        // Aba 3: Nome & Espécie
                        StatefulBuilder(
                          builder: (ctx, setTabState) => ListView(
                            padding: const EdgeInsets.all(20),
                            children: [
                              SizedBox(
                                height: 150,
                                child: CustomPaint(
                                  painter: PetAvatarPainter(
                                    species: selectedSpecies,
                                    accessory: livePet.accessory,
                                    moodKey: 'feliz',
                                    isBlinking: false,
                                    breathValue: 0.25,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: nameCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Nome do bichinho',
                                  prefixIcon: Icon(Icons.pets),
                                ),
                              ),
                              const SizedBox(height: 14),
                              const Text('Trocar bichinho', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: PetSpecies.values.map((s) {
                                  return ChoiceChip(
                                    label: Text(PetModel.speciesLabel(s)),
                                    selected: s == selectedSpecies,
                                    selectedColor: const Color(0xFFFFE4E6),
                                    onSelected: (_) => setTabState(() => selectedSpecies = s),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 20),
                              FilledButton.icon(
                                onPressed: () async {
                                  await ref.read(firestoreServiceProvider).customizePet(
                                        coupleId: livePet.coupleId,
                                        name: nameCtrl.text,
                                        species: selectedSpecies,
                                        accessory: livePet.accessory,
                                      );
                                  if (ctx.mounted) Navigator.pop(ctx);
                                },
                                icon: const Icon(Icons.check),
                                label: const Text('Salvar Nome e Espécie'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final petAsync = ref.watch(petProvider);

    return petAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Erro: $e')),
      data: (pet) => pet == null ? _buildAdoptionView() : _buildTamagotchiView(pet),
    );
  }

  Widget _buildAdoptionView() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFF1F2), Color(0xFFFFFBEB)],
            ),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: const Color(0xFFFECDD3), width: 1.8),
          ),
          child: Column(
            children: [
              const Text(
                'Adotem o Bichinho de Vocês! 🥚💕',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Color(0xFF9F1239)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              const Text(
                'Faça cafuné na cabeça, cócegas na barriguinha, alimentem e decorem o quartinho dele juntos!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.4),
              ),
              const SizedBox(height: 16),
              AnimatedBuilder(
                animation: _breathController,
                builder: (_, __) => SizedBox(
                  height: 190,
                  width: 190,
                  child: CustomPaint(
                    painter: PetAvatarPainter(
                      species: _adoptSpecies,
                      accessory: PetAccessory.lacinho,
                      moodKey: 'feliz',
                      isBlinking: _isBlinking,
                      breathValue: _breathEased,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: PetSpecies.values.map((s) {
                  return ChoiceChip(
                    label: Text(PetModel.speciesLabel(s)),
                    selected: s == _adoptSpecies,
                    selectedColor: const Color(0xFFFFE4E6),
                    onSelected: (_) => setState(() => _adoptSpecies = s),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _adoptNameController,
                decoration: const InputDecoration(
                  labelText: 'Nome do bichinho do casal',
                  hintText: 'Ex.: Mochi, Tom, Pipoca...',
                  prefixIcon: Icon(Icons.favorite, color: AppTheme.primaryColor),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _busy ? null : _adoptPet,
                  icon: const Icon(Icons.pets),
                  label: _busy
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text('Adotar Nosso Bichinho! 🥚✨'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTamagotchiView(PetModel pet) {
    // Quando o PARCEIRO cuida do pet, a bolinha fica apaixonada: olhinhos
    // de coração. Detecta pela última ação registrada no Firestore.
    final lastAt = pet.lastActionAt;
    if (lastAt != null && _lastSeenActionAt != lastAt) {
      final isFirstSeen = _lastSeenActionAt == null;
      _lastSeenActionAt = lastAt;
      final myId = ref.read(currentUserProvider).valueOrNull?.id;
      final isPartner = myId != null && pet.lastActionByUid != null && pet.lastActionByUid != myId;
      final isFresh = DateTime.now().difference(lastAt).inMinutes < 5;
      if (!isFirstSeen && isPartner && isFresh && !pet.isSleeping) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _triggerReaction(
              '😍',
              bubbleText: '${pet.lastActionByName ?? 'Seu amor'} cuidou de mim! Amo vocês! 💕',
              mode: 'loving',
              durationMs: 2600,
            );
          }
        });
      }
    }
    final isNight = pet.isSleeping;
    final bubbleText = _customBubbleText ?? pet.moodMessage;

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 28),
      children: [
        // Carcaça do Tamagotchi v2
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFE4E6), Color(0xFFFCE7F3), Color(0xFFFFF1F2)],
            ),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: const Color(0xFFFDA4AF), width: 2.2),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryColor.withOpacity(0.1),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            children: [
              // Topo: Nome + Nível + Moedas + Lojinha
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          pet.name,
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5, color: Color(0xFF9F1239)),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Nv.${pet.level}',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: Color(0xFFD97706)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      pet.stageName,
                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFFBE123C)),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => _openShopSheet(pet),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFFDE68A)),
                      ),
                      child: Text(
                        '🪙 ${pet.coins}  🛍️',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: Color(0xFF92400E)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Barra de XP
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: pet.levelProgress,
                  minHeight: 6,
                  backgroundColor: Colors.white.withOpacity(0.75),
                  color: const Color(0xFFF59E0B),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Dica: toque na cabeça, barriga ou esfregue! 🐾',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Color(0xFF9F1239)),
                  ),
                  Text(
                    '${pet.xpToNextLevel} XP p/ Nv.${pet.level + 1}',
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF9F1239)),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // VISOR INTERATIVO COM QUARTINHO FINCH + PET ESTILO TOM CAT FOFO!
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  height: 268,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white, width: 3),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Cenário do quartinho desenhado ao vivo
                      Positioned.fill(
                        child: AnimatedBuilder(
                          animation: _breathController,
                          builder: (_, __) => CustomPaint(
                            painter: PetRoomPainter(
                              roomTheme: pet.roomTheme,
                              isSleeping: isNight,
                              animValue: _breathController.value,
                            ),
                          ),
                        ),
                      ),

                      // Balão de fala do bichinho
                      Positioned(
                        top: 10,
                        left: 18,
                        right: 18,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.93),
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 6)],
                          ),
                          child: Text(
                            bubbleText,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                        ),
                      ),

                      // Personagem interativo estilo Talking Tom (cabeça, barriga, patinhas e carinho arrastando!)
                      Positioned(
                        bottom: 4,
                        child: GestureDetector(
                          onTapUp: (d) => _handlePetTap(d, 210, pet),
                          onPanUpdate: (_) => _handlePetRub(pet),
                          child: AnimatedBuilder(
                            animation: Listenable.merge([_breathController, _bounceController, _eatController, _faceController]),
                            builder: (_, __) {
                              // Pulinho com squash-and-stretch: a bolinha achata
                              // ao sair do chão, estica no alto do pulo e volta
                              // macia — volume preservado (estica em Y, encolhe em X).
                              // Mochi Kawaii: a pandinha achata e estica com exagero
                              // fofo no pulinho, como massinha sendo apertada.
                              final t = _bounceController.value;
                              final jump = sin(t * pi) * -22;
                              final isMochiPanda = pet.species == PetSpecies.pandinha;
                              final stretch = sin(t * pi) * (isMochiPanda ? 0.17 : 0.10) -
                                  sin(t * 2 * pi) * (isMochiPanda ? 0.09 : 0.06);
                              final scaleY = 1 + stretch;
                              final scaleX = 1 - stretch * 0.6;
                              return Transform.translate(
                                offset: Offset(0, jump),
                                child: Transform.scale(
                                  scaleX: scaleX,
                                  scaleY: scaleY,
                                  alignment: Alignment.bottomCenter,
                                  child: SizedBox(
                                    width: 215,
                                    height: 210,
                                    child: CustomPaint(
                                      painter: PetAvatarPainter(
                                        species: pet.species,
                                        accessory: pet.accessory,
                                        moodKey: pet.moodKey,
                                        isBlinking: _isBlinking,
                                        breathValue: _breathEased,
                                        interactionMode: _interactionMode,
                                        eatPhase: _interactionMode == 'eating' ? _eatController.value : 0.0,
                                        faceIntensity: _faceController.value,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),

                      if (isNight)
                        Positioned(
                          right: 44,
                          top: 76,
                          child: AnimatedBuilder(
                            animation: _breathController,
                            builder: (_, __) => Transform.translate(
                              offset: Offset(0, -sin(_breathController.value * 2 * pi) * 6),
                              child: const Text(
                                'Zzz',
                                style: TextStyle(
                                  color: Color(0xFFFDE68A),
                                  fontWeight: FontWeight.w900,
                                  fontSize: 22,
                                ),
                              ),
                            ),
                          ),
                        ),

                      if (_floatingEmoji != null)
                        Positioned(
                          top: 66,
                          child: TweenAnimationBuilder<double>(
                            key: ValueKey('$_floatingEmoji-${DateTime.now().millisecond}'),
                            tween: Tween(begin: 0, end: 1),
                            duration: const Duration(milliseconds: 950),
                            builder: (_, t, child) => Transform.translate(
                              offset: Offset(0, -t * 36),
                              child: Opacity(opacity: (1 - t).clamp(0.0, 1.0), child: child),
                            ),
                            child: Text(_floatingEmoji!, style: const TextStyle(fontSize: 40)),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // 4 Barrinhas de Status
              Row(
                children: [
                  Expanded(child: _StatBar(label: 'Fome', emoji: '🍓', value: pet.currentHunger, color: const Color(0xFFEF4444))),
                  const SizedBox(width: 8),
                  Expanded(child: _StatBar(label: 'Carinho', emoji: '💖', value: pet.currentHappiness, color: const Color(0xFFEC4899))),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: _StatBar(label: 'Energia', emoji: '⚡', value: pet.currentEnergy, color: const Color(0xFFF59E0B))),
                  const SizedBox(width: 8),
                  Expanded(child: _StatBar(label: 'Higiene', emoji: '🫧', value: pet.currentHygiene, color: const Color(0xFF06B6D4))),
                ],
              ),
              const SizedBox(height: 14),

              // 6 Botões de Ação
              Row(
                children: [
                  Expanded(
                    child: _PetActionButton(
                      emoji: '🍽️',
                      label: 'Comer',
                      color: const Color(0xFFEF4444),
                      disabled: _busy,
                      onTap: () => _openFoodMenu(pet),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PetActionButton(
                      emoji: '🤗',
                      label: 'Cafuné',
                      color: const Color(0xFFE11D48),
                      disabled: _busy,
                      onTap: () => _doAction(
                        pet: pet,
                        actionText: 'fez muito cafuné',
                        emoji: '💖',
                        bubbleText: 'Mrrr... amo quando vocês me mimam! 🥰',
                        mode: 'purring',
                        happinessDelta: 28,
                        xpGain: 15,
                        coinsDelta: 5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PetActionButton(
                      emoji: '🎮',
                      label: 'Jogar',
                      color: const Color(0xFF8B5CF6),
                      disabled: _busy,
                      onTap: () => _playMiniGame(pet),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _PetActionButton(
                      emoji: '🛁',
                      label: 'Banho',
                      color: const Color(0xFF06B6D4),
                      disabled: _busy,
                      onTap: () => _doAction(
                        pet: pet,
                        actionText: 'deu um banho cheiroso',
                        emoji: '🫧',
                        bubbleText: 'Cheirosinho e brilhando! ✨',
                        mode: 'bathing',
                        reactionMs: 3200,
                        hygieneDelta: 42,
                        happinessDelta: 10,
                        energyDelta: -4,
                        xpGain: 15,
                        coinsDelta: 5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PetActionButton(
                      emoji: pet.isSleeping ? '☀️' : '😴',
                      label: pet.isSleeping ? 'Acordar' : 'Dormir',
                      color: pet.isSleeping ? const Color(0xFFF59E0B) : const Color(0xFF4F46E5),
                      disabled: _busy,
                      onTap: () => _doAction(
                        pet: pet,
                        actionText: pet.isSleeping ? 'acordou ${pet.name}' : 'colocou ${pet.name} para dormir',
                        emoji: pet.isSleeping ? '☀️' : '💤',
                        bubbleText: pet.isSleeping ? 'Bom diaaa! Pronto pra brincar! ☀️' : 'Boa noite... Zzz 💕',
                        mode: pet.isSleeping ? 'laughing' : 'idle',
                        energyDelta: pet.isSleeping ? 5 : 10,
                        xpGain: 10,
                        coinsDelta: 3,
                        setSleeping: !pet.isSleeping,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PetActionButton(
                      emoji: '🛍️',
                      label: 'Lojinha',
                      color: const Color(0xFFD97706),
                      disabled: _busy,
                      onTap: () => _openShopSheet(pet),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _busy
                      ? null
                      : () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PetAiChatScreen(pet: pet),
                            ),
                          ),
                  icon: const Text('🤖', style: TextStyle(fontSize: 18)),
                  label: Text(
                    'Conversar com ${pet.name} 🤖',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    backgroundColor: const Color(0xFF7C3AED),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            'Diário de Cuidados do Casal 📖',
            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: Color(0xFF1E293B)),
          ),
        ),
        const SizedBox(height: 6),
        if (pet.history.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'Nenhuma interação registrada ainda. Toque no bichinho ou nos botões acima!',
                style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
              ),
            ),
          )
        else
          Card(
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: pet.history.length.clamp(0, 6),
              separatorBuilder: (_, __) => const Divider(height: 1, color: Color(0xFFF1F5F9)),
              itemBuilder: (_, i) {
                final h = pet.history[i];
                return ListTile(
                  dense: true,
                  leading: Text(h.emoji, style: const TextStyle(fontSize: 20)),
                  title: Text('${h.byName} ${h.action}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  trailing: Text(
                    DateFormat('dd/MM HH:mm').format(h.timestamp),
                    style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _StatBar extends StatelessWidget {
  const _StatBar({required this.label, required this.emoji, required this.value, required this.color});

  final String label;
  final String emoji;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final pct = value.round();
    final isLow = pct < 35;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isLow ? const Color(0xFFEF4444) : Colors.white, width: isLow ? 1.5 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 13)),
              const SizedBox(width: 4),
              Text(label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF334155))),
              const Spacer(),
              Text(
                '$pct%',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: isLow ? const Color(0xFFDC2626) : color),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (value / 100.0).clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: color.withOpacity(0.15),
              color: isLow ? const Color(0xFFDC2626) : color,
            ),
          ),
        ],
      ),
    );
  }
}

class _PetActionButton extends StatelessWidget {
  const _PetActionButton({
    required this.emoji,
    required this.label,
    required this.color,
    required this.disabled,
    required this.onTap,
  });

  final String emoji;
  final String label;
  final Color color;
  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: disabled ? null : onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withOpacity(0.28), width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 21)),
              const SizedBox(height: 2),
              Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: color)),
            ],
          ),
        ),
      ),
    );
  }
}
