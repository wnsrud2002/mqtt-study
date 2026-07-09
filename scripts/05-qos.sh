#!/usr/bin/env bash
# QoS 0/1/2 — 신뢰성을 왕복 횟수로 산다. 그리고 종단 간 보장이 아니다.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/_lib.sh
require_broker

say "1부 — 구독자를 QoS 0 으로 걸어둔다"
mosquitto_sub -h "$HOST" -t 'home/temp' -q 0 -v -i sub &
SUB=$!
trap 'kill $SUB 2>/dev/null || true' EXIT
sleep 1

for Q in 0 1 2; do
  say "발행 QoS $Q  (-d 로 클라이언트 쪽 로그도 본다)"
  mosquitto_pub -h "$HOST" -t 'home/temp' -m '23.5' -q "$Q" -d -i pub
  sleep 1
done

say "브로커 로그에서 발행자 쪽 패킷을 세어라"
note "QoS 0 → 1개  PUBLISH"
note "QoS 1 → 2개  PUBLISH, PUBACK"
note "QoS 2 → 4개  PUBLISH, PUBREC, PUBREL, PUBCOMP"
note ""
note "QoS 2 에서는 'Received PUBREL' 다음에야 구독자에게 배달된다."
note "첫 PUBLISH 시점엔 그게 중복인지 확신할 수 없기 때문이다."

say "그런데 구독자에게 나가는 줄은 셋 다 q0 이다"
note "발행자→브로커 구간과 브로커→구독자 구간의 QoS 는 별개다."
note "구독자 QoS 는 SUBSCRIBE 요청값과 원본 QoS 중 '낮은 쪽'으로 결정된다."
note "QoS 는 종단 간(end-to-end) 보장이 아니다. 면접 단골."

kill $SUB 2>/dev/null || true
sleep 1

say "2부 — 구독자를 QoS 2 로 다시 건다"
mosquitto_sub -h "$HOST" -t 'home/temp' -q 2 -v -i sub &
SUB=$!
sleep 1
mosquitto_pub -h "$HOST" -t 'home/temp' -m '23.5' -q 2 -i pub
sleep 1
note "이번엔 브로커↔구독자 사이에서도 PUBREC/PUBREL/PUBCOMP 가 돈다"
note "한 메시지 배달에 총 8개 패킷"
