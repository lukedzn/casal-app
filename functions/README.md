# CASAL L&I — Cloud Functions (push de verdade)

> 🔔 **Rota ativa de push hoje: o Push Poller** (`.github/workflows/push-poller.yml`
> + `.github/scripts/push-poller.mjs`). Ele faz exatamente o mesmo trabalho
> destas funções — enviar push ao parceiro com o app fechado — rodando como
> GitHub Action a cada 5 minutos, **sem precisar de Cloud Functions nem de
> faturamento do Google Cloud**. Para ativar, basta criar o segredo
> `FIREBASE_SERVICE_ACCOUNT` no GitHub (passo a passo no README principal,
> seção v2.2). As funções abaixo ficam como **alternativa** para quando o
> faturamento do projeto for desbloqueado (hoje a criação da conta de
> faturamento falha com o erro `OR_BACR2_59` e o Cloud Build não pode ser
> ativado, então o deploy delas não é possível).
>
> Diferença prática: com o poller o push chega em até ~5 minutos (não é
> instantâneo como a função), e os dois parceiros precisam ter aberto o
> app v2.2 ao menos uma vez para o token FCM estar salvo.

Hoje as notificações do app são **locais**: os watchers do Firestore rodam
no próprio celular e só avisam enquanto o app está vivo. Estas funções
rodam no servidor do Firebase e enviam **push (FCM)** para o parceiro
mesmo com o app fechado.

> ⚠️ **Nenhum deploy foi feito** — não há credenciais do Firebase nesta
> máquina. Siga os passos abaixo no seu computador (ou no GitHub).

## O que elas fazem

| Gatilho no Firestore | Push enviado ao parceiro |
| --- | --- |
| Novo `reminders/{id}` | "💕 {nome} lembrou de você!" |
| Nova `capsules/{id}` | "💌 Novo Envelope do Amor!" |
| Novo `matches/{id}` | "🎲 Nova decisão para votar!" |
| `matches/{id}` votando → concluído | "💕 É UM MATCH!" (para os dois) |
| `pets/{coupleId}` com nova ação de cuidado | "🐾 Novidade com {pet}!" |

O token FCM já é salvo pelo app em `users/{uid}.fcm_token`
(`NotificationService.init` → `FirestoreService.updateFcmToken`).
Tokens inválidos são limpos automaticamente.

## Deploy (uma vez só) — alternativa, só quando o faturamento for desbloqueado

> ⚠️ **Hoje este deploy não funciona:** a criação da conta de faturamento
> do projeto falha com o erro `OR_BACR2_59` e, sem faturamento, o Cloud
> Build não pode ser ativado. Use o **Push Poller** (rota ativa, sem
> faturamento — veja o README principal). O deploy abaixo só vale para
> quando o faturamento for desbloqueado.

Pré-requisitos: Node 20+ e uma conta Google com acesso ao projeto
Firebase do app (o mesmo do `google-services.json`).

```bash
# 1. Instalar o Firebase CLI (uma vez)
npm install -g firebase-tools

# 2. Entrar com a conta do projeto
firebase login

# 3. Na raiz do repositório, entrar na pasta das funções e instalar as deps
cd functions
npm install

# 4. Fazer o deploy (a região é southamerica-east1, América do Sul)
firebase deploy --only functions
```

## Conferir se está funcionando

1. No [console do Firebase](https://console.firebase.google.com) →
   **Build → Functions**: as 5 funções devem aparecer como ativas.
2. Peça para o parceiro criar um "Lembrei de Você" **com o app fechado**:
   o push deve chegar em segundos.
3. Logs: `firebase functions:log` (ou na aba Functions do console).

## Custos

As funções aqui são de **1ª geração** (firebase-functions v4), que
funcionam no plano Spark (gratuito) — mas o deploy delas exige o Cloud
Build ativado, o que por sua vez exige faturamento vinculado ao projeto.
Enquanto o faturamento estiver bloqueado (erro `OR_BACR2_59`), use o
**Push Poller**, que não tem custo (minutos gratuitos do GitHub Actions
em repositório público) e não precisa de faturamento.

## Não precisa mudar nada no app

O app já salva o `fcm_token` e já mostra push recebido via
`FirebaseMessaging.onMessage`. Depois do deploy, os pushes passam a
chegar também com o app fechado — sem atualizar o APK.
