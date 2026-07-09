# 공통 설정. 각 스크립트에서 source 한다.
HOST=127.0.0.1   # localhost 금지 — IPv6(::1)로 잡혀 Wireshark 필터가 샌다

say() { printf '\n\033[1m%s\033[0m\n' "$*"; }
note() { printf '  \033[2m%s\033[0m\n' "$*"; }
pause() { printf '\n[Enter] '; read -r _; }

require_broker() {
  nc -z "$HOST" 1883 2>/dev/null || {
    echo "브로커가 안 떠 있다. 다른 터미널에서 ./scripts/broker.sh"
    exit 1
  }
}
