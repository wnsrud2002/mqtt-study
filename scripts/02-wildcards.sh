#!/usr/bin/env bash
# + 는 한 계층, # 은 그 아래 전부.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/_lib.sh
require_broker

publish_all() {
  mosquitto_pub -h "$HOST" -t 'home/temp' -m '23.5' -i pub
  mosquitto_pub -h "$HOST" -t 'home/livingroom/humidity' -m '45' -i pub
  mosquitto_pub -h "$HOST" -t 'office/temp' -m '19' -i pub
}

for FILTER in 'home/temp' 'home/+' 'home/#'; do
  say "구독 필터: $FILTER"
  mosquitto_sub -h "$HOST" -t "$FILTER" -v -i sub &
  SUB=$!
  sleep 1
  publish_all
  sleep 1
  kill $SUB 2>/dev/null || true
  wait $SUB 2>/dev/null || true
done

say "정리"
note "home/temp  → 정확히 하나만"
note "home/+     → home 바로 아래 한 계층만 (livingroom/humidity 는 안 옴)"
note "home/#     → home 아래 전부 (office/temp 는 여전히 안 옴)"
note ""
note "'#' 은 토픽 맨 끝에만 올 수 있다. home/#/temp 는 에러다. 직접 해봐라."
