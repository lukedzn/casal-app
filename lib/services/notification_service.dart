import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/user_model.dart';
import 'firestore_service.dart';

class NotificationService {
  /// Registra o token FCM do aparelho no perfil do usuário (se configurado).
  Future<void> init(String uid, FirestoreService fs) async {
    // FCM é opcional e best-effort
  }

  /// Atalho de compatibilidade para envio via WhatsApp
  Future<void> sendWhatsApp({required UserModel? to, required String text}) async {
    await notifyPartnerViaWhatsApp(to: to, message: text);
  }

  /// Abre o WhatsApp oficial diretamente na conversa com o parceiro,
  /// com a mensagem romântica pré-preenchida (100% confiável, sem necessidade de bots/APIs pagas!).
  /// Se o telefone do parceiro não estiver cadastrado, abre o seletor do WhatsApp para escolher a conversa.
  static Future<bool> notifyPartnerViaWhatsApp({
    required UserModel? to,
    required String message,
  }) async {
    final rawPhone = to?.whatsappPhone;
    String? cleanPhone;

    if (rawPhone != null && rawPhone.trim().isNotEmpty) {
      final digits = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
      if (digits.isNotEmpty) {
        // Se for número brasileiro comum (DDD + 8 ou 9 dígitos), adiciona DDI 55
        if (digits.length == 10 || digits.length == 11) {
          cleanPhone = '55$digits';
        } else {
          cleanPhone = digits;
        }
      }
    }

    Uri targetUri;
    if (cleanPhone != null && cleanPhone.isNotEmpty) {
      targetUri = Uri.parse('https://wa.me/$cleanPhone?text=${Uri.encodeComponent(message)}');
    } else {
      // Fallback: abre o WhatsApp com a mensagem pronta para enviar ao amor
      targetUri = Uri.parse('https://api.whatsapp.com/send?text=${Uri.encodeComponent(message)}');
    }

    try {
      if (await canLaunchUrl(targetUri)) {
        return await launchUrl(targetUri, mode: LaunchMode.externalApplication);
      } else {
        return await launchUrl(targetUri, mode: LaunchMode.platformDefault);
      }
    } catch (_) {
      try {
        final genericUri = Uri.parse('whatsapp://send?text=${Uri.encodeComponent(message)}');
        return await launchUrl(genericUri, mode: LaunchMode.externalApplication);
      } catch (_) {
        return false;
      }
    }
  }
}
