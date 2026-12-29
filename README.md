# Guia da cidade · Acendia

App do consumidor final para ver as lojas da cidade que usam a Acendia: vitrine, ofertas, horário, mapa e o caminho até a porta.
Um código só (Flutter) para **Android**, **iPhone** e **Mac**. Não tem login nem compra dentro do app: a compra é feita com a loja.

## O que tem

- **Início:** cidade escolhida, busca, ramos com loja, "Reserve e busque hoje", ofertas valendo e as lojas.
- **Ofertas:** produtos com preço baixado, cupons (copiar o código), frete grátis e fidelidade, com abas e ordem.
- **Mapa:** lojas com endereço, alfinete na cor da loja e "onde estou".
- **Favoritas:** guardadas no aparelho; abrem sem internet.
- **Loja:** fotos, situação agora, Ir para a loja, WhatsApp, Como chegar, ofertas, vitrine, horário, endereço, selos e avaliações.
- **Sem internet:** toda tela mostra a última versão salva e avisa.
- Tablet e Mac: menu ao lado e grades com mais colunas.

## De onde vêm os dados

API pública e só de leitura do guia, no AcendiaShop: `central/guia-api.php` (documentada em `docs/API.md`, seção "API do Guia da cidade").
O mapa usa as imagens do OpenStreetMap pelo servidor da Acendia (`/tiles`). Endereços em `lib/api.dart`.

## Código

```
lib/main.dart          abas, trilho no tablet/Mac, aviso de versão nova
lib/api.dart           API com cache no aparelho
lib/state.dart         cidade, favoritas, buscas recentes, localização
lib/theme.dart         cores e letras da Acendia (Fraunces e Familjen Grotesk, dentro do app)
lib/screens/           telas
lib/widgets/           cartões de loja, oferta e produto; peças comuns
design/icones/         ícones e abertura (gerar.py refaz todos os tamanhos)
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
