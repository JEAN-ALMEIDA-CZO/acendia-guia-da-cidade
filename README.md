# Guia da cidade · Acendia

App do consumidor final para ver as lojas da cidade que usam a Acendia: vitrine, ofertas, horário, mapa e o caminho até a porta.
Um código só (Flutter) para **Android**, **iPhone** e **Mac**. Não tem compra dentro do app: a compra é feita com a loja.
A conta Acendia é opcional: com ela, as favoritas vão para qualquer aparelho e os avisos das lojas chegam no app.

O visual segue a Central do cliente da Acendia: cenas animadas (o balcão das telas de entrar e as aberturas da Central),
menu próprio (barra no celular, trilho no tablet e no Mac) e, no Início, a rua da cidade com a fachada de cada loja na cor dela e o céu da hora.

## O que tem

- **Início:** cidade escolhida, busca, ramos com loja, "Reserve e busque hoje", ofertas valendo e as lojas.
- **Ofertas:** produtos com preço baixado, cupons (copiar o código), frete grátis e fidelidade, com abas e ordem.
- **Mapa:** lojas com endereço, alfinete na cor da loja e "onde estou".
- **Favoritas:** guardadas no aparelho e, com a conta, também na conta; abrem sem internet.
- **Conta:** entrar, criar conta com código no e-mail, esqueci a senha, avisos das lojas, editar dados, sair, sair de todos os aparelhos e excluir a conta.
- **Loja:** fotos, situação agora, Ir para a loja, WhatsApp, Como chegar, ofertas, vitrine, horário, endereço, selos e avaliações.
- **Sem internet:** toda tela mostra a última versão salva e avisa.
- Tablet e Mac: menu ao lado e grades com mais colunas.

## De onde vêm os dados

API do guia, no AcendiaShop: `central/guia-api.php` (documentada em `docs/API.md`, seção "API do Guia da cidade"). A leitura é pública;
a conta usa `?a=conta` com um token do app (o servidor guarda só o hash dele).
O mapa usa as imagens do OpenStreetMap pelo servidor da Acendia (`/tiles`). Endereços em `lib/api.dart`.

## Código

```
lib/main.dart          abas, trilho no tablet/Mac, aviso de versão nova
lib/api.dart           API com cache no aparelho
lib/account.dart       conta Acendia (token no aparelho, favoritas na conta, avisos)
lib/state.dart         cidade, favoritas, buscas recentes, localização
lib/art/               cenas animadas (scene.dart + cenas.g.dart), ícones de traço do site, a rua (street.dart)
lib/theme.dart         cores e letras da Acendia (Fraunces e Familjen Grotesk, dentro do app)
lib/screens/           telas
lib/widgets/           cartões de loja, oferta e produto; peças comuns
design/icones/         ícones e abertura (gerar.py refaz todos os tamanhos)
design/cenas/          desenhos vindos do site: exportar.php (do AcendiaShop) e gerar.py (escreve lib/art/*.g.dart)
loja/                  textos das lojas, novidades e opções de envio da Apple
.github/workflows/     ci.yml (confere e compila) e publicar.yml (envia às lojas)
```

## Rodar

```
flutter pub get
flutter run                 # celular ou emulador ligado
flutter run -d macos        # no Mac
flutter test
```

Flutter 3.50 (o Material agora vem do pacote `material_ui`).

## Publicar

Veja [PUBLICAR.md](PUBLICAR.md).
