# Como publicar o Guia da cidade nas lojas

O código já está pronto para as três lojas. O que falta é da conta de quem publica: as contas de desenvolvedor, a chave de assinatura
e os segredos no GitHub. Isso só se faz uma vez. Depois, cada versão nova é uma etiqueta no GitHub.

Identificação do app nas lojas: **br.com.acendia.guia** (Android, iPhone e Mac). Não mude depois da primeira publicação.

## 1. Contas (uma vez)

| Loja | Onde | Custo (conferir na inscrição) | Observação |
|---|---|---|---|
| Google Play | https://play.google.com/console/signup | US$ 25, uma vez | Conta de **organização** (Acendia, com CNPJ e número D-U-N-S) evita a regra das contas pessoais novas: 12 testadores por 14 dias antes de publicar. |
| Apple (iPhone e Mac) | https://developer.apple.com/programs/enroll/ | US$ 99 por ano | Uma conta só serve para o iPhone e o Mac. Como organização, a Apple também pede o D-U-N-S (gratuito, pedido pela própria Apple). |

O D-U-N-S da empresa sai de graça em https://developer.apple.com/enroll/duns-lookup/ e leva alguns dias.

## 2. Android: chave de assinatura (uma vez)

No computador com Java instalado:

```
keytool -genkey -v -keystore acendia-guia.jks -keyalg RSA -keysize 2048 -validity 10000 -alias guia
```

Guarde o arquivo `acendia-guia.jks` e as senhas num lugar seguro (sem eles não dá para atualizar o app). Não coloque no git.

No GitHub, em **Settings › Secrets and variables › Actions › New repository secret**, crie:

| Segredo | Valor |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | o arquivo .jks em base64 (`base64 -w0 acendia-guia.jks` no Linux, `base64 -i acendia-guia.jks` no Mac, `certutil -encode` no Windows, sem as linhas BEGIN/END) |
| `ANDROID_KEYSTORE_PASSWORD` | senha do arquivo |
| `ANDROID_KEY_ALIAS` | `guia` |
| `ANDROID_KEY_PASSWORD` | senha da chave |

No Play Console: **Criar app** › nome "Guia da cidade · Acendia", português (Brasil), app gratuito. Ative a **Assinatura de apps do Google Play** (o Google guarda a chave final; a sua vira a chave de envio).

Envio automático (opcional): crie uma conta de serviço no Google Cloud com acesso ao Play Console (Configurações › Acesso à API) e salve o JSON dela no segredo `PLAY_SERVICE_ACCOUNT_JSON`. Sem ele, o arquivo `.aab` fica em "Artifacts" da execução para você subir à mão no Play Console. A **primeira** versão sempre sobe à mão.

## 3. Apple: iPhone e Mac (uma vez)

1. Em https://developer.apple.com/account › Identificadores, crie o App ID **br.com.acendia.guia** (o mesmo para iPhone e Mac, com "Mac Catalyst" desligado).
2. Em https://appstoreconnect.apple.com › Apps › **+**, crie o app com plataformas **iOS** e **macOS**, nome "Guia da cidade · Acendia", idioma português (Brasil), o mesmo identificador.
3. Em App Store Connect › Usuários e acesso › Integrações › **Chaves da API da App Store Connect**, gere uma chave com papel **App Manager**. Baixe o arquivo `.p8` (só baixa uma vez).
4. No GitHub, crie os segredos:

| Segredo | Valor |
|---|---|
| `APPLE_TEAM_ID` | o Team ID (10 letras e números) que aparece em developer.apple.com › Membership |
| `APPSTORE_API_KEY_ID` | o ID da chave |
| `APPSTORE_API_ISSUER_ID` | o Issuer ID da página das chaves |
| `APPSTORE_API_KEY_P8` | o conteúdo inteiro do arquivo `.p8`, com as linhas BEGIN e END |

Com isso, a compilação do GitHub cria os certificados e perfis sozinha e envia o app para o App Store Connect (aparece no TestFlight).

Depois que o app for criado no App Store Connect, copie o número dele (Apple ID, só números, em Informações do app) e crie no GitHub
a **variável** (aba Variables, não Secrets) `APPSTORE_ID` com esse número. Assim o aviso "Tem uma versão nova" abre a App Store direto.

## 4. Publicar uma versão

1. Em `pubspec.yaml`, suba a versão (ex.: `version: 1.0.1+1`; o número depois do `+` a compilação calcula sozinha).
2. Escreva as novidades em `loja/novidades/whatsnew-pt-BR` (até 500 caracteres).
3. Faça o commit e crie a etiqueta igual à versão: `git tag v1.0.1 && git push origin v1.0.1`.
4. Acompanhe em **Actions › Publicar nas lojas**. Dá para rodar só uma loja em "Run workflow".
5. Google Play: a versão entra no **teste interno** como rascunho. No Play Console, revise e promova para **Produção**.
6. App Store: em App Store Connect, escolha a compilação nova no iPhone e no Mac, preencha o que pedir e toque em **Enviar para revisão**.

## 5. Primeira vez em cada loja: o que preencher

Os textos, a categoria, as respostas de privacidade e a nota para o revisor estão em `loja/textos-das-lojas.md`.
Faltam as capturas de tela, tiradas do app aberto (Itapema é a cidade com loja de verdade), e uma **conta de teste para a revisão**:
crie no guia (acendia.com.br/central/cliente?a=criar) uma conta só para isso e escreva o e-mail e a senha nos campos de acesso de demonstração
do App Store Connect e do Play Console (App content › Acesso ao app). O link para excluir a conta, pedido pelo Google Play, também está lá.

## 6. Forçar atualização

Se uma mudança no site exigir o app novo, o ajuste `guide_app_min` da plataforma (tabela de ajustes da Central) recebe a versão mínima,
por exemplo `1.1.0`. Quem estiver numa versão menor vê a faixa "Tem uma versão nova do app".

## Testar sem publicar

- Toda vez que o código vai ao GitHub, a execução **Conferir e compilar** gera um APK de teste do Android e um app de teste do Mac
  (em "Artifacts"). O APK instala em qualquer Android (permitir "fontes desconhecidas"). O app do Mac de teste não é assinado:
  abra com o botão direito › Abrir.
- iPhone de teste só pelo TestFlight, depois dos passos da Apple acima.
- Contra o XAMPP: `flutter run --dart-define=GUIA_API=http://SEU-IP/feliz-cristais/central/guia-api`.
