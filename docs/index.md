---
title: 시작하기
nav_order: 1
---

# mqtt-study

MQTT 3.1.1을 **쓰는 법**이 아니라 **동작하는 방식**을 이해하기 위한 2주 학습 기록.

최종 목표는 라이브러리 없이 C로 MQTT 클라이언트를 직접 구현하는 것이다.
1주차는 프로토콜을 관찰하고, 2주차는 바이트 단위로 만든다.

환경: macOS · Mosquitto 2.x · VS Code · clang

---

## 진행 상황

| Day | 주제 | 상태 |
|:---|:---|:---:|
| [01](day01/) | 브로커, pub/sub, 와일드카드, retain, LWT, QoS | ✅ |
| [02](day02/) | Wireshark로 QoS 패킷 해부 | 🚧 |
| 03 | paho-mqtt 클라이언트 | ⬜ |
| 04–05 | 장애 주입 (toxiproxy) | ⬜ |
| 06 | TLS | ⬜ |
| 07 | 스펙 정독 | ⬜ |
| 08–09 | C: CONNECT / CONNACK 직접 조립 | ⬜ |
| 10 | C: PUBLISH / SUBSCRIBE, 스트리밍 파서 | ⬜ |
| 11–12 | C: QoS 1, 패킷 ID, 상태 머신 | ⬜ |
| 13 | C: keepalive, 재연결 | ⬜ |
| 14 | 정리, 포팅 레이어 분리 | ⬜ |

---

## 빠른 시작

```bash
brew install mosquitto
./scripts/broker.sh
```

브로커가 뜬 상태에서 다른 터미널을 열고:

```bash
./scripts/01-hello.sh      # 첫 pub/sub
./scripts/02-wildcards.sh  # + 와 # 의 차이
./scripts/03-retain.sh     # retain 동작
./scripts/04-lwt.sh        # Last Will — kill -9 vs Ctrl+C
./scripts/05-qos.sh        # QoS 0/1/2 왕복 횟수 비교
```

각 스크립트는 무엇을 관찰해야 하는지 화면에 안내한다.
브로커 터미널의 로그를 **반드시 나란히 띄워놓고** 실행할 것. 로그가 교재다.

---

## 저장소 구조

```
.
├── config/dev.conf   브로커 개발용 설정 (시스템 conf 를 건드리지 않는다)
├── scripts/          Day 1 실습 스크립트
├── docs/             이 사이트의 소스
├── logs/             캡처한 원본 로그 / pcap
└── src/              2주차 C 구현 (예정)
```
