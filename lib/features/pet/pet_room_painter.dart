import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/constants.dart';

/// Desenha o cenário / quartinho do bichinho (estilo Finch) com modo dia e noite.
class PetRoomPainter extends CustomPainter {
  PetRoomPainter({
    required this.roomTheme,
    required this.isSleeping,
    required this.animValue,
  });

  final PetRoomTheme roomTheme;
  final bool isSleeping;
  final double animValue;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    if (isSleeping && roomTheme != PetRoomTheme.noite) {
      _paintNightRoom(canvas, w, h);
      return;
    }

    switch (roomTheme) {
      case PetRoomTheme.quarto:
        _paintCozyRoom(canvas, w, h);
        break;
      case PetRoomTheme.jardim:
        _paintGarden(canvas, w, h);
        break;
      case PetRoomTheme.cafeteria:
        _paintCafe(canvas, w, h);
        break;
      case PetRoomTheme.praia:
        _paintBeach(canvas, w, h);
        break;
      case PetRoomTheme.noite:
        _paintCosmic(canvas, w, h);
        break;
    }
  }

  void _paintCozyRoom(Canvas canvas, double w, double h) {
    // Parede pastel rosada
    final wallPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFF1F2), Color(0xFFFFE4E6)],
      ).createShader(Rect.fromLTWH(0, 0, w, h * 0.72));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h * 0.72), wallPaint);

    // Piso madeira clarinha
    final floorPaint = Paint()..color = const Color(0xFFFDE68A).withOpacity(0.55);
    canvas.drawRect(Rect.fromLTWH(0, h * 0.72, w, h * 0.28), floorPaint);
    canvas.drawLine(
      Offset(0, h * 0.72),
      Offset(w, h * 0.72),
      Paint()
        ..color = Colors.white
        ..strokeWidth = 4,
    );

    // Janela à esquerda com céu azul e nuvem
    final winRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(20, 26, 68, 76),
      const Radius.circular(12),
    );
    canvas.drawRRect(winRect, Paint()..color = const Color(0xFFBAE6FD));
    canvas.drawCircle(const Offset(42, 48), 10, Paint()..color = const Color(0xFFFDE047));
    canvas.drawOval(Rect.fromLTWH(46, 60, 28, 13), Paint()..color = Colors.white.withOpacity(0.9));
    final framePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    canvas.drawRRect(winRect, framePaint);
    canvas.drawLine(const Offset(54, 26), const Offset(54, 102), framePaint);
    canvas.drawLine(const Offset(20, 64), const Offset(88, 64), framePaint);

    // Quadrinho de coração à direita
    final picRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w - 74, 34, 48, 48),
      const Radius.circular(10),
    );
    canvas.drawRRect(picRect, Paint()..color = Colors.white);
    canvas.drawRRect(
      picRect,
      Paint()
        ..color = const Color(0xFFFDA4AF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    canvas.drawCircle(Offset(w - 55, 55), 6, Paint()..color = const Color(0xFFE11D48));
    canvas.drawCircle(Offset(w - 45, 55), 6, Paint()..color = const Color(0xFFE11D48));
    final heartTip = Path()
      ..moveTo(w - 61, 57)
      ..lineTo(w - 50, 70)
      ..lineTo(w - 39, 57)
      ..close();
    canvas.drawPath(heartTip, Paint()..color = const Color(0xFFE11D48));

    // Vasinho de planta fofo no canto direito
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w - 38, h * 0.67), width: 22, height: 18),
      Paint()..color = const Color(0xFF22C55E),
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w - 46, h * 0.69), width: 16, height: 12),
      Paint()..color = const Color(0xFF16A34A),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w - 50, h * 0.70, 24, 20), const Radius.circular(5)),
      Paint()..color = const Color(0xFFEA580C),
    );

    // Tapetinho oval onde o Pet fica
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w / 2, h * 0.85), width: w * 0.62, height: 34),
      Paint()..color = const Color(0xFFFBCFE8),
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w / 2, h * 0.85), width: w * 0.52, height: 24),
      Paint()..color = Colors.white.withOpacity(0.55),
    );
  }

  void _paintGarden(Canvas canvas, double w, double h) {
    final skyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFBAE6FD), Color(0xFFE0F2FE)],
      ).createShader(Rect.fromLTWH(0, 0, w, h * 0.7));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), skyPaint);

    // Sol
    canvas.drawCircle(Offset(w - 44, 38), 22, Paint()..color = const Color(0xFFFDE047));
    // Nuvens se movendo suavemente
    final drift = sin(animValue * 2 * pi) * 8;
    _drawCloud(canvas, Offset(44 + drift, 42), 1.0);
    _drawCloud(canvas, Offset(w * 0.55 - drift, 34), 0.75);

    // Colinas verdes
    final hill1 = Path()
      ..moveTo(0, h * 0.72)
      ..quadraticBezierTo(w * 0.3, h * 0.58, w * 0.65, h * 0.72)
      ..quadraticBezierTo(w * 0.85, h * 0.78, w, h * 0.68)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(hill1, Paint()..color = const Color(0xFF86EFAC));

    final hill2 = Path()
      ..moveTo(0, h * 0.78)
      ..quadraticBezierTo(w * 0.5, h * 0.68, w, h * 0.80)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(hill2, Paint()..color = const Color(0xFF4ADE80));

    // Florzinhas no gramado
    _drawFlower(canvas, Offset(36, h * 0.84), const Color(0xFFF472B6));
    _drawFlower(canvas, Offset(66, h * 0.90), const Color(0xFFFBBF24));
    _drawFlower(canvas, Offset(w - 42, h * 0.86), const Color(0xFFA78BFA));
    _drawFlower(canvas, Offset(w - 72, h * 0.80), const Color(0xFFFB7185));
  }

  void _paintCafe(Canvas canvas, double w, double h) {
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h * 0.72), Paint()..color = const Color(0xFFFFFBEB));
    canvas.drawRect(Rect.fromLTWH(0, h * 0.72, w, h * 0.28), Paint()..color = const Color(0xFFD6B892));

    // Toldo listrado fofo no topo
    const stripeCount = 8;
    final sw = w / stripeCount;
    for (int i = 0; i < stripeCount; i++) {
      final color = i.isEven ? const Color(0xFFFB7185) : Colors.white;
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(i * sw, 0, sw, 26),
          bottomLeft: const Radius.circular(12),
          bottomRight: const Radius.circular(12),
        ),
        Paint()..color = color,
      );
    }

    // Prateleira com xícaras à esquerda
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(18, 68, 72, 7), const Radius.circular(3)),
      Paint()..color = const Color(0xFF92400E),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(28, 52, 16, 16), const Radius.circular(4)),
      Paint()..color = const Color(0xFFF472B6),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(56, 52, 16, 16), const Radius.circular(4)),
      Paint()..color = const Color(0xFF38BDF8),
    );

    // Tapete de cafeteria
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w / 2, h * 0.86), width: w * 0.62, height: 32),
      Paint()..color = const Color(0xFFFEF3C7),
    );
  }

  void _paintBeach(Canvas canvas, double w, double h) {
    final sky = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFDA4AF), Color(0xFFFDE68A)],
      ).createShader(Rect.fromLTWH(0, 0, w, h * 0.62));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h * 0.62), sky);

    // Sol do pôr do sol
    canvas.drawCircle(Offset(w * 0.74, h * 0.52), 28, Paint()..color = const Color(0xFFFFF7ED));

    // Mar
    canvas.drawRect(Rect.fromLTWH(0, h * 0.58, w, h * 0.18), Paint()..color = const Color(0xFF38BDF8));

    // Areia fofa
    final sand = Path()
      ..moveTo(0, h * 0.74)
      ..quadraticBezierTo(w * 0.5, h * 0.68, w, h * 0.76)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(sand, Paint()..color = const Color(0xFFFDE68A));
  }

  void _paintCosmic(Canvas canvas, double w, double h) {
    final space = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF1E1B4B), Color(0xFF4C1D95), Color(0xFF831843)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), space);

    // Estrelinhas cintilantes
    final starPaint = Paint()..color = Colors.white.withOpacity(0.7 + sin(animValue * 2 * pi) * 0.25);
    final stars = [
      Offset(w * 0.12, 34),
      Offset(w * 0.28, 62),
      Offset(w * 0.82, 40),
      Offset(w * 0.68, 28),
      Offset(w * 0.90, 96),
      Offset(w * 0.15, 115),
    ];
    for (final s in stars) {
      canvas.drawCircle(s, 2.3, starPaint);
    }

    // Planeta com anel
    canvas.drawCircle(Offset(w - 46, 56), 16, Paint()..color = const Color(0xFFF472B6));
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w - 46, 56), width: 46, height: 11),
      Paint()
        ..color = const Color(0xFFFDE68A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // Nuvem mágica onde o pet flutua
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w / 2, h * 0.86), width: w * 0.64, height: 34),
      Paint()..color = Colors.white.withOpacity(0.25),
    );
  }

  void _paintNightRoom(Canvas canvas, double w, double h) {
    final night = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF1E1B4B), Color(0xFF312E81), Color(0xFF3730A3)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), night);

    // Lua crescente
    canvas.drawCircle(const Offset(42, 42), 16, Paint()..color = const Color(0xFFFDE68A));
    canvas.drawCircle(const Offset(48, 38), 14, Paint()..color = const Color(0xFF1E1B4B));

    // Estrelas
    final star = Paint()..color = const Color(0xFFFEF08A).withOpacity(0.8);
    canvas.drawCircle(Offset(w - 40, 38), 2.5, star);
    canvas.drawCircle(Offset(w - 75, 58), 2.0, star);
    canvas.drawCircle(Offset(w * 0.32, 32), 2.2, star);

    // Caminha quentinha para dormir
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w / 2, h * 0.86), width: w * 0.64, height: 34),
      Paint()..color = const Color(0xFF6366F1).withOpacity(0.55),
    );
  }

  void _drawCloud(Canvas canvas, Offset center, double scale) {
    final p = Paint()..color = Colors.white.withOpacity(0.9);
    canvas.drawCircle(center, 14 * scale, p);
    canvas.drawCircle(center + Offset(-12 * scale, 4 * scale), 10 * scale, p);
    canvas.drawCircle(center + Offset(12 * scale, 4 * scale), 11 * scale, p);
  }

  void _drawFlower(Canvas canvas, Offset center, Color petalColor) {
    final p = Paint()..color = petalColor;
    for (int i = 0; i < 5; i++) {
      final angle = i * (2 * pi / 5);
      canvas.drawCircle(center + Offset(cos(angle) * 5, sin(angle) * 5), 3.5, p);
    }
    canvas.drawCircle(center, 3.0, Paint()..color = const Color(0xFFFDE047));
  }

  @override
  bool shouldRepaint(covariant PetRoomPainter oldDelegate) =>
      oldDelegate.roomTheme != roomTheme ||
      oldDelegate.isSleeping != isSleeping ||
      oldDelegate.animValue != animValue;
}
