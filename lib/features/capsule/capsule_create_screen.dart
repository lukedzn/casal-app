import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants.dart';
import '../../models/capsule_model.dart';
import '../../providers/providers.dart';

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
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80);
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
        final fileName = '${const Uuid().v4()}.jpg';
        final storageRef = FirebaseStorage.instance.ref().child('capsules').child(fileName);
        final metadata = SettableMetadata(contentType: 'image/jpeg');
        final snapshot = await storageRef.putFile(_image!, metadata);
        conteudo = await snapshot.ref.getDownloadURL();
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
            timestampCriacao: DateTime.now(),
          ));

      await ref.read(notificationServiceProvider).sendWhatsApp(
            to: partner,
            text: 'Você tem um novo envelope guardado 💌',
          );

      if (mounted) Navigator.pop(context);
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
      appBar: AppBar(title: const Text('Novo envelope')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<CapsuleType>(
            segments: const [
              ButtonSegment(value: CapsuleType.texto, icon: Icon(Icons.notes), label: Text('Texto')),
              ButtonSegment(value: CapsuleType.imagem, icon: Icon(Icons.image_outlined), label: Text('Imagem')),
            ],
            selected: {_tipo},
            onSelectionChanged: (s) => setState(() => _tipo = s.first),
          ),
          const SizedBox(height: 16),
          if (_tipo == CapsuleType.texto)
            TextField(
              controller: _text,
              maxLines: 6,
              decoration: const InputDecoration(labelText: 'Mensagem', border: OutlineInputBorder()),
            )
          else ...[
            OutlinedButton.icon(
              onPressed: _pickImage,
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(_image == null ? 'Escolher imagem' : 'Trocar imagem'),
            ),
            if (_image != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Image.file(_image!, height: 200),
              ),
          ],
          const SizedBox(height: 24),
          Text('Quando abrir?', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, icon: Icon(Icons.event), label: Text('Data')),
              ButtonSegment(value: false, icon: Icon(Icons.sell_outlined), label: Text('Condição')),
            ],
            selected: {_useDate},
            onSelectionChanged: (s) => setState(() => _useDate = s.first),
          ),
          const SizedBox(height: 12),
          if (_useDate)
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_month),
              label: Text(_date == null ? 'Escolher data e hora' : DateFormat('dd/MM/yyyy HH:mm').format(_date!)),
            )
          else ...[
            Wrap(
              spacing: 8,
              children: [
                for (final p in _presets)
                  ChoiceChip(
                    label: Text(p),
                    selected: _presetTag == p,
                    onSelected: (_) => setState(() {
                      _presetTag = p;
                      _customTag.clear();
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _customTag,
              onChanged: (_) => setState(() => _presetTag = null),
              decoration: const InputDecoration(
                labelText: 'Ou escreva a sua condição',
                border: OutlineInputBorder(),
              ),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.lock_outline),
            label: const Text('Guardar envelope'),
          ),
        ],
      ),
    );
  }
}
