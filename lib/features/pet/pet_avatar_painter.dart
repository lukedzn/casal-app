import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/constants.dart';

/// Desenha o bichinho kawaii do casal (Gatinho, Cachorrinho, Pandinha ou Coelhinho)
/// com expressões faciais vivas e acessórios desbloqueáveis.
class PetAvatarPainter extends CustomPainter {
  PetAvatarPainter({
    required this.species,
    required this.accessory,
    required this.moodKey,
    required this.isBlinking,
    required this.breathValue,
  });

  final PetSpecies species;
  final PetAccessory accessory;
  final String moodKey;
  final bool isBlinking;
  final double breathValue; // 0..1

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2 + 10 + sin(breathValue * 2 * pi) * 3.5;
    final scale = min(size.width, size.height) / 180.0;

    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(scale);

    // Sombra fofinha no chão
    final shadowPaint = Paint()..color = Colors.black.withOpacity(0.08);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 62), width: 92 - sin(breathValue * 2 * pi) * 4, height: 18),
      shadowPaint,
    );

    // Cores por espécie
    Color bodyColor;
    Color bellyColor;
    Color earColor;
    Color innerEarColor;
    Color outlineColor;

    switch (species) {
      case PetSpecies.gatinho:
        bodyColor = const Color(0xFFFFD6A5);
        bellyColor = const Color(0xFFFFF3E0);
        earColor = const Color(0xFFFFC078);
        innerEarColor = const Color(0xFFFF9EB5);
        outlineColor = const Color(0xFF7C4A2D);
        break;
      case PetSpecies.cachorrinho:
        bodyColor = const Color(0xFFE6B88A);
        bellyColor = const Color(0xFFFFF4E6);
        earColor = const Color(0xFFB07549);
        innerEarColor = const Color(0xFFD99B6C);
        outlineColor = const Color(0xFF5C3A21);
        break;
      case PetSpecies.pandinha:
        bodyColor = const Color(0xFFFFFFFF);
        bellyColor = const Color(0xFFF8FAFC);
        earColor = const Color(0xFF1E293B);
        innerEarColor = const Color(0xFF334155);
        outlineColor = const Color(0xFF1E293B);
        break;
      case PetSpecies.coelhinho:
        bodyColor = const Color(0xFFFFF0F5);
        bellyColor = const Color(0xFFFFFFFF);
        earColor = const Color(0xFFFFE4EC);
        innerEarColor = const Color(0xFFFF9EBB);
        outlineColor = const Color(0xFF884A63);
        break;
    }

    final strokePaint = Paint()
      ..color = outlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final bodyPaint = Paint()..color = bodyColor;
    final earPaint = Paint()..color = earColor;
    final innerEarPaint = Paint()..color = innerEarColor;

    // 1. Orelhinhas (atrás da cabeça)
    _drawEars(canvas, earPaint, innerEarPaint, strokePaint);

    // 2. Corpinho oval fofinho
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: const Offset(0, 6), width: 112, height: 102),
      const Radius.circular(52),
    );
    canvas.drawRRect(bodyRect, bodyPaint);
    canvas.drawRRect(bodyRect, strokePaint);

    // Manchinhas / Barriguinha
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 26), width: 64, height: 42),
      Paint()..color = bellyColor,
    );

    if (species == PetSpecies.pandinha) {
      // Manchas dos olhos do panda
      final patchPaint = Paint()..color = const Color(0xFF1E293B);
      canvas.save();
      canvas.translate(-22, -4);
      canvas.rotate(-0.2);
      canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 28, height: 22), patchPaint);
      canvas.restore();

      canvas.save();
      canvas.translate(22, -4);
      canvas.rotate(0.2);
      canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 28, height: 22), patchPaint);
      canvas.restore();
    } else if (species == PetSpecies.gatinho) {
      // Listrinhas fofas na testa do gatinho
      final stripePaint = Paint()
        ..color = const Color(0xFFE09F63)
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(const Offset(0, -40), const Offset(0, -30), stripePaint);
      canvas.drawLine(const Offset(-11, -38), const Offset(-8, -30), stripePaint);
      canvas.drawLine(const Offset(11, -38), const Offset(8, -30), stripePaint);
    }

    // 3. Patinhas
    final pawColor = species == PetSpecies.pandinha ? const Color(0xFF1E293B) : bodyColor;
    final pawPaint = Paint()..color = pawColor;
    canvas.drawOval(Rect.fromCenter(center: const Offset(-32, 48), width: 24, height: 16), pawPaint);
    canvas.drawOval(Rect.fromCenter(center: const Offset(-32, 48), width: 24, height: 16), strokePaint);
    canvas.drawOval(Rect.fromCenter(center: const Offset(32, 48), width: 24, height: 16), pawPaint);
    canvas.drawOval(Rect.fromCenter(center: const Offset(32, 48), width: 24, height: 16), strokePaint);

    // 4. Bochechinhas rosadas
    final blushAlpha = moodKey == 'radiante' ? 0.65 : 0.35;
    final blushPaint = Paint()..color = const Color(0xFFFF6B8B).withOpacity(blushAlpha);
    canvas.drawOval(Rect.fromCenter(center: const Offset(-34, 8), width: 18, height: 10), blushPaint);
    canvas.drawOval(Rect.fromCenter(center: const Offset(34, 8), width: 18, height: 10), blushPaint);

    // 5. Olhos e Expressão Facial
    _drawFace(canvas, outlineColor);

    // 6. Bigodinhos do gatinho
    if (species == PetSpecies.gatinho) {
      final wPaint = Paint()
        ..color = outlineColor.withOpacity(0.6)
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(const Offset(-46, 2), const Offset(-60, -1), wPaint);
      canvas.drawLine(const Offset(-46, 9), const Offset(-60, 11), wPaint);
      canvas.drawLine(const Offset(46, 2), const Offset(60, -1), wPaint);
      canvas.drawLine(const Offset(46, 9), const Offset(60, 11), wPaint);
    }

    // 7. Acessório no topo da cabeça
    _drawAccessory(canvas);

    // 8. Efeitos de estado (sujinho / dormindo)
    if (moodKey == 'sujinho') {
      final dirtPaint = Paint()..color = const Color(0xFF92400E).withOpacity(0.28);
      canvas.drawCircle(const Offset(-28, 30), 6, dirtPaint);
      canvas.drawCircle(const Offset(26, 24), 5, dirtPaint);
      canvas.drawCircle(const Offset(18, 36), 4, dirtPaint);
    }

    canvas.restore();
  }

  void _drawEars(Canvas canvas, Paint earPaint, Paint innerEarPaint, Paint strokePaint) {
    final earWiggle = sin(breathValue * 2 * pi) * 0.04;

    if (species == PetSpecies.gatinho) {
      // Orelhas triangulares pontudas
      final leftEar = Path()
        ..moveTo(-44, -26)
        ..lineTo(-50, -64)
        ..lineTo(-14, -42)
        ..close();
      final leftInner = Path()
        ..moveTo(-40, -32)
        ..lineTo(-44, -54)
        ..lineTo(-22, -41)
        ..close();
      canvas.drawPath(leftEar, earPaint);
      canvas.drawPath(leftInner, innerEarPaint);
      canvas.drawPath(leftEar, strokePaint);

      final rightEar = Path()
        ..moveTo(44, -26)
        ..lineTo(50, -64)
        ..lineTo(14, -42)
        ..close();
      final rightInner = Path()
        ..moveTo(40, -32)
        ..lineTo(44, -54)
        ..lineTo(22, -41)
        ..close();
      canvas.drawPath(rightEar, earPaint);
      canvas.drawPath(rightInner, innerEarPaint);
      canvas.drawPath(rightEar, strokePaint);
    } else if (species == PetSpecies.cachorrinho) {
      // Orelhinhas caídas fofas
      canvas.save();
      canvas.translate(-48, -14);
      canvas.rotate(0.28 + earWiggle);
      final left = RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, 14), width: 26, height: 50),
        const Radius.circular(14),
      );
      canvas.drawRRect(left, earPaint);
      canvas.drawRRect(left, strokePaint);
      canvas.restore();

      canvas.save();
      canvas.translate(48, -14);
      canvas.rotate(-0.28 - earWiggle);
      final right = RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, 14), width: 26, height: 50),
        const Radius.circular(14),
      );
      canvas.drawRRect(right, earPaint);
      canvas.drawRRect(right, strokePaint);
      canvas.restore();
    } else if (species == PetSpecies.pandinha) {
      // Orelhas redondinhas de panda
      canvas.drawCircle(const Offset(-38, -42), 18, earPaint);
      canvas.drawCircle(const Offset(-38, -42), 18, strokePaint);
      canvas.drawCircle(const Offset(38, -42), 18, earPaint);
      canvas.drawCircle(const Offset(38, -42), 18, strokePaint);
    } else {
      // Orelhas compridas de coelhinho
      canvas.save();
      canvas.translate(-22, -40);
      canvas.rotate(-0.18 + earWiggle);
      final left = RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, -24), width: 24, height: 56),
        const Radius.circular(12),
      );
      final leftIn = RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, -24), width: 12, height: 40),
        const Radius.circular(8),
      );
      canvas.drawRRect(left, earPaint);
      canvas.drawRRect(leftIn, innerEarPaint);
      canvas.drawRRect(left, strokePaint);
      canvas.restore();

      canvas.save();
      canvas.translate(22, -40);
      canvas.rotate(0.18 - earWiggle);
      final right = RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, -24), width: 24, height: 56),
        const Radius.circular(12),
      );
      final rightIn = RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, -24), width: 12, height: 40),
        const Radius.circular(8),
      );
      canvas.drawRRect(right, earPaint);
      canvas.drawRRect(rightIn, innerEarPaint);
      canvas.drawRRect(right, strokePaint);
      canvas.restore();
    }
  }

  void _drawFace(Canvas canvas, Color outlineColor) {
    final eyeColor = species == PetSpecies.pandinha ? Colors.white : const Color(0xFF1E293B);
    final linePaint = Paint()
      ..color = outlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    final eyeArcPaint = Paint()
      ..color = species == PetSpecies.pandinha ? Colors.white : outlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;

    if (moodKey == 'dormindo' || isBlinking) {
      // Olhinhos fechados U / arco pra baixo
      final leftClosed = Path()
        ..moveTo(-30, -4)
        ..quadraticBezierTo(-22, 3, -14, -4);
      final rightClosed = Path()
        ..moveTo(14, -4)
        ..quadraticBezierTo(22, 3, 30, -4);
      canvas.drawPath(leftClosed, eyeArcPaint);
      canvas.drawPath(rightClosed, eyeArcPaint);
    } else if (moodKey == 'radiante') {
      // Olhinhos sorridentes ^ ^
      final leftHappy = Path()
        ..moveTo(-30, -1)
        ..quadraticBezierTo(-22, -12, -14, -1);
      final rightHappy = Path()
        ..moveTo(14, -1)
        ..quadraticBezierTo(22, -12, 30, -1);
      canvas.drawPath(leftHappy, eyeArcPaint);
      canvas.drawPath(rightHappy, eyeArcPaint);
    } else {
      // Olhinhos redondos com brilho kawaii
      final radius = (moodKey == 'faminto' || moodKey == 'carente') ? 8.5 : 7.5;
      canvas.drawCircle(const Offset(-22, -4), radius, Paint()..color = eyeColor);
      canvas.drawCircle(const Offset(22, -4), radius, Paint()..color = eyeColor);

      // Brilho dentro dos olhos
      final shineColor = species == PetSpecies.pandinha ? const Color(0xFF1E293B) : Colors.white;
      if (species == PetSpecies.pandinha) {
        canvas.drawCircle(const Offset(-22, -4), 4.5, Paint()..color = shineColor);
        canvas.drawCircle(const Offset(22, -4), 4.5, Paint()..color = shineColor);
        canvas.drawCircle(const Offset(-20, -6), 2.0, Paint()..color = Colors.white);
        canvas.drawCircle(const Offset(24, -6), 2.0, Paint()..color = Colors.white);
      } else {
        canvas.drawCircle(const Offset(-24.5, -6.5), 2.6, Paint()..color = Colors.white);
        canvas.drawCircle(const Offset(19.5, -6.5), 2.6, Paint()..color = Colors.white);
        canvas.drawCircle(const Offset(-19.5, -1.5), 1.3, Paint()..color = Colors.white);
        canvas.drawCircle(const Offset(24.5, -1.5), 1.3, Paint()..color = Colors.white);
      }
    }

    // Narizinho
    final noseColor = species == PetSpecies.coelhinho ? const Color(0xFFFF6B8B) : outlineColor;
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 5), width: 10, height: 7),
      Paint()..color = noseColor,
    );

    // Boquinha
    if (moodKey == 'faminto' || moodKey == 'carente' || moodKey == 'sujinho' || moodKey == 'cansado') {
      // Tristonho / pidão
      final sadMouth = Path()
        ..moveTo(-7, 17)
        ..quadraticBezierTo(0, 11, 7, 17);
      canvas.drawPath(sadMouth, linePaint);
    } else if (moodKey == 'dormindo') {
      // Boquinha redondinha "o"
      canvas.drawCircle(const Offset(0, 15), 3.5, linePaint);
    } else {
      // Boquinha kawaii "w"
      final smile = Path()
        ..moveTo(-9, 12)
        ..quadraticBezierTo(-4.5, 19, 0, 12)
        ..quadraticBezierTo(4.5, 19, 9, 12);
      canvas.drawPath(smile, linePaint);
    }
  }

  void _drawAccessory(Canvas canvas) {
    switch (accessory) {
      case PetAccessory.nenhum:
        return;
      case PetAccessory.lacinho:
        final bowPaint = Paint()..color = const Color(0xFFE11D48);
        final bowBorder = Paint()
          ..color = const Color(0xFF9F1239)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0;
        final leftWing = Path()
          ..moveTo(-4, -46)
          ..lineTo(-22, -56)
          ..lineTo(-22, -36)
          ..close();
        final rightWing = Path()
          ..moveTo(4, -46)
          ..lineTo(22, -56)
          ..lineTo(22, -36)
          ..close();
        canvas.drawPath(leftWing, bowPaint);
        canvas.drawPath(rightWing, bowPaint);
        canvas.drawPath(leftWing, bowBorder);
        canvas.drawPath(rightWing, bowBorder);
        canvas.drawCircle(const Offset(0, -46), 6, bowPaint);
        canvas.drawCircle(const Offset(0, -46), 6, bowBorder);
        break;

      case PetAccessory.coroa:
        final crownPath = Path()
          ..moveTo(-22, -44)
          ..lineTo(-26, -68)
          ..lineTo(-10, -56)
          ..lineTo(0, -74)
          ..lineTo(10, -56)
          ..lineTo(26, -68)
          ..lineTo(22, -44)
          ..close();
        canvas.drawPath(crownPath, Paint()..color = const Color(0xFFFBBF24));
        canvas.drawPath(
          crownPath,
          Paint()
            ..color = const Color(0xFFB45309)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..strokeJoin = StrokeJoin.round,
        );
        canvas.drawCircle(const Offset(0, -53), 4, Paint()..color = const Color(0xFFE11D48));
        break;

      case PetAccessory.oculos:
        final lensPaint = Paint()..color = const Color(0xFF0F172A);
        final framePaint = Paint()
          ..color = const Color(0xFFE11D48)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0;
        final leftLens = RRect.fromRectAndRadius(
          Rect.fromCenter(center: const Offset(-22, -4), width: 32, height: 20),
          const Radius.circular(6),
        );
        final rightLens = RRect.fromRectAndRadius(
          Rect.fromCenter(center: const Offset(22, -4), width: 32, height: 20),
          const Radius.circular(6),
        );
        canvas.drawRRect(leftLens, lensPaint);
        canvas.drawRRect(rightLens, lensPaint);
        canvas.drawRRect(leftLens, framePaint);
        canvas.drawRRect(rightLens, framePaint);
        canvas.drawLine(const Offset(-6, -5), const Offset(6, -5), framePaint);
        // Reflexo nos óculos
        final glint = Paint()
          ..color = Colors.white.withOpacity(0.45)
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(const Offset(-30, -9), const Offset(-24, -1), glint);
        canvas.drawLine(const Offset(14, -9), const Offset(20, -1), glint);
        break;

      case PetAccessory.festa:
        final hatPath = Path()
          ..moveTo(-18, -44)
          ..lineTo(0, -82)
          ..lineTo(18, -44)
          ..close();
        canvas.drawPath(hatPath, Paint()..color = const Color(0xFF8B5CF6));
        canvas.drawPath(
          hatPath,
          Paint()
            ..color = const Color(0xFF5B21B6)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2,
        );
        canvas.drawCircle(const Offset(0, -84), 6, Paint()..color = const Color(0xFFFBBF24));
        canvas.drawCircle(const Offset(-4, -56), 3, Paint()..color = const Color(0xFFF472B6));
        canvas.drawCircle(const Offset(6, -63), 3, Paint()..color = const Color(0xFF34D399));
        break;

      case PetAccessory.aureola:
        final haloPaint = Paint()
          ..color = const Color(0xFFFBBF24)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5.0;
        final glowPaint = Paint()
          ..color = const Color(0xFFFDE68A).withOpacity(0.6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9.0;
        final rect = Rect.fromCenter(center: const Offset(0, -64), width: 46, height: 14);
        canvas.drawOval(rect, glowPaint);
        canvas.drawOval(rect, haloPaint);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant PetAvatarPainter oldDelegate) =>
      oldDelegate.species != species ||
      oldDelegate.accessory != accessory ||
      oldDelegate.moodKey != moodKey ||
      oldDelegate.isBlinking != isBlinking ||
      oldDelegate.breathValue != breathValue;
}
