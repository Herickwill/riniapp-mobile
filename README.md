# RiniApp

App Android que mostra a qualidade do ar no estado de São Paulo para quem tem rinite. O app exige Android 14 ou mais recente.

Os requisitos e as etapas estão em [requisitos do MVP 0](docs/mvp-0.md).
As fontes dos textos sobre poluentes estão em [fontes dos textos de saúde](docs/textos-de-saude.md).
O comportamento das fontes de dados e das ferramentas está em [aprendizados técnicos](docs/aprendizados.md).

## Preparar o ambiente

Instale estas ferramentas no Linux ou no WSL:

- Flutter 3.50.3
- Java 21
- Android SDK, com a plataforma 36

No WSL, coloque o Flutter do Linux antes do Flutter do Windows no `PATH`:

```bash
export ANDROID_HOME="$HOME/Android/Sdk"
export PATH="$HOME/development/flutter/bin:$PATH"
```

## Verificar o código

```bash
dart format lib test tool
flutter analyze
flutter test
```

## Conferir as fontes de dados

Este comando consulta a CETESB e a Open-Meteo de verdade e mostra a medição mais próxima da Praça da Sé:

```bash
dart run tool/conferir_fontes.dart
```

O contorno do estado em `lib/domain/sao_paulo_outline.dart` vem do IBGE. Para gerar o arquivo de novo, execute `tool/gerar_contorno_sp.py`.

## Abrir o app no emulador pelo WSL

O emulador do Android precisa de `/dev/kvm`, que não existe no WSL com Windows 10. O script `tool/emulador.sh` usa o emulador instalado no Windows, sem abrir janela.

1. Gere o APK:

	```bash
	flutter build apk --debug --target-platform android-x64
	```

2. Ligue o emulador e abra o app:

	```bash
	tool/emulador.sh abrir build/app/outputs/flutter-apk/app-debug.apk
	```

3. Salve uma captura da tela:

	```bash
	tool/emulador.sh foto /tmp/tela.png
	```

4. Desligue o emulador:

	```bash
	tool/emulador.sh desligar
	```

Para usar outro emulador, defina `RINIAPP_AVD` com o nome dele.
