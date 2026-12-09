import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/constants.dart';

/// Desenha o bichinho estilo Mochi Kawaii / Pou / Talking Tom Cat super fofo:
/// a pandinha é SÓ uma bolota redonda com o rostinho — sem patinhas,
/// bracinhos, pezinhos ou rabinho. Estética mochi japonês (Mofusand /
/// Sumikko Gurashi): bolota rechonchuda e macia como um bolinho de arroz,
/// textura matte aveludada, contorno fininho e claro, rostinho MÍNIMO e
/// delicado, e efeito "squishy" (massinha) na respiração e no toque.
/// Rostinho vivo: olhos com micro-movimento e brilho pulsante, sobrancelhas
/// sutis que reagem, blush que cresce com a alegria, e transições suaves
/// entre expressões (faceIntensity). Modos novos da pandinha: 'loving'
/// (apaixonado, olhos de coração) e 'excited' (animado, pulinhos de alegria);
/// humores 'cansado' (sonolento) e 'faminto' (olhinhos pidões + barriga
/// roncando) ganham rosto próprio. As outras espécies mantêm o corpinho
/// estilo Talking Tom.
class PetAvatarPainter extends CustomPainter {
  PetAvatarPainter({
    required this.species,
    required this.accessory,
    required this.moodKey,
    required this.isBlinking,
    required this.breathValue,
    this.interactionMode = 'idle', // idle, purring, laughing, eating, bathing, loving, excited
    this.eatPhase = 0.0, // 0..1 progresso da animação de comer (só pandinha)
    this.faceIntensity = 1.0, // 0..1 mistura suave da expressão da reação
  });

  final PetSpecies species;
  final PetAccessory accessory;
  final String moodKey;
  final bool isBlinking;
  final double breathValue; // 0..1
  final String interactionMode;
  final double eatPhase;
  final double faceIntensity;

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
    // Mais visível que antes para a bolinha parecer viva até parada.
    if (isPanda) {
      final sq = sin(breathValue * 2 * pi) * 0.05;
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
      // Manchas pretas ovais GRANDES ao redor dos olhos — iguais às da foto
      // de referência (travada): ovais grandes e escuras, levemente inclinadas.
      final patch = Paint()..color = const Color(0xFF2E2C30);
      canvas.save();
      canvas.translate(-24, -20);
      canvas.rotate(-0.18);
      canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 30, height: 42), patch);
      canvas.restore();
      canvas.save();
      canvas.translate(24, -20);
      canvas.rotate(0.18);
      canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 30, height: 42), patch);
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
    // O blush CRESCE com a alegria e aparece aos poucos (faceIntensity):
    // a expressão não troca de repente, ela "acende" devagar.
    final isEatingFace = interactionMode == 'eating';
    final isPurringFace = interactionMode == 'purring';
    final isLovingFace = interactionMode == 'loving';
    final isExcitedFace = interactionMode == 'excited';
    final happyFace = isEatingFace ||
        isPurringFace ||
        isLovingFace ||
        isExcitedFace ||
        interactionMode == 'laughing' ||
        moodKey == 'radiante';
    // fi = 0 mostra o rosto base; fi = 1 mostra a expressão cheia da reação.
    final fi = interactionMode == 'idle' ? 0.0 : faceIntensity;
    final blushBoost = 1.0 + ((isLovingFace ? 1.45 : (happyFace ? 1.25 : 1.0)) - 1.0) * fi;
    final blushOpacity = isPanda
        ? 0.45 + ((happyFace ? 0.60 : 0.45) - 0.45) * fi
        : 0.38 + (((moodKey == 'radiante' || happyFace) ? 0.65 : 0.38) - 0.38) * fi;
    // Mochi: rosa pastel bem suave, não rosa choque.
    final blush = Paint()..color = const Color(0xFFFFA8BE).withOpacity(blushOpacity);
    final blushW = (isPanda ? 26.0 : 17.0) * blushBoost;
    final blushH = (isPanda ? 14.0 : 10.0) * blushBoost;
    canvas.drawOval(Rect.fromCenter(center: Offset(-38, 4), width: blushW, height: blushH), blush);
    canvas.drawOval(Rect.fromCenter(center: Offset(38, 4), width: blushW, height: blushH), blush);
    if (isPanda) {
      final blushCore = Paint()..color = const Color(0xFFFFC2D1).withOpacity(0.5);
      canvas.drawOval(Rect.fromCenter(center: const Offset(-38, 4), width: 15, height: 8), blushCore);
      canvas.drawOval(Rect.fromCenter(center: const Offset(38, 4), width: 15, height: 8), blushCore);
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

    // 11. Efeitos de rosto da pandinha estilo Pou: morango ao comer, chuveiro
    // e espuma no banho, coraçõezinhos de carinho e "Zzz" de dormir.
    if (isPanda) {
      if (interactionMode == 'bathing') _drawBathBubbles(canvas);
      if (interactionMode == 'purring' || interactionMode == 'loving') {
        _drawLoveHearts(canvas, interactionMode == 'loving' ? 5 : 3);
      }
      if (moodKey == 'dormindo') _drawSleepZzz(canvas);
      if (interactionMode == 'eating') _drawStrawberry(canvas);
      if (moodKey == 'faminto') _drawBellyRumble(canvas);
    }

    canvas.restore();
  }

  /// Morango da animação de comer, igual ao vídeo de referência: o morango
  /// sobe até a boca, é mordido, mastigado (com uma gotinha de suco) e some
  /// depois de engolido (eatPhase 0..1).
  void _drawStrawberry(Canvas canvas) {
    final phase = eatPhase;
    // Gotinha de suco vermelho caindo do canto da boca (0.55–0.70).
    if (phase >= 0.55 && phase < 0.72) {
      final t = (phase - 0.55) / 0.17;
      final dropPaint = Paint()..color = const Color(0xFFE11D48).withOpacity(0.9 * (1 - t));
      canvas.drawCircle(Offset(15, 12 + t * 22), 3.2 - t, dropPaint);
    }
    if (phase >= 0.70) return; // engolido: o morango some.

    // Posição: sobe de baixo até a boca, depois fica na boca mordendo.
    double sy;
    double sx = 0;
    double sScale = 1.0;
    bool bitten = false;
    if (phase < 0.25) {
      final t = phase / 0.25;
      sy = 108 - t * 88; // de y=108 até y=20
      sx = sin(t * pi) * 6;
    } else if (phase < 0.38) {
      sy = 20 - (phase - 0.25) / 0.13 * 14; // entra na boca (y=20 → y=6)
    } else {
      sy = 6;
      bitten = true; // mordido: menor e com a marquinha da mordida
      sScale = 0.72;
    }

    canvas.save();
    canvas.translate(sx, sy);
    canvas.scale(sScale);

    // Corpo do morango (vermelho, formato de coração invertido).
    final body = Path()
      ..moveTo(0, -12)
      ..cubicTo(12, -12, 15, -2, 11, 7)
      ..cubicTo(8, 14, 3, 18, 0, 18)
      ..cubicTo(-3, 18, -8, 14, -11, 7)
      ..cubicTo(-15, -2, -12, -12, 0, -12)
      ..close();
    canvas.drawPath(body, Paint()..color = const Color(0xFFE11D48));
    // Sementinhas claras.
    final seed = Paint()..color = const Color(0xFFFDE68A);
    for (final s in [const Offset(-7, -4), const Offset(7, -4), const Offset(0, 2), const Offset(-8, 5), const Offset(8, 5), const Offset(0, 10)]) {
      canvas.drawCircle(s, 1.3, seed);
    }
    // Folhinhas verdes no topo + cabinho.
    final leaf = Paint()..color = const Color(0xFF16A34A);
    canvas.drawOval(Rect.fromCenter(center: const Offset(-6, -12), width: 10, height: 5), leaf);
    canvas.drawOval(Rect.fromCenter(center: const Offset(6, -12), width: 10, height: 5), leaf);
    canvas.drawOval(Rect.fromCenter(center: const Offset(0, -14), width: 8, height: 5), leaf);
    canvas.drawLine(
      const Offset(0, -15),
      const Offset(2, -21),
      Paint()
        ..color = const Color(0xFF15803D)
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );
    // Marquinha da mordida (meia-lua branca no canto superior esquerdo).
    if (bitten) {
      canvas.drawCircle(const Offset(-9, -9), 5.5, Paint()..color = const Color(0xFFFFFBEB));
    }
    canvas.restore();
  }

  /// Banho igual à foto de referência: chuveirinho no canto superior
  /// esquerdo com jatos de água, espuma no topo da cabeça e bolhas ao redor.
  void _drawBathBubbles(Canvas canvas) {
    final bob = sin(breathValue * 2 * pi);
    // 1. Chuveirinho metálico no canto superior esquerdo.
    final metal = Paint()
      ..color = const Color(0xFF94A3B8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    final metalLight = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(-102, -112), const Offset(-66, -96), metal);
    canvas.drawLine(const Offset(-102, -114), const Offset(-66, -98), metalLight);
    // Cabeça do chuveiro (disco metálico inclinado).
    canvas.save();
    canvas.translate(-58, -92);
    canvas.rotate(0.35);
    final headGrad = Paint()
      ..shader = const RadialGradient(
        colors: [Color(0xFFF1F5F9), Color(0xFFCBD5E1), Color(0xFF94A3B8)],
      ).createShader(const Rect.fromLTWH(-18, -9, 36, 18));
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 36, height: 18), headGrad);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 36, height: 18),
      Paint()
        ..color = const Color(0xFF64748B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    // Furinhos do chuveiro.
    final nozzle = Paint()..color = const Color(0xFF475569);
    for (final nx in [-12.0, -6.0, 0.0, 6.0, 12.0]) {
      canvas.drawCircle(Offset(nx, 3), 1.4, nozzle);
    }
    canvas.restore();
    // 2. Jatos de água caindo do chuveiro até o topo da bolota.
    final jet = Paint()
      ..color = const Color(0xFF7DD3FC).withOpacity(0.65)
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 5; i++) {
      final x0 = -70 + i * 6.0;
      final wobble = sin(breathValue * 2 * pi + i * 1.1) * 1.5;
      canvas.drawLine(Offset(x0, -84), Offset(x0 + wobble + 4, -58), jet);
      canvas.drawCircle(Offset(x0 + wobble + 4, -56), 1.6, jet);
    }
    // 3. Espuma branca no topo da cabeça (montinho de espuma, como na foto).
    final foam = Paint()..color = Colors.white.withOpacity(0.95);
    final foamShine = Paint()..color = Colors.white;
    const foamBlobs = [
      (-34.0, -60.0, 9.0),
      (-16.0, -66.0, 11.0),
      (2.0, -64.0, 10.0),
      (20.0, -62.0, 9.0),
      (34.0, -58.0, 7.0),
      (-46.0, -54.0, 6.0),
      (44.0, -54.0, 6.0),
      (-6.0, -70.0, 7.0),
    ];
    for (final (fx, fy, fr) in foamBlobs) {
      canvas.drawCircle(Offset(fx, fy + bob * 1.2), fr, foam);
      canvas.drawCircle(Offset(fx - fr * 0.3, fy - fr * 0.3 + bob * 1.2), fr * 0.25, foamShine);
    }
    // 4. Bolhas de espuma flutuando ao redor da bolota.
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
  /// Apaixonado ('loving') ganha mais corações; a opacidade acompanha
  /// faceIntensity para os corações "acenderem" junto com a expressão.
  void _drawLoveHearts(Canvas canvas, [int count = 3]) {
    final bob = sin(breathValue * 4 * pi);
    final a = 0.45 + 0.55 * faceIntensity;
    _drawHeart(canvas, Offset(-46, -80 + bob * 3), 13, const Color(0xFFFF4D6D).withOpacity(a));
    _drawHeart(canvas, Offset(48, -84 - bob * 3), 10, const Color(0xFFFF8FA3).withOpacity(a));
    _drawHeart(canvas, Offset(0, -92 + bob * 2), 8, const Color(0xFFFF4D6D).withOpacity(0.85 * a));
    if (count >= 5) {
      _drawHeart(canvas, Offset(-64, -58 + bob * 2), 8, const Color(0xFFFF8FA3).withOpacity(a));
      _drawHeart(canvas, Offset(64, -62 - bob * 2), 9, const Color(0xFFFF4D6D).withOpacity(a));
    }
  }

  void _drawHeart(Canvas canvas, Offset center, double size, Color color) {
    final path = Path()
      ..moveTo(center.dx, center.dy + size * 0.35)
      ..cubicTo(center.dx - size * 0.7, center.dy - size * 0.25, center.dx - size * 0.35, center.dy - size * 0.75, center.dx, center.dy - size * 0.25)
      ..cubicTo(center.dx + size * 0.35, center.dy - size * 0.75, center.dx + size * 0.7, center.dy - size * 0.25, center.dx, center.dy + size * 0.35)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  /// Barriguinha roncando quando está faminta: ondinhas de "grr" na base da
  /// bolota + balãozinho de pensamento com um moranguinho.
  void _drawBellyRumble(Canvas canvas) {
    final wiggle = sin(breathValue * 6 * pi) * 2;
    final rumble = Paint()
      ..color = const Color(0xFF8B7F8A).withOpacity(0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final y = 42.0 + i * 6;
      final w = Path()
        ..moveTo(-14, y + (i.isEven ? wiggle : -wiggle))
        ..quadraticBezierTo(-7, y - 4 + wiggle, 0, y + (i.isEven ? wiggle : -wiggle))
        ..quadraticBezierTo(7, y + 4 - wiggle, 14, y + (i.isEven ? wiggle : -wiggle));
      canvas.drawPath(w, rumble);
    }
    // Balãozinho de pensamento com um moranguinho.
    final bubblePaint = Paint()..color = Colors.white.withOpacity(0.95);
    final bubbleStroke = Paint()
      ..color = const Color(0xFFA89CAE).withOpacity(0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawCircle(const Offset(56, 6), 3.5, bubblePaint);
    canvas.drawCircle(const Offset(66, -8), 5, bubblePaint);
    canvas.drawCircle(const Offset(80, -26), 13, bubblePaint);
    canvas.drawCircle(const Offset(80, -26), 13, bubbleStroke);
    // Mini morango dentro do balão.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(80, -25), width: 10, height: 12),
      Paint()..color = const Color(0xFFE11D48),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(80, -31), width: 7, height: 3.5),
      Paint()..color = const Color(0xFF16A34A),
    );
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
      // Orelhas pretas redondas no topo da bolota — iguais às da foto de
      // referência: redondas, bem visíveis e juntinhas no topo.
      final pandaEarStroke = Paint()
        ..color = stroke.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6;
      canvas.drawCircle(const Offset(-38, -52), 17, outerPaint);
      canvas.drawCircle(const Offset(-38, -52), 17, pandaEarStroke);
      canvas.drawCircle(const Offset(38, -52), 17, outerPaint);
      canvas.drawCircle(const Offset(38, -52), 17, pandaEarStroke);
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
    final isLoving = interactionMode == 'loving';
    final isExcited = interactionMode == 'excited';
    final isSleeping = moodKey == 'dormindo';
    final isSleepy = moodKey == 'cansado' && !isSleeping;

    // Olhinhos felizes ^ ^ durante a mastigação (igual ao vídeo do morango).
    final eatingHappy = isEating && eatPhase >= 0.38 && eatPhase < 0.82;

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
    } else if (isLoving) {
      // Apaixonado: coraçõezinhos no lugar dos olhos, pulsando de leve.
      final pulse = 1 + sin(breathValue * 4 * pi) * 0.08;
      _drawHeart(canvas, const Offset(-23, -22), 15 * pulse, const Color(0xFFFF4D6D));
      _drawHeart(canvas, const Offset(23, -22), 15 * pulse, const Color(0xFFFF4D6D));
    } else if (isSleepy && species == PetSpecies.pandinha) {
      // Sonolento: olhinhos caídos, quase fechados, de quem está quase dormindo.
      final lidPaint = Paint()
        ..color = const Color(0xFF2E2C30)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round;
      for (final ex in [-23.0, 23.0]) {
        canvas.drawOval(
          Rect.fromCenter(center: Offset(ex, -19), width: 15, height: 7),
          Paint()..color = const Color(0xFF171717),
        );
        final lid = Path()
          ..moveTo(ex - 9, -24)
          ..quadraticBezierTo(ex, -27, ex + 9, -24);
        canvas.drawPath(lid, lidPaint);
      }
    } else if (isPurring || isExcited || interactionMode == 'laughing' || moodKey == 'radiante' || isBathing || eatingHappy) {
      // Olhinhos felizes ^ ^ — carinho, animado, risada, banho e mastigando
      // (de olhinho fechado de contentamento, estilo Talking Tom).
      // A altura do arco cresce com faceIntensity: a expressão "abre" aos
      // poucos em vez de trocar de repente.
      final lift = 14 * faceIntensity;
      final l = Path()
        ..moveTo(-31, -20)
        ..quadraticBezierTo(-22, -20 - lift, -13, -20);
      final r = Path()
        ..moveTo(13, -20)
        ..quadraticBezierTo(22, -20 - lift, 31, -20);
      canvas.drawPath(l, eyeArc);
      canvas.drawPath(r, eyeArc);
    } else {
      // Olhos 3D estilo Talking Tom fofo (esclera branca + íris colorida + pupila + brilho duplo!)
      // Na pandinha os olhinhos ficam DENTRO das manchas pretas grandes.
      _draw3DEye(canvas, const Offset(-23, -22), irisColor, outlineColor);
      _draw3DEye(canvas, const Offset(23, -22), irisColor, outlineColor);
    }

    // 2. SOBRANCELHAS EXPRESSIVAS — na pandinha são só um tracinho sutil
    // que reage: pidão levanta a pontinha de dentro, feliz faz arco suave.
    if (species == PetSpecies.pandinha) {
      final pleading = moodKey == 'faminto' || moodKey == 'carente';
      final happyBrow = interactionMode == 'purring' ||
          interactionMode == 'loving' ||
          interactionMode == 'excited' ||
          moodKey == 'radiante';
      final browPaint = Paint()
        ..color = const Color(0xFF8B7F8A).withOpacity(pleading || happyBrow ? 0.5 : 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round;
      // Pontinha de dentro (perto do centro) levantada quando está pidão.
      final lBrow = Path()
        ..moveTo(-37, pleading ? -47 : -50)
        ..quadraticBezierTo(-25, pleading ? -54 : -55, -13, pleading ? -56 : -51);
      final rBrow = Path()
        ..moveTo(37, pleading ? -47 : -50)
        ..quadraticBezierTo(25, pleading ? -54 : -55, 13, pleading ? -56 : -51);
      canvas.drawPath(lBrow, browPaint);
      canvas.drawPath(rBrow, browPaint);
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
    if (isEating && isMochi) {
      // Sequência do vídeo do morango (eatPhase 0..1):
      // 0–0.25 morango sobe • 0.25–0.38 boca abre • 0.38–0.70 mastiga
      // com olhos ^ ^ • 0.70–0.82 engole • 0.82–0.92 lambe os lábios
      // • 0.92–1 sorriso satisfeito.
      if (eatPhase < 0.25) {
        // Boquinha "w" curiosa esperando o morango chegar.
        final wSmile = Path()
          ..moveTo(-12, 1)
          ..quadraticBezierTo(-6, 10, 0, 1)
          ..quadraticBezierTo(6, 10, 12, 1);
        canvas.drawPath(wSmile, linePaint);
      } else if (eatPhase < 0.38) {
        // Boca bem aberta para morder o morango.
        final mouth = Path()
          ..moveTo(-11, 0)
          ..quadraticBezierTo(0, 20, 11, 0)
          ..close();
        canvas.drawPath(mouth, Paint()..color = const Color(0xFF9F1239));
        canvas.drawPath(mouth, linePaint);
      } else if (eatPhase < 0.70) {
        // Mastigando: a boca abre e fecha no ritmo, com linguinha.
        final chew = sin(eatPhase * 36.0);
        final mouthH = 8 + chew * 5;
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
      } else if (eatPhase < 0.82) {
        // Engolindo: boquinha fechada em biquinho.
        canvas.drawCircle(const Offset(0, 4), 3.0, linePaint);
      } else if (eatPhase < 0.92) {
        // Lambendo os lábios: a linguinha rosa varre a boca da esquerda
        // para a direita.
        final t = (eatPhase - 0.82) / 0.10;
        final lx = -8 + t * 16;
        canvas.drawOval(
          Rect.fromCenter(center: Offset(lx, 4), width: 10, height: 6),
          Paint()..color = const Color(0xFFFB7185),
        );
        final lipLine = Path()
          ..moveTo(-12, 1)
          ..quadraticBezierTo(-6, 9, 0, 1)
          ..quadraticBezierTo(6, 9, 12, 1);
        canvas.drawPath(lipLine, linePaint);
      } else {
        // Sorriso satisfeito (boquinha "w" maior, de contentamento).
        final wSmile = Path()
          ..moveTo(-13, 0)
          ..quadraticBezierTo(-6, 11, 0, 1)
          ..quadraticBezierTo(6, 11, 13, 0);
        canvas.drawPath(wSmile, linePaint);
      }
    } else if (isEating) {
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
    } else if (interactionMode == 'laughing' || interactionMode == 'excited') {
      // Boca aberta feliz rindo com linguinha fofa! No "animado" ela abre
      // junto com faceIntensity, como um gritinho de alegria.
      final open = interactionMode == 'excited' ? 12 + 8 * faceIntensity : 18.0;
      final mouth = Path()
        ..moveTo(-10, 0)
        ..quadraticBezierTo(0, open, 10, 0)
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
      // Olhos pequenos e brilhantes da pandinha mochi, com brilho triplo —
      // ficam dentro da mancha preta grande, como na foto de referência.
      // Micro-movimento: o olhar passeia devagar (o olho "olha" para os
      // lados enquanto respira) e o brilho principal pulsa de leve.
      // Faminto: olhos pidões, um pouco maiores e com brilho extra.
      final pleading = moodKey == 'faminto' ? 1.18 : 1.0;
      final look = Offset(sin(breathValue * pi) * 1.4, cos(breathValue * 2 * pi) * 0.8);
      final sparkle = 3.4 + sin(breathValue * 2 * pi) * 0.5;
      canvas.save();
      canvas.translate(center.dx + look.dx, center.dy + look.dy);
      canvas.scale(pleading);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 18, height: 22),
        Paint()
          ..color = const Color(0xFF000000).withOpacity(0.12)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 16, height: 20),
        Paint()..color = const Color(0xFF171717),
      );
      // Reflexo da janela no olho (meia-lua de luz em cima).
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(-1.5, -5), width: 8, height: 4.5),
        Paint()..color = Colors.white.withOpacity(0.28),
      );
      canvas.drawCircle(const Offset(-3.5, -4.5), sparkle, Paint()..color = Colors.white);
      canvas.drawCircle(const Offset(3.5, 5), 1.5, Paint()..color = Colors.white);
      canvas.drawCircle(const Offset(-1, 6), 1.0, Paint()..color = Colors.white.withOpacity(0.9));
      if (moodKey == 'faminto') {
        // Brilho extra de olhinho pidão.
        canvas.drawCircle(const Offset(-5.5, -1.5), 1.3, Paint()..color = Colors.white.withOpacity(0.95));
      }
      canvas.restore();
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
      oldDelegate.eatPhase != eatPhase ||
      oldDelegate.faceIntensity != faceIntensity ||
      oldDelegate.interactionMode != interactionMode;
}
