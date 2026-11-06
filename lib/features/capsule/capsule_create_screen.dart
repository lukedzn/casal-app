import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../models/capsule_model.dart';
import '../../providers/providers.dart';
import '../../services/notification_service.dart';

class CapsuleCreateScreen extends ConsumerStatefulWidget {
  const CapsuleCreateScreen({super.key});

  @override
  ConsumerState<CapsuleCreateScreen> createState() => _CapsuleCreateScreenState();
}

class _CapsuleCreateScreenState extends ConsumerState<CapsuleCreateScreen> {
  static const _presets = [
    'Abrir quando estiver num dia ruim',
    'Abrir quando sentir saudade',
    'Abrir quando precisar rir',
    'Abrir quando estiver ansioso(a)',
  ];

  final _text = TextEditingController();
  final _customTag = TextEditingController();
  CapsuleType _tipo = CapsuleType.texto;
  File? _image;
  bool _useDate = true;
  DateTime? _date;
  String? _presetTag;
  bool _saving = false;

  @override
  void dispose() {
    _text.dispose();
    _customTag.dispose();
    super.dispose();
  }

  void _snack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _pickImage() async {
    final x = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
      maxWidth: 1024,
      maxHeight: 1024,
    );
    if (x != null) setState(() => _image = File(x.path));
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 3650)),
    );
    if (d == null || !mounted) return;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(now.add(const Duration(minutes: 5))),
    );
    if (t == null) return;
    setState(() => _date = DateTime(d.year, d.month, d.day, t.hour, t.minute));
  }

  Future<void> _save() async {
    final partner = ref.read(partnerProvider).valueOrNull;
    if (partner == null) return _snack('Seu par ainda não criou o perfil no app.');

    final tag = _customTag.text.trim().isNotEmpty ? _customTag.text.trim() : _presetTag;
    if (_tipo == CapsuleType.texto && _text.text.trim().isEmpty) return _snack('Escreva a mensagem.');
    if (_tipo == CapsuleType.imagem && _image == null) return _snack('Escolha uma imagem.');
    if (_useDate && (_date == null || _date!.isBefore(DateTime.now()))) {
      return _snack('Escolha uma data futura.');
    }
    if (!_useDate && (tag == null || tag.isEmpty)) return _snack('Escolha ou escreva a condição.');

    setState(() => _saving = true);
    try {
      String conteudo;
      if (_tipo == CapsuleType.imagem) {
        final bytes = await _image!.readAsBytes();
        conteudo = base64Encode(bytes);
      } else {
        conteudo = _text.text.trim();
      }

      final couple = ref.read(coupleProvider).valueOrNull;
      await ref.read(firestoreServiceProvider).createCapsule(CapsuleModel(
            id: '',
            coupleId: couple?.code ?? '',
            idRemetente: ref.read(authUidProvider),
            idDestinatario: partner.id,
            tipo: _tipo,
            conteudo: conteudo,
            desbloqueioData: _useDate ? _date : null,
            desbloqueioTag: _useDate ? null : tag,
            status: CapsuleStatus.bloqueado,
            isFavorite: false,
            timestampCriacao: DateTime.now(),
          ));

      // Exibe a animação romântica da carta sendo selada e voando
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => const SendingLetterDialog(),
        );

        await Future.delayed(const Duration(milliseconds: 1900));
        if (!mounted) return;
        Navigator.pop(context); // Fecha diálogo da animação

        // Diálogo de confirmação com opção de avisar no WhatsApp
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: const Row(
              children: [
                Icon(Icons.favorite, color: AppTheme.primaryColor),
                SizedBox(width: 8),
                Text('Envelope Guardado!'),
              ],
            ),
            content: Text(
              'Sua cartinha foi guardada com amor no CASAL L&I!\n\nDeseja avisar ${partner.nome} no WhatsApp agora?',
              style: const TextStyle(fontSize: 14, height: 1.4),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Deixar Surpresa'),
              ),
              FilledButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  NotificationService.notifyPartnerViaWhatsApp(
                    to: partner,
                    message:
                        'Meu amor, acabei de guardar uma surpresinha especial para você no nosso app CASAL L&I! 💌 Dá uma olhadinha lá!',
                  );
                },
                icon: const Icon(Icons.send, size: 16),
                label: const Text('Avisar no WhatsApp 💬'),
              ),
            ],
          ),
        );

        if (mounted) Navigator.pop(context); // Volta para a tela principal
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        _snack('Erro ao salvar: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Novo Envelope')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<CapsuleType>(
            segments: const [
              ButtonSegment(value: CapsuleType.texto, icon: Icon(Icons.notes), label: Text('Texto')),
              ButtonSegment(value: CapsuleType.imagem, icon: Icon(Icons.image_outlined), label: Text('Foto')),
            ],
            selected: {_tipo},
            onSelectionChanged: (s) => setState(() => _tipo = s.first),
          ),
          const SizedBox(height: 16),
          if (_tipo == CapsuleType.texto)
            TextField(
              controller: _text,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Mensagem secreta',
                hintText: 'Escreva algo com todo o seu coração...',
                border: OutlineInputBorder(),
              ),
            )
          else
            Column(
              children: [
                if (_image != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.file(_image!, height: 200, width: double.infinity, fit: BoxFit.cover),
                  ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _pickImage,
                  icon: const Icon(Icons.photo_library),
                  label: Text(_image == null ? 'Escolher Foto' : 'Trocar Foto'),
                ),
              ],
            ),
          const SizedBox(height: 24),
          const Text('Quando abrir?', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          RadioListTile<bool>(
            title: const Text('Em data e hora marcadas'),
            value: true,
            groupValue: _useDate,
            onChanged: (v) => setState(() => _useDate = v!),
          ),
          if (_useDate)
            Padding(
              padding: const EdgeInsets.only(left: 16, bottom: 8),
              child: OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today),
                label: Text(
                  _date == null
                      ? 'Escolher data e hora'
                      : DateFormat('dd/MM/yyyy HH:mm').format(_date!),
                ),
              ),
            ),
          RadioListTile<bool>(
            title: const Text('Em uma situação especial'),
            value: false,
            groupValue: _useDate,
            onChanged: (v) => setState(() => _useDate = v!),
          ),
          if (!_useDate)
            Padding(
              padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    value: _presetTag,
                    decoration: const InputDecoration(labelText: 'Exemplos prontos'),
                    items: _presets.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
                    onChanged: (v) => setState(() {
                      _presetTag = v;
                      _customTag.clear();
                    }),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _customTag,
                    decoration: const InputDecoration(labelText: 'Ou escreva uma personalizada'),
                    onChanged: (_) => setState(() => _presetTag = null),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.send),
            label: _saving
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Text('Guardar e Enviar Envelope ❤️'),
          ),
        ],
      ),
    );
  }
}

/// Animação da carta sendo fechada e voando
class SendingLetterDialog extends StatefulWidget {
  const SendingLetterDialog({super.key});

  @override
  State<SendingLetterDialog> createState() => _SendingLetterDialogState();
}

class _SendingLetterDialogState extends State<SendingLetterDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _flyUpAnimation;
  late Animation<double> _opacityAnimation;
  late Animation<double> _sealAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.0, 0.35, curve: Curves.easeOutBack)),
    );

    _sealAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.35, 0.6, curve: Curves.elasticOut)),
    );

    _flyUpAnimation = Tween<double>(begin: 0.0, end: -350.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.65, 1.0, curve: Curves.easeInOutBack)),
    );

    _opacityAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.8, 1.0, curve: Curves.easeIn)),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final isFlying = _controller.value >= 0.65;
          final isSealed = _controller.value >= 0.35;

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Transform.translate(
                offset: Offset(0, _flyUpAnimation.value),
                child: Opacity(
                  opacity: _opacityAnimation.value,
                  child: Transform.scale(
                    scale: _scaleAnimation.value,
                    child: Stack(
                      alignment: Alignment.center,
                      clipBehavior: Clip.none,
                      children: [
                        // Envelope Body
                        Container(
                          width: 140,
                          height: 100,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF1F2),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppTheme.primaryColor, width: 2.5),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.primaryColor.withOpacity(0.3),
                                blurRadius: 20,
                                spreadRadius: 3,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.mail,
                            size: 64,
                            color: AppTheme.primaryColor,
                          ),
                        ),

                        // Golden Wax Seal in the center
                        if (isSealed)
                          Transform.scale(
                            scale: _sealAnimation.value,
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
                                ),
                                boxShadow: [
                                  BoxShadow(color: Colors.black26, blurRadius: 6),
                                ],
                              ),
                              child: const Icon(Icons.favorite, size: 20, color: Colors.white),
                            ),
                          ),

                        // Floating tiny hearts
                        if (isFlying) ...[
                          Positioned(
                            top: -15,
                            right: -10,
                            child: Icon(Icons.favorite, size: 24, color: Colors.pink.shade300),
                          ),
                          Positioned(
                            bottom: -10,
                            left: -15,
                            child: Icon(Icons.favorite, size: 20, color: Colors.red.shade400),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 12),
                  ],
                ),
                child: Text(
                  _controller.value < 0.35
                      ? 'Fechando envelope...'
                      : _controller.value < 0.65
                          ? 'Selando com amor... ❤️'
                          : 'Carta enviada voando! 💌✨',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
