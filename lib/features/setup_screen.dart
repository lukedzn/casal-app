import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../core/theme.dart';
import '../models/user_model.dart';
import '../providers/providers.dart';
import 'home_shell.dart';

class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({super.key});

  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen> {
  final _nome = TextEditingController();
  final _phone = TextEditingController();
  final _coupleCodeInput = TextEditingController();
  
  bool _isCreatingCouple = true; // true = criar novo casal, false = entrar em casal existente
  DateTime? _anniversaryDate;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _nome.dispose();
    _phone.dispose();
    _coupleCodeInput.dispose();
    super.dispose();
  }

  Future<void> _pickAnniversaryDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _anniversaryDate ?? now,
      firstDate: DateTime(1990),
      lastDate: now,
    );
    if (d != null) {
      setState(() => _anniversaryDate = d);
    }
  }

  Future<void> _save() async {
    if (_nome.text.trim().isEmpty) {
      setState(() => _error = 'Por favor, digite seu nome.');
      return;
    }

    if (!_isCreatingCouple && _coupleCodeInput.text.trim().isEmpty) {
      setState(() => _error = 'Digite o código de 6 letras do seu amor.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final fs = ref.read(firestoreServiceProvider);
      final uid = ref.read(authUidProvider);

      String coupleCode;
      if (_isCreatingCouple) {
        coupleCode = await fs.createCouple(
          uid: uid,
          anniversaryDate: _anniversaryDate,
        );
      } else {
        coupleCode = _coupleCodeInput.text.trim().toUpperCase();
        await fs.joinCouple(uid: uid, code: coupleCode);
      }

      // Salva o perfil do usuário
      await fs.saveUser(UserModel(
        id: uid,
        nome: _nome.text.trim(),
        coupleId: coupleCode,
        whatsappPhone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
      ));

      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const HomeShell()),
        (route) => false,
      );
    } on TimeoutException {
      setState(() {
        _error = 'O servidor demorou a responder. Verifique sua conexão com a internet.';
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF7F8),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Ícone e Título
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(Icons.favorite, size: 42, color: AppTheme.primaryColor),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'CASAL L&I',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1E293B),
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Seu espaço privado para o amor, memórias e decisões.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 28),

                // Card Formulário
                Card(
                  elevation: 2,
                  shadowColor: Colors.black.withOpacity(0.04),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          '1. Seu Perfil',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF334155)),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _nome,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Seu nome ou apelido carinhoso',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _phone,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Seu WhatsApp (opcional)',
                            helperText: 'Ex.: +5511999999999',
                            prefixIcon: Icon(Icons.phone_outlined),
                          ),
                        ),
                        const SizedBox(height: 24),

                        const Text(
                          '2. Conexão do Casal',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF334155)),
                        ),
                        const SizedBox(height: 12),

                        // Toggle Criar ou Entrar
                        Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.all(4),
                          child: Row(
                            children: [
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => setState(() => _isCreatingCouple = true),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(vertical: 10),
                                    decoration: BoxDecoration(
                                      color: _isCreatingCouple ? Colors.white : Colors.transparent,
                                      borderRadius: BorderRadius.circular(10),
                                      boxShadow: _isCreatingCouple
                                          ? [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4)]
                                          : null,
                                    ),
                                    child: Text(
                                      'Criar Novo Casal',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: _isCreatingCouple ? FontWeight.w700 : FontWeight.w500,
                                        color: _isCreatingCouple ? AppTheme.primaryColor : const Color(0xFF64748B),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => setState(() => _isCreatingCouple = false),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(vertical: 10),
                                    decoration: BoxDecoration(
                                      color: !_isCreatingCouple ? Colors.white : Colors.transparent,
                                      borderRadius: BorderRadius.circular(10),
                                      boxShadow: !_isCreatingCouple
                                          ? [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4)]
                                          : null,
                                    ),
                                    child: Text(
                                      'Já Tenho o Código',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: !_isCreatingCouple ? FontWeight.w700 : FontWeight.w500,
                                        color: !_isCreatingCouple ? AppTheme.primaryColor : const Color(0xFF64748B),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        if (_isCreatingCouple) ...[
                          OutlinedButton.icon(
                            onPressed: _pickAnniversaryDate,
                            icon: const Icon(Icons.calendar_today_outlined, size: 18),
                            label: Text(
                              _anniversaryDate == null
                                  ? 'Data do início da relação (opcional)'
                                  : 'Juntos desde: ${DateFormat('dd/MM/yyyy').format(_anniversaryDate!)}',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Vamos gerar um código secreto exclusivo para você compartilhar com seu amor.',
                            style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                            textAlign: TextAlign.center,
                          ),
                        ] else ...[
                          TextField(
                            controller: _coupleCodeInput,
                            textCapitalization: TextCapitalization.characters,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              letterSpacing: 4,
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                              color: AppTheme.primaryColor,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Código de 6 letras do casal',
                              hintText: 'EX: AMOR77',
                              prefixIcon: Icon(Icons.key_outlined),
                            ),
                          ),
                        ],

                        if (_error != null) ...[
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF2F2),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFFFCA5A5)),
                            ),
                            child: Text(
                              _error!,
                              style: const TextStyle(color: Color(0xFFDC2626), fontSize: 13),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],

                        const SizedBox(height: 22),
                        FilledButton(
                          onPressed: _saving ? null : _save,
                          child: _saving
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                )
                              : Text(_isCreatingCouple ? 'Criar Novo Casal ❤️' : 'Entrar no Casal ❤️'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
