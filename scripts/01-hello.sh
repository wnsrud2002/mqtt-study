#!/usr/bin/env bash
# 첫 pub/sub — 발행자와 구독자가 서로를 모른다는 것을 확인한다.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/_lib.sh
require_broker

say "구독자를 백그라운드로 띄운다 (id: sub)"
mosquitto_sub -h "$HOST" -t 'home/temp' -v -i sub &
SUB=$!
trap 'kill $SUB 2>/dev/null || true' EXIT
sleep 1

say "발행한다 (id: pub)"
mosquitto_pub -h "$HOST" -t 'home/temp' -m '23.5' -i pub
sleep 1

say "브로커 로그에서 이 두 줄을 찾아라"
note "Received PUBLISH from pub ..."
note "Sending  PUBLISH to   sub ..."
note ""
note "받은 클라이언트 ID와 보낸 클라이언트 ID가 다르다."
note "브로커가 새 패킷을 만들어 보낸 것이다. 둘 사이엔 직선이 없다."
