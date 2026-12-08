#!/usr/bin/env node
/**
 * CASAL L&I — Push Poller (rota de push SEM Cloud Functions e SEM faturamento).
 *
 * Por que existe: o projeto Firebase casal-fe207 está no plano gratuito
 * Spark e a configuração de faturamento falha (erro OR_BACR2_59), então
 * o Cloud Build não pode ser ativado e as Cloud Functions de functions/
 * não podem ser implantadas. Este script faz o mesmo trabalho — enviar
 * push (FCM) ao parceiro quando há novidade — rodando como GitHub Action
 * agendada (a cada 5 minutos, minutos gratuitos de Actions em repo público).
 *
 * Como funciona:
 *  1. Lê a service account do Firebase da variável de ambiente
 *     FIREBASE_SERVICE_ACCOUNT (segredo do GitHub, JSON inteiro).
 *     O segredo NUNCA é impresso em log nem escrito em disco.
 *  2. Troca a service account por um access token OAuth (JWT RS256).
 *  3. Lê o documento push_state/last_seen no Firestore (REST API) com
 *     os últimos eventos já processados. Na primeira execução, só cria
 *     a linha de base (não envia push de eventos antigos).
 *  4. Consulta reminders, capsules e matches ordenados por data
 *     (mais recentes primeiro) e os pets por last_action_at, filtra
 *     só o que é novo desde a última execução e, para cada evento,
 *     descobre o outro parceiro pelo documento couples/{coupleId} e
 *     envia um FCM (HTTP v1) para o fcm_token salvo em users/{uid}.
 *  5. Atualiza push_state/last_seen. Um evento com erro não derruba
 *     a execução: é registrado e a corrida continua.
 *
 * Títulos e textos são os mesmos de functions/index.js.
 *
 * Uso local (teste sem segredo): node .github/scripts/push-poller.mjs
 * sai com mensagem clara de segredo ausente e código 0.
 */

const PROJECT_ID = 'casal-fe207';
const FIRESTORE_BASE = `https://firestore.googleapis.com/v1/projects/${PROJECT_ID}/databases/(default)/documents`;
const FCM_URL = `https://fcm.googleapis.com/v1/projects/${PROJECT_ID}/messages`;
const STATE_DOC = 'push_state/last_seen';
const LIMIT = 50;

// ---------------------------------------------------------------------------
// Utilidades
// ---------------------------------------------------------------------------

function log(...args) {
  console.log(`[push-poller ${new Date().toISOString()}]`, ...args);
}

/** Prefixo do uid só para log (nunca logar uid/token completos). */
function shortId(id) {
  if (!id) return '(vazio)';
  return `${String(id).slice(0, 4)}…`;
}

function b64url(buf) {
  return Buffer.from(buf)
    .toString('base64')
    .replace(/\+/g, '-')
    .replace(/\//g, '_')
    .replace(/=+$/, '');
}

// ---------------------------------------------------------------------------
// Autenticação: service account -> access token OAuth (JWT RS256)
// ---------------------------------------------------------------------------

import { createSign } from 'node:crypto';

async function getAccessToken(serviceAccount) {
  const now = Math.floor(Date.now() / 1000);
  const header = b64url(JSON.stringify({ alg: 'RS256', typ: 'JWT' }));
  const claims = b64url(
    JSON.stringify({
      iss: serviceAccount.client_email,
      scope:
        'https://www.googleapis.com/auth/cloud-platform https://www.googleapis.com/auth/datastore https://www.googleapis.com/auth/firebase.messaging',
      aud: 'https://oauth2.googleapis.com/token',
      exp: now + 3600,
      iat: now,
    }),
  );
  const unsigned = `${header}.${claims}`;
  const signer = createSign('RSA-SHA256');
  signer.update(unsigned);
  signer.end();
  const signature = b64url(signer.sign(serviceAccount.private_key));
  const assertion = `${unsigned}.${signature}`;

  const res = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion,
    }),
  });
  if (!res.ok) {
    throw new Error(`Falha ao trocar JWT por access token (HTTP ${res.status})`);
  }
  const data = await res.json();
  return data.access_token;
}

// ---------------------------------------------------------------------------
// Firestore REST: conversão de valores e chamadas
// ---------------------------------------------------------------------------

/** Converte um valor da API REST do Firestore para JS simples. */
function fromFirestoreValue(v) {
  if (!v || typeof v !== 'object') return null;
  if ('stringValue' in v) return v.stringValue;
  if ('integerValue' in v) return Number(v.integerValue);
  if ('doubleValue' in v) return v.doubleValue;
  if ('booleanValue' in v) return v.booleanValue;
  if ('timestampValue' in v) return v.timestampValue; // RFC 3339
  if ('nullValue' in v) return null;
  if ('mapValue' in v) {
    const out = {};
    for (const [k, val] of Object.entries(v.mapValue.fields || {})) {
      out[k] = fromFirestoreValue(val);
    }
    return out;
  }
  if ('arrayValue' in v) {
    return (v.arrayValue.values || []).map(fromFirestoreValue);
  }
  return null;
}

/** Converte um documento REST ({name, fields}) para objeto JS plano. */
function docToObject(doc) {
  if (!doc || !doc.fields) return {};
  const out = { _id: doc.name ? doc.name.split('/').pop() : undefined };
  for (const [k, v] of Object.entries(doc.fields)) {
    out[k] = fromFirestoreValue(v);
  }
  return out;
}

function toFirestoreValue(v) {
  if (v === null || v === undefined) return { nullValue: null };
  if (typeof v === 'string') return { stringValue: v };
  if (typeof v === 'boolean') return { booleanValue: v };
  if (typeof v === 'number') {
    return Number.isInteger(v) ? { integerValue: String(v) } : { doubleValue: v };
  }
  if (v instanceof Date) return { timestampValue: v.toISOString() };
  if (Array.isArray(v)) {
    return { arrayValue: { values: v.map(toFirestoreValue) } };
  }
  if (typeof v === 'object') {
    const fields = {};
    for (const [k, val] of Object.entries(v)) fields[k] = toFirestoreValue(val);
    return { mapValue: { fields } };
  }
  return { stringValue: String(v) };
}

function toFirestoreFields(obj) {
  const fields = {};
  for (const [k, v] of Object.entries(obj)) fields[k] = toFirestoreValue(v);
  return fields;
}

class Firestore {
  constructor(accessToken) {
    this.token = accessToken;
  }

  async request(path, { method = 'GET', body } = {}) {
    const res = await fetch(`${FIRESTORE_BASE}${path}`, {
      method,
      headers: {
        Authorization: `Bearer ${this.token}`,
        'Content-Type': 'application/json',
      },
      body: body ? JSON.stringify(body) : undefined,
    });
    if (res.status === 404) return null;
    if (!res.ok) {
      const text = await res.text().catch(() => '');
      throw new Error(`Firestore ${method} ${path} falhou (HTTP ${res.status}): ${text.slice(0, 200)}`);
    }
    return res.json();
  }

  async getDoc(path) {
    const doc = await this.request(`/${path}`);
    return doc ? docToObject(doc) : null;
  }

  /** Lista os documentos mais recentes de uma coleção, ordenados por um campo de data. */
  async listRecent(collectionId, timestampField) {
    const res = await this.request(':runQuery', {
      method: 'POST',
      body: {
        structuredQuery: {
          from: [{ collectionId }],
          orderBy: [{ field: { fieldPath: timestampField }, direction: 'DESCENDING' }],
          limit: LIMIT,
        },
      },
    });
    const docs = [];
    for (const row of res || []) {
      if (row.document) docs.push(docToObject(row.document));
    }
    return docs;
  }

  /** Escreve (merge) campos no documento indicado. */
  async patchDoc(path, fieldsObj) {
    const fields = toFirestoreFields(fieldsObj);
    const masks = Object.keys(fields)
      .map((k) => `updateMask.fieldPaths=${encodeURIComponent(k)}`)
      .join('&');
    await this.request(`/${path}?${masks}`, {
      method: 'PATCH',
      body: { fields },
    });
  }
}

// ---------------------------------------------------------------------------
// FCM HTTP v1
// ---------------------------------------------------------------------------

async function sendFcm(accessToken, token, title, body, data) {
  const res = await fetch(FCM_URL, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${accessToken}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      message: {
        token,
        notification: { title, body },
        data: Object.fromEntries(
          Object.entries(data || {}).map(([k, v]) => [k, String(v)]),
        ),
        android: { priority: 'HIGH' },
      },
    }),
  });
  const payload = await res.json().catch(() => ({}));
  if (!res.ok) {
    const code = payload?.error?.details?.[0]?.reason || payload?.error?.status || '';
    const err = new Error(`FCM HTTP ${res.status}: ${payload?.error?.message || 'erro desconhecido'}`);
    err.unregistered = code === 'UNREGISTERED' || res.status === 404;
    throw err;
  }
  return payload;
}

// ---------------------------------------------------------------------------
// Regras de negócio (mesmas de functions/index.js)
// ---------------------------------------------------------------------------

function pick(obj, ...keys) {
  for (const k of keys) {
    const v = obj?.[k];
    if (v !== undefined && v !== null && v !== '') return v;
  }
  return undefined;
}

async function otherPartnerUid(fs, coupleId, actorUid) {
  if (!coupleId) return null;
  const couple = await fs.getDoc(`couples/${coupleId}`);
  if (!couple) return null;
  const p1 = pick(couple, 'partner1Id', 'partner_1_id', 'partner1_id');
  const p2 = pick(couple, 'partner2Id', 'partner_2_id', 'partner2_id');
  if (p1 && p1 !== actorUid) return p1;
  if (p2 && p2 !== actorUid) return p2;
  return null;
}

async function userName(fs, uid) {
  if (!uid) return 'Seu amor';
  const user = await fs.getDoc(`users/${uid}`);
  const nome = user?.nome;
  return nome && String(nome).trim() ? String(nome).trim() : 'Seu amor';
}

async function fcmTokenOf(fs, uid) {
  if (!uid) return null;
  const user = await fs.getDoc(`users/${uid}`);
  const token = user?.fcm_token;
  return token && String(token).trim() ? String(token).trim() : null;
}

async function clearFcmToken(fs, uid) {
  try {
    await fs.patchDoc(`users/${uid}`, { fcm_token: null });
    log(`Token inválido removido para ${shortId(uid)}.`);
  } catch (e) {
    log(`Não consegui limpar o token de ${shortId(uid)}: ${e.message}`);
  }
}

/** Envia o push; ignora silenciosamente quando não há token. */
async function pushToPartner(ctx, { toUid, title, body, data }) {
  const { fs, accessToken } = ctx;
  if (!toUid) return 'sem-parceiro';
  const token = await fcmTokenOf(fs, toUid);
  if (!token) {
    log(`Sem fcm_token para ${shortId(toUid)}; push ignorado.`);
    return 'sem-token';
  }
  try {
    await sendFcm(accessToken, token, title, body, data);
    log(`Push enviado para ${shortId(toUid)}: ${title}`);
    return 'enviado';
  } catch (err) {
    if (err.unregistered) {
      await clearFcmToken(fs, toUid);
      return 'token-invalido';
    }
    log(`Erro ao enviar push para ${shortId(toUid)}: ${err.message}`);
    return 'erro';
  }
}

// ---------------------------------------------------------------------------
// Execução principal
// ---------------------------------------------------------------------------

async function main() {
  const rawSecret = process.env.FIREBASE_SERVICE_ACCOUNT;
  if (!rawSecret || !rawSecret.trim()) {
    log(
      'Segredo FIREBASE_SERVICE_ACCOUNT não configurado. ' +
        'Crie o segredo no GitHub (Settings → Secrets and variables → Actions) ' +
        'com a chave JSON da service account do Firebase (veja README.md) e rode novamente.',
    );
    return 0;
  }

  let serviceAccount;
  try {
    serviceAccount = JSON.parse(rawSecret);
  } catch {
    log('FIREBASE_SERVICE_ACCOUNT não é um JSON válido. Verifique o segredo no GitHub.');
    return 1;
  }
  if (!serviceAccount.client_email || !serviceAccount.private_key) {
    log('FIREBASE_SERVICE_ACCOUNT incompleto (faltam client_email/private_key).');
    return 1;
  }

  const accessToken = await getAccessToken(serviceAccount);
  const fs = new Firestore(accessToken);
  const ctx = { fs, accessToken };
  const now = new Date();
  const counts = { enviado: 0, ignorado: 0, erro: 0 };

  // Estado anterior (linha de base). Primeira execução: só cria a base.
  let state = await fs.getDoc(STATE_DOC);
  const firstRun = !state;
  if (firstRun) {
    log('Primeira execução: criando linha de base, nenhum push será enviado agora.');
    state = {};
  }
  const seen = {
    reminders: state.reminders_seen || null,
    capsules: state.capsules_seen || null,
    matches: state.matches_seen || null,
    matchStatus: state.match_status || {},
    petLastAction: state.pet_last_action || {},
  };
  const next = {
    reminders_seen: seen.reminders,
    capsules_seen: seen.capsules,
    matches_seen: seen.matches,
    match_status: { ...seen.matchStatus },
    pet_last_action: { ...seen.petLastAction },
  };
  const ts = (v) => (v ? new Date(v).getTime() : 0);

  // 1. Lembrei de Você (reminders/created_at)
  try {
    const items = await fs.listRecent('reminders', 'created_at');
    for (const r of items) {
      if (r.created_at && ts(r.created_at) > ts(seen.reminders)) {
        next.reminders_seen = r.created_at;
      }
    }
    // Envia do mais antigo para o mais novo (ordem da conversa).
    for (const r of [...items].reverse()) {
      if (!r.created_at || ts(r.created_at) <= ts(seen.reminders)) continue;
      if (firstRun) continue;
      const senderUid = pick(r, 'sender_id', 'senderId');
      const toUid = await otherPartnerUid(fs, r.couple_id, senderUid);
      const name = r.sender_name || (await userName(fs, senderUid));
      const result = await pushToPartner(ctx, {
        toUid,
        title: `${r.emoji || '💕'} ${name} lembrou de você!`,
        body: r.message ? String(r.message) : 'Passou por você no pensamento agora há pouco 💕',
        data: { type: 'reminder', couple_id: String(r.couple_id || '') },
      });
      counts[result === 'enviado' ? 'enviado' : result === 'erro' ? 'erro' : 'ignorado']++;
    }
  } catch (e) {
    log(`Falha ao processar reminders (seguindo para os próximos): ${e.message}`);
    counts.erro++;
  }

  // 2. Cápsulas do tempo (capsules/timestamp_criacao)
  try {
    const items = await fs.listRecent('capsules', 'timestamp_criacao');
    for (const c of items) {
      if (c.timestamp_criacao && ts(c.timestamp_criacao) > ts(seen.capsules)) {
        next.capsules_seen = c.timestamp_criacao;
      }
    }
    for (const c of [...items].reverse()) {
      if (!c.timestamp_criacao || ts(c.timestamp_criacao) <= ts(seen.capsules)) continue;
      if (firstRun) continue;
      const senderUid = pick(c, 'id_remetente', 'sender_id', 'senderId', 'created_by');
      const toUid = await otherPartnerUid(fs, c.couple_id, senderUid);
      const result = await pushToPartner(ctx, {
        toUid,
        title: '💌 Novo Envelope do Amor!',
        body: 'Seu amor guardou um envelope surpresa para você! Abre lá ❤️',
        data: { type: 'capsule', couple_id: String(c.couple_id || '') },
      });
      counts[result === 'enviado' ? 'enviado' : result === 'erro' ? 'erro' : 'ignorado']++;
    }
  } catch (e) {
    log(`Falha ao processar capsules (seguindo para os próximos): ${e.message}`);
    counts.erro++;
  }

  // 3 e 4. Matches: criação + conclusão (votando -> concluido)
  try {
    const items = await fs.listRecent('matches', 'timestamp_criacao');
    for (const m of items) {
      if (m.timestamp_criacao && ts(m.timestamp_criacao) > ts(seen.matches)) {
        next.matches_seen = m.timestamp_criacao;
      }
      // Guarda o status conhecido de cada match para detectar a conclusão.
      if (m._id && m.status) next.match_status[m._id] = m.status;
    }
    for (const m of [...items].reverse()) {
      if (firstRun) continue;
      const prevStatus = seen.matchStatus[m._id];
      const isNew = m.timestamp_criacao && ts(m.timestamp_criacao) > ts(seen.matches);
      const winner = pick(m, 'resultado_vencedor', 'resultadoVencedor');
      const justConcluded =
        prevStatus === 'votando' && m.status === 'concluido' && winner;

      if (justConcluded) {
        // Avisa os dois parceiros.
        const couple = await fs.getDoc(`couples/${m.couple_id}`);
        const uids = [
          pick(couple, 'partner1Id', 'partner_1_id', 'partner1_id'),
          pick(couple, 'partner2Id', 'partner_2_id', 'partner2_id'),
        ].filter(Boolean);
        for (const uid of uids) {
          const result = await pushToPartner(ctx, {
            toUid: uid,
            title: '💕 É UM MATCH!',
            body: `Vocês concordaram em "${winner}" (${m.titulo})! 🥂`,
            data: { type: 'match_concluded', match_id: String(m._id), couple_id: String(m.couple_id || '') },
          });
          counts[result === 'enviado' ? 'enviado' : result === 'erro' ? 'erro' : 'ignorado']++;
        }
      } else if (isNew) {
        const toUid = await otherPartnerUid(fs, m.couple_id, pick(m, 'criado_por', 'criadoPor'));
        const result = await pushToPartner(ctx, {
          toUid,
          title: '🎲 Nova decisão para votar!',
          body: `Seu amor criou "${m.titulo}". Vota lá para ver se dá Match! 💕`,
          data: { type: 'match', match_id: String(m._id), couple_id: String(m.couple_id || '') },
        });
        counts[result === 'enviado' ? 'enviado' : result === 'erro' ? 'erro' : 'ignorado']++;
      }
    }
  } catch (e) {
    log(`Falha ao processar matches (seguindo para os próximos): ${e.message}`);
    counts.erro++;
  }

  // 5. Cuidado com o pet (pets/{coupleId} com last_action_at novo)
  try {
    const pets = await fs.listRecent('pets', 'last_action_at');
    for (const pet of pets) {
      const coupleId = pet._id;
      const actionAt = pet.last_action_at;
      if (!coupleId || !actionAt) continue;
      if (ts(actionAt) > ts(seen.petLastAction[coupleId])) {
        next.pet_last_action[coupleId] = actionAt;
      }
      if (firstRun) continue;
      if (ts(actionAt) <= ts(seen.petLastAction[coupleId])) continue;
      const actorUid = pick(pet, 'last_action_by_uid', 'lastActionByUid');
      const toUid = await otherPartnerUid(fs, coupleId, actorUid);
      const name = pet.last_action_by_name || (await userName(fs, actorUid));
      const action = pet.last_action_text || 'cuidou do bichinho';
      const result = await pushToPartner(ctx, {
        toUid,
        title: `🐾 Novidade com ${pet.name || 'o pet'}!`,
        body: `${name} ${action} 💖`,
        data: { type: 'pet', couple_id: String(coupleId) },
      });
      counts[result === 'enviado' ? 'enviado' : result === 'erro' ? 'erro' : 'ignorado']++;
    }
  } catch (e) {
    log(`Falha ao processar pets (seguindo para os próximos): ${e.message}`);
    counts.erro++;
  }

  // Salva o novo estado (a linha de base, mesmo na primeira execução).
  next.updated_at = now.toISOString();
  try {
    await fs.patchDoc(STATE_DOC, next);
  } catch (e) {
    log(`Não consegui salvar o estado em ${STATE_DOC}: ${e.message}`);
    return 1;
  }

  log(
    `Fim: ${counts.enviado} push(es) enviado(s), ${counts.ignorado} ignorado(s), ${counts.erro} erro(s).`,
  );
  return 0;
}

process.exitCode = await main().catch((e) => {
  log(`Erro fatal: ${e.message}`);
  return 1;
});
