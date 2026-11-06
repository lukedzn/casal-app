import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme.dart';
import '../providers/providers.dart';
import 'capsule/capsule_list_screen.dart';
import 'match/match_list_screen.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(notificationServiceProvider).init(
            ref.read(authUidProvider),
            ref.read(firestoreServiceProvider),
          );
    });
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

  @override
  Widget build(BuildContext context) {
    final couple = ref.watch(coupleProvider).valueOrNull;
    final partner = ref.watch(partnerProvider).valueOrNull;

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(70),
        child: AppBar(
          titleSpacing: 16,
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
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      partner != null ? 'Você & ${partner.nome}' : 'CASAL L&I',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    if (couple?.daysTogether != null)
                      Text(
                        'Juntos há ${couple!.daysTogether} dias ❤️',
                        style: const TextStyle(fontSize: 12, color: AppTheme.primaryColor, fontWeight: FontWeight.w600),
                      )
                    else if (couple != null)
                      Text(
                        partner != null ? 'Conectados' : 'Código: ${couple.code}',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      ),
                  ],
                ),
              ),
              if (couple != null && partner == null)
                TextButton.icon(
                  onPressed: () => _copyCoupleCode(couple.code),
                  icon: const Icon(Icons.share, size: 16),
                  label: Text('Código: ${couple.code}'),
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFFFFE4E6),
                    foregroundColor: AppTheme.primaryColor,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
            ],
          ),
        ),
      ),
      body: IndexedStack(
        index: _index,
        children: const [CapsuleListScreen(), MatchListScreen()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.mark_email_unread_outlined),
            selectedIcon: Icon(Icons.mark_email_read, color: AppTheme.primaryColor),
            label: 'Envelopes',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_border),
            selectedIcon: Icon(Icons.favorite, color: AppTheme.primaryColor),
            label: 'Decisor',
          ),
        ],
      ),
    );
  }
}
