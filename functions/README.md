# CASAL L&I — Cloud Functions (push de verdade)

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

## Deploy (uma vez só)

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

No plano Spark (gratuito) as Cloud Functions 2ª geração têm cota
mensal gratuita generosa; um casal usando o app fica bem abaixo dela.
Se o uso crescer, o console mostra o consumo em **Build → Functions**.

## Não precisa mudar nada no app

O app já salva o `fcm_token` e já mostra push recebido via
`FirebaseMessaging.onMessage`. Depois do deploy, os pushes passam a
chegar também com o app fechado — sem atualizar o APK.
