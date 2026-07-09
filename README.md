# mqtt-study

MQTT 3.1.1을 **쓰는 법**이 아니라 **동작하는 방식**을 이해하기 위한 2주 학습 기록.
최종 목표는 라이브러리 없이 C로 MQTT 클라이언트를 직접 구현하는 것.

📖 **[학습 노트 사이트 →](https://wnsrud2002.github.io/mqtt-study/)**

환경: macOS · Mosquitto 2.x · VS Code · clang

---

## 빠른 시작

```bash
brew install mosquitto
./scripts/broker.sh          # 창 하나 잡아두고
./scripts/05-qos.sh          # 다른 창에서
```

## 구조

```
.
├── config/dev.conf   브로커 개발용 설정 (시스템 conf 를 건드리지 않는다)
├── scripts/          Day 1 실습 스크립트
├── docs/             GitHub Pages 사이트 소스 — Day 별 학습 노트
├── logs/             캡처한 원본 로그 / pcap
└── src/              2주차 C 구현 (예정)
```

## 지금까지 확인한 것

- **발행자와 구독자는 서로를 모른다.** 브로커 로그의 `Received PUBLISH from A` 다음 줄은 `Sending PUBLISH to B` 다. 브로커가 새 패킷을 만들어 보낸다.
- **QoS는 신뢰성을 왕복 횟수로 산다.** 0 → 1개, 1 → 2개, 2 → 4개.
- **QoS는 종단 간 보장이 아니다.** 구독자 쪽 QoS는 SUBSCRIBE 요청값과 원본 QoS 중 낮은 쪽으로 결정된다.
- **QoS 2에서 브로커는 PUBREL을 받은 뒤에야 구독자에게 배달한다.** exactly once의 대가는 지연과 브로커 메모리다.
- **LWT는 "예고 없는 죽음"을 위한 장치다.** 정상 DISCONNECT를 받으면 브로커가 유언장을 폐기한다.

## 사이트 로컬 미리보기 (선택)

```bash
cd docs && bundle install && bundle exec jekyll serve
# http://127.0.0.1:4000/mqtt-study/
```

## 라이선스

MIT
