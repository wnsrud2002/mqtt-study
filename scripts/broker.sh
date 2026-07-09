#!/usr/bin/env bash
# 브로커를 포그라운드로 띄운다. 이 창은 계속 켜둔다 — 로그가 교재다.
set -euo pipefail
cd "$(dirname "$0")/.."

# Homebrew 는 브로커 본체를 bin 이 아니라 sbin 에 설치한다
BIN="$(command -v mosquitto || true)"
if [[ -z "$BIN" ]] && command -v brew >/dev/null; then
  BIN="$(brew --prefix)/sbin/mosquitto"
fi
[[ -x "$BIN" ]] || { echo "mosquitto 를 찾을 수 없다. brew install mosquitto"; exit 1; }

if lsof -nP -iTCP:1883 -sTCP:LISTEN >/dev/null 2>&1; then
  echo "1883 포트를 이미 누가 잡고 있다:"
  lsof -nP -iTCP:1883 -sTCP:LISTEN
  echo
  echo "  brew services stop mosquitto && pkill mosquitto"
  exit 1
fi

echo "브로커 시작. 종료는 Ctrl+C"
exec "$BIN" -c config/dev.conf -v
