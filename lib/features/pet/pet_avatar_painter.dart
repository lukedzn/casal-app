import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/constants.dart';

/// Desenha o bichinho estilo Mochi Kawaii / Pou / Talking Tom Cat super fofo:
/// a pandinha é SÓ uma bolota redonda com o rostinho — sem patinhas,
/// bracinhos, pezinhos ou rabinho. Estética mochi japonês (Mofusand /
/// Sumikko Gurashi): bolota rechonchuda e macia como um bolinho de arroz,
/// textura matte aveludada, contorno fininho e claro, rostinho MÍNIMO e
/// delicado, e efeito "squishy" (massinha) na respiração e no toque.
/// As outras espécies mantêm o corpinho estilo Talking Tom.
class PetAvatarPainter extends CustomPainter {
  PetAvatarPainter({
    required this.species,
    required this.accessory,
    required this.moodKey,
    required this.isBlinking,
    required this.breathValue,
    this.interactionMode = 'idle', // idle, purring, laughing, eating, bathing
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
    // Mochi Kawaii: a bolota "respira" como massinha — achata e estica
    // suavemente em volta do centro (squash-and-stretch contínuo).
    if (isPanda) {
      final sq = sin(breathValue * 2 * pi) * 0.035;
      canvas.scale(1 + sq, 1 - sq);
    }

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
        // Mochi Kawaii: branco quente e macio, sombra rosada suave e
        // contorno fininho em malva claro (nada de preto pesado).
        furLight = const Color(0xFFFFFEFE);
        furMain = const Color(0xFFFDF8F5);
        furShadow = const Color(0xFFF3E9E4);
        bellyColor = const Color(0xFFFFFFFF);
        earOuter = const Color(0xFF35313B);
        earInner = const Color(0xFF4A4450);
        irisColor = const Color(0xFF0EA5E9);
        outlineColor = const Color(0xFFA89CAE);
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

    // 2. Rabinho animado atrás do corpo! A pandinha estilo Pou não tem rabinho.
    if (!isPanda) _drawTail(canvas, furMain, furShadow, outlineColor);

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

    // 4. Patinhas de baixo: só as outras espécies têm. A pandinha estilo Pou
    // é só a bolota — sem pezinhos.
    if (!isPanda) {
      final footColor = furMain;
      _drawFoot(canvas, const Offset(-26, 68), footColor, stroke);
      _drawFoot(canvas, const Offset(26, 68), footColor, stroke);
    }

    // 5. Bracinhos que se mexem (levantam quando ri/pula!) — só as outras
    // espécies têm. A pandinha estilo Pou não tem bracinhos nem patinhas.
    if (!isPanda) {
      final footColor = furMain;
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
      // Manchas pretas pequenas e suaves ao redor dos olhos — estilo mochi:
      // menores, menos inclinadas e num grafite suave, não preto chapado.
      final patch = Paint()..color = const Color(0xFF35313B);
      canvas.save();
      canvas.translate(-22, -21);
      canvas.rotate(-0.20);
      canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 26, height: 33), patch);
      canvas.restore();
      canvas.save();
      canvas.translate(22, -21);
      canvas.rotate(0.20);
      canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 26, height: 33), patch);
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
    // Comendo ou recebendo carinho, as bochechas incham e ficam mais rosadas.
    final isEatingFace = interactionMode == 'eating';
    final isPurringFace = interactionMode == 'purring';
    final blushBoost = (isEatingFace || isPurringFace) ? 1.25 : 1.0;
    final blushOpacity = isPanda
        ? (isEatingFace || isPurringFace ? 0.60 : 0.45)
        : (moodKey == 'radiante' || interactionMode == 'purring')
            ? 0.65
            : 0.38;
    // Mochi: rosa pastel bem suave, não rosa choque.
    final blush = Paint()..color = const Color(0xFFFFA8BE).withOpacity(blushOpacity);
    final blushW = (isPanda ? 24.0 : 17.0) * blushBoost;
    final blushH = (isPanda ? 13.0 : 10.0) * blushBoost;
    canvas.drawOval(Rect.fromCenter(center: Offset(-36, -2), width: blushW, height: blushH), blush);
    canvas.drawOval(Rect.fromCenter(center: Offset(36, -2), width: blushW, height: blushH), blush);
    if (isPanda) {
      final blushCore = Paint()..color = const Color(0xFFFFC2D1).withOpacity(0.5);
      canvas.drawOval(Rect.fromCenter(center: const Offset(-36, -2), width: 14, height: 8), blushCore);
      canvas.drawOval(Rect.fromCenter(center: const Offset(36, -2), width: 14, height: 8), blushCore);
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

    // 11. Efeitos de rosto da pandinha estilo Pou: bolhas de banho, coraçõezinhos
    // de carinho e "Zzz" de dormir flutuando ao redor da bolota.
    if (isPanda) {
      if (interactionMode == 'bathing') _drawBathBubbles(canvas);
      if (interactionMode == 'purring') _drawLoveHearts(canvas);
      if (moodKey == 'dormindo') _drawSleepZzz(canvas);
    }

    canvas.restore();
  }

  /// Bolhas de espuma do banho flutuando ao redor da bolota (sobe e desce
  /// devagar com a respiração).
  void _drawBathBubbles(Canvas canvas) {
    final bob = sin(breathValue * 2 * pi);
    final bubblePaint = Paint()..color = Colors.white.withOpacity(0.92);
    final bubbleStroke = Paint()
      ..color = const Color(0xFF7DD3FC).withOpacity(0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final shine = Paint()..color = Colors.white;
    const bubbles = [
      (-58.0, -42.0, 11.0),
      (58.0, -46.0, 9.0),
      (-64.0, 4.0, 8.0),
      (64.0, 0.0, 12.0),
      (0.0, -76.0, 10.0),
      (-34.0, -70.0, 6.5),
      (36.0, -68.0, 7.0),
    ];
    for (var i = 0; i < bubbles.length; i++) {
      final (bx, by, br) = bubbles[i];
      final dy = by + sin(breathValue * 2 * pi + i * 1.3) * 3;
      final center = Offset(bx, dy);
      canvas.drawCircle(center, br, bubblePaint);
      canvas.drawCircle(center, br, bubbleStroke);
      canvas.drawCircle(center + Offset(-br * 0.3, -br * 0.35), br * 0.22, shine);
    }
    // Gotinhas caindo dos lados da bolota.
    final dropPaint = Paint()..color = const Color(0xFF38BDF8).withOpacity(0.75);
    canvas.drawCircle(Offset(-70, 26 + bob * 4), 3.2, dropPaint);
    canvas.drawCircle(Offset(70, 30 - bob * 4), 2.6, dropPaint);
  }

  /// Coraçõezinhos flutuando acima da bolota quando recebe carinho.
  void _drawLoveHearts(Canvas canvas) {
    final bob = sin(breathValue * 4 * pi);
    _drawHeart(canvas, Offset(-46, -80 + bob * 3), 13, const Color(0xFFFF4D6D));
    _drawHeart(canvas, Offset(48, -84 - bob * 3), 10, const Color(0xFFFF8FA3));
    _drawHeart(canvas, Offset(0, -92 + bob * 2), 8, const Color(0xFFFF4D6D).withOpacity(0.85));
  }

  void _drawHeart(Canvas canvas, Offset center, double size, Color color) {
    final path = Path()
      ..moveTo(center.dx, center.dy + size * 0.35)
      ..cubicTo(center.dx - size * 0.7, center.dy - size * 0.25, center.dx - size * 0.35, center.dy - size * 0.75, center.dx, center.dy - size * 0.25)
      ..cubicTo(center.dx + size * 0.35, center.dy - size * 0.75, center.dx + size * 0.7, center.dy - size * 0.25, center.dx, center.dy + size * 0.35)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  /// "Zzz" subindo devagar ao lado da bolota enquanto dorme.
  void _drawSleepZzz(Canvas canvas) {
    final rise = (breathValue % 1.0) * 8;
    final items = [
      (62.0, -52.0 - rise, 15.0, 0.95),
      (74.0, -66.0 - rise * 1.4, 18.0, 0.7),
      (86.0, -82.0 - rise * 1.8, 21.0, 0.45),
    ];
    for (final (x, y, size, opacity) in items) {
      final tp = TextPainter(
        text: TextSpan(
          text: 'Z',
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w900,
            color: const Color(0xFF64748B).withOpacity(opacity),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x, y));
    }
  }

  /// Bolota Mochi Kawaii da pandinha: massinha rechonchuda e macia, levemente
  /// mais larga que alta, degradê radial bem suave (branco quente, quase sem
  /// sombra cinza), brilho especular grande e difuso no topo, sombra ambiente
  /// rosada bem leve embaixo e contorno fininho em malva claro — nada de
  /// traço preto pesado.
  void _drawPandaBall(
    Canvas canvas,
    Color furLight,
    Color furMain,
    Color furShadow,
    Color outlineColor,
  ) {
    const center = Offset(0, 8);
    const radius = 66.0;

    // Formato mochi: levemente mais largo que alto (rechonchudo e achatado).
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(1.05, 0.94);
    canvas.translate(-center.dx, -center.dy);

    // Contorno de pelinho suave: traço desfocado por baixo do traço nítido.
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = outlineColor.withOpacity(0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5),
    );

    // Degradê radial bem suave (luz de cima-esquerda → sombra rosada leve).
    final bodyGrad = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.30, -0.40),
        radius: 1.05,
        colors: [
          const Color(0xFFFFFFFF),
          furLight,
          furMain,
          const Color(0xFFF6EDEA),
          const Color(0xFFEFE2DE),
        ],
        stops: const [0.0, 0.30, 0.60, 0.85, 1.0],
      ).createShader(const Rect.fromLTWH(-66, -58, 132, 132));
    canvas.drawCircle(center, radius, bodyGrad);

    // Sombra ambiente rosada bem suave na parte de baixo da bolota.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 52), width: 92, height: 30),
      Paint()
        ..color = const Color(0xFFC09A90).withOpacity(0.14)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    // Brilho especular grande e difuso no topo-esquerdo (luz macia de janela).
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-28, -34), width: 46, height: 26),
      Paint()
        ..color = Colors.white.withOpacity(0.70)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-30, -36), width: 18, height: 10),
      Paint()..color = Colors.white.withOpacity(0.80),
    );

    // Luz de contorno (rim light) rosada suave na borda inferior-direita.
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - 1.5),
      0.15,
      1.35,
      false,
      Paint()
        ..color = const Color(0xFFFFC9D6).withOpacity(0.40)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );

    // Contorno nítido fininho da bolota.
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = outlineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    canvas.restore();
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
      // Orelhas pretas pequenas e redondas no topo da bolota, estilo mochi:
      // menores e mais juntinhas, com traço fininho e suave.
      final pandaEarStroke = Paint()
        ..color = outlineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6;
      canvas.drawCircle(const Offset(-37, -50), 15, outerPaint);
      canvas.drawCircle(const Offset(-37, -50), 15, pandaEarStroke);
      canvas.drawCircle(const Offset(37, -50), 15, outerPaint);
      canvas.drawCircle(const Offset(37, -50), 15, pandaEarStroke);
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
    // Mochi: traços do rosto fininhos e suaves (nada de linha grossa).
    final isMochi = species == PetSpecies.pandinha;
    final linePaint = Paint()
      ..color = isMochi ? const Color(0xFF6E6570) : outlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = isMochi ? 2.0 : 2.8
      ..strokeCap = StrokeCap.round;

    final arcColor = species == PetSpecies.pandinha ? Colors.white : outlineColor;
    final eyeArc = Paint()
      ..color = arcColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = isMochi ? 2.6 : 3.2
      ..strokeCap = StrokeCap.round;

    final isEating = interactionMode == 'eating';
    final isBathing = interactionMode == 'bathing';
    final isPurring = interactionMode == 'purring';
    final isSleeping = moodKey == 'dormindo';

    // 1. OLHOS
    if (isSleeping || isBlinking) {
      final l = Path()
        ..moveTo(-31, -24)
        ..quadraticBezierTo(-22, -16, -13, -24);
      final r = Path()
        ..moveTo(13, -24)
        ..quadraticBezierTo(22, -16, 31, -24);
      canvas.drawPath(l, eyeArc);
      canvas.drawPath(r, eyeArc);
    } else if (isPurring || interactionMode == 'laughing' || moodKey == 'radiante' || isBathing || isEating) {
      // Olhinhos felizes ^ ^ — carinho, risada, banho e comendo (de olhinho
      // fechado de contentamento, estilo Talking Tom).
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

    // 3. NARIZINHO 3D BRILHANTE (na pandinha mochi: minúsculo, grafite suave)
    final noseColor = species == PetSpecies.gatinho || species == PetSpecies.coelhinho
        ? const Color(0xFFFF6B95)
        : species == PetSpecies.pandinha
            ? const Color(0xFF4A4450)
            : const Color(0xFF334155);
    final nosePath = species == PetSpecies.pandinha
        ? (Path()
          ..moveTo(-4, -9)
          ..quadraticBezierTo(0, -11.5, 4, -9)
          ..quadraticBezierTo(3, -3.5, 0, -2.5)
          ..quadraticBezierTo(-3, -3.5, -4, -9)
          ..close())
        : (Path()
          ..moveTo(-6, -10)
          ..quadraticBezierTo(0, -13, 6, -10)
          ..quadraticBezierTo(4, -3, 0, -2)
          ..quadraticBezierTo(-4, -3, -6, -10)
          ..close());
    canvas.drawPath(nosePath, Paint()..color = noseColor);
    canvas.drawCircle(const Offset(-1.5, -8.5), 1.3, Paint()..color = Colors.white.withOpacity(0.7));
    if (species == PetSpecies.pandinha) {
      canvas.drawCircle(const Offset(1.8, -6.5), 0.9, Paint()..color = Colors.white.withOpacity(0.85));
    }

    // 4. BOQUINHA EXPRESSIVA
    if (isEating) {
      // Mastigando: a boca abre e fecha no ritmo da respiração, com linguinha.
      final chew = sin(breathValue * 8 * pi);
      final mouthH = 10 + chew * 6;
      final mouth = Path()
        ..moveTo(-11, 0)
        ..quadraticBezierTo(0, 6 + mouthH, 11, 0)
        ..close();
      canvas.drawPath(mouth, Paint()..color = const Color(0xFF9F1239));
      canvas.drawOval(
        Rect.fromCenter(center: Offset(0, 3 + mouthH * 0.45), width: 12, height: 6),
        Paint()..color = const Color(0xFFFB7185),
      );
      canvas.drawPath(mouth, linePaint);
    } else if (isBathing) {
      // Sorrisinho relaxado no banho.
      final smile = Path()
        ..moveTo(-9, 1)
        ..quadraticBezierTo(0, 10, 9, 1);
      canvas.drawPath(smile, linePaint);
    } else if (interactionMode == 'laughing') {
      // Boca aberta feliz rindo com linguinha fofa!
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
    } else if (isSleeping) {
      canvas.drawCircle(const Offset(0, 5), 3.2, linePaint);
    } else if (moodKey == 'faminto' || moodKey == 'carente' || moodKey == 'sujinho' || moodKey == 'cansado') {
      final sad = Path()
        ..moveTo(-7, 7)
        ..quadraticBezierTo(0, 1, 7, 7);
      canvas.drawPath(sad, linePaint);
    } else if (isPurring) {
      // Sorrisão de contentamento no carinho.
      final bigSmile = Path()
        ..moveTo(-13, 0)
        ..quadraticBezierTo(-6, 12, 0, 2)
        ..quadraticBezierTo(6, 12, 13, 0);
      canvas.drawPath(bigSmile, linePaint);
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
      // Olhos pequenos e brilhantes da pandinha mochi, com brilho duplo —
      // ficam dentro da mancha preta, como na referência. Anel sutil ao
      // redor do olho dá profundidade sem pesar.
      canvas.drawOval(
        Rect.fromCenter(center: center, width: 17, height: 21),
        Paint()
          ..color = const Color(0xFF000000).withOpacity(0.12)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
      canvas.drawOval(
        Rect.fromCenter(center: center, width: 15, height: 19),
        Paint()..color = const Color(0xFF171717),
      );
      // Reflexo da janela no olho (meia-lua de luz em cima).
      canvas.drawOval(
        Rect.fromCenter(center: center + const Offset(-1.5, -5), width: 8, height: 4.5),
        Paint()..color = Colors.white.withOpacity(0.28),
      );
      canvas.drawCircle(center + const Offset(-3.5, -4.5), 3.4, Paint()..color = Colors.white);
      canvas.drawCircle(center + const Offset(3.5, 5), 1.5, Paint()..color = Colors.white);
      canvas.drawCircle(center + const Offset(-1, 6), 1.0, Paint()..color = Colors.white.withOpacity(0.9));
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
