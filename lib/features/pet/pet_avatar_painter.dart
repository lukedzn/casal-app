import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/constants.dart';

/// Desenha o bichinho de corpo inteiro estilo Talking Tom Cat super fofo (3D-soft kawaii):
/// cabeça grande expressiva, olhos com íris colorida brilhante, focinho 3D, rabinho abanando,
/// bracinhos e reações específicas ao toque (cafuné ronronando, cócegas rindo, comendo, dormindo).
class PetAvatarPainter extends CustomPainter {
  PetAvatarPainter({
    required this.species,
    required this.accessory,
    required this.moodKey,
    required this.isBlinking,
    required this.breathValue,
    this.interactionMode = 'idle', // idle, purring, laughing, eating
  });

  final PetSpecies species;
  final PetAccessory accessory;
  final String moodKey;
  final bool isBlinking;
  final double breathValue; // 0..1
  final String interactionMode;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final breathOffset = sin(breathValue * 2 * pi) * 2.8;
    final giggleTilt = interactionMode == 'laughing' ? sin(breathValue * 8 * pi) * 0.08 : 0.0;
    final cy = size.height * 0.56 + breathOffset;
    final scale = min(size.width, size.height) / 215.0;
    // Bolinha: pandinha redondinha estilo a referência (corpo e cabeça fundidos numa esfera).
    final isPanda = species == PetSpecies.pandinha;
    // Balanço idle sutil só da pandinha: ela "respira" de um lado para o outro.
    final idleSway = isPanda ? sin(breathValue * 2 * pi) * 0.02 : 0.0;

    canvas.save();
    canvas.translate(cx, cy);
    canvas.rotate(giggleTilt + idleSway);
    canvas.scale(scale);

    // Paleta suave 3D por espécie
    Color furLight;
    Color furMain;
    Color furShadow;
    Color bellyColor;
    Color earOuter;
    Color earInner;
    Color irisColor;
    Color outlineColor;

    switch (species) {
      case PetSpecies.gatinho:
        // Estilo Talking Tom fofo (cinza-creme aveludado com olhos esmeralda!)
        furLight = const Color(0xFFF3E8FF);
        furMain = const Color(0xFFD6C7D8);
        furShadow = const Color(0xFFB39DB8);
        bellyColor = const Color(0xFFFFFBFD);
        earOuter = const Color(0xFFC5B1C9);
        earInner = const Color(0xFFFFA3BD);
        irisColor = const Color(0xFF10B981);
        outlineColor = const Color(0xFF5B4860);
        break;
      case PetSpecies.cachorrinho:
        furLight = const Color(0xFFFFEDD5);
        furMain = const Color(0xFFE9B989);
        furShadow = const Color(0xFFC98F5A);
        bellyColor = const Color(0xFFFFFAF0);
        earOuter = const Color(0xFFB47443);
        earInner = const Color(0xFFDFA272);
        irisColor = const Color(0xFFD97706);
        outlineColor = const Color(0xFF5C3A21);
        break;
      case PetSpecies.pandinha:
        furLight = const Color(0xFFFFFFFF);
        furMain = const Color(0xFFF8FAFC);
        furShadow = const Color(0xFFE2E8F0);
        bellyColor = const Color(0xFFFFFFFF);
        earOuter = const Color(0xFF1E293B);
        earInner = const Color(0xFF334155);
        irisColor = const Color(0xFF0EA5E9);
        outlineColor = const Color(0xFF1E293B);
        break;
      case PetSpecies.coelhinho:
        furLight = const Color(0xFFFFFFFF);
        furMain = const Color(0xFFFFE9F0);
        furShadow = const Color(0xFFFBCFE8);
        bellyColor = const Color(0xFFFFFFFF);
        earOuter = const Color(0xFFFFDCE8);
        earInner = const Color(0xFFFF96B8);
        irisColor = const Color(0xFFEC4899);
        outlineColor = const Color(0xFF833A58);
        break;
    }

    final stroke = Paint()
      ..color = outlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // 1. Sombra no chão
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 78), width: 102 - breathOffset * 2, height: 18),
      Paint()..color = Colors.black.withOpacity(0.12),
    );

    // 2. Rabinho animado atrás do corpo!
    _drawTail(canvas, furMain, furShadow, outlineColor);

    // 3. Corpinho: pandinha é uma bolota única (cabeça + corpo fundidos numa esfera fofa);
    // as outras espécies mantêm o corpinho em forma de pêra estilo Talking Tom.
    if (isPanda) {
      _drawPandaBall(canvas, furLight, furMain, furShadow, outlineColor);
    } else {
      final bodyPath = Path()
        ..moveTo(-36, 4)
        ..cubicTo(-48, 34, -44, 70, 0, 72)
        ..cubicTo(44, 70, 48, 34, 36, 4)
        ..close();

      final bodyGrad = Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.25, -0.3),
          radius: 0.9,
          colors: [furLight, furMain, furShadow],
        ).createShader(const Rect.fromLTWH(-48, 0, 96, 75));

      canvas.drawPath(bodyPath, bodyGrad);
      canvas.drawPath(bodyPath, stroke);

      // Barriguinha fofinha
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, 42), width: 48, height: 42),
        Paint()..color = bellyColor,
      );
    }

    // 4. Patinhas de baixo sentadinhas com almofadinhas rosadas!
    final footColor = species == PetSpecies.pandinha ? const Color(0xFF1E293B) : furMain;
    _drawFoot(canvas, const Offset(-26, 68), footColor, stroke);
    _drawFoot(canvas, const Offset(26, 68), footColor, stroke);

    // 5. Bracinhos que se mexem (levantam quando ri/pula!) — a pandinha bolinha tem as
    // patinhas pretas juntinhas na frente, como na referência, em vez de bracinhos laterais.
    if (isPanda) {
      _drawPandaFrontPaws(canvas, stroke);
    } else {
      final armLift = (interactionMode == 'laughing' || moodKey == 'radiante')
          ? -0.65 + sin(breathValue * 6 * pi) * 0.18
          : sin(breathValue * 2 * pi) * 0.08;
      _drawArm(canvas, const Offset(-38, 26), armLift, true, footColor, stroke);
      _drawArm(canvas, const Offset(38, 26), -armLift, false, footColor, stroke);
    }

    // Cachecol no pescocinho (se equipado!)
    if (accessory == PetAccessory.cachecol) {
      _drawScarf(canvas);
    }

    // 6. Orelhinhas (atrás da cabeça)
    _drawEars(canvas, earOuter, earInner, stroke);

    // 7. Cabeça grande estilo Talking Tom (bochechinhas cheias + degradê 3D).
    // Na pandinha bolinha a cabeça já é o próprio corpo redondo, então não há
    // contorno de cabeça separado (evita uma linha cortando a esfera).
    if (!isPanda) {
      final headPath = Path()
        ..moveTo(0, -68)
        ..cubicTo(42, -68, 56, -42, 54, -14)
        ..cubicTo(56, 8, 36, 20, 0, 20)
        ..cubicTo(-36, 20, -56, 8, -54, -14)
        ..cubicTo(-56, -42, -42, -68, 0, -68)
        ..close();

      final headGrad = Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.25, -0.45),
          radius: 0.95,
          colors: [furLight, furMain, furShadow],
        ).createShader(const Rect.fromLTWH(-58, -70, 116, 94));

      canvas.drawPath(headPath, headGrad);
      canvas.drawPath(headPath, stroke);
    }

    // Detalhes da testa / panda
    if (species == PetSpecies.gatinho) {
      // Listrinhas fofas na testa + tufinho de pelo
      final stripe = Paint()
        ..color = furShadow.withOpacity(0.9)
        ..strokeWidth = 3.8
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(const Offset(0, -62), const Offset(0, -50), stripe);
      canvas.drawLine(const Offset(-12, -59), const Offset(-9, -49), stripe);
      canvas.drawLine(const Offset(12, -59), const Offset(9, -49), stripe);
    } else if (species == PetSpecies.pandinha) {
      // Manchas pretas grandes e ovais ao redor dos olhos, como na referência.
      final patch = Paint()..color = const Color(0xFF1E293B);
      canvas.save();
      canvas.translate(-24, -24);
      canvas.rotate(-0.30);
      canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 34, height: 42), patch);
      canvas.restore();
      canvas.save();
      canvas.translate(24, -24);
      canvas.rotate(0.30);
      canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 34, height: 42), patch);
      canvas.restore();
    }

    // 8. Focinho claro fofinho (muzzle) + Bochechas rosadas.
    // A pandinha bolinha não tem focinho claro: o rostinho é a própria esfera branca.
    if (!isPanda) {
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, -2), width: 42, height: 26),
        Paint()..color = bellyColor,
      );
    }

    // Bochechas rosadas fortes na pandinha, como na referência — duas camadas
    // (base maior e suave + centro mais vivo) para ficarem bem fofinhas.
    final blushOpacity = isPanda
        ? 0.62
        : (moodKey == 'radiante' || interactionMode == 'purring')
            ? 0.65
            : 0.38;
    final blush = Paint()..color = const Color(0xFFFF6B8B).withOpacity(blushOpacity);
    final blushW = isPanda ? 27.0 : 17.0;
    final blushH = isPanda ? 15.0 : 10.0;
    canvas.drawOval(Rect.fromCenter(center: Offset(-36, -6), width: blushW, height: blushH), blush);
    canvas.drawOval(Rect.fromCenter(center: Offset(36, -6), width: blushW, height: blushH), blush);
    if (isPanda) {
      final blushCore = Paint()..color = const Color(0xFFFF8FA3).withOpacity(0.55);
      canvas.drawOval(Rect.fromCenter(center: const Offset(-36, -6), width: 16, height: 9), blushCore);
      canvas.drawOval(Rect.fromCenter(center: const Offset(36, -6), width: 16, height: 9), blushCore);
    }

    // 9. Olhos expressivos 3D estilo Tom Cat + Sobrancelhas + Boca
    _drawExpressiveFace(canvas, irisColor, outlineColor);

    // Bigodinhos do gatinho
    if (species == PetSpecies.gatinho) {
      final whisker = Paint()
        ..color = outlineColor.withOpacity(0.55)
        ..strokeWidth = 1.9
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(const Offset(-42, -6), const Offset(-62, -10), whisker);
      canvas.drawLine(const Offset(-44, 0), const Offset(-63, 2), whisker);
      canvas.drawLine(const Offset(42, -6), const Offset(62, -10), whisker);
      canvas.drawLine(const Offset(44, 0), const Offset(63, 2), whisker);
    }

    // 10. Acessório na cabeça / olhos
    if (accessory != PetAccessory.cachecol) {
      _drawHeadAccessory(canvas);
    }

    // Manchinhas de sujeira se estiver sujinho
    if (moodKey == 'sujinho') {
      final dirt = Paint()..color = const Color(0xFF92400E).withOpacity(0.28);
      canvas.drawCircle(const Offset(-22, 42), 6, dirt);
      canvas.drawCircle(const Offset(24, 34), 5, dirt);
      canvas.drawCircle(const Offset(-28, -2), 4, dirt);
    }

    canvas.restore();
  }

  /// Bolota 3D macia da pandinha: degradê radial profundo com luz vindo de
  /// cima-esquerda, sombra ambiente embaixo, brilho especular no topo, luz de
  /// contorno (rim light) quente na borda inferior-direita e contorno de pelinho
  /// suave (traço com leve desfoque por baixo do traço nítido).
  void _drawPandaBall(
    Canvas canvas,
    Color furLight,
    Color furMain,
    Color furShadow,
    Color outlineColor,
  ) {
    const center = Offset(0, 8);
    const radius = 66.0;

    // Contorno de pelinho suave: traço desfocado por baixo do traço nítido.
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = outlineColor.withOpacity(0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5),
    );

    // Degradê radial profundo (luz de cima-esquerda → sombra na borda).
    final bodyGrad = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.32, -0.42),
        radius: 1.08,
        colors: [
          const Color(0xFFFFFFFF),
          furLight,
          furMain,
          const Color(0xFFE6EBF1),
          const Color(0xFFD2D9E2),
        ],
        stops: const [0.0, 0.28, 0.58, 0.84, 1.0],
      ).createShader(const Rect.fromLTWH(-66, -58, 132, 132));
    canvas.drawCircle(center, radius, bodyGrad);

    // Sombra ambiente suave na parte de baixo da bolota (dá o volume 3D).
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 52), width: 92, height: 30),
      Paint()
        ..color = const Color(0xFF94A3B8).withOpacity(0.20)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );

    // Brilho especular grande no topo-esquerdo (luz forte da janela).
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-28, -34), width: 40, height: 22),
      Paint()
        ..color = Colors.white.withOpacity(0.85)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-30, -36), width: 18, height: 10),
      Paint()..color = Colors.white.withOpacity(0.95),
    );

    // Luz de contorno (rim light) quente na borda inferior-direita.
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - 1.5),
      0.15,
      1.35,
      false,
      Paint()
        ..color = const Color(0xFFFFD9A0).withOpacity(0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );

    // Contorno nítido da bolota.
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = outlineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8,
    );
  }

  void _drawTail(Canvas canvas, Color mainColor, Color shadowColor, Color outline) {
    final wagSpeed = (interactionMode == 'purring' || interactionMode == 'laughing' || moodKey == 'radiante')
        ? 4 * pi
        : 2 * pi;
    final wag = sin(breathValue * wagSpeed) * 14;

    if (species == PetSpecies.coelhinho || species == PetSpecies.pandinha) {
      // Rabinho pompom redondinho — na pandinha bolinha ele fica mais para fora,
      // senão a esfera o esconderia.
      final pomX = species == PetSpecies.pandinha ? 56.0 : 42.0;
      final pomY = species == PetSpecies.pandinha ? 48.0 : 54.0;
      canvas.drawCircle(Offset(pomX, pomY + wag * 0.2), 11, Paint()..color = Colors.white);
      canvas.drawCircle(
        Offset(pomX, pomY + wag * 0.2),
        11,
        Paint()
          ..color = outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4,
      );
      return;
    }

    final tailPath = Path()
      ..moveTo(32, 54)
      ..cubicTo(58, 52, 66 + wag * 0.5, 22, 54 + wag, 4);
    canvas.drawPath(
      tailPath,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 15.5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      tailPath,
      Paint()
        ..color = mainColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10.5
        ..strokeCap = StrokeCap.round,
    );
    // Pontinha fofa do rabo
    canvas.drawCircle(Offset(54 + wag, 4), 5.5, Paint()..color = shadowColor);
  }

  void _drawFoot(Canvas canvas, Offset center, Color color, Paint stroke) {
    canvas.drawOval(Rect.fromCenter(center: center, width: 28, height: 18), Paint()..color = color);
    canvas.drawOval(Rect.fromCenter(center: center, width: 28, height: 18), stroke);
    // Almofadinha rosa fofa
    final pad = Paint()..color = const Color(0xFFFFA6C1);
    canvas.drawCircle(center + const Offset(0, 2), 4.5, pad);
    canvas.drawCircle(center + const Offset(-5.5, -2.5), 2.2, pad);
    canvas.drawCircle(center + const Offset(0, -4), 2.2, pad);
    canvas.drawCircle(center + const Offset(5.5, -2.5), 2.2, pad);
  }

  void _drawPandaFrontPaws(Canvas canvas, Paint stroke) {
    // Patinhas pretas arredondadas e juntinhas na frente da bolota, como na referência.
    final pawPaint = Paint()..color = const Color(0xFF1E293B);
    for (final side in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(side * 15, 48);
      canvas.rotate(side * 0.18);
      canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 19, height: 25), pawPaint);
      canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 19, height: 25), stroke);
      canvas.drawCircle(const Offset(-2, -6), 2.2, Paint()..color = Colors.white.withOpacity(0.35));
      canvas.restore();
    }
  }

  void _drawArm(Canvas canvas, Offset pivot, double angle, bool isLeft, Color color, Paint stroke) {
    canvas.save();
    canvas.translate(pivot.dx, pivot.dy);
    canvas.rotate(angle);
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(isLeft ? -4 : 4, 12), width: 18, height: 32),
      const Radius.circular(10),
    );
    canvas.drawRRect(rect, Paint()..color = color);
    canvas.drawRRect(rect, stroke);
    canvas.restore();
  }

  void _drawEars(Canvas canvas, Color outer, Color inner, Paint stroke) {
    final earWiggle = sin(breathValue * 2 * pi) * 0.05;
    final outerPaint = Paint()..color = outer;
    final innerPaint = Paint()..color = inner;

    if (species == PetSpecies.gatinho) {
      // Orelhas grandes pontudas estilo Talking Tom fofo
      final lOut = Path()
        ..moveTo(-44, -40)
        ..quadraticBezierTo(-56, -86, -40, -90)
        ..quadraticBezierTo(-22, -84, -10, -60)
        ..close();
      final lIn = Path()
        ..moveTo(-40, -46)
        ..quadraticBezierTo(-48, -76, -38, -80)
        ..quadraticBezierTo(-26, -74, -18, -58)
        ..close();
      canvas.drawPath(lOut, outerPaint);
      canvas.drawPath(lIn, innerPaint);
      canvas.drawPath(lOut, stroke);

      final rOut = Path()
        ..moveTo(44, -40)
        ..quadraticBezierTo(56, -86, 40, -90)
        ..quadraticBezierTo(22, -84, 10, -60)
        ..close();
      final rIn = Path()
        ..moveTo(40, -46)
        ..quadraticBezierTo(48, -76, 38, -80)
        ..quadraticBezierTo(26, -74, 18, -58)
        ..close();
      canvas.drawPath(rOut, outerPaint);
      canvas.drawPath(rIn, innerPaint);
      canvas.drawPath(rOut, stroke);
    } else if (species == PetSpecies.cachorrinho) {
      canvas.save();
      canvas.translate(-48, -36);
      canvas.rotate(0.30 + earWiggle);
      final left = RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, 18), width: 26, height: 52),
        const Radius.circular(14),
      );
      canvas.drawRRect(left, outerPaint);
      canvas.drawRRect(left, stroke);
      canvas.restore();

      canvas.save();
      canvas.translate(48, -36);
      canvas.rotate(-0.30 - earWiggle);
      final right = RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, 18), width: 26, height: 52),
        const Radius.circular(14),
      );
      canvas.drawRRect(right, outerPaint);
      canvas.drawRRect(right, stroke);
      canvas.restore();
    } else if (species == PetSpecies.pandinha) {
      // Orelhas pretas redondas e grandes no topo da bolota, como na referência.
      canvas.drawCircle(const Offset(-40, -58), 20, outerPaint);
      canvas.drawCircle(const Offset(-40, -58), 20, stroke);
      canvas.drawCircle(const Offset(40, -58), 20, outerPaint);
      canvas.drawCircle(const Offset(40, -58), 20, stroke);
    } else {
      canvas.save();
      canvas.translate(-22, -62);
      canvas.rotate(-0.18 + earWiggle);
      final left = RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, -24), width: 22, height: 54),
        const Radius.circular(11),
      );
      final leftIn = RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, -24), width: 11, height: 38),
        const Radius.circular(6),
      );
      canvas.drawRRect(left, outerPaint);
      canvas.drawRRect(leftIn, innerPaint);
      canvas.drawRRect(left, stroke);
      canvas.restore();

      canvas.save();
      canvas.translate(22, -62);
      canvas.rotate(0.18 - earWiggle);
      final right = RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, -24), width: 22, height: 54),
        const Radius.circular(11),
      );
      final rightIn = RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, -24), width: 11, height: 38),
        const Radius.circular(6),
      );
      canvas.drawRRect(right, outerPaint);
      canvas.drawRRect(rightIn, innerPaint);
      canvas.drawRRect(right, stroke);
      canvas.restore();
    }
  }

  void _drawExpressiveFace(Canvas canvas, Color irisColor, Color outlineColor) {
    final linePaint = Paint()
      ..color = outlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;

    final arcColor = species == PetSpecies.pandinha ? Colors.white : outlineColor;
    final eyeArc = Paint()
      ..color = arcColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;

    // 1. OLHOS
    if (moodKey == 'dormindo' || isBlinking) {
      final l = Path()
        ..moveTo(-31, -24)
        ..quadraticBezierTo(-22, -16, -13, -24);
      final r = Path()
        ..moveTo(13, -24)
        ..quadraticBezierTo(22, -16, 31, -24);
      canvas.drawPath(l, eyeArc);
      canvas.drawPath(r, eyeArc);
    } else if (interactionMode == 'purring' || interactionMode == 'laughing' || moodKey == 'radiante') {
      // Olhinhos felizes ^ ^
      final l = Path()
        ..moveTo(-31, -20)
        ..quadraticBezierTo(-22, -34, -13, -20);
      final r = Path()
        ..moveTo(13, -20)
        ..quadraticBezierTo(22, -34, 31, -20);
      canvas.drawPath(l, eyeArc);
      canvas.drawPath(r, eyeArc);
    } else {
      // Olhos 3D estilo Talking Tom fofo (esclera branca + íris colorida + pupila + brilho duplo!)
      _draw3DEye(canvas, const Offset(-21, -25), irisColor, outlineColor);
      _draw3DEye(canvas, const Offset(21, -25), irisColor, outlineColor);
    }

    // 2. SOBRANCELHAS EXPRESSIVAS (a pandinha bolinha não tem sobrancelhas na referência)
    if (species == PetSpecies.pandinha) {
      // sem sobrancelhas
    } else if (moodKey == 'faminto' || moodKey == 'carente' || moodKey == 'sujinho' || moodKey == 'cansado') {
      canvas.drawLine(const Offset(-30, -40), const Offset(-14, -44), linePaint);
      canvas.drawLine(const Offset(14, -44), const Offset(30, -40), linePaint);
    } else if (moodKey != 'dormindo') {
      final lb = Path()
        ..moveTo(-30, -43)
        ..quadraticBezierTo(-21, -48, -13, -43);
      final rb = Path()
        ..moveTo(13, -43)
        ..quadraticBezierTo(21, -48, 30, -43);
      canvas.drawPath(lb, linePaint);
      canvas.drawPath(rb, linePaint);
    }

    // 3. NARIZINHO 3D BRILHANTE (na pandinha: pretinho brilhante com brilho duplo)
    final noseColor = species == PetSpecies.gatinho || species == PetSpecies.coelhinho
        ? const Color(0xFFFF6B95)
        : const Color(0xFF334155);
    final nosePath = Path()
      ..moveTo(-6, -10)
      ..quadraticBezierTo(0, -13, 6, -10)
      ..quadraticBezierTo(4, -3, 0, -2)
      ..quadraticBezierTo(-4, -3, -6, -10)
      ..close();
    canvas.drawPath(nosePath, Paint()..color = noseColor);
    canvas.drawCircle(const Offset(-2, -9.5), 1.6, Paint()..color = Colors.white.withOpacity(0.7));
    if (species == PetSpecies.pandinha) {
      canvas.drawCircle(const Offset(2.5, -7.5), 1.1, Paint()..color = Colors.white.withOpacity(0.85));
    }

    // 4. BOQUINHA EXPRESSIVA
    if (interactionMode == 'laughing' || interactionMode == 'eating') {
      // Boca aberta feliz rindo / mastigando com linguinha fofa!
      final mouth = Path()
        ..moveTo(-10, 0)
        ..quadraticBezierTo(0, 18, 10, 0)
        ..close();
      canvas.drawPath(mouth, Paint()..color = const Color(0xFF9F1239));
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, 8), width: 11, height: 6),
        Paint()..color = const Color(0xFFFB7185),
      );
      canvas.drawPath(mouth, linePaint);
    } else if (moodKey == 'dormindo') {
      canvas.drawCircle(const Offset(0, 5), 3.2, linePaint);
    } else if (moodKey == 'faminto' || moodKey == 'carente' || moodKey == 'sujinho' || moodKey == 'cansado') {
      final sad = Path()
        ..moveTo(-7, 7)
        ..quadraticBezierTo(0, 1, 7, 7);
      canvas.drawPath(sad, linePaint);
    } else {
      // Sorriso fofo ":3" — na pandinha bolinha é uma boquinha em "w" fofa.
      if (species == PetSpecies.pandinha) {
        final wSmile = Path()
          ..moveTo(-12, 1)
          ..quadraticBezierTo(-6, 10, 0, 1)
          ..quadraticBezierTo(6, 10, 12, 1);
        canvas.drawPath(wSmile, linePaint);
      } else {
        final smile = Path()
          ..moveTo(-10, 1)
          ..quadraticBezierTo(-5, 9, 0, 1)
          ..quadraticBezierTo(5, 9, 10, 1);
        canvas.drawPath(smile, linePaint);
      }
    }
  }

  void _draw3DEye(Canvas canvas, Offset center, Color irisColor, Color outline) {
    if (species == PetSpecies.pandinha) {
      // Olhos enormes e escuros da pandinha bolinha, com brilho triplo, sem esclera
      // branca — ficam dentro da mancha preta, como na referência. Anel sutil
      // ao redor do olho dá profundidade 3D.
      canvas.drawOval(
        Rect.fromCenter(center: center, width: 24, height: 32),
        Paint()
          ..color = const Color(0xFF000000).withOpacity(0.18)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
      canvas.drawOval(
        Rect.fromCenter(center: center, width: 22, height: 30),
        Paint()..color = const Color(0xFF171717),
      );
      // Reflexo da janela no olho (meia-lua de luz em cima).
      canvas.drawOval(
        Rect.fromCenter(center: center + const Offset(-2, -8), width: 13, height: 7),
        Paint()..color = Colors.white.withOpacity(0.28),
      );
      canvas.drawCircle(center + const Offset(-5.5, -7), 5.0, Paint()..color = Colors.white);
      canvas.drawCircle(center + const Offset(5.5, 7.5), 2.2, Paint()..color = Colors.white);
      canvas.drawCircle(center + const Offset(-1.5, 9.5), 1.3, Paint()..color = Colors.white.withOpacity(0.9));
      return;
    }

    // Esclera branca oval
    canvas.drawOval(Rect.fromCenter(center: center, width: 22, height: 25), Paint()..color = Colors.white);
    canvas.drawOval(
      Rect.fromCenter(center: center, width: 22, height: 25),
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Íris colorida vibrante (verde esmeralda no gatinho!)
    final irisGrad = Paint()
      ..shader = RadialGradient(
        colors: [irisColor.withOpacity(0.75), irisColor],
      ).createShader(Rect.fromCircle(center: center, radius: 9));
    canvas.drawCircle(center + const Offset(0, 1), 8.2, irisGrad);

    // Pupila
    canvas.drawCircle(center + const Offset(0, 1), 4.8, Paint()..color = const Color(0xFF0F172A));

    // Brilhos especulares que dão vida ao olhar!
    canvas.drawCircle(center + const Offset(-3.2, -3.2), 3.0, Paint()..color = Colors.white);
    canvas.drawCircle(center + const Offset(3.0, 3.5), 1.4, Paint()..color = Colors.white);
  }

  void _drawScarf(Canvas canvas) {
    final scarfPaint = Paint()..color = const Color(0xFFE11D48);
    final stripe = Paint()..color = const Color(0xFFFDE68A);
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-36, 12, 72, 14), const Radius.circular(8)),
      scarfPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(10, 22, 14, 24), const Radius.circular(6)),
      scarfPaint,
    );
    canvas.drawRect(const Rect.fromLTWH(10, 34, 14, 4), stripe);
  }

  void _drawHeadAccessory(Canvas canvas) {
    // Na pandinha bolinha o topo da esfera fica ~10px abaixo do topo da cabeça
    // das outras espécies: desce os acessórios para assentarem na bolota.
    if (species == PetSpecies.pandinha) {
      canvas.save();
      canvas.translate(0, 10);
      _drawHeadAccessoryInner(canvas);
      canvas.restore();
      return;
    }
    _drawHeadAccessoryInner(canvas);
  }

  void _drawHeadAccessoryInner(Canvas canvas) {
    switch (accessory) {
      case PetAccessory.nenhum:
      case PetAccessory.cachecol:
        return;
      case PetAccessory.lacinho:
        final bow = Paint()..color = const Color(0xFFE11D48);
        final border = Paint()
          ..color = const Color(0xFF9F1239)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0;
        final lw = Path()
          ..moveTo(-4, -67)
          ..lineTo(-22, -77)
          ..lineTo(-22, -57)
          ..close();
        final rw = Path()
          ..moveTo(4, -67)
          ..lineTo(22, -77)
          ..lineTo(22, -57)
          ..close();
        canvas.drawPath(lw, bow);
        canvas.drawPath(rw, bow);
        canvas.drawPath(lw, border);
        canvas.drawPath(rw, border);
        canvas.drawCircle(const Offset(0, -67), 6, bow);
        canvas.drawCircle(const Offset(0, -67), 6, border);
        break;

      case PetAccessory.fone:
        final band = Paint()
          ..color = const Color(0xFF0F172A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6.5
          ..strokeCap = StrokeCap.round;
        final arc = Path()
          ..moveTo(-54, -22)
          ..cubicTo(-58, -76, 58, -76, 54, -22);
        canvas.drawPath(arc, band);
        final cupPaint = Paint()..color = const Color(0xFFE11D48);
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(-64, -36, 15, 28), const Radius.circular(8)),
          cupPaint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(49, -36, 15, 28), const Radius.circular(8)),
          cupPaint,
        );
        break;

      case PetAccessory.coroa:
        final crown = Path()
          ..moveTo(-22, -66)
          ..lineTo(-26, -90)
          ..lineTo(-10, -78)
          ..lineTo(0, -96)
          ..lineTo(10, -78)
          ..lineTo(26, -90)
          ..lineTo(22, -66)
          ..close();
        canvas.drawPath(crown, Paint()..color = const Color(0xFFFBBF24));
        canvas.drawPath(
          crown,
          Paint()
            ..color = const Color(0xFFB45309)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..strokeJoin = StrokeJoin.round,
        );
        canvas.drawCircle(const Offset(0, -75), 4.2, Paint()..color = const Color(0xFFE11D48));
        break;

      case PetAccessory.oculos:
        final lens = Paint()..color = const Color(0xFF0F172A);
        final frame = Paint()
          ..color = const Color(0xFFE11D48)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0;
        final l = RRect.fromRectAndRadius(
          Rect.fromCenter(center: const Offset(-21, -24), width: 32, height: 22),
          const Radius.circular(7),
        );
        final r = RRect.fromRectAndRadius(
          Rect.fromCenter(center: const Offset(21, -24), width: 32, height: 22),
          const Radius.circular(7),
        );
        canvas.drawRRect(l, lens);
        canvas.drawRRect(r, lens);
        canvas.drawRRect(l, frame);
        canvas.drawRRect(r, frame);
        canvas.drawLine(const Offset(-5, -25), const Offset(5, -25), frame);
        final glint = Paint()
          ..color = Colors.white.withOpacity(0.45)
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(const Offset(-29, -30), const Offset(-23, -20), glint);
        canvas.drawLine(const Offset(13, -30), const Offset(19, -20), glint);
        break;

      case PetAccessory.festa:
        final hat = Path()
          ..moveTo(-18, -66)
          ..lineTo(0, -104)
          ..lineTo(18, -66)
          ..close();
        canvas.drawPath(hat, Paint()..color = const Color(0xFF8B5CF6));
        canvas.drawPath(
          hat,
          Paint()
            ..color = const Color(0xFF5B21B6)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2,
        );
        canvas.drawCircle(const Offset(0, -106), 6, Paint()..color = const Color(0xFFFBBF24));
        canvas.drawCircle(const Offset(-4, -78), 3, Paint()..color = const Color(0xFFF472B6));
        canvas.drawCircle(const Offset(6, -86), 3, Paint()..color = const Color(0xFF34D399));
        break;

      case PetAccessory.aureola:
        final rect = Rect.fromCenter(center: const Offset(0, -86), width: 48, height: 14);
        canvas.drawOval(
          rect,
          Paint()
            ..color = const Color(0xFFFDE68A).withOpacity(0.55)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 9,
        );
        canvas.drawOval(
          rect,
          Paint()
            ..color = const Color(0xFFFBBF24)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4.5,
        );
        break;
    }
  }

  @override
  bool shouldRepaint(covariant PetAvatarPainter oldDelegate) =>
      oldDelegate.species != species ||
      oldDelegate.accessory != accessory ||
      oldDelegate.moodKey != moodKey ||
      oldDelegate.isBlinking != isBlinking ||
      oldDelegate.breathValue != breathValue ||
      oldDelegate.interactionMode != interactionMode;
}
