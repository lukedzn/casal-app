/**
 * CASAL L&I — Cloud Functions (push de verdade).
 *
 * Por que existe: hoje as notificações do app são LOCAIS e só chegam
 * quando o app está vivo (watchers do Firestore no próprio celular).
 * Estas funções rodam no servidor do Firebase e enviam push (FCM)
 * para o parceiro mesmo com o app fechado ou o celular reiniciado.
 *
 * Geração 1 (firebase-functions v4): funciona no plano gratuito
 * Spark do Firebase, sem precisar de cartão/billing. A versão
 * anterior usava funções v2 (geração 2), que exige o plano Blaze
 * e falhava ao ativar as APIs do projeto.
 *
 * Gatilhos:
 *  - Novo "Lembrei de Você" (reminders)
 *  - Novo envelope / cápsula do tempo (capsules)
 *  - Nova decisão para votar (matches criados)
 *  - Match concluído (matches com status votando -> concluido)
 *  - Cuidado com o pet feito pelo parceiro (pets/{coupleId})
 *
 * O token FCM do parceiro já é salvo pelo app em users/{uid}.fcm_token
 * (NotificationService.init -> FirestoreService.updateFcmToken).
 */

const functions = require('firebase-functions');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const { getMessaging } = require('firebase-admin/messaging');

initializeApp();

const db = getFirestore();
const messaging = getMessaging();
const fn = functions.region('southamerica-east1');

/** Nome de exibição do usuário, ou "Seu amor" se não houver. */
async function partnerName(uid) {
  if (!uid) return 'Seu amor';
  const snap = await db.doc(`users/${uid}`).get();
  const nome = snap.exists ? snap.data().nome : null;
  return nome && String(nome).trim() ? String(nome).trim() : 'Seu amor';
}

/** Token FCM do usuário (null se ele nunca abriu o app logado). */
async function fcmTokenOf(uid) {
  if (!uid) return null;
  const snap = await db.doc(`users/${uid}`).get();
  if (!snap.exists) return null;
  const token = snap.data().fcm_token;
  return token && String(token).trim() ? String(token).trim() : null;
}

/** O outro parceiro do casal (quem deve receber o push). */
async function otherPartnerUid(coupleId, actorUid) {
  const snap = await db.doc(`couples/${coupleId}`).get();
  if (!snap.exists) return null;
  const data = snap.data();
  const partner1 = data.partner1Id || data.partner1_id;
  const partner2 = data.partner2Id || data.partner2_id;
  if (partner1 && partner1 !== actorUid) return partner1;
  if (partner2 && partner2 !== actorUid) return partner2;
  return null;
}

async function sendPush({ toUid, title, body, data }) {
  const token = await fcmTokenOf(toUid);
  if (!token) {
    console.log(`Sem fcm_token para ${toUid}; push ignorado.`);
    return;
  }
  try {
    await messaging.send({
      token,
      notification: { title, body },
      data: data || {},
      android: { priority: 'high' },
    });
    console.log(`Push enviado para ${toUid}: ${title}`);
  } catch (err) {
    // Token expirado/inválido: limpa para não tentar de novo à toa.
    if (err && err.code === 'messaging/registration-token-not-registered') {
      await db.doc(`users/${toUid}`).update({ fcm_token: null });
      console.log(`Token inválido removido para ${toUid}.`);
    } else {
      console.error('Erro ao enviar push:', err);
    }
  }
}

// 1. Novo "Lembrei de Você"
exports.onReminderCreated = fn.firestore
  .document('reminders/{reminderId}')
  .onCreate(async (snap, context) => {
    const r = snap.data();
    const coupleId = r.couple_id;
    const toUid = await otherPartnerUid(coupleId, r.senderId || r.sender_id);
    if (!toUid) return;
    const name = await partnerName(r.senderId || r.sender_id);
    await sendPush({
      toUid,
      title: `${r.emoji || '💕'} ${name} lembrou de você!`,
      body: r.message ? String(r.message) : 'Passou por você no pensamento agora há pouco 💕',
      data: { type: 'reminder', couple_id: String(coupleId) },
    });
  });

// 2. Novo envelope / cápsula do tempo
exports.onCapsuleCreated = fn.firestore
  .document('capsules/{capsuleId}')
  .onCreate(async (snap, context) => {
    const c = snap.data();
    const coupleId = c.couple_id;
    const senderUid = c.senderId || c.sender_id || c.created_by;
    const toUid = await otherPartnerUid(coupleId, senderUid);
    if (!toUid) return;
    await sendPush({
      toUid,
      title: '💌 Novo Envelope do Amor!',
      body: 'Seu amor guardou um envelope surpresa para você! Abre lá ❤️',
      data: { type: 'capsule', couple_id: String(coupleId) },
    });
  });

// 3. Nova decisão para votar
exports.onMatchCreated = fn.firestore
  .document('matches/{matchId}')
  .onCreate(async (snap, context) => {
    const m = snap.data();
    const coupleId = m.couple_id;
    const toUid = await otherPartnerUid(coupleId, m.criadoPor || m.criado_por);
    if (!toUid) return;
    await sendPush({
      toUid,
      title: '🎲 Nova decisão para votar!',
      body: `Seu amor criou "${m.titulo}". Vota lá para ver se dá Match! 💕`,
      data: { type: 'match', match_id: context.params.matchId, couple_id: String(coupleId) },
    });
  });

// 4. Match concluído (votando -> concluido)
exports.onMatchConcluded = fn.firestore
  .document('matches/{matchId}')
  .onUpdate(async (change, context) => {
    const before = change.before.data();
    const after = change.after.data();
    const wasVoting = before.status === 'votando';
    const isDone = after.status === 'concluido';
    if (!wasVoting || !isDone) return;
    if (!after.resultadoVencedor && !after.resultado_vencedor) return;
    const winner = after.resultadoVencedor || after.resultado_vencedor;
    const coupleId = after.couple_id;
    // Avisa os dois parceiros (o resultado interessa ao casal inteiro).
    const snap = await db.doc(`couples/${coupleId}`).get();
    if (!snap.exists) return;
    const data = snap.data();
    const uids = [data.partner1Id || data.partner1_id, data.partner2Id || data.partner2_id]
      .filter(Boolean);
    for (const uid of uids) {
      await sendPush({
        toUid: uid,
        title: '💕 É UM MATCH!',
        body: `Vocês concordaram em "${winner}" (${after.titulo})! 🥂`,
        data: { type: 'match_concluded', match_id: context.params.matchId, couple_id: String(coupleId) },
      });
    }
  });

// 5. Cuidado com o pet feito pelo parceiro
exports.onPetCared = fn.firestore
  .document('pets/{coupleId}')
  .onUpdate(async (change, context) => {
    const before = change.before.data();
    const after = change.after.data();
    const actionAt = after.last_action_at;
    const beforeAt = before.last_action_at;
    // Só notifica quando há uma ação nova (timestamp mudou).
    if (!actionAt || (beforeAt && actionAt.isEqual(beforeAt))) return;
    const actorUid = after.last_action_by_uid;
    const toUid = await otherPartnerUid(context.params.coupleId, actorUid);
    if (!toUid) return;
    const name = after.last_action_by_name || (await partnerName(actorUid));
    const action = after.last_action_text || 'cuidou do bichinho';
    await sendPush({
      toUid,
      title: `🐾 Novidade com ${after.name || 'o pet'}!`,
      body: `${name} ${action} 💖`,
      data: { type: 'pet', couple_id: String(context.params.coupleId) },
    });
  });
