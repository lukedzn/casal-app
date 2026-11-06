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
4. Em alguns minutos, o GitHub vai compilar e disponibilizar o arquivo `casal-apk` (contendo o `app-release.apk`) para você baixar na seção **Artifacts**!
5. Transfira o APK para o seu celular e o do seu parceiro/parceira e instale.

---

## 📲 Como Usar no Dia a Dia

1. **Parceiro A:** Abre o app, digita seu nome, seleciona "Criar Novo Casal" e opcionalmente informa a data do início da relação. O app vai exibir o **Código de 6 letras** (ex: `AMOR77`).
2. **Parceiro B:** Abre o app no celular dele, digita seu nome, escolhe "Já Tenho o Código", digita `AMOR77` e toca em "Entrar e Conectar".
3. **Pronto!** Vocês estarão conectados em uma sala privada para sempre.
