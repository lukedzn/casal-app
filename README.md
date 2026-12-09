# Nós Dois (casal_app) ❤️ - Aplicativo Privado do Casal

Um espaço íntimo e seguro para o casal com **Cápsula do Tempo (Envelopes Secretos)** e **Match de Decisões (Decisor de encontros/comidas sem brigas)**.

---

## ✨ Novidades e Melhorias desta Versão

1. **🔑 Sistema de Código de Casal (Pairing Code):**
   - Elimina o risco de perda de conta! Um dos parceiros cria o casal (gerando um código único de 6 letras, ex: `AMOR77`), e o outro digita o código no seu próprio aparelho para se conectar.
   - Mesmo que alguém reinstale o app ou troque de celular, basta reconectar com o código do casal para ter acesso às mensagens e decisões!
2. **❤️ Contador de Amor:**
   - Exibe no topo da tela inicial o tempo de relacionamento (ex: *"Juntos há 420 dias ❤️"*).
3. **🎨 Visual Romântico e Polido:**
   - Paleta de cores com tons de rosa acetinado e carmim elegante, cards suaves com cantos arredondados, fontes com melhor legibilidade e feedback visual aprimorado.
4. **🔥 Conexão com Firebase Configurada:**
   - Criado o arquivo `lib/firebase_options.dart` a partir do `google-services.json` oficial (`casal-fe207`).
   - Workflow do GitHub Actions otimizado para gerar o APK sem erros.

## ✨ v2.2 — o que mudou

1. **🤖 Pet IA — Conversar com o Pet:** na tela do Tamagotchi há um botão
   **"Conversar com o Pet 🤖"** que abre um chat com o Mochi. O cérebro é
   por regras e roda **100% offline** (sem API externa nem chave): ele lê o
   humor e os status do pet, responde em pt-BR e sugere cuidados de verdade
   — fome, brincar, banho, dormir, ideias de encontro, piadas e conselhos
   de casal. Conversar dá +5 XP / +2 moedinhas (máx. 1x por minuto).
   O histórico fica em `pets/{coupleId}/ai_messages` e é compartilhado
   pelo casal. **Limite honesto:** não é um LLM — ele não entende frases
   fora das intenções programadas nem lembra de conversas antigas além do
   histórico salvo.
2. **🔔 Notificações corrigidas e com push de verdade:**
   - O lembrete diário das 20h e os agendamentos agora usam o **fuso
     horário local do aparelho** (antes eram convertidos para UTC e o
     lembrete diário com repetição podia tocar no horário errado).
   - Novo aviso local em **1h quando o pet precisa de cuidado**
     (fome/higiene/energia baixas), cancelado sozinho quando os status
     se recuperam.
   - Novas **Cloud Functions** em `functions/` (não implantadas ainda —
     veja `functions/README.md`): enviam push (FCM) para o parceiro
     mesmo com o app fechado, quando há novo "Lembrei de Você",
     envelope, decisão para votar, Match concluído ou cuidado com o pet.
3. **📦 APK otimizado por ABI:** o build agora gera um APK por arquitetura
   (`--split-per-abi`, bem menor que o APK "gordo" único), com ofuscação
   (`--obfuscate`), remoção de ícones sem uso (`--tree-shake-icons`) e
   `minifyEnabled` + `shrinkResources` no release. O artefato da Action
   agora se chama **`CASAL_L_I-apks-v2.2`** e contém
   `app-arm64-v8a-release.apk` (a maioria dos celulares atuais),
   `app-armeabi-v7a-release.apk` e `app-x86_64-release.apk` — instale o
   da arquitetura do seu aparelho (na dúvida, o `arm64-v8a`).
4. **🔔 Notificação de atualização do app:** ao abrir, o app compara a
   versão instalada com a linha `version:` do `pubspec.yaml` da branch
   `main` no GitHub (no máximo 1x por dia, silencioso se estiver
   offline). Se houver versão nova, mostra uma notificação local
   ("Nova versão do CASAL L&I disponível 💕") e um aviso dentro do app
   com o botão **"Atualizar agora"**, que abre a página de Actions para
   baixar o APK novo. Também há um botão **"Verificar atualização"** na
   tela de notificações, com a versão instalada exibida. **Como publicar
   uma versão nova:** suba o `pubspec.yaml` com a versão maior para a
   `main` → rode a Action **Build APK** → o usuário recebe o aviso e
   instala o APK novo por cima do antigo (mesma chave de assinatura, os
   dados do casal são mantidos).
5. **🐼 Pandinha bolinha (estilo Pou / Mochi Kawaii):** a espécie pandinha
   é só uma bolota redondinha e fofa — corpo e cabeça fundidos numa só
   esfera branca macia, sem patinhas: orelhas pretas redondas, manchas
   pretas grandes ao redor dos olhos, olhinhos escuros brilhantes com
   micro-movimento, sobrancelhas sutis que reagem, bochechas rosadas que
   crescem quando ela está feliz e squash-and-stretch de massinha na
   respiração e no toque. Animações do rostinho: **comendo** (morango
   igual ao vídeo de referência), **banho** (chuveirinho com espuma e
   bolhas), **carinho**, **dormindo**, **apaixonado** (olhinhos de coração
   quando o parceiro cuida dela), **animado** (pulinhos de alegria ao
   subir de nível ou jogar), **sonolento** (piscadas lentas) e **faminto**
   (olhinhos pidões + barriguinha roncando). As expressões entram e saem
   aos poucos, sem cortes bruscos. Para usar: aba **Nome & Espécie**
   do pet → "Trocar bichinho" → **Pandinha** → "Salvar Nome e Espécie".
   As outras espécies não mudaram.

---

## 🚀 Como Gerar o APK pelo GitHub Actions (Sem precisar instalar Flutter no PC)

1. Crie um repositório no seu GitHub (ex.: `casal_app`).
2. Suba todos os arquivos desta pasta para lá:
   ```powershell
   git init
   git add .
   git commit -m "feat: app de casal com codigo de pareamento e visual romantico"
   git branch -M main
   git remote add origin https://github.com/SEU-USUARIO/casal_app.git
   git push -u origin main
   ```
3. No GitHub, vá na aba **Actions > Build APK > Run workflow**.
4. Em alguns minutos, o GitHub vai compilar e disponibilizar o artefato
   `CASAL_L_I-apks-v2.2` (contendo os APKs por ABI, ex.:
   `app-arm64-v8a-release.apk`) para você baixar na seção **Artifacts**!
5. Transfira o APK para o seu celular e o do seu parceiro/parceira e instale.

---

## 📲 Como Usar no Dia a Dia

1. **Parceiro A:** Abre o app, digita seu nome, seleciona "Criar Novo Casal" e opcionalmente informa a data do início da relação. O app vai exibir o **Código de 6 letras** (ex: `AMOR77`).
2. **Parceiro B:** Abre o app no celular dele, digita seu nome, escolhe "Já Tenho o Código", digita `AMOR77` e toca em "Entrar e Conectar".
3. **Pronto!** Vocês estarão conectados em uma sala privada para sempre.
