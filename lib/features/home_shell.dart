import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../core/constants.dart';
import '../core/theme.dart';
import '../providers/providers.dart';
import 'capsule/capsule_list_screen.dart';
import 'match/match_list_screen.dart';
import 'pet/pet_screen.dart';
import 'reminders/reminders_screen.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> with WidgetsBindingObserver {
  int _index = 0;
  bool _notificationsEnabled = true;
  bool _checkedNotifications = false;
  bool _dismissedNotifBanner = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _initNotifications());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshNotificationStatus();
    }
  }

  Future<void> _initNotifications() async {
    final ns = ref.read(notificationServiceProvider);
    final granted = await ns.init(
      ref.read(authUidProvider),
      ref.read(firestoreServiceProvider),
    );
    if (mounted) {
      setState(() {
        _notificationsEnabled = granted;
        _checkedNotifications = true;
      });
    }
  }

  Future<void> _refreshNotificationStatus() async {
    final enabled = await ref.read(notificationServiceProvider).areNotificationsEnabled();
    if (mounted) {
      setState(() {
        _notificationsEnabled = enabled;
        _checkedNotifications = true;
      });
    }
  }

  Future<void> _requestNotifPermission() async {
    final granted = await ref.read(notificationServiceProvider).requestPermission();
    if (!mounted) return;
    setState(() => _notificationsEnabled = granted);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          granted
              ? 'Notificações ativadas com sucesso! 🔔❤️'
              : 'Ative as notificações do CASAL L&I nas configurações do Android.',
        ),
        backgroundColor: granted ? const Color(0xFF10B981) : const Color(0xFFD97706),
      ),
    );
  }

  void _copyCoupleCode(String code) {
    Clipboard.setData(ClipboardData(text: code));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Código "$code" copiado! Envie para seu amor pelo WhatsApp 💌'),
        backgroundColor: AppTheme.primaryColor,
      ),
    );
  }

  Future<void> _openNotificationsSheet() async {
    final ns = ref.read(notificationServiceProvider);
    var enabled = await ns.areNotificationsEnabled();
    var dailyOn = await ns.isDailyReminderEnabled();

    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.notifications_active_rounded, color: AppTheme.primaryColor),
                    SizedBox(width: 8),
                    Text(
                      'Notificações do CASAL L&I',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Status da Permissão
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: enabled ? const Color(0xFFECFDF5) : const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: enabled ? const Color(0xFFA7F3D0) : const Color(0xFFFDE68A),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        enabled ? Icons.check_circle_rounded : Icons.notifications_off_rounded,
                        color: enabled ? const Color(0xFF059669) : const Color(0xFFD97706),
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              enabled ? 'Notificações Ativadas ✅' : 'Notificações Desativadas ⚠️',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                                color: enabled ? const Color(0xFF065F46) : const Color(0xFF92400E),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              enabled
                                  ? 'Você receberá alertas de envelopes destrancando, Lembrei de Você, Tamagotchi e Match!'
                                  : 'Ative para ser avisado(a) quando seu amor interagir ou um envelope abrir!',
                              style: TextStyle(
                                fontSize: 12,
                                color: enabled ? const Color(0xFF047857) : const Color(0xFFB45309),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                if (!enabled)
                  FilledButton.icon(
                    onPressed: () async {
                      final ok = await ns.requestPermission();
                      setModalState(() => enabled = ok);
                      if (mounted) setState(() => _notificationsEnabled = ok);
                    },
                    icon: const Icon(Icons.notifications_active),
                    label: const Text('Ativar Notificações Agora 🔔'),
                  ),

                const SizedBox(height: 8),

                // Lembrete Diário
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  title: const Text(
                    'Lembrete Diário Carinhoso (20h)',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  subtitle: const Text(
                    'Lembra de mandar um "Lembrei de Você" e cuidar do Tamagotchi 🐾',
                    style: TextStyle(fontSize: 12),
                  ),
                  activeColor: AppTheme.primaryColor,
                  value: dailyOn,
                  onChanged: (v) async {
                    await ns.scheduleDailyCareReminder(enabled: v);
                    setModalState(() => dailyOn = v);
                  },
                ),

                const SizedBox(height: 12),

                OutlinedButton.icon(
                  onPressed: () async {
                    if (!enabled) {
                      final ok = await ns.requestPermission();
                      setModalState(() => enabled = ok);
                      if (mounted) setState(() => _notificationsEnabled = ok);
                    }
                    await ns.showLocalNotification(
                      id: 88888,
                      title: 'CASAL L&I ❤️ Notificações Ativas!',
                      body: 'Tudo certo! Você vai receber avisos de envelopes, Lembrei de Você, Pet e Match 🔔✨',
                    );
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Notificação de teste enviada! Olhe na barra do celular 🔔'),
                          backgroundColor: AppTheme.primaryColor,
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.send_to_mobile_rounded),
                  label: const Text('Testar Notificação Agora'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _openSettingsSheet() {
    final user = ref.read(currentUserProvider).valueOrNull;
    final couple = ref.read(coupleProvider).valueOrNull;
    final capsules = ref.read(coupleCapsulesProvider).valueOrNull ?? [];
    final reminders = ref.read(remindersProvider).valueOrNull ?? [];
    final pet = ref.read(petProvider).valueOrNull;
    final matches = ref.read(matchesProvider).valueOrNull ?? [];

    final nameCtrl = TextEditingController(text: user?.nome ?? '');
    final phoneCtrl = TextEditingController(text: user?.whatsappPhone ?? '');
    DateTime? selectedAnniversary = couple?.anniversaryDate;
    bool saving = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 18, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFCBD5E1),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Nosso Cantinho 💕',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 14),

                  // Mini-estatísticas do Casal
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF1F2),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFFECDD3)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _MiniStat(emoji: '💌', value: '${capsules.length}', label: 'Envelopes'),
                        _MiniStat(emoji: '💭', value: '${reminders.length}', label: 'Lembranças'),
                        _MiniStat(emoji: '🐾', value: 'Nv.${pet?.level ?? 1}', label: pet?.name ?? 'Pet'),
                        _MiniStat(
                          emoji: '💕',
                          value: '${matches.where((m) => m.resultadoVencedor != null).length}',
                          label: 'Matches',
                        ),
                      ],
                    ),
                  ),

                  if (couple != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.key_rounded, color: AppTheme.primaryColor, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Código do Casal: ${couple.code}',
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.pop(ctx);
                              _copyCoupleCode(couple.code);
                            },
                            child: const Text('Copiar'),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 16),
                  const Text(
                    'Editar Meus Dados',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: Color(0xFF334155)),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Seu nome',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Seu WhatsApp (com DDD)',
                      hintText: 'Ex.: 11999998888',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final now = DateTime.now();
                      final d = await showDatePicker(
                        context: ctx,
                        initialDate: selectedAnniversary ?? now,
                        firstDate: DateTime(1990),
                        lastDate: now,
                      );
                      if (d != null) {
                        setModalState(() => selectedAnniversary = d);
                      }
                    },
                    icon: const Icon(Icons.calendar_today, size: 18),
                    label: Text(
                      selectedAnniversary == null
                          ? 'Definir início do namoro ❤️'
                          : 'Namoro desde: ${DateFormat('dd/MM/yyyy').format(selectedAnniversary!)}',
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: saving
                        ? null
                        : () async {
                            if (user == null) return;
                            setModalState(() => saving = true);
                            final fs = ref.read(firestoreServiceProvider);
                            await fs.updateUserProfile(
                              uid: user.id,
                              nome: nameCtrl.text.trim().isEmpty ? user.nome : nameCtrl.text.trim(),
                              whatsappPhone: phoneCtrl.text.trim(),
                            );
                            if (couple != null) {
                              await fs.updateCoupleAnniversary(couple.code, selectedAnniversary);
                            }
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Perfil atualizado com carinho! ❤️'),
                                  backgroundColor: Color(0xFF10B981),
                                ),
                              );
                            }
                          },
                    icon: const Icon(Icons.save_rounded),
                    label: const Text('Salvar Alterações'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = ref.watch(authUidProvider);
    final couple = ref.watch(coupleProvider).valueOrNull;
    final partner = ref.watch(partnerProvider).valueOrNull;
    final capsules = ref.watch(coupleCapsulesProvider).valueOrNull ?? [];
    final matches = ref.watch(matchesProvider).valueOrNull ?? [];
    final pet = ref.watch(petProvider).valueOrNull;

    // Inicia watchers de notificações em tempo real assim que o casal carregar
    if (couple != null && couple.code.isNotEmpty) {
      ref.read(notificationServiceProvider).startRealtimeWatchers(
            coupleId: couple.code,
            currentUid: uid,
            fs: ref.read(firestoreServiceProvider),
          );
    }

    // Badges inteligentes nas abas
    final readyCapsulesCount = capsules
        .where((c) => c.idDestinatario == uid && c.statusEfetivo == CapsuleStatus.disponivel)
        .length;

    final pendingMatchesCount = matches
        .where((m) => m.status == MatchStatus.votando && m.proximaOpcaoPendente(uid) != -1)
        .length;

    final petNeedsCare = pet?.needsAttention ?? false;

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(68),
        child: AppBar(
          titleSpacing: 14,
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.favorite, color: AppTheme.primaryColor, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      partner != null ? 'Você & ${partner.nome}' : 'CASAL L&I',
                      style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (couple?.daysTogether != null)
                      Text(
                        'Juntos há ${couple!.daysTogether} dias ❤️',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppTheme.primaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      )
                    else if (couple != null)
                      Text(
                        partner != null ? 'Conectados ❤️' : 'Código: ${couple.code}',
                        style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                      ),
                  ],
                ),
              ),
              if (couple != null && partner == null)
                TextButton.icon(
                  onPressed: () => _copyCoupleCode(couple.code),
                  icon: const Icon(Icons.share, size: 15),
                  label: Text(couple.code, style: const TextStyle(fontSize: 12)),
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFFFFE4E6),
                    foregroundColor: AppTheme.primaryColor,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              // Botão de Notificações
              Stack(
                children: [
                  IconButton(
                    icon: Icon(
                      _notificationsEnabled
                          ? Icons.notifications_active_outlined
                          : Icons.notifications_off_outlined,
                      color: _notificationsEnabled
                          ? const Color(0xFF334155)
                          : const Color(0xFFD97706),
                    ),
                    tooltip: 'Notificações',
                    onPressed: _openNotificationsSheet,
                  ),
                  if (_checkedNotifications && !_notificationsEnabled)
                    Positioned(
                      right: 10,
                      top: 10,
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: const BoxDecoration(
                          color: Color(0xFFEF4444),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
              // Botão de Perfil & Configurações
              IconButton(
                icon: const Icon(Icons.tune_rounded, color: Color(0xFF334155)),
                tooltip: 'Perfil e Casal',
                onPressed: _openSettingsSheet,
              ),
            ],
          ),
        ),
      ),
      body: Column(
        children: [
          // Banner chamativo se as notificações ainda não foram ativadas
          if (_checkedNotifications && !_notificationsEnabled && !_dismissedNotifBanner)
            Container(
              margin: const EdgeInsets.fromLTRB(14, 6, 14, 4),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.notifications_active, color: Color(0xFFD97706), size: 22),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Ative as notificações para receber alertas do seu amor! 🔔',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF92400E),
                      ),
                    ),
                  ),
                  FilledButton(
                    onPressed: _requestNotifPermission,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFD97706),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                    ),
                    child: const Text('Ativar'),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 16, color: Color(0xFF92400E)),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                    onPressed: () => setState(() => _dismissedNotifBanner = true),
                  ),
                ],
              ),
            ),

          Expanded(
            child: IndexedStack(
              index: _index,
              children: const [
                CapsuleListScreen(),
                RemindersScreen(),
                PetScreen(),
                MatchListScreen(),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) {
          HapticFeedback.selectionClick();
          setState(() => _index = i);
        },
        destinations: [
          NavigationDestination(
            icon: Badge(
              isLabelVisible: readyCapsulesCount > 0,
              label: Text('$readyCapsulesCount'),
              child: const Icon(Icons.mark_email_unread_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: readyCapsulesCount > 0,
              label: Text('$readyCapsulesCount'),
              child: const Icon(Icons.mark_email_read, color: AppTheme.primaryColor),
            ),
            label: 'Envelopes',
          ),
          const NavigationDestination(
            icon: Icon(Icons.volunteer_activism_outlined),
            selectedIcon: Icon(Icons.volunteer_activism, color: AppTheme.primaryColor),
            label: 'Lembrei',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: petNeedsCare,
              smallSize: 8,
              child: const Icon(Icons.pets_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: petNeedsCare,
              smallSize: 8,
              child: const Icon(Icons.pets, color: AppTheme.primaryColor),
            ),
            label: 'Pet',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: pendingMatchesCount > 0,
              label: Text('$pendingMatchesCount'),
              child: const Icon(Icons.casino_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: pendingMatchesCount > 0,
              label: Text('$pendingMatchesCount'),
              child: const Icon(Icons.casino, color: AppTheme.primaryColor),
            ),
            label: 'Decisor',
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.emoji, required this.value, required this.label});

  final String emoji;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(emoji, style: const TextStyle(fontSize: 20)),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: Color(0xFF9F1239)),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
