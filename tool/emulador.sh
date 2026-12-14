#!/usr/bin/env bash
set -euo pipefail

PORTA=5584
SERIAL="emulator-$PORTA"
AVD="${RINIAPP_AVD:-Pixel_3a_API_34_extension_level_7_x86_64}"
PACOTE=br.com.riniapp.mobile

# O WSL repassa a porta 5037 ao Windows. Se o adb do Linux estiver ativo nela,
# o adb.exe conversa com o servidor errado e não vê o emulador.
export ANDROID_ADB_SERVER_PORT=5038
export WSLENV="${WSLENV:+$WSLENV:}ANDROID_ADB_SERVER_PORT"

if [[ -z "${WINDOWS_ANDROID_SDK:-}" ]]; then
	local_app_data="$(powershell.exe -NoProfile -Command '$env:LOCALAPPDATA' | tr -d '\r\n')"
	WINDOWS_ANDROID_SDK="$(wslpath -u "$local_app_data")/Android/Sdk"
fi
EMULATOR="$WINDOWS_ANDROID_SDK/emulator/emulator.exe"

adb() { "$WINDOWS_ANDROID_SDK/platform-tools/adb.exe" -s "$SERIAL" "$@"; }

ligado() { [[ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r\n')" == 1 ]]; }

ligar() {
	ligado && return
	local log
	log="$(mktemp)"
	nohup "$EMULATOR" -avd "$AVD" -port "$PORTA" -read-only -no-window -no-audio \
		-no-boot-anim -no-snapshot -gpu swiftshader_indirect >"$log" 2>&1 &
	for _ in $(seq 60); do
		ligado && return
		sleep 2
	done
	echo "O emulador não ligou em 120 s. Log: $log" >&2
	exit 1
}

abrir() {
	ligar
	adb install -r "$(wslpath -w "$1")"
	adb shell am start -W -n "$PACOTE/.MainActivity"
}

case "${1:-}" in
ligar) ligar ;;
abrir) abrir "${2:?informe o caminho do APK}" ;;
foto) adb exec-out screencap -p >"${2:?informe o arquivo PNG de saída}" ;;
gps) adb emu geo fix "${3:?informe latitude e longitude}" "$2" ;;
log) adb logcat -d -s flutter AndroidRuntime ;;
desligar)
	adb emu kill
	adb kill-server
	;;
*)
	echo "Uso: $0 ligar | abrir APK | foto PNG | gps LAT LON | log | desligar" >&2
	exit 2
	;;
esac
