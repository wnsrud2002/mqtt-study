#!/usr/bin/env bash
# retain — 브로커가 마지막 메시지 하나를 붙들고 있다가 새 구독자에게 즉시 준다.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/_lib.sh
require_broker

TOPIC='home/retain-demo'
# mosquitto_sub -W N : N초 뒤 자동 종료 (macOS 엔 GNU timeout 이 없다)
sub2() { mosquitto_sub -h "$HOST" -t "$TOPIC" -v -i sub -W 2 || true; }

say "1) retain 없이 발행한 뒤 구독한다"
mosquitto_pub -h "$HOST" -t "$TOPIC" -m 'no-retain' -i pub
note "아무것도 안 온다. 이미 지나간 메시지다."
sub2

say "2) retain 켜고 발행한 뒤 구독한다"
mosquitto_pub -h "$HOST" -t "$TOPIC" -m '23.5' -r -i pub
note "구독하자마자 과거 메시지가 온다"
sub2

say "3) 지운다 — 빈 페이로드를 retain 으로"
mosquitto_pub -h "$HOST" -t "$TOPIC" -r -n -i pub
sub2
note "다시 조용해졌다"

say "왜 필요한가"
note "온도 센서가 5분에 한 번 쏘는데 대시보드를 방금 켰다면,"
note "retain 없이는 5분을 기다려야 현재값을 안다."
