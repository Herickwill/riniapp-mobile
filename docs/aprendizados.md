# Aprendizados técnicos

Este arquivo reúne comportamentos de serviços e ferramentas que o código sozinho não explica.

## CETESB

- O serviço ArcGIS não exige chave e não tem documentação oficial. Ele pode mudar sem aviso.
- O ArcGIS responde HTTP 200 mesmo em erro. O erro vem no corpo da resposta.
- `M1` já é o índice, não a concentração.
- As horas são de São Paulo, mas o serviço as marca como UTC.
- O certificado do site termina na raiz Sectigo R46. Um Android 14 sem as atualizações do Google Play não reconhece essa raiz, por isso ela está em `cetesb_client.dart`. Ela é pública, não é um segredo.

## Open-Meteo

O plano gratuito proíbe anúncios e assinaturas. Antes de cobrar pelo app, contrate um plano ou troque a fonte em `lib/main.dart`.

## Localização

- Não use `forceLocationManager` no geolocator. No emulador com Android 14 e permissão aproximada, o Android reduziu o pedido a baixa energia, com intervalo de 10 minutos, e nenhum ponto chegou.
- Pelo caminho do Google, o plugin informa a recusa do aviso de precisão como localização desligada. `DeviceLocation` separa os dois casos. Esse aviso ainda não foi testado em um aparelho.

## Desenho do céu

No emulador, um gradiente radial de várias cores mostrou um anel escuro em volta do sol e da lua. As imagens de referência não mostraram o defeito. Confira mudanças no céu também no emulador.

## Testes no emulador

- Teste também o APK de release antes de entregar.
- No WSL, a porta 5037 do `adb` pode cair no Windows. O script `tool/emulador.sh` usa a porta 5038.

## GitHub Actions

O Maven Central às vezes responde 429. A verificação guarda o cache do Gradle e tenta gerar o APK até três vezes.
