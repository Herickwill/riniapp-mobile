# Requisitos do MVP 0

O RiniApp mostra a quem tem rinite a qualidade do ar no local onde a pessoa está. O MVP 0 cobre o estado de São Paulo e só roda em Android.

## Tela principal

- O índice geral é o IQAr, o índice brasileiro que a CETESB publica. O valor não equivale ao AQI americano.
- A tela mostra o nome da estação, a distância e o horário da medição.
- Temperatura e umidade aparecem com menos destaque.
- A dica de saúde é a mensagem oficial da CETESB. A tela avisa que o app não substitui um médico.

## Poluentes

A tela mostra os quatro poluentes mais ligados à irritação das vias respiratórias:

| Poluente | Nome na CETESB |
|---|---|
| Partículas finas | MP2.5 |
| Partículas inaláveis | MP10 |
| Ozônio | O3 |
| Dióxido de nitrogênio | NO2 |

CO e SO2 ficam de fora, com uma exceção. Se um deles determinar o índice geral, a tela também o mostra, para que o número tenha explicação.

## Localização

- O app pede só a localização aproximada.
- Se a pessoa recusar, ela escolhe uma estação em uma lista.
- Se a estação mais próxima estiver sem índice, o app usa a próxima estação com índice.
- Fora do estado de São Paulo, o app informa que ainda não atende a região.

## Céu

O fundo animado segue o tempo atual. Há quatro climas: limpo, nublado, chuva e tempestade. Cada clima tem uma versão de dia e uma de noite.

## Fontes de dados

| Dado | Fonte | Chave |
|---|---|---|
| Qualidade do ar | Serviço ArcGIS da CETESB | Não exige |
| Clima e dia ou noite | Open-Meteo | Não exige |

O plano grátis da Open-Meteo proíbe anúncios e assinaturas. Por isso, nenhuma tela pode depender do formato de resposta de uma fonte. Cada fonte fica atrás de uma interface própria e entrega tipos do app.

O serviço da CETESB não tem documentação pública nem garantia de disponibilidade. Se ele falhar, o app mostra o último dado salvo com o horário da medição.

## Etapas

1. Base do projeto e CI
2. Protótipos do céu e da tela principal
3. Fontes de dados e estação mais próxima
4. Tela principal com localização
5. Céu animado
6. Falhas: sem internet, sem localização e dado antigo

Cada etapa é entregue em um PR. O MVP 0 é distribuído como APK, fora da Play Store.
