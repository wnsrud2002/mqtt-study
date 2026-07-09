#!/usr/bin/env bash
# LWT — 장치는 예고 없이 죽는다. 유언장을 미리 맡겨둔다.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/_lib.sh
require_broker

STATUS='home/sensor1/status'

start_watcher() {
  mosquitto_sub -h "$HOST" -t "$STATUS" -v -i watcher &
  WATCH=$!
  sleep 1
}
stop_watcher() { kill $WATCH 2>/dev/null || true; wait $WATCH 2>/dev/null || true; }

start_device() {
  mosquitto_sub -h "$HOST" -t 'home/temp' -q 1 \
    --will-topic "$STATUS" --will-payload 'offline' \
    -i sensor1 -k 5 >/dev/null &
  DEV=$!
  sleep 1
  note "브로커 로그에 'No will message specified' 대신 will 이 잡혔는지 확인"
}

say "실험 A — kill -9 (전원 코드를 뽑는다)"
start_watcher
start_device
kill -9 $DEV
note "keepalive 5초 x 1.5 = 약 8초 후 유언이 발행된다. 기다린다..."
sleep 10
stop_watcher
note "위에 'home/sensor1/status offline' 이 찍혔어야 한다"

say "실험 B — SIGTERM (정중하게 DISCONNECT)"
start_watcher
start_device
kill -TERM $DEV
sleep 10
stop_watcher
note "이번엔 아무것도 안 온다. 정상 DISCONNECT 를 받으면 브로커가 유언장을 찢는다."

say "왜 이게 임베디드 프로토콜인가"
note "전원이 뽑힌 장치는 DISCONNECT 를 보낼 틈이 없다."
note "LWT 없이 생존을 확인하려면 모든 구독자가 heartbeat 타임아웃 로직을 중복 구현해야 한다."
