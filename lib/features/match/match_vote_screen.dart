import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../models/match_model.dart';
import '../../providers/providers.dart';
import '../../services/notification_service.dart';

class MatchVoteScreen extends ConsumerStatefulWidget {
  const MatchVoteScreen({super.key, required this.matchId});

  final String matchId;

  @override
  ConsumerState<MatchVoteScreen> createState() => _MatchVoteScreenState();
}

class _MatchVoteScreenState extends ConsumerState<MatchVoteScreen> {
  late final Stream<MatchModel?> _stream;
  bool _busy = false;
  double _dragX = 0;

  @override
  void initState() {
    super.initState();
    _stream = ref.read(firestoreServiceProvider).streamMatch(widget.matchId);
  }

  Future<void> _vote(int index, bool value) async {
    if (_busy) return;
    HapticFeedback.lightImpact();
    setState(() {
      _busy = true;
      _dragX = 0;
    });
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

        // Match aparece para os dois ao mesmo tempo em tempo real!
        if (match.status == MatchStatus.concluido) {
          return _MatchCelebrationView(winner: match.resultadoVencedor, titulo: match.titulo);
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
                        Text(
                          'Você já votou em tudo!\nAguardando seu amor votar para revelar o Match... ❤️',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 16, height: 1.4),
                        ),
                      ],
                    ),
                  )
                : Column(
                    children: [
                      LinearProgressIndicator(
                        value: match.votosFeitos(uid) / match.opcoes.length,
                        backgroundColor: const Color(0xFFF1F5F9),
                        color: AppTheme.primaryColor,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Opção ${match.votosFeitos(uid) + 1} de ${match.opcoes.length}',
                        style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
                      ),
                      Expanded(
                        child: Center(
                          child: GestureDetector(
                            onHorizontalDragUpdate: _busy
                                ? null
                                : (d) => setState(() => _dragX = (_dragX + d.delta.dx).clamp(-160.0, 160.0)),
                            onHorizontalDragEnd: _busy
                                ? null
                                : (_) {
                                    if (_dragX > 75) {
                                      _vote(idx, true);
                                    } else if (_dragX < -75) {
                                      _vote(idx, false);
                                    } else {
                                      setState(() => _dragX = 0);
                                    }
                                  },
                            child: AnimatedContainer(
                              duration: Duration(milliseconds: _dragX == 0 ? 220 : 0),
                              transform: Matrix4.identity()
                                ..translate(_dragX, 0.0)
                                ..rotateZ(_dragX / 900.0),
                              transformAlignment: Alignment.center,
                              margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 24),
                              padding: const EdgeInsets.all(28),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(28),
                                boxShadow: [
                                  BoxShadow(
                                    color: (_dragX > 20
                                            ? const Color(0xFF10B981)
                                            : _dragX < -20
                                                ? const Color(0xFFEF4444)
                                                : AppTheme.primaryColor)
                                        .withOpacity(0.14),
                                    blurRadius: 24,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                                border: Border.all(
                                  color: _dragX > 25
                                      ? const Color(0xFF10B981)
                                      : _dragX < -25
                                          ? const Color(0xFFEF4444)
                                          : const Color(0xFFFFE4E6),
                                  width: _dragX.abs() > 25 ? 2.5 : 1.5,
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (_dragX.abs() > 20)
                                    Container(
                                      margin: const EdgeInsets.only(bottom: 12),
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: _dragX > 0 ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        _dragX > 0 ? 'QUERO! ❤️' : 'PASSO ❌',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w900,
                                          fontSize: 13,
                                          color: _dragX > 0 ? const Color(0xFF15803D) : const Color(0xFFDC2626),
                                        ),
                                      ),
                                    )
                                  else
                                    const Text(
                                      'Arraste para os lados ou toque abaixo',
                                      style: TextStyle(fontSize: 12.5, color: Color(0xFF94A3B8)),
                                    ),
                                  const SizedBox(height: 16),
                                  Text(
                                    match.opcoes[idx].nome,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.w900,
                                      color: Color(0xFF1E293B),
                                      height: 1.3,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 56,
                              child: OutlinedButton.icon(
                                onPressed: _busy ? null : () => _vote(idx, false),
                                icon: const Icon(Icons.close, size: 24),
                                label: const Text('Passo', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
                                  foregroundColor: const Color(0xFF64748B),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: SizedBox(
                              height: 56,
                              child: FilledButton.icon(
                                onPressed: _busy ? null : () => _vote(idx, true),
                                icon: const Icon(Icons.favorite, size: 24),
                                label: const Text('Quero! ❤️', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppTheme.primaryColor,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
          ),
        );
      },
    );
  }
}

/// Tela comemorativa de Match com Animação Romântica 💕
class _MatchCelebrationView extends ConsumerStatefulWidget {
  const _MatchCelebrationView({required this.winner, required this.titulo});

  final String? winner;
  final String titulo;

  @override
  ConsumerState<_MatchCelebrationView> createState() => _MatchCelebrationViewState();
}

class _MatchCelebrationViewState extends ConsumerState<_MatchCelebrationView>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    HapticFeedback.heavyImpact();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final matched = widget.winner != null;
    final partner = ref.watch(partnerProvider).valueOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.titulo),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Stack(
        children: [
          // Efeito de partículas/corações flutuantes no fundo se houver match
          if (matched) const Positioned.fill(child: _FloatingHeartsBackground()),

          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (matched) ...[
                    // Coração Pulsante Gigante
                    AnimatedBuilder(
                      animation: _pulseAnimation,
                      builder: (context, child) => Transform.scale(
                        scale: _pulseAnimation.value,
                        child: child,
                      ),
                      child: Container(
                        width: 130,
                        height: 130,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFF2E93), Color(0xFFFF6584)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFFF2E93).withOpacity(0.45),
                              blurRadius: 36,
                              spreadRadius: 8,
                            ),
                          ],
                        ),
                        child: const Center(
                          child: Icon(Icons.favorite, size: 74, color: Colors.white),
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Título Comemorativo
                    const Text(
                      'É UM MATCH! 💕',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                        color: Color(0xFFBE123C),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Vocês dois disseram SIM com o coração!',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 15, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 24),

                    // Card Dourado de Destaque da Opção Escolhida
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFFFFBEB), Color(0xFFFEF3C7)],
                        ),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: const Color(0xFFFDE68A), width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFF59E0B).withOpacity(0.18),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.star_rounded, color: Color(0xFFD97706), size: 20),
                              SizedBox(width: 6),
                              Text(
                                'A ESCOLHA DO CASAL',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.5,
                                  color: Color(0xFF92400E),
                                ),
                              ),
                              SizedBox(width: 6),
                              Icon(Icons.star_rounded, color: Color(0xFFD97706), size: 20),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            widget.winner!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF78350F),
                              height: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Botão WhatsApp para comemorar imediatamente com o parceiro
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: FilledButton.icon(
                        onPressed: () {
                          NotificationService.notifyPartnerViaWhatsApp(
                            to: partner,
                            message:
                                'Meu amor, deu MATCH no CASAL L&I em: *${widget.winner}*! Partiu comemorar juntinhos? 🥰🥂🍾',
                          );
                        },
                        icon: const Icon(Icons.celebration, size: 22),
                        label: const Text(
                          'Comemorar no WhatsApp 🥂',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF10B981),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Botão Voltar
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: const Text('Concluir'),
                      ),
                    ),
                  ] else ...[
                    // Sem Match
                    Container(
                      width: 100,
                      height: 100,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFFF1F5F9),
                      ),
                      child: const Center(
                        child: Icon(Icons.sentiment_neutral, size: 54, color: Color(0xFF64748B)),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Sem Match Dessa Vez 🥺',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF334155)),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Vocês não escolheram a mesma opção nessa rodada.\nQue tal tentar novamente com outras ideias?',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: Color(0xFF64748B), height: 1.4),
                    ),
                    const SizedBox(height: 32),
                    FilledButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Voltar e Tentar Outro'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Fundo com corações e estrelinhas flutuantes animadas
class _FloatingHeartsBackground extends StatefulWidget {
  const _FloatingHeartsBackground();

  @override
  State<_FloatingHeartsBackground> createState() => _FloatingHeartsBackgroundState();
}

class _FloatingHeartsBackgroundState extends State<_FloatingHeartsBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _anim;
  final List<_Particle> _particles = [];
  final Random _rnd = Random();

  @override
  void initState() {
    super.initState();
    for (int i = 0; i < 24; i++) {
      _particles.add(_Particle(
        x: _rnd.nextDouble(),
        y: _rnd.nextDouble(),
        speed: 0.15 + _rnd.nextDouble() * 0.25,
        size: 14 + _rnd.nextDouble() * 18,
        symbol: ['❤️', '💕', '✨', '💖', '🥂', '🎉'][_rnd.nextInt(6)],
        opacity: 0.25 + _rnd.nextDouble() * 0.5,
      ));
    }
    _anim = AnimationController(vsync: this, duration: const Duration(seconds: 10))..repeat();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, _) {
        final h = MediaQuery.of(context).size.height;
        final w = MediaQuery.of(context).size.width;

        return CustomPaint(
          size: Size(w, h),
          painter: _ParticlePainter(_particles, _anim.value),
        );
      },
    );
  }
}

class _Particle {
  _Particle({
    required this.x,
    required this.y,
    required this.speed,
    required this.size,
    required this.symbol,
    required this.opacity,
  });

  final double x;
  double y;
  final double speed;
  final double size;
  final String symbol;
  final double opacity;
}

class _ParticlePainter extends CustomPainter {
  _ParticlePainter(this.particles, this.progress);

  final List<_Particle> particles;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final currentY = (p.y - progress * p.speed) % 1.0;
      final actualY = currentY * size.height;
      final actualX = p.x * size.width + sin(progress * 2 * pi + p.x * 10) * 15;

      final textPainter = TextPainter(
        text: TextSpan(
          text: p.symbol,
          style: TextStyle(
            fontSize: p.size,
            color: Colors.white.withOpacity(p.opacity),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      textPainter.paint(canvas, Offset(actualX, actualY));
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlePainter oldDelegate) => true;
}
