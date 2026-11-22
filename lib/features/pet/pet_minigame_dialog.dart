import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';

class _FallingItem {
  _FallingItem({
    required this.id,
    required this.x,
    required this.y,
    required this.speed,
    required this.emoji,
    required this.points,
  });

  final int id;
  final double x; // 0.08..0.85
  double y; // 0..1
  final double speed;
  final String emoji;
  final int points;
}

/// Mini-joguinho divertido de 15 segundos: "Pegue os Corações!"
/// Retorna a pontuação final ao fechar.
class PetMiniGameDialog extends StatefulWidget {
  const PetMiniGameDialog({super.key, required this.petName});

  final String petName;

  @override
  State<PetMiniGameDialog> createState() => _PetMiniGameDialogState();
}

class _PetMiniGameDialogState extends State<PetMiniGameDialog> {
  final Random _rnd = Random();
  final List<_FallingItem> _items = [];
  Timer? _loopTimer;
  Timer? _countdownTimer;
  int _nextId = 0;
  int _secondsLeft = 15;
  int _score = 0;
  bool _finished = false;
  int _tickCount = 0;

  @override
  void initState() {
    super.initState();
    _startGame();
  }

  void _startGame() {
    _spawnItem();
    _loopTimer = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (!mounted || _finished) return;
      setState(() {
        _tickCount++;
        if (_tickCount % 9 == 0) {
          _spawnItem();
        }
        for (final item in _items) {
          item.y += item.speed;
        }
        _items.removeWhere((item) => item.y > 1.05);
      });
    });

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_secondsLeft <= 1) {
        _finishGame();
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  void _spawnItem() {
    final roll = _rnd.nextDouble();
    String emoji;
    int points;
    double speed;
    if (roll < 0.65) {
      emoji = '❤️';
      points = 1;
      speed = 0.022 + _rnd.nextDouble() * 0.014;
    } else if (roll < 0.88) {
      emoji = '⭐';
      points = 3;
      speed = 0.028 + _rnd.nextDouble() * 0.015;
    } else {
      emoji = '💤';
      points = -1;
      speed = 0.020 + _rnd.nextDouble() * 0.010;
    }

    _items.add(_FallingItem(
      id: _nextId++,
      x: 0.08 + _rnd.nextDouble() * 0.76,
      y: -0.05,
      speed: speed,
      emoji: emoji,
      points: points,
    ));
  }

  void _tapItem(_FallingItem item) {
    if (_finished) return;
    HapticFeedback.lightImpact();
    setState(() {
      _score = max(0, _score + item.points);
      _items.removeWhere((e) => e.id == item.id);
    });
  }

  void _finishGame() {
    _loopTimer?.cancel();
    _countdownTimer?.cancel();
    HapticFeedback.mediumImpact();
    setState(() {
      _secondsLeft = 0;
      _finished = true;
    });
  }

  @override
  void dispose() {
    _loopTimer?.cancel();
    _countdownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(Icons.videogame_asset_rounded, color: AppTheme.primaryColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Brincando com ${widget.petName}!',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _secondsLeft <= 5 ? const Color(0xFFFFE4E6) : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '⏱️ ${_secondsLeft}s',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: _secondsLeft <= 5 ? AppTheme.primaryColor : const Color(0xFF334155),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Toque em ❤️ (+1) e ⭐ (+3), evite 💤!',
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
                Text(
                  'Pontos: $_score',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Área do mini-game
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Container(
                height: 300,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFFFF1F2), Color(0xFFFFE4E6)],
                  ),
                  border: Border.all(color: const Color(0xFFFECDD3), width: 2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: _finished
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('🎉', style: TextStyle(fontSize: 52)),
                              const SizedBox(height: 8),
                              Text(
                                'Você fez $_score pontos!',
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF9F1239),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${widget.petName} amou brincar com você!\n+${15 + _score} XP e +${5 + (_score ~/ 2)} moedinhas 🪙',
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.4),
                              ),
                            ],
                          ),
                        ),
                      )
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          return Stack(
                            children: [
                              for (final item in _items)
                                Positioned(
                                  left: item.x * constraints.maxWidth,
                                  top: item.y * constraints.maxHeight,
                                  child: GestureDetector(
                                    onTap: () => _tapItem(item),
                                    child: Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.75),
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppTheme.primaryColor.withOpacity(0.15),
                                            blurRadius: 8,
                                          ),
                                        ],
                                      ),
                                      child: Text(item.emoji, style: const TextStyle(fontSize: 28)),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(context, _finished ? _score : null),
                child: Text(_finished ? 'Resgatar Recompensa! 🎁' : 'Sair'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
