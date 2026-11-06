import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:http/http.dart' as http;

import '../models/user_model.dart';
import 'firestore_service.dart';

class NotificationService {
  /// Registra o token FCM do aparelho no perfil do usuário.
  Future<void> init(String uid, FirestoreService fs) async {
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission();
      final token = await messaging.getToken();
      if (token != null) await fs.updateFcmToken(uid, token);
      messaging.onTokenRefresh.listen((t) => fs.updateFcmToken(uid, t));
    } catch (_) {
      // Notificações são "best effort": o app funciona sem elas.
    }
  }

  /// Aviso por WhatsApp via CallMeBot (grátis, sem servidor).
  /// Cada pessoa precisa ativar o próprio número uma vez (veja o README).
  Future<void> sendWhatsApp({required UserModel? to, required String text}) async {
    final phone = to?.whatsappPhone;
    final key = to?.whatsappApiKey;
    if (phone == null || phone.isEmpty || key == null || key.isEmpty) return;
    try {
      await http.get(Uri.https('api.callmebot.com', '/whatsapp.php', {
        'phone': phone,
        'text': text,
        'apikey': key,
      }));
    } catch (_) {
      // best effort
    }
  }
}
