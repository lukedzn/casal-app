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
import 'pet_avatar_painter.dart';
import 'pet_minigame_dialog.dart';

class PetScreen extends ConsumerStatefulWidget {
  const PetScreen({super.key});

  @override
  ConsumerState<PetScreen> createState() => _PetScreenState();
}

class _PetScreenState extends ConsumerState<PetScreen> with TickerProviderStateMixin {
  late final AnimationController _breathController;
  late final AnimationController _bounceController;
  Timer? _blinkTimer;
  Timer? _refreshTimer;
  bool _isBlinking = false;
  bool _busy = false;
  String? _floatingEmoji;
  String? _customBubbleText;

  // Estado para adoção inicial
  final TextEditingController _adoptNameController = TextEditingController(text: 'Mochi');
  PetSpecies _adoptSpecies = PetSpecies.gatinho;

  static const _loveQuotes = [
    'Amo muito vocês dois! 💕',
    'CASAL L&I é o melhor do mundo! ✨',
    'Faz mais carinho! 🥰',
    'Vocês combinam demais! 💖',
    'Sou o mascote oficial do amor de vocês! 🐾',
  ];

  @override
  void initState() {
    super.initState();
    _breathController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();

    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );

    // Piscada natural a cada 4 segundos
    _blinkTimer = Timer.periodic(const Duration(milliseconds: 3800), (_) {
      if (!mounted) return;
      setState(() => _isBlinking = true);
      Future.delayed(const Duration(milliseconds: 160), () {
        if (mounted) setState(() => _isBlinking = false);
      });
    });

    // Atualiza barras de status em tempo real a cada 20s
    _refreshTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _breathController.dispose();
    _bounceController.dispose();
    _blinkTimer?.cancel();
    _refreshTimer?.cancel();
    _adoptNameController.dispose();
    super.dispose();
  }

  void _triggerReaction(String emoji, {String? bubbleText}) {
    HapticFeedback.lightImpact();
    _bounceController.forward(from: 0);
    setState(() {
      _floatingEmoji = emoji;
      if (bubbleText != null) _customBubbleText = bubbleText;
    });
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted && _floatingEmoji == emoji) {
        setState(() => _floatingEmoji = null);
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

  Future<void> _adoptPet() async {
    final couple = ref.read(coupleProvider).valueOrNull;
    if (couple == null) return;
    final name = _adoptNameController.text.trim().isEmpty ? 'Mochi' : _adoptNameController.text.trim();
    setState(() => _busy = true);
    try {
      final pet = PetModel.initial(couple.code, name: name, species: _adoptSpecies);
      await ref.read(firestoreServiceProvider).createOrResetPet(pet);
      await ref.read(notificationServiceProvider).schedulePetCareReminder(name);
      _triggerReaction('🎉', bubbleText: 'Oi papais! Eu sou $name! 💕');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _doAction({
    required PetModel pet,
    required String actionText,
    required String emoji,
    required String bubbleText,
    double hungerDelta = 0,
    double happinessDelta = 0,
    double energyDelta = 0,
    double hygieneDelta = 0,
    int xpGain = 15,
    int coinsGain = 5,
    bool? setSleeping,
  }) async {
    if (_busy) return;
    final user = ref.read(currentUserProvider).valueOrNull;
    final couple = ref.read(coupleProvider).valueOrNull;
    if (user == null || couple == null) return;

    // Se estiver dormindo e tentar alimentar/brincar/banho, acorda junto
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
            coinsGain: coinsGain,
            setSleeping: wakingUp ? false : setSleeping,
          );

      _triggerReaction(emoji, bubbleText: bubbleText);
      await ref.read(notificationServiceProvider).schedulePetCareReminder(updated.name);

      if (updated.level > oldLevel && mounted) {
        HapticFeedback.heavyImpact();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('🎉 ${updated.name} subiu para o Nível ${updated.level}! Confira novos acessórios 👑'),
            backgroundColor: const Color(0xFFD97706),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _playMiniGame(PetModel pet) async {
    if (pet.currentEnergy < 12) {
      _triggerReaction('😴', bubbleText: 'Tô muito cansadinho... me põe pra dormir primeiro! 💤');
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
      happinessDelta: 26,
      energyDelta: -14,
      hygieneDelta: -8,
      xpGain: 15 + score,
      coinsGain: 5 + (score ~/ 2),
      setSleeping: false,
    );
  }

  void _openCustomizeSheet(PetModel pet) {
    final nameCtrl = TextEditingController(text: pet.name);
    var selectedSpecies = pet.species;
    var selectedAccessory = pet.accessory;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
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
                  const SizedBox(height: 16),
                  const Text(
                    'Personalizar Bichinho 🐾✨',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),

                  // Preview ao vivo
                  SizedBox(
                    height: 130,
                    child: CustomPaint(
                      painter: PetAvatarPainter(
                        species: selectedSpecies,
                        accessory: selectedAccessory,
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
                  const SizedBox(height: 16),

                  const Text('Espécie', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: PetSpecies.values.map((s) {
                      final active = s == selectedSpecies;
                      return ChoiceChip(
                        label: Text(PetModel.speciesLabel(s)),
                        selected: active,
                        selectedColor: const Color(0xFFFFE4E6),
                        onSelected: (_) => setModalState(() => selectedSpecies = s),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),

                  Text(
                    'Acessórios (seu nível atual: ${pet.level})',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: PetAccessory.values.map((acc) {
                      final req = PetModel.requiredLevelForAccessory(acc);
                      final unlocked = pet.level >= req;
                      final active = acc == selectedAccessory;
                      return ChoiceChip(
                        label: Text(
                          unlocked ? PetModel.accessoryLabel(acc) : '${PetModel.accessoryLabel(acc)} (Nv.$req 🔒)',
                        ),
                        selected: active,
                        selectedColor: const Color(0xFFFEF3C7),
                        onSelected: unlocked
                            ? (_) => setModalState(() => selectedAccessory = acc)
                            : null,
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),

                  FilledButton.icon(
                    onPressed: () async {
                      await ref.read(firestoreServiceProvider).customizePet(
                            coupleId: pet.coupleId,
                            name: nameCtrl.text,
                            species: selectedSpecies,
                            accessory: selectedAccessory,
                          );
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    icon: const Icon(Icons.check),
                    label: const Text('Salvar Visual'),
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tamagotchi do Casal'),
        actions: [
          if (petAsync.valueOrNull != null)
            IconButton(
              icon: const Icon(Icons.auto_awesome_outlined, color: AppTheme.primaryColor),
              tooltip: 'Personalizar e Acessórios',
              onPressed: () => _openCustomizeSheet(petAsync.valueOrNull!),
            ),
        ],
      ),
      body: petAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Erro: $e')),
        data: (pet) => pet == null ? _buildAdoptionView() : _buildTamagotchiView(pet),
      ),
    );
  }

  /// Tela fofa de adoção na 1ª vez
  Widget _buildAdoptionView() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(24),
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
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF9F1239)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              const Text(
                'Vocês dois cuidam juntos em tempo real: alimentem, façam carinho, dêem banho e brinquem para fazê-lo evoluir!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.4),
              ),
              const SizedBox(height: 20),
              AnimatedBuilder(
                animation: _breathController,
                builder: (_, __) => SizedBox(
                  height: 170,
                  width: 170,
                  child: CustomPaint(
                    painter: PetAvatarPainter(
                      species: _adoptSpecies,
                      accessory: PetAccessory.lacinho,
                      moodKey: 'feliz',
                      isBlinking: _isBlinking,
                      breathValue: _breathController.value,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: PetSpecies.values.map((s) {
                  final active = s == _adoptSpecies;
                  return ChoiceChip(
                    label: Text(PetModel.speciesLabel(s)),
                    selected: active,
                    selectedColor: const Color(0xFFFFE4E6),
                    onSelected: (_) => setState(() => _adoptSpecies = s),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _adoptNameController,
                decoration: const InputDecoration(
                  labelText: 'Nome do bichinho do casal',
                  hintText: 'Ex.: Mochi, Pipoca, Bolinha...',
                  prefixIcon: Icon(Icons.favorite, color: AppTheme.primaryColor),
                ),
              ),
              const SizedBox(height: 20),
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

  /// Tela principal estilo Tamagotchi
  Widget _buildTamagotchiView(PetModel pet) {
    final isNight = pet.isSleeping;
    final bubbleText = _customBubbleText ?? pet.moodMessage;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
      children: [
        // Carcaça do Tamagotchi
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFE4E6), Color(0xFFFCE7F3), Color(0xFFFFF1F2)],
            ),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: const Color(0xFFFDA4AF), width: 2.5),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryColor.withOpacity(0.12),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            children: [
              // Cabeçalho do Tamagotchi (Nome, Nível, Moedas)
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          pet.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                            color: Color(0xFF9F1239),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '• Nv.${pet.level}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                            color: Color(0xFFD97706),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      pet.stageName,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFBE123C),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Text(
                      '🪙 ${pet.coins}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                        color: Color(0xFF92400E),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Barra de XP
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: pet.levelProgress,
                  minHeight: 7,
                  backgroundColor: Colors.white.withOpacity(0.75),
                  color: const Color(0xFFF59E0B),
                ),
              ),
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'Faltam ${pet.xpToNextLevel} XP para o Nível ${pet.level + 1}',
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Color(0xFF9F1239)),
                ),
              ),
              const SizedBox(height: 10),

              // VISOR DO TAMAGOTCHI (interativo!)
              GestureDetector(
                onTap: () {
                  final quote = _loveQuotes[Random().nextInt(_loveQuotes.length)];
                  _triggerReaction('💖', bubbleText: quote);
                },
                child: Container(
                  height: 230,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: isNight
                          ? const [Color(0xFF1E1B4B), Color(0xFF312E81), Color(0xFF4338CA)]
                          : const [Color(0xFFE0F2FE), Color(0xFFFFF5F6), Color(0xFFDCFCE7)],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white, width: 3),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Elementos de cenário (sol/nuvens ou lua/estrelas)
                      Positioned(
                        top: 12,
                        left: 16,
                        child: Text(isNight ? '🌙 ✨' : '☀️ ☁️', style: const TextStyle(fontSize: 20)),
                      ),
                      Positioned(
                        top: 14,
                        right: 16,
                        child: Text(isNight ? '⭐' : '☁️', style: const TextStyle(fontSize: 18)),
                      ),

                      // Balão de fala do bichinho
                      Positioned(
                        top: 10,
                        left: 52,
                        right: 52,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.92),
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 6),
                            ],
                          ),
                          child: Text(
                            bubbleText,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF334155),
                            ),
                          ),
                        ),
                      ),

                      // Personagem animado
                      Positioned(
                        bottom: 12,
                        child: AnimatedBuilder(
                          animation: Listenable.merge([_breathController, _bounceController]),
                          builder: (_, __) {
                            final jump = sin(_bounceController.value * pi) * -22;
                            return Transform.translate(
                              offset: Offset(0, jump),
                              child: SizedBox(
                                width: 175,
                                height: 155,
                                child: CustomPaint(
                                  painter: PetAvatarPainter(
                                    species: pet.species,
                                    accessory: pet.accessory,
                                    moodKey: pet.moodKey,
                                    isBlinking: _isBlinking,
                                    breathValue: _breathController.value,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                      // Zzz animado se dormindo
                      if (isNight)
                        Positioned(
                          right: 48,
                          top: 72,
                          child: AnimatedBuilder(
                            animation: _breathController,
                            builder: (_, __) => Transform.translate(
                              offset: Offset(0, -sin(_breathController.value * 2 * pi) * 6),
                              child: const Text(
                                'Zzz',
                                style: TextStyle(
                                  color: Color(0xFFFDE68A),
                                  fontWeight: FontWeight.w900,
                                  fontSize: 20,
                                ),
                              ),
                            ),
                          ),
                        ),

                      // Emoji de reação subindo
                      if (_floatingEmoji != null)
                        Positioned(
                          top: 64,
                          child: TweenAnimationBuilder<double>(
                            key: ValueKey(_floatingEmoji),
                            tween: Tween(begin: 0, end: 1),
                            duration: const Duration(milliseconds: 900),
                            builder: (_, t, child) => Transform.translate(
                              offset: Offset(0, -t * 36),
                              child: Opacity(opacity: (1 - t).clamp(0.0, 1.0), child: child),
                            ),
                            child: Text(_floatingEmoji!, style: const TextStyle(fontSize: 38)),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 4 Barrinhas de Status
              Row(
                children: [
                  Expanded(
                    child: _StatBar(
                      label: 'Fome',
                      emoji: '🍓',
                      value: pet.currentHunger,
                      color: const Color(0xFFEF4444),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatBar(
                      label: 'Carinho',
                      emoji: '💖',
                      value: pet.currentHappiness,
                      color: const Color(0xFFEC4899),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _StatBar(
                      label: 'Energia',
                      emoji: '⚡',
                      value: pet.currentEnergy,
                      color: const Color(0xFFF59E0B),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatBar(
                      label: 'Higiene',
                      emoji: '🫧',
                      value: pet.currentHygiene,
                      color: const Color(0xFF06B6D4),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Botões de Cuidar (Estilo Tamagotchi)
              Row(
                children: [
                  Expanded(
                    child: _PetActionButton(
                      emoji: '🍓',
                      label: 'Comer',
                      color: const Color(0xFFEF4444),
                      disabled: _busy,
                      onTap: () => _doAction(
                        pet: pet,
                        actionText: 'deu comidinha deliciosa',
                        emoji: '🍓',
                        bubbleText: 'Nham nham! Que delícia! 😋',
                        hungerDelta: 32,
                        happinessDelta: 6,
                        hygieneDelta: -4,
                        xpGain: 15,
                        coinsGain: 5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PetActionButton(
                      emoji: '🤗',
                      label: 'Carinho',
                      color: const Color(0xFFE11D48),
                      disabled: _busy,
                      onTap: () => _doAction(
                        pet: pet,
                        actionText: 'fez muito carinho',
                        emoji: '💖',
                        bubbleText: 'Aiii que gostoso! Amo vocês! 🥰',
                        happinessDelta: 28,
                        xpGain: 15,
                        coinsGain: 5,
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
                        bubbleText: 'Tô cheirosinho e limpinho! ✨',
                        hygieneDelta: 40,
                        happinessDelta: 8,
                        energyDelta: -4,
                        xpGain: 15,
                        coinsGain: 5,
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
                        bubbleText: pet.isSleeping
                            ? 'Bom diaaa! Pronto para brincar! ☀️'
                            : 'Boa noite... Zzz 💕',
                        energyDelta: pet.isSleeping ? 5 : 10,
                        xpGain: 10,
                        coinsGain: 3,
                        setSleeping: !pet.isSleeping,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PetActionButton(
                      emoji: '👑',
                      label: 'Visual',
                      color: const Color(0xFFD97706),
                      disabled: _busy,
                      onTap: () => _openCustomizeSheet(pet),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        // Diário de cuidados do casal
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            'Diário de Cuidados do Casal 📖',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF1E293B)),
          ),
        ),
        const SizedBox(height: 8),
        if (pet.history.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Nenhuma interação registrada ainda. Toque nos botões acima para cuidar do bichinho!',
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
                  leading: Text(h.emoji, style: const TextStyle(fontSize: 22)),
                  title: Text(
                    '${h.byName} ${h.action}',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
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
  const _StatBar({
    required this.label,
    required this.emoji,
    required this.value,
    required this.color,
  });

  final String label;
  final String emoji;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final pct = value.round();
    final isLow = pct < 35;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.88),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isLow ? const Color(0xFFEF4444) : Colors.white,
          width: isLow ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 13)),
              const SizedBox(width: 4),
              Text(
                label,
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF334155)),
              ),
              const Spacer(),
              Text(
                '$pct%',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: isLow ? const Color(0xFFDC2626) : color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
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
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withOpacity(0.28), width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 22)),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
