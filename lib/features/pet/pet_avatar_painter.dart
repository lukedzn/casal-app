import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/constants.dart';

/// Geometria da pandinha — estrutura Jigglypuff (redesign 2026-12-09):
/// R é a unidade e a bolota tem centro em (0, 8) no espaço local do
/// painter. Corpo quase esférico tipo balão, 1,10× mais largo que alto
/// (RX = 1.02R, RY = 0.93R) — antes era 1,27× achatado (RX = 1.12R,
/// RY = 0.88R). Olhos BEM maiores estilo Jigglypuff (20 × 22,5, antes
/// 11,8 × 13,2), manchas pretas ajustadas aos olhos maiores, topetinho
/// enrolado na testa. Técnica: desenho 2D em canvas com aspecto 3D
/// simulado (degradês, brilho, sombra) — NÃO é modelo 3D real.
const double _pandaR = 62.0;
const Offset _pandaBallCenter = Offset(0, 8);

/// Desenha o bichinho estilo Mochi Kawaii / Pou / Talking Tom Cat super fofo:
/// a pandinha é SÓ uma bolota redonda com o rostinho — sem patinhas,
/// bracinhos, pezinhos ou rabinho. Estrutura Jigglypuff: corpo branco quase
/// esférico tipo balão (1,10× mais largo que alto), olhos enormes e
/// brilhantes, manchas pretas grandes com borda em degradê suave, orelhas
/// pretas redondas, boquinha mínima em "w", blush rosa suave e um topetinho
/// enrolado na testa.
/// Estética mochi japonês (Mofusand / Sumikko Gurashi): bolota rechonchuda e
/// macia como um bolinho de arroz, textura matte aveludada, contorno fininho
/// e claro, rostinho MÍNIMO e delicado, e efeito "squishy" (massinha) na
/// respiração e no toque.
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
    // A pandinha Jigglypuff é quase esférica (base em y = 65,6): a sombra fica em 74.
    canvas.drawOval(
      Rect.fromCenter(center: Offset(0, isPanda ? 74.0 : 78.0), width: (isPanda ? 94 : 102) - breathOffset * 2, height: 18),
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

    // Bochechas rosadas. O blush CRESCE com a alegria e aparece aos poucos
    // (faceIntensity): a expressão não troca de repente, ela "acende" devagar.
    // Ordem igual à prévia: o blush fica POR BAIXO das manchas da pandinha.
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
    if (isPanda) {
      // Blush Jigglypuff: elipse com degradê rosa pastel (±0.60R, +0.36R do
      // centro da bolota — mais para fora/baixo, para não sumir atrás das
      // manchas maiores), mais um centro mais vivo por cima.
      for (final side in [-1.0, 1.0]) {
        final blushCenter = Offset(side * 0.60 * _pandaR, _pandaBallCenter.dy + 0.36 * _pandaR);
        final blushRect = Rect.fromCenter(
          center: blushCenter,
          width: 0.23 * _pandaR * 2 * blushBoost,
          height: 0.15 * _pandaR * 2 * blushBoost,
        );
        final blushGrad = Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.20, -0.25),
            radius: 0.75,
            colors: [
              const Color(0xFFFF8CAC).withOpacity(blushOpacity),
              const Color(0xFFFFB3C4).withOpacity(blushOpacity * 0.5),
              Colors.transparent,
            ],
            stops: const [0.0, 0.55, 1.0],
          ).createShader(blushRect);
        canvas.drawOval(blushRect, blushGrad);
        canvas.drawOval(
          Rect.fromCenter(center: blushCenter, width: 14.0 * blushBoost, height: 7.4 * blushBoost),
          Paint()..color = const Color(0xFFFFC2D1).withOpacity(0.5),
        );
      }
    } else {
      // Mochi: rosa pastel bem suave, não rosa choque.
      final blush = Paint()..color = const Color(0xFFFFA8BE).withOpacity(blushOpacity);
      final blushW = 17.0 * blushBoost;
      final blushH = 10.0 * blushBoost;
      canvas.drawOval(Rect.fromCenter(center: const Offset(-38, 4), width: blushW, height: blushH), blush);
      canvas.drawOval(Rect.fromCenter(center: const Offset(38, 4), width: blushW, height: blushH), blush);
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
      // Manchas pretas ovais GRANDES ao redor dos olhos — ajustadas aos
      // olhos estilo Jigglypuff (maiores): 0.36R × 0.46R (antes 0.295R ×
      // 0.40R), com degradê grafite e borda suave que some no branco,
      // levemente inclinadas (topo para dentro).
      for (final side in [-1.0, 1.0]) {
        final patchCenter = Offset(side * 0.42 * _pandaR, _pandaBallCenter.dy - 0.03 * _pandaR);
        final patchRect = Rect.fromCenter(
          center: patchCenter,
          width: 0.36 * _pandaR * 2,
          height: 0.46 * _pandaR * 2,
        );
        final patchGrad = Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.25, -0.30),
            radius: 0.52,
            colors: [
              Color(0xFF2E2A38),
              Color(0xFF241F2D),
              Color(0x14201C2A),
              Colors.transparent,
            ],
            stops: [0.0, 0.5, 0.92, 1.0],
          ).createShader(patchRect);
        canvas.save();
        canvas.translate(patchCenter.dx, patchCenter.dy);
        canvas.rotate(-side * 0.30);
        canvas.translate(-patchCenter.dx, -patchCenter.dy);
        canvas.drawOval(patchRect, patchGrad);
        canvas.restore();
      }
    }

    // 8. Focinho claro fofinho (muzzle).
    // A pandinha bolinha não tem focinho claro: o rostinho é a própria esfera branca.
    // (O blush fica antes das manchas, igual à prévia — ver acima.)
    if (!isPanda) {
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, -2), width: 42, height: 26),
        Paint()..color = bellyColor,
      );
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
      canvas.drawCircle(Offset(8, 24 + t * 15), 2.6 * (1 - t * 0.25), dropPaint);
    }
    if (phase >= 0.70) return; // engolido: o morango some.

    // Posição: sobe de baixo até a boca, depois fica na boca mordendo.
    double sy;
    double sx = 0;
    double sScale = 1.0;
    bool bitten = false;
    if (phase < 0.25) {
      final t = phase / 0.25;
      sy = 108 - t * 82; // de y=108 até y=26, junto à boca (22.6)
      sx = sin(t * pi) * 6;
    } else if (phase < 0.38) {
      sy = 26 - (phase - 0.25) / 0.13 * 6; // entra na boca (y=26 → y=20)
    } else {
      sy = 20;
      bitten = true; // mordido: menor e com a marquinha da mordida
      sScale = 0.72;
    }

    canvas.save();
    canvas.translate(sx, sy);
    // Morango da prévia: 40 de largura (o desenho base tem 30 → escala 1.33).
    canvas.scale(1.33 * sScale);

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
    // 2. Jatos de água caindo do chuveiro até o topo da bolota (y = −49,6).
    final jet = Paint()
      ..color = const Color(0xFF7DD3FC).withOpacity(0.65)
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 5; i++) {
      final x0 = -70 + i * 6.0;
      final wobble = sin(breathValue * 2 * pi + i * 1.1) * 1.5;
      canvas.drawLine(Offset(x0, -84), Offset(x0 + wobble + 4, -52), jet);
      canvas.drawCircle(Offset(x0 + wobble + 4, -50), 1.6, jet);
    }
    // 3. Espuma branca no topo da cabeça (montinho de espuma, como na foto).
    // Espuma na linha do topo da bolota Jigglypuff (y ≈ −46, topo em −49,6
    // no centro), não flutuando acima.
    final foam = Paint()..color = Colors.white.withOpacity(0.95);
    final foamShine = Paint()..color = Colors.white;
    const foamBlobs = [
      (-19.8, -45.1, 8.4),
      (-6.2, -49.1, 10.4),
      (8.7, -48.2, 8.9),
      (19.8, -44.4, 7.0),
      (0.0, -44.4, 8.0),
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
      (-58.0, -30.0, 11.0),
      (58.0, -34.0, 9.0),
      (-64.0, 8.0, 8.0),
      (64.0, 4.0, 12.0),
      (-34.0, -48.0, 6.5),
      (36.0, -46.0, 7.0),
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
    // Espuminha na base da bolota, como na foto de referência (prévia).
    const baseFoam = [
      (-60.7, 9.3),
      (57.5, 12.1),
      (-38.3, 14.9),
      (35.1, 15.8),
    ];
    for (var i = 0; i < baseFoam.length; i++) {
      final (bx, br) = baseFoam[i];
      final by = 65.0 + sin(breathValue * 2 * pi + i * 1.7) * 1.5;
      final puff = Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.30, -0.35),
          radius: 0.6,
          colors: [Color(0xE6FFFFFF), Color(0x59D2EEFA)],
          stops: [0.0, 1.0],
        ).createShader(Rect.fromCircle(center: Offset(bx, by), radius: br));
      canvas.drawOval(
        Rect.fromCenter(center: Offset(bx, by), width: br * 2, height: br * 1.2),
        puff,
      );
    }
    // Gotinhas deslizando pelo rostinho, igual à prévia.
    const faceDrops = [
      (-24.8, -6.2, 0.0),
      (31.0, 3.1, 23.0),
      (5.0, -34.1, 41.0),
      (-36.0, 17.4, 12.0),
    ];
    for (final (fdx, fdy, off) in faceDrops) {
      final slide = (breathValue * 88 + off * 3) % 44;
      final da = slide < 36 ? 0.9 : 0.9 * (1 - (slide - 36) / 8);
      canvas.drawCircle(
        Offset(fdx, 8 + fdy + slide * 0.55),
        2.1,
        Paint()..color = const Color(0xFFA5D8F7).withOpacity(da),
      );
    }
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
      (76.0, -44.0 - rise, 15.0, 0.95),
      (88.0, -58.0 - rise * 1.4, 18.0, 0.7),
      (100.0, -74.0 - rise * 1.8, 21.0, 0.45),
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

  /// Bolota da pandinha com estrutura Jigglypuff: corpo quase esférico
  /// tipo balão, 1,10× mais largo que alto (RX = 1.02R, RY = 0.93R, R = 62
  /// — antes 1,27× achatado), degradê radial bem suave (branco quente,
  /// quase sem sombra cinza), brilho especular amplo e bem fraco no topo
  /// (aspecto matte), sombra ambiente rosada bem leve embaixo e contorno
  /// fininho em malva claro — nada de traço preto pesado. As orelhas ficam
  /// ATRÁS da bolota (desenhadas aqui, antes do corpo). O rosto é desenhado
  /// fora daqui, nas mesmas coordenadas — sem escala interna, para corpo e
  /// rosto usarem o mesmo espaço da bolota. O topetinho enrolado é desenhado
  /// no fim, por cima do corpo.
  void _drawPandaBall(
    Canvas canvas,
    Color furLight,
    Color furMain,
    Color furShadow,
    Color outlineColor,
  ) {
    const center = _pandaBallCenter;
    // Elipse da bolota Jigglypuff: 1,10× mais larga que alta (quase
    // esférica, bem inflada e macia — topo em y = −49,6, base em y = 65,6).
    final bodyRect = Rect.fromCenter(
      center: center,
      width: 2 * 1.02 * _pandaR,
      height: 2 * 0.93 * _pandaR,
    );

    // Orelhas pretas redondas atrás da bolota (Jigglypuff: ±0.68R, −0.80R
    // do centro, raio 0.30R, degradê matte — mais altas e para fora, para
    // acompanharem a bolota mais redonda e alta).
    for (final side in [-1.0, 1.0]) {
      final earCenter = Offset(side * 0.68 * _pandaR, center.dy - 0.80 * _pandaR);
      final earGrad = Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.30, -0.35),
          radius: 0.55,
          colors: [Color(0xFF55505C), Color(0xFF35313D), Color(0xFF262330)],
          stops: [0.0, 0.6, 1.0],
        ).createShader(Rect.fromCircle(center: earCenter, radius: 0.30 * _pandaR));
      canvas.drawOval(
        Rect.fromCenter(center: earCenter, width: 2 * 0.30 * _pandaR, height: 2 * 0.30 * 0.95 * _pandaR),
        earGrad,
      );
    }

    // Contorno de pelinho suave: traço desfocado por baixo do traço nítido.
    canvas.drawOval(
      bodyRect,
      Paint()
        ..color = outlineColor.withOpacity(0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5),
    );

    // Degradê radial (luz de cima-esquerda → sombra rosada leve).
    // Centro e raio convertidos para o Alignment do Flutter (fração da
    // metade do retângulo): centro (−0.35R, −0.45R) → Alignment(−0.34, −0.48).
    final bodyGrad = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.34, -0.48),
        radius: 0.80,
        colors: [
          Color(0xFFFFFEFB),
          Color(0xFFFDFBF4),
          Color(0xFFF6ECEC),
          Color(0xFFEEDFE0),
        ],
        stops: [0.0, 0.5, 0.85, 1.0],
      ).createShader(bodyRect);
    canvas.drawOval(bodyRect, bodyGrad);

    // Sombra ambiente rosada bem suave na parte de baixo da bolota
    // (prévia: radial centrado em 80% da altura, sumindo na borda).
    final bottomShade = Paint()
      ..shader = const RadialGradient(
        center: Alignment(0, 0.8),
        radius: 0.57,
        colors: [Colors.transparent, Color(0x29CEAAAF)],
        stops: [0.0, 1.0],
      ).createShader(bodyRect);
    canvas.drawOval(bodyRect, bottomShade);

    // Brilho especular (sheen) da prévia: luz ampla e bem fraca no
    // topo-esquerdo, inclinada −0.45 rad — aspecto matte, sem brilho forte.
    canvas.save();
    canvas.translate(-20, -21);
    canvas.rotate(-0.45);
    final sheen = Paint()
      ..shader = const RadialGradient(
        colors: [Color(0x61FFFFFF), Colors.transparent],
        stops: [0.0, 1.0],
      ).createShader(const Rect.fromCircle(center: Offset.zero, radius: 34.1));
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 55.8, height: 33.4),
      sheen,
    );
    canvas.restore();

    // Luz de contorno (rim light) rosada suave na borda inferior-direita.
    canvas.drawArc(
      Rect.fromCenter(center: center, width: 123.5, height: 112.3),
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
    canvas.drawOval(
      bodyRect,
      Paint()
        ..color = outlineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // Topetinho enrolado estilo Jigglypuff na testa. Não aparece com
    // lacinho, coroa, chapéu de festa ou auréola (ocupam o topo da testa)
    // nem no banho (a espuma cobre a testa).
    if (accessory == PetAccessory.nenhum ||
        accessory == PetAccessory.cachecol ||
        accessory == PetAccessory.fone ||
        accessory == PetAccessory.oculos) {
      if (interactionMode != 'bathing') _drawPandaTuft(canvas, outlineColor);
    }
  }

  /// Topetinho enrolado estilo Jigglypuff na testa da pandinha: uma mecha
  /// pequena em forma de vírgula, enrolada para a direita, branca com
  /// contorninho malva para se ler sobre o corpo branco. Base em (0, −48),
  /// no topo da bolota (y = −49,6); ponta em (7, −61).
  void _drawPandaTuft(Canvas canvas, Color outlineColor) {
    final tuft = Path()
      ..moveTo(-5, -48)
      ..cubicTo(-8, -58, -2, -63, 4, -61)
      ..cubicTo(9, -59, 9, -53, 4, -51)
      ..cubicTo(1, -50, -2, -49, -5, -48)
      ..close();
    canvas.drawPath(tuft, Paint()..color = const Color(0xFFFFFEFB));
    canvas.drawPath(
      tuft,
      Paint()
        ..color = outlineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeJoin = StrokeJoin.round,
    );
    // Vincinho interno do enrolado.
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(2, -57), radius: 3.2),
      0.1 * pi,
      0.9 * pi,
      false,
      Paint()
        ..color = outlineColor.withOpacity(0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round,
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
      // As orelhas da pandinha são desenhadas dentro de _drawPandaBall,
      // ATRÁS da bolota (igual à prévia) — nada a desenhar aqui.
      return;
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

    // Prévia: rosto da pandinha relativo ao centro da bolota (0, 8), R = 62.
    // Olhos em (±24, 7.4); boca em y = 22.6; nariz em (0, 14.2).
    const pEyeL = Offset(-24, 7.4);
    const pEyeR = Offset(24, 7.4);
    // Traço da boquinha igual ao da prévia (#A06A76, fininho).
    final mouthPaint = Paint()
      ..color = const Color(0xFFA06A76)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;

    // 1. OLHOS — na pandinha, nas medidas da prévia: olhos em (±24, 7.4).
    if (isSleeping || isBlinking) {
      if (isMochi) {
        // Olhos fechados (dormindo/piscando): arco ∪ suave, maior para
        // acompanhar os olhos Jigglypuff (raio 5.0, antes 3.2).
        for (final ex in [-24.0, 24.0]) {
          canvas.drawArc(
            Rect.fromCircle(center: Offset(ex, 6.0), radius: 5.0),
            0.15 * pi,
            0.70 * pi,
            false,
            eyeArc,
          );
        }
      } else {
        final l = Path()
          ..moveTo(-31, -24)
          ..quadraticBezierTo(-22, -16, -13, -24);
        final r = Path()
          ..moveTo(13, -24)
          ..quadraticBezierTo(22, -16, 31, -24);
        canvas.drawPath(l, eyeArc);
        canvas.drawPath(r, eyeArc);
      }
    } else if (isLoving) {
      // Apaixonado: coraçõezinhos no lugar dos olhos, pulsando de leve.
      // Jigglypuff: coração maior (size 12, antes 8.6) para acompanhar os
      // olhos enormes, pulso ±14%, cor #ff5f9e.
      final pulse = 1 + sin(breathValue * 4 * pi) * 0.14;
      final heartSize = isMochi ? 12.0 : 15.0;
      final heartX = isMochi ? 24.0 : 23.0;
      // O coração do painter tem o centro visual ~1.7 abaixo do ponto de
      // referência; na pandinha o ponto fica em 9.5 para o coração ocupar
      // o mesmo lugar que na prévia (centro visual em ~7.7).
      final heartY = isMochi ? 9.5 : -22.0;
      _drawHeart(canvas, Offset(-heartX, heartY), heartSize * pulse, const Color(0xFFFF5F9E));
      _drawHeart(canvas, Offset(heartX, heartY), heartSize * pulse, const Color(0xFFFF5F9E));
    } else if (isSleepy && species == PetSpecies.pandinha) {
      // Sonolento: olhinhos em fenda (pálpebra pesada + vinco), igual à prévia.
      // Prévia: eyeScale 0.95 e achatamento vertical ~0.31 (open 0.5 com
      // droop 0.85); sem brilhos, que a prévia esconde com o olho quase fechado.
      for (final ex in [-24.0, 24.0]) {
        canvas.save();
        canvas.translate(ex, 7.4);
        canvas.scale(0.95, 0.29);
        _drawPandaEye(canvas, Offset.zero, sparkles: false);
        canvas.restore();
        // Vinco da pálpebra pesada (prévia: centro (ex, ey − er*1.25),
        // raio er*0.95, inclinado ±0.10, opacidade droop*0.65).
        canvas.save();
        canvas.translate(ex, -0.5);
        canvas.rotate(ex < 0 ? -0.10 : 0.10);
        canvas.drawArc(
          Rect.fromCircle(center: Offset.zero, radius: 7.0),
          1.12 * pi,
          0.76 * pi,
          false,
          Paint()
            ..color = const Color(0xFFEFE6EE).withOpacity(0.55)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.3
            ..strokeCap = StrokeCap.round,
        );
        canvas.restore();
      }
    } else if (isPurring || isExcited || interactionMode == 'laughing' || moodKey == 'radiante' || isBathing || eatingHappy) {
      if (isMochi && isBathing) {
        // Banho: olhinhos fechados de contentamento (arco ∪), maior para
        // acompanhar os olhos Jigglypuff (raio 5.0, antes 3.5).
        for (final ex in [-24.0, 24.0]) {
          canvas.drawArc(
            Rect.fromCircle(center: Offset(ex, 6.5), radius: 5.0),
            0.18 * pi,
            0.64 * pi,
            false,
            eyeArc,
          );
        }
      } else if (isMochi) {
        // Olhinhos felizes ^ ^ — o arco cresce com faceIntensity, maior
        // para acompanhar os olhos Jigglypuff (raio 6.0, antes 3.7).
        final r = 6.0 * (0.7 + 0.3 * faceIntensity);
        for (final ex in [-24.0, 24.0]) {
          canvas.drawArc(
            Rect.fromCircle(center: Offset(ex, 9.5), radius: r),
            1.08 * pi,
            0.84 * pi,
            false,
            eyeArc,
          );
        }
      } else {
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
      }
    } else {
      // Olhos 3D estilo Talking Tom fofo (esclera branca + íris colorida + pupila + brilho duplo!)
      // Na pandinha os olhinhos ficam DENTRO das manchas pretas grandes.
      _draw3DEye(canvas, isMochi ? pEyeL : const Offset(-23, -22), irisColor, outlineColor);
      _draw3DEye(canvas, isMochi ? pEyeR : const Offset(23, -22), irisColor, outlineColor);
    }

    // 2. SOBRANCELHAS EXPRESSIVAS — na pandinha são só um tracinho sutil
    // que reage: pidão levanta a pontinha de dentro, feliz faz arco suave.
    if (species == PetSpecies.pandinha) {
      // Sobrancelhas: dois tracinhos sutis acima dos olhos (±24.8, −27.5),
      // subidos para ficarem acima das manchas maiores. Pidão levanta a
      // pontinha de dentro, feliz faz arco suave; no resto ficam quase
      // invisíveis (opacidade 0.18).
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
        ..moveTo(-37.2, pleading ? -24.5 : -27.5)
        ..quadraticBezierTo(-24.8, pleading ? -32.5 : (happyBrow ? -30.5 : -29.5), -13.0, pleading ? -29.5 : -27.5);
      final rBrow = Path()
        ..moveTo(37.2, pleading ? -24.5 : -27.5)
        ..quadraticBezierTo(24.8, pleading ? -32.5 : (happyBrow ? -30.5 : -29.5), 13.0, pleading ? -29.5 : -27.5);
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
    if (species == PetSpecies.pandinha) {
      // Narizinho da prévia: elipse em (0, +0.10R) do centro da bolota,
      // com degradê grafite, brilhinho e um tracinho até a boca.
      final noseGrad = Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.20, -0.23),
          radius: 0.55,
          colors: [Color(0xFF6A6272), Color(0xFF37323F), Color(0xFF232029)],
          stops: [0.0, 0.6, 1.0],
        ).createShader(const Rect.fromCircle(center: Offset(0, 14.2), radius: 3.1));
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, 14.2), width: 6.2, height: 4.7),
        noseGrad,
      );
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(-1.0, 13.3), width: 1.5, height: 0.9),
        Paint()..color = Colors.white.withOpacity(0.7),
      );
      canvas.drawLine(
        const Offset(0, 16.3),
        const Offset(0, 20.9),
        Paint()
          ..color = const Color(0xFF8A5A66)
          ..strokeWidth = 1.0
          ..strokeCap = StrokeCap.round,
      );
    } else {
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
      canvas.drawCircle(const Offset(-1.5, -8.5), 1.3, Paint()..color = Colors.white.withOpacity(0.7));
    }

    // Boquinhas da pandinha nas medidas da prévia (boca em y = 22.6).
    void pandaWMouth(double s) {
      canvas.drawArc(Rect.fromCircle(center: const Offset(-2.23, 22.2), radius: 2.23 * s), 0.15 * pi, 0.80 * pi, false, mouthPaint);
      canvas.drawArc(Rect.fromCircle(center: const Offset(2.23, 22.2), radius: 2.23 * s), 0.05 * pi, 0.80 * pi, false, mouthPaint);
    }

    void pandaOpenSmile(double s) {
      final smilePath = Path()
        ..addArc(Rect.fromCircle(center: const Offset(0, 22.0), radius: 3.7 * s), 0.10 * pi, 0.80 * pi)
        ..close();
      canvas.drawPath(smilePath, Paint()..color = const Color(0xFF8A4453));
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, 23.6), width: 4.0 * s, height: 1.7 * s),
        Paint()..color = const Color(0xFFFFABBE),
      );
    }

    void pandaBigJoy(double s) {
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, 24.4), width: 13.0 * s, height: 14.3 * s),
        Paint()..color = const Color(0xFF7E3543),
      );
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, 26.9), width: 7.7 * s, height: 4.7 * s),
        Paint()..color = const Color(0xFFFF9FB2),
      );
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(-2.8, 22.3), width: 4.7 * s, height: 2.0 * s),
        Paint()..color = Colors.white.withOpacity(0.85),
      );
    }

    void pandaTinyO(double s) {
      canvas.drawCircle(const Offset(0, 22.6), 1.24 * s, mouthPaint);
    }

    // 4. BOQUINHA EXPRESSIVA
    if (isEating && isMochi) {
      // Sequência do vídeo do morango (eatPhase 0..1), com as bocas da
      // prévia (pequenas, em y = 22.6):
      // 0–0.25 morango sobe • 0.25–0.38 boca abre • 0.38–0.70 mastiga
      // com olhos ^ ^ • 0.70–0.82 engole • 0.82–0.92 lambe os lábios
      // • 0.92–1 sorriso satisfeito.
      if (eatPhase < 0.25) {
        // Boquinha "w" curiosa esperando o morango chegar; no finalzinho
        // abre um "o" de expectativa, igual à prévia.
        if (eatPhase > 0.195) {
          final ao = (eatPhase - 0.195) / 0.055;
          canvas.drawOval(
            Rect.fromCenter(center: const Offset(0, 23.1), width: 2.5 + 2.5 * ao, height: 2.0 + 3.2 * ao),
            Paint()..color = const Color(0xFF8A4453),
          );
        } else {
          pandaWMouth(1);
        }
      } else if (eatPhase < 0.38) {
        // Boca bem aberta para morder o morango (abre e fecha na mordida).
        final t = (eatPhase - 0.25) / 0.13;
        final op = t < 0.5 ? t * 2 : 1 - (t - 0.5) * 2 * 0.55;
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(0, 23.8), width: 10.6 * op + 1.2, height: 11.8 * op + 1.0),
          Paint()..color = const Color(0xFF7E3543),
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(0, 22.6 + 3.4 * op), width: 6.2 * op, height: 3.2 * op),
          Paint()..color = const Color(0xFFFF9FB2),
        );
      } else if (eatPhase < 0.70) {
        // Mastigando: a boca abre e fecha no ritmo, com linguinha.
        final chew = sin(eatPhase * 36.0) * 0.5 + 0.5;
        final openAmt = 0.25 + chew * 0.75;
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(0, 23.3), width: 6.0, height: 6.0 * openAmt),
          Paint()..color = const Color(0xFF8A4453),
        );
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(0, 24.3), width: 3.5, height: 2.1 * openAmt),
          Paint()..color = const Color(0xFFFFABBE),
        );
      } else if (eatPhase < 0.82) {
        // Engolindo: boquinha fechada em biquinho.
        pandaTinyO(1);
      } else if (eatPhase < 0.92) {
        // Lambendo os lábios: a linguinha rosa varre a boca da esquerda
        // para a direita.
        final t = (eatPhase - 0.82) / 0.10;
        final lx = -3.4 + t * 6.8;
        pandaWMouth(1.15);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(lx, 24.8), width: 9.3, height: 4.0),
          Paint()..color = const Color(0xFFFF8FAB),
        );
        canvas.drawLine(
          Offset(lx - 2.8, 24.8),
          Offset(lx + 2.8, 24.8),
          Paint()
            ..color = const Color(0xFFD66E8C).withOpacity(0.6)
            ..strokeWidth = 0.8
            ..strokeCap = StrokeCap.round,
        );
      } else {
        // Sorriso satisfeito.
        pandaOpenSmile(1.25);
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
      if (isMochi) {
        pandaWMouth(1);
      } else {
        // Sorrisinho relaxado no banho.
        final smile = Path()
          ..moveTo(-9, 1)
          ..quadraticBezierTo(0, 10, 9, 1);
        canvas.drawPath(smile, linePaint);
      }
    } else if (interactionMode == 'laughing' || interactionMode == 'excited') {
      if (isMochi) {
        // Bocão de alegria da prévia (abre junto com faceIntensity).
        final s = interactionMode == 'excited' ? 0.7 + 0.3 * faceIntensity : 1.0;
        pandaBigJoy(s);
      } else {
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
      }
    } else if (isSleeping) {
      if (isMochi) {
        pandaTinyO(1);
      } else {
        canvas.drawCircle(const Offset(0, 5), 3.2, linePaint);
      }
    } else if (moodKey == 'faminto' || moodKey == 'carente' || moodKey == 'sujinho' || moodKey == 'cansado') {
      if (isMochi) {
        // Boquinha "w" pequena, igual à prévia (faminto).
        pandaWMouth(0.95);
      } else {
        final sad = Path()
          ..moveTo(-7, 7)
          ..quadraticBezierTo(0, 1, 7, 7);
        canvas.drawPath(sad, linePaint);
      }
    } else if (isPurring) {
      if (isMochi) {
        pandaOpenSmile(1.0);
      } else {
        // Sorrisão de contentamento no carinho.
        final bigSmile = Path()
          ..moveTo(-13, 0)
          ..quadraticBezierTo(-6, 12, 0, 2)
          ..quadraticBezierTo(6, 12, 13, 0);
        canvas.drawPath(bigSmile, linePaint);
      }
    } else {
      // Sorriso fofo ":3" — na pandinha bolinha é uma boquinha em "w" fofa.
      if (species == PetSpecies.pandinha) {
        pandaWMouth(1);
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
      _drawPandaEye(canvas, center);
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

  /// Olho da pandinha estilo Jigglypuff: ENORME e brilhante — elipse
  /// 20 × 22,5 (0.16R × 0.18R, antes 11,8 × 13,2), ocupando bem mais do
  /// rosto dentro da mancha preta. Degradê verde-água escuro (o aqua do
  /// Jigglypuff, escurecido para manter o panda: #2E6B7A → #123B47 →
  /// #08181F), reflexo da janela e brilho triplo grande.
  /// Micro-movimento: o olhar passeia devagar e o brilho principal pulsa.
  /// Faminto: olhos pidões 1.38× maiores (27,6 × 31, ainda dentro da
  /// mancha 44,6 × 57).
  /// Sem [sparkles], desenha só o olho — é o caso do sonolento, onde a
  /// prévia esconde os brilhos (olho quase fechado).
  void _drawPandaEye(Canvas canvas, Offset center, {bool sparkles = true}) {
    final pleading = moodKey == 'faminto' ? 1.38 : 1.0;
    final look = Offset(sin(breathValue * pi) * 2.0, cos(breathValue * 2 * pi) * 1.2);
    final sparkle = 1 + sin(breathValue * 2 * pi) * 0.12;
    canvas.save();
    canvas.translate(center.dx + look.dx, center.dy + look.dy);
    canvas.scale(pleading);
    // Olho: elipse 20 × 22,5 com degradê verde-água escuro.
    final eyeGrad = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.26, -0.39),
        radius: 0.5,
        colors: [Color(0xFF2E6B7A), Color(0xFF123B47), Color(0xFF08181F)],
        stops: [0.0, 0.45, 1.0],
      ).createShader(const Rect.fromCircle(center: Offset.zero, radius: 11.5));
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 20.0, height: 22.5),
      eyeGrad,
    );
    if (sparkles) {
      // Reflexo da janela no olho (painelzinho claro, canto superior direito).
      canvas.save();
      canvas.translate(3.2, -5.0);
      canvas.rotate(0.35);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: 3.8, height: 2.9),
        Paint()..color = Colors.white.withOpacity(0.55),
      );
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: 0.38, height: 2.9),
        Paint()..color = const Color(0xFF1E1419).withOpacity(0.35),
      );
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: 3.8, height: 0.38),
        Paint()..color = const Color(0xFF1E1419).withOpacity(0.35),
      );
      canvas.restore();
      // Brilho principal (pulsa), segundo brilho e terceiro brilho.
      canvas.drawCircle(Offset(-3.0, -4.0), 3.0 * sparkle, Paint()..color = Colors.white.withOpacity(0.98));
      canvas.drawCircle(const Offset(3.2, 2.1), 1.4, Paint()..color = Colors.white.withOpacity(0.9));
      canvas.drawCircle(const Offset(-0.5, 5.0), 1.0, Paint()..color = Colors.white.withOpacity(0.85));
    }
    canvas.restore();
  }

  void _drawScarf(Canvas canvas) {
    // Na pandinha o rosto fica mais baixo (boca em y = 22.6): o cachecol
    // desce 26 para o "pescoço" da bolota Jigglypuff, sem cobrir a boca.
    final yOff = species == PetSpecies.pandinha ? 26.0 : 0.0;
    final hangH = species == PetSpecies.pandinha ? 18.0 : 24.0;
    final scarfPaint = Paint()..color = const Color(0xFFE11D48);
    final stripe = Paint()..color = const Color(0xFFFDE68A);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(-36, 12 + yOff, 72, 14), const Radius.circular(8)),
      scarfPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(10, 22 + yOff, 14, hangH), const Radius.circular(6)),
      scarfPaint,
    );
    canvas.drawRect(Rect.fromLTWH(10, 34 + yOff, 14, 4), stripe);
  }

  void _drawHeadAccessory(Canvas canvas) {
    // Na pandinha bolinha o topo da esfera (y = −46.6) fica abaixo do topo
    // da cabeça das outras espécies: os acessórios descem 21 para assentarem
    // na bolota achatada. Fone e óculos têm geometria própria, nas medidas
    // da prévia.
    if (species == PetSpecies.pandinha) {
      if (accessory == PetAccessory.fone) {
        _drawPandaHeadphones(canvas);
        return;
      }
      if (accessory == PetAccessory.oculos) {
        _drawPandaGlasses(canvas);
        return;
      }
      canvas.save();
      canvas.translate(0, 21);
      _drawHeadAccessoryInner(canvas);
      canvas.restore();
      return;
    }
    _drawHeadAccessoryInner(canvas);
  }

  /// Fone da pandinha: arco sobre o topo da bolota e copos sobre as orelhas.
  void _drawPandaHeadphones(Canvas canvas) {
    final band = Paint()
      ..color = const Color(0xFF0F172A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.5
      ..strokeCap = StrokeCap.round;
    final arc = Path()
      ..moveTo(-44, -36)
      ..cubicTo(-52, -74, 52, -74, 44, -36);
    canvas.drawPath(arc, band);
    final cupPaint = Paint()..color = const Color(0xFFE11D48);
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromCenter(center: Offset(-44, -36), width: 16, height: 30), const Radius.circular(8)),
      cupPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromCenter(center: Offset(44, -36), width: 16, height: 30), const Radius.circular(8)),
      cupPaint,
    );
  }

  /// Óculos da pandinha: lentes sobre os olhinhos (±24, 7.4) — lentes
  /// 34 × 26, maiores para os olhos Jigglypuff (antes 28 × 20).
  void _drawPandaGlasses(Canvas canvas) {
    final lens = Paint()..color = const Color(0xFF0F172A);
    final frame = Paint()
      ..color = const Color(0xFFE11D48)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;
    final l = RRect.fromRectAndRadius(
      const Rect.fromCenter(center: Offset(-24, 7.4), width: 34, height: 26),
      const Radius.circular(7),
    );
    final r = RRect.fromRectAndRadius(
      const Rect.fromCenter(center: Offset(24, 7.4), width: 34, height: 26),
      const Radius.circular(7),
    );
    canvas.drawRRect(l, lens);
    canvas.drawRRect(r, lens);
    canvas.drawRRect(l, frame);
    canvas.drawRRect(r, frame);
    canvas.drawLine(const Offset(-10, 7.4), const Offset(10, 7.4), frame);
    final glint = Paint()
      ..color = Colors.white.withOpacity(0.45)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(-34, 0.0), const Offset(-27, 12.0), glint);
    canvas.drawLine(const Offset(15, 0.0), const Offset(22, 12.0), glint);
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
