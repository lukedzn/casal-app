import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/constants.dart';
import '../core/theme.dart';
import '../models/daily_question_model.dart';
import '../models/reminder_model.dart';
import '../models/user_model.dart';
import '../providers/providers.dart';
import '../services/update_service.dart';
import 'capsule/capsule_list_screen.dart';
import 'match/match_list_screen.dart';
import 'pet/pet_screen.dart';
import 'reminders/reminders_screen.dart';
import 'together/together_screen.dart';

class _MoodOption {
  const _MoodOption(this.emoji, this.label, this.color);
  final String emoji;
  final String label;
  final Color color;
}

const _moodOptions = [
  _MoodOption('🥰', 'Apaixonado(a)', Color(0xFFE11D48)),
  _MoodOption('😊', 'Bem e tranquilo(a)', Color(0xFF10B981)),
  _MoodOption('🥺', 'Com saudade', Color(0xFF9333EA)),
  _MoodOption('🤗', 'Precisando de colo', Color(0xFFEC4899)),
  _MoodOption('😴', 'Com sono / cansado(a)', Color(0xFF6366F1)),
  _MoodOption('😰', 'Dia corrido / tenso', Color(0xFFD97706)),
  _MoodOption('💻', 'Trabalhando / focado(a)', Color(0xFF0284C7)),
  _MoodOption('🎉', 'Animado(a)!', Color(0xFFF59E0B)),
  _MoodOption('🌧️', 'Meio pra baixo', Color(0xFF64748B)),
  _MoodOption('✨', 'Livre pra você', Color(0xFFDB2777)),
];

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
  UpdateInfo? _updateInfo;
  bool _checkingUpdate = false;
  bool _updateDialogShown = false;
  String _installedVersion = '';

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
    // Verificação de atualização (no máximo 1x por dia, silenciosa).
    _checkForUpdate();
  }

  /// Verifica se há versão nova no GitHub. Com `force: true` ignora o
  /// limite de 1x por dia (botão "Verificar atualização").
  /// Retorna o resultado da verificação, ou null se pulou/falhou.
  Future<UpdateInfo?> _checkForUpdate({bool force = false}) async {
    if (_checkingUpdate) return _updateInfo;
    _checkingUpdate = true;
    try {
      final installed = await UpdateService.currentVersionLabel();
      final info = await UpdateService().checkForUpdate(
        notifications: ref.read(notificationServiceProvider),
        force: force,
      );
      if (!mounted) return info;
      setState(() {
        if (installed.isNotEmpty) _installedVersion = installed;
        if (info != null) _updateInfo = info;
      });
      if (info != null && info.isUpdateAvailable && !_updateDialogShown) {
        _updateDialogShown = true;
        _showUpdateDialog(info);
      } else if (force && info != null && !info.isUpdateAvailable) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Você já está na versão mais recente (${info.current}) ✅'),
            backgroundColor: const Color(0xFF10B981),
          ),
        );
      } else if (force && info == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível verificar a atualização agora. Tente quando estiver online. 📶'),
            backgroundColor: Color(0xFFD97706),
          ),
        );
      }
      return info;
    } finally {
      _checkingUpdate = false;
    }
  }

  void _showUpdateDialog(UpdateInfo info) {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nova versão disponível 💕'),
        content: Text(
          'A versão ${info.latest} do CASAL L&I já está pronta '
          '(você está na ${info.current}). Atualize para receber as novidades!',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Depois'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              UpdateService.openActionsPage();
            },
            child: const Text('Atualizar agora'),
          ),
        ],
      ),
    );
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

  /// Modal unificado do Meu Status: Aba 0 = Humor do Dia, Aba 1 = Ouvindo/Assistindo Agora!
  void _openMyStatusSheet(UserModel? me, {int initialTab = 0}) {
    if (me == null) return;
    var selectedMood = _moodOptions.firstWhere(
      (m) => m.label == me.moodLabel,
      orElse: () => _moodOptions.first,
    );
    int energy = me.moodEnergy ?? 4;
    final noteCtrl = TextEditingController(text: me.hasMoodToday ? (me.moodNote ?? '') : '');

    String actType = me.activityType ?? 'ouvindo';
    final actTitleCtrl = TextEditingController(text: me.hasActiveMedia ? (me.activityTitle ?? '') : '');
    final actSubCtrl = TextEditingController(text: me.hasActiveMedia ? (me.activitySubtitle ?? '') : '');
    final actLinkCtrl = TextEditingController(text: me.hasActiveMedia ? (me.activityLink ?? '') : '');

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => DefaultTabController(
        length: 2,
        initialIndex: initialTab,
        child: StatefulBuilder(
          builder: (ctx, setModalState) => Padding(
            padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
            child: SizedBox(
              height: MediaQuery.of(ctx).size.height * 0.68,
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(color: const Color(0xFFCBD5E1), borderRadius: BorderRadius.circular(2)),
                  ),
                  const SizedBox(height: 10),
                  const TabBar(
                    labelColor: AppTheme.primaryColor,
                    indicatorColor: AppTheme.primaryColor,
                    labelStyle: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                    tabs: [
                      Tab(text: '💭 Humor do Dia'),
                      Tab(text: '🎧 Ouvindo / Assistindo'),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        // ABA 1: HUMOR DO DIA
                        SingleChildScrollView(
                          padding: const EdgeInsets.only(top: 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'Um sinal rápido para seu amor saber como cuidar de você hoje, sem precisar desabafar tudo.',
                                style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: _moodOptions.map((m) {
                                  final active = m.label == selectedMood.label;
                                  return ChoiceChip(
                                    avatar: Text(m.emoji, style: const TextStyle(fontSize: 15)),
                                    label: Text(
                                      m.label,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: active ? m.color : const Color(0xFF334155),
                                      ),
                                    ),
                                    selected: active,
                                    selectedColor: m.color.withOpacity(0.14),
                                    side: BorderSide(color: active ? m.color : const Color(0xFFE2E8F0)),
                                    onSelected: (_) => setModalState(() => selectedMood = m),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  const Text('Bateria do dia:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                                  const Spacer(),
                                  for (int i = 1; i <= 5; i++)
                                    GestureDetector(
                                      onTap: () {
                                        HapticFeedback.selectionClick();
                                        setModalState(() => energy = i);
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 3),
                                        child: Icon(
                                          i <= energy ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                          color: i <= energy ? AppTheme.primaryColor : const Color(0xFFCBD5E1),
                                          size: 24,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: noteCtrl,
                                maxLength: 50,
                                decoration: const InputDecoration(
                                  labelText: 'Recadinho curto (opcional)',
                                  hintText: 'Ex.: Só preciso de um abraço hoje...',
                                ),
                              ),
                              const SizedBox(height: 8),
                              FilledButton.icon(
                                onPressed: () async {
                                  await ref.read(firestoreServiceProvider).updateUserMood(
                                        uid: me.id,
                                        emoji: selectedMood.emoji,
                                        label: selectedMood.label,
                                        note: noteCtrl.text,
                                        energy: energy,
                                      );
                                  HapticFeedback.mediumImpact();
                                  if (ctx.mounted) Navigator.pop(ctx);
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Humor atualizado: ${selectedMood.emoji} ${selectedMood.label}'),
                                        backgroundColor: AppTheme.primaryColor,
                                      ),
                                    );
                                  }
                                },
                                icon: const Icon(Icons.check_rounded),
                                label: const Text('Salvar Meu Humor'),
                              ),
                            ],
                          ),
                        ),

                        // ABA 2: OUVINDO / ASSISTINDO NO MOMENTO
                        SingleChildScrollView(
                          padding: const EdgeInsets.only(top: 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'Compartilhe com seu amor o que está tocando no fone ou passando na tela agora!',
                                style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 14),
                              SegmentedButton<String>(
                                segments: const [
                                  ButtonSegment(value: 'ouvindo', icon: Icon(Icons.headphones_rounded), label: Text('Ouvindo 🎧')),
                                  ButtonSegment(value: 'assistindo', icon: Icon(Icons.live_tv_rounded), label: Text('Assistindo 🎬')),
                                ],
                                selected: {actType},
                                onSelectionChanged: (s) => setModalState(() => actType = s.first),
                              ),
                              const SizedBox(height: 14),
                              TextField(
                                controller: actTitleCtrl,
                                textCapitalization: TextCapitalization.sentences,
                                decoration: InputDecoration(
                                  labelText: actType == 'ouvindo' ? 'Música ou Podcast' : 'Filme, Série, Anime ou Vídeo',
                                  hintText: actType == 'ouvindo'
                                      ? 'Ex.: Die With A Smile'
                                      : 'Ex.: Stranger Things',
                                  prefixIcon: Icon(
                                    actType == 'ouvindo' ? Icons.music_note_rounded : Icons.movie_outlined,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              TextField(
                                controller: actSubCtrl,
                                textCapitalization: TextCapitalization.sentences,
                                decoration: InputDecoration(
                                  labelText: actType == 'ouvindo' ? 'Artista / App (opcional)' : 'Episódio / Plataforma (opcional)',
                                  hintText: actType == 'ouvindo' ? 'Ex.: Bruno Mars • Spotify' : 'Ex.: Temp. 3 Ep. 4 • Netflix',
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: (actType == 'ouvindo'
                                        ? ['Spotify', 'YouTube Music', 'Apple Music', 'Podcast']
                                        : ['Netflix', 'YouTube', 'Prime Video', 'Disney+', 'Max'])
                                    .map((plat) => ActionChip(
                                          label: Text(plat, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                                          onPressed: () {
                                            setModalState(() {
                                              if (actSubCtrl.text.trim().isEmpty) {
                                                actSubCtrl.text = plat;
                                              } else if (!actSubCtrl.text.contains(plat)) {
                                                actSubCtrl.text = '${actSubCtrl.text.trim()} • $plat';
                                              }
                                            });
                                          },
                                        ))
                                    .toList(),
                              ),
                              const SizedBox(height: 10),
                              TextField(
                                controller: actLinkCtrl,
                                keyboardType: TextInputType.url,
                                decoration: const InputDecoration(
                                  labelText: 'Link para ouvir/ver junto (opcional)',
                                  hintText: 'Cole um link do Spotify, YouTube...',
                                  prefixIcon: Icon(Icons.link_rounded),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  if (me.hasActiveMedia) ...[
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () async {
                                          await ref.read(firestoreServiceProvider).updateUserActivity(
                                                uid: me.id,
                                                type: null,
                                              );
                                          if (ctx.mounted) Navigator.pop(ctx);
                                        },
                                        child: const Text('Parar'),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                  ],
                                  Expanded(
                                    flex: 2,
                                    child: FilledButton.icon(
                                      onPressed: () async {
                                        if (actTitleCtrl.text.trim().isEmpty) {
                                          ScaffoldMessenger.of(ctx).showSnackBar(
                                            const SnackBar(content: Text('Digite o nome do que está curtindo agora!')),
                                          );
                                          return;
                                        }
                                        await ref.read(firestoreServiceProvider).updateUserActivity(
                                              uid: me.id,
                                              type: actType,
                                              title: actTitleCtrl.text,
                                              subtitle: actSubCtrl.text,
                                              link: actLinkCtrl.text,
                                            );
                                        HapticFeedback.mediumImpact();
                                        if (ctx.mounted) Navigator.pop(ctx);
                                        if (mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                actType == 'ouvindo'
                                                    ? '🎧 Atualizado: Ouvindo "${actTitleCtrl.text.trim()}"'
                                                    : '🎬 Atualizado: Assistindo "${actTitleCtrl.text.trim()}"',
                                              ),
                                              backgroundColor: AppTheme.primaryColor,
                                            ),
                                          );
                                        }
                                      },
                                      icon: Icon(actType == 'ouvindo' ? Icons.headphones : Icons.play_arrow_rounded),
                                      label: const Text('Compartilhar Agora'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Exibe o cartão completo do parceiro: Humor do Dia + O que está ouvindo/assistindo!
  void _openPartnerStatusDialog(UserModel partner) {
    final user = ref.read(currentUserProvider).valueOrNull;
    final couple = ref.read(coupleProvider).valueOrNull;
    final hasToday = partner.hasMoodToday;
    final hasMedia = partner.hasActiveMedia;
    final isListening = partner.activityType == 'ouvindo';

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        title: Row(
          children: [
            Text(hasToday ? (partner.moodEmoji ?? '💕') : '💭', style: const TextStyle(fontSize: 28)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Status de ${partner.nome}',
                style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Bloco Humor
              const Text('Humor de Hoje', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Color(0xFF94A3B8))),
              const SizedBox(height: 4),
              if (!hasToday)
                const Text(
                  'Ainda não atualizou o humor de hoje 💕',
                  style: TextStyle(fontSize: 13.5, color: Color(0xFF475569)),
                )
              else ...[
                Text(
                  '${partner.moodEmoji ?? ""} ${partner.moodLabel!}',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: AppTheme.primaryColor),
                ),
                if (partner.moodEnergy != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Text('Bateria: ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      for (int i = 1; i <= 5; i++)
                        Icon(
                          i <= partner.moodEnergy! ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                          size: 16,
                          color: i <= partner.moodEnergy! ? AppTheme.primaryColor : const Color(0xFFCBD5E1),
                        ),
                    ],
                  ),
                ],
                if (partner.moodNote != null && partner.moodNote!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7F8),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFFE4E6)),
                    ),
                    child: Text(
                      '"${partner.moodNote}"',
                      style: const TextStyle(fontSize: 13.5, fontStyle: FontStyle.italic, color: Color(0xFF1E293B)),
                    ),
                  ),
                ],
              ],

              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 14),

              // Bloco Ouvindo / Assistindo Agora
              const Text('Ouvindo / Assistindo Agora', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Color(0xFF94A3B8))),
              const SizedBox(height: 6),
              if (!hasMedia)
                const Text(
                  'Nada compartilhado no momento 🎧🎬',
                  style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                )
              else
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isListening
                          ? const [Color(0xFFECFDF5), Color(0xFFF0FDF4)]
                          : const [Color(0xFFEFF6FF), Color(0xFFF5F3FF)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isListening ? const Color(0xFFA7F3D0) : const Color(0xFFC7D2FE),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(isListening ? '🎧' : '🎬', style: const TextStyle(fontSize: 22)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isListening ? 'Ouvindo agora' : 'Assistindo agora',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: isListening ? const Color(0xFF059669) : const Color(0xFF4F46E5),
                                  ),
                                ),
                                Text(
                                  partner.activityTitle!,
                                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
                                ),
                                if (partner.activitySubtitle != null && partner.activitySubtitle!.isNotEmpty)
                                  Text(
                                    partner.activitySubtitle!,
                                    style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (partner.activityLink != null && partner.activityLink!.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final raw = partner.activityLink!.trim();
                              final uri = Uri.tryParse(raw.startsWith('http') ? raw : 'https://$raw');
                              if (uri != null) {
                                await launchUrl(uri, mode: LaunchMode.externalApplication);
                              }
                            },
                            icon: const Icon(Icons.open_in_new, size: 16),
                            label: Text(isListening ? 'Abrir Música ▶️' : 'Abrir Link ▶️'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fechar')),
          if (user != null && couple != null)
            FilledButton.icon(
              onPressed: () async {
                Navigator.pop(ctx);
                final msg = hasMedia
                    ? (isListening
                        ? 'Vi que você tá ouvindo "${partner.activityTitle}" 🎧! Adorei, manda pra mim ou vamos ouvir juntos 💕'
                        : 'Vi que você tá assistindo "${partner.activityTitle}" 🎬! Tá bom? Quero ver com você 💕')
                    : 'Vi como você está hoje e vim te mandar um abraço bem apertado! Tô aqui com você ❤️';
                await ref.read(firestoreServiceProvider).createReminder(
                      ReminderModel(
                        id: '',
                        coupleId: couple.code,
                        senderId: user.id,
                        senderName: user.nome,
                        category: hasMedia ? 'musica' : 'carinho',
                        emoji: hasMedia ? (isListening ? '🎧' : '🎬') : '🤗',
                        message: msg,
                        createdAt: DateTime.now(),
                      ),
                    );
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('💕 Carinho enviado no mural "Lembrei de Você"!'),
                      backgroundColor: AppTheme.primaryColor,
                    ),
                  );
                }
              },
              icon: const Icon(Icons.favorite, size: 16),
              label: Text(hasMedia ? 'Curtir Junto 💕' : 'Mandar Abraço 🤗'),
            ),
        ],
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
                    decoration: BoxDecoration(color: const Color(0xFFCBD5E1), borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 16),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.notifications_active_rounded, color: AppTheme.primaryColor),
                    SizedBox(width: 8),
                    Text('Notificações do CASAL L&I', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                  ],
                ),
                const SizedBox(height: 16),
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
                                  ? 'Alertas ativos para humor, ouvindo/assistindo, envelopes, Lembrei de Você, Pet, Quizzes e Datas!'
                                  : 'Ative para receber avisos quando seu amor interagir ou um envelope abrir!',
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
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  title: const Text('Lembrete Diário Carinhoso (20h)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  subtitle: const Text('Lembra da Pergunta do Dia, Lembrei de Você e do Pet 🐾', style: TextStyle(fontSize: 12)),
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
                      body: 'Tudo pronto! Você vai receber alertas de humor, mídia, envelopes, Pet e Match 🔔✨',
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
                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.system_update_rounded, color: AppTheme.primaryColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _installedVersion.isEmpty
                            ? 'Versão instalada: carregando…'
                            : 'Versão instalada: $_installedVersion',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                if (_updateInfo != null && _updateInfo!.isUpdateAvailable) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF1F2),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFFECDD3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.new_releases_rounded, color: AppTheme.primaryColor),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Nova versão ${_updateInfo!.latest} disponível! 💕',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            UpdateService.openActionsPage();
                          },
                          child: const Text('Atualizar'),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _checkingUpdate
                      ? null
                      : () async {
                          await _checkForUpdate(force: true);
                          if (ctx.mounted) setModalState(() {});
                        },
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(_checkingUpdate ? 'Verificando…' : 'Verificar atualização'),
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
                      decoration: BoxDecoration(color: const Color(0xFFCBD5E1), borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text('Nosso Cantinho 💕', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900), textAlign: TextAlign.center),
                  const SizedBox(height: 14),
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
                        _MiniStat(emoji: '💌', value: '${capsules.length}', label: 'Cartas'),
                        _MiniStat(emoji: '💭', value: '${reminders.length}', label: 'Lembranças'),
                        _MiniStat(emoji: '🐾', value: 'Nv.${pet?.level ?? 1}', label: pet?.name ?? 'Pet'),
                        _MiniStat(emoji: '💕', value: '${matches.where((m) => m.resultadoVencedor != null).length}', label: 'Matches'),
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
                          Expanded(child: Text('Código do Casal: ${couple.code}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14))),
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
                  const Text('Editar Meus Dados', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: Color(0xFF334155))),
                  const SizedBox(height: 10),
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Seu nome', prefixIcon: Icon(Icons.person_outline)),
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
                      if (d != null) setModalState(() => selectedAnniversary = d);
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
                                const SnackBar(content: Text('Perfil atualizado com carinho! ❤️'), backgroundColor: Color(0xFF10B981)),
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
    final me = ref.watch(currentUserProvider).valueOrNull;
    final couple = ref.watch(coupleProvider).valueOrNull;
    final partner = ref.watch(partnerProvider).valueOrNull;
    final capsules = ref.watch(coupleCapsulesProvider).valueOrNull ?? [];
    final matches = ref.watch(matchesProvider).valueOrNull ?? [];
    final pet = ref.watch(petProvider).valueOrNull;
    final questions = ref.watch(dailyQuestionsProvider).valueOrNull ?? [];

    if (couple != null && couple.code.isNotEmpty) {
      final ns = ref.read(notificationServiceProvider);
      final fs = ref.read(firestoreServiceProvider);
      ns.startRealtimeWatchers(coupleId: couple.code, currentUid: uid, fs: fs);
      ns.watchPartnerMood(partnerId: partner?.id, fs: fs);
    }

    final readyCapsulesCount = capsules
        .where((c) => c.idDestinatario == uid && c.statusEfetivo == CapsuleStatus.disponivel)
        .length;

    final pendingMatchesCount = matches
        .where((m) => m.status == MatchStatus.votando && m.proximaOpcaoPendente(uid) != -1)
        .length;

    final petNeedsCare = pet?.needsAttention ?? false;

    final todayKey = DailyQuestionsBank.dateKeyFor(DateTime.now());
    final todayQ = questions.where((q) => q.dateKey == todayKey).firstOrNull;
    final dailyQuestionPending = todayQ == null || !todayQ.hasAnswered(uid);

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: AppBar(
          titleSpacing: 12,
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(Icons.favorite, color: AppTheme.primaryColor, size: 18),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      partner != null ? 'Você & ${partner.nome}' : 'CASAL L&I',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (couple?.daysTogether != null)
                      Text(
                        'Juntos há ${couple!.daysTogether} dias ❤️',
                        style: const TextStyle(fontSize: 11, color: AppTheme.primaryColor, fontWeight: FontWeight.w700),
                      )
                    else if (couple != null)
                      Text(
                        partner != null ? 'Conectados ❤️' : 'Código: ${couple.code}',
                        style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                      ),
                  ],
                ),
              ),
              if (couple != null && partner == null)
                TextButton.icon(
                  onPressed: () => _copyCoupleCode(couple.code),
                  icon: const Icon(Icons.share, size: 13),
                  label: Text(couple.code, style: const TextStyle(fontSize: 11)),
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFFFFE4E6),
                    foregroundColor: AppTheme.primaryColor,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              // Atalho direto para "Ouvindo / Assistindo agora"
              IconButton(
                icon: Icon(
                  me?.activityType == 'assistindo' ? Icons.live_tv_rounded : Icons.headphones_rounded,
                  color: me?.hasActiveMedia == true ? AppTheme.primaryColor : const Color(0xFF334155),
                  size: 21,
                ),
                tooltip: 'Ouvindo / Assistindo agora',
                onPressed: () => _openMyStatusSheet(me, initialTab: 1),
              ),
              Stack(
                children: [
                  IconButton(
                    icon: Icon(
                      _notificationsEnabled ? Icons.notifications_active_outlined : Icons.notifications_off_outlined,
                      color: _notificationsEnabled ? const Color(0xFF334155) : const Color(0xFFD97706),
                      size: 22,
                    ),
                    tooltip: 'Notificações',
                    onPressed: _openNotificationsSheet,
                  ),
                  if (_checkedNotifications && !_notificationsEnabled)
                    Positioned(
                      right: 10,
                      top: 10,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(color: Color(0xFFEF4444), shape: BoxShape.circle),
                      ),
                    ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.tune_rounded, color: Color(0xFF334155), size: 22),
                tooltip: 'Perfil e Casal',
                onPressed: _openSettingsSheet,
              ),
            ],
          ),
        ),
      ),
      body: Column(
        children: [
          // BARRA COMPACTA DO CASAL: HUMOR DO DIA + OUVINDO/ASSISTINDO AGORA!
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
            child: Row(
              children: [
                // Cartão Você (Humor + Mídia)
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => _openMyStatusSheet(me, initialTab: 0),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(me?.hasMoodToday == true ? (me!.moodEmoji ?? '💭') : '➕', style: const TextStyle(fontSize: 15)),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  me?.hasMoodToday == true ? me!.moodLabel! : 'Seu humor hoje',
                                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Color(0xFF1E293B)),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          GestureDetector(
                            onTap: () => _openMyStatusSheet(me, initialTab: 1),
                            child: Row(
                              children: [
                                Text(
                                  me?.hasActiveMedia == true
                                      ? (me!.activityType == 'ouvindo' ? '🎧' : '🎬')
                                      : '🎧',
                                  style: const TextStyle(fontSize: 11),
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    me?.hasActiveMedia == true
                                        ? me!.activityTitle!
                                        : 'Ouvindo / vendo...',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: me?.hasActiveMedia == true ? FontWeight.w700 : FontWeight.w500,
                                      color: me?.hasActiveMedia == true
                                          ? const Color(0xFF059669)
                                          : const Color(0xFF94A3B8),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Cartão Seu Amor (Humor + Mídia)
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: partner != null ? () => _openPartnerStatusDialog(partner) : null,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF1F2),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFFECDD3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                partner == null
                                    ? '💌'
                                    : partner.hasMoodToday
                                        ? (partner.moodEmoji ?? '💕')
                                        : '💭',
                                style: const TextStyle(fontSize: 15),
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  partner == null
                                      ? 'Seu Amor'
                                      : partner.hasMoodToday
                                          ? partner.moodLabel!
                                          : '${partner.nome}: sem humor',
                                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Color(0xFF9F1239)),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Text(
                                partner?.hasActiveMedia == true
                                    ? (partner!.activityType == 'ouvindo' ? '🎧' : '🎬')
                                    : '✨',
                                style: const TextStyle(fontSize: 11),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  partner == null
                                      ? 'Aguardando conectar'
                                      : partner.hasActiveMedia
                                          ? partner.activityTitle!
                                          : 'Nada tocando agora',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: partner?.hasActiveMedia == true ? FontWeight.w700 : FontWeight.w500,
                                    color: partner?.hasActiveMedia == true
                                        ? const Color(0xFFBE123C)
                                        : const Color(0xFF94A3B8),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),

          if (_checkedNotifications && !_notificationsEnabled && !_dismissedNotifBanner)
            Container(
              margin: const EdgeInsets.fromLTRB(12, 8, 12, 2),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.notifications_active, color: Color(0xFFD97706), size: 20),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Ative as notificações para receber avisos do seu amor! 🔔',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF92400E)),
                    ),
                  ),
                  FilledButton(
                    onPressed: _requestNotifPermission,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFD97706),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                    ),
                    child: const Text('Ativar'),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 15, color: Color(0xFF92400E)),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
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
                TogetherScreen(),
                MatchListScreen(),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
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
            label: 'Cartas',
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
              isLabelVisible: dailyQuestionPending,
              smallSize: 8,
              child: const Icon(Icons.auto_awesome_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: dailyQuestionPending,
              smallSize: 8,
              child: const Icon(Icons.auto_awesome, color: AppTheme.primaryColor),
            ),
            label: 'Nós Dois',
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
        Text(value, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: Color(0xFF9F1239))),
        Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B), fontWeight: FontWeight.w600)),
      ],
    );
  }
}
