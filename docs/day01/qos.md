---
title: "QoS 0/1/2 로그 비교"
parent: "Day 1 — 브로커와 pub/sub"
nav_order: 1
---


Mosquitto 2.x, macOS, 구독자는 `-q 0` (기본값)으로 대기 중.
발행자는 매번 새로 접속했다 끊는 `mosquitto_pub`.

```bash
mosquitto_pub -h 127.0.0.1 -t 'home/temp' -m '23.5' -q 0
mosquitto_pub -h 127.0.0.1 -t 'home/temp' -m '23.5' -q 1
mosquitto_pub -h 127.0.0.1 -t 'home/temp' -m '23.5' -q 2
```

가독성을 위해 CONNECT / DISCONNECT 줄은 생략하고 클라이언트 ID를 줄였다.

---

## QoS 0 — at most once

```
Received PUBLISH from pub (d0, q0, r0, m0, 'home/temp', ... (4 bytes))
Sending  PUBLISH to   sub (d0, q0, r0, m0, 'home/temp', ... (4 bytes))
```

발행자 ↔ 브로커 패킷: **1개**

`m0` — 패킷 ID가 없다. 확인할 게 없으니 식별자도 필요 없다.

---

## QoS 1 — at least once

```
Received PUBLISH from pub (d0, q1, r0, m1, 'home/temp', ... (4 bytes))
Sending  PUBLISH to   sub (d0, q0, r0, m0, 'home/temp', ... (4 bytes))
Sending  PUBACK  to   pub (m1, rc0)
```

발행자 ↔ 브로커 패킷: **2개** (PUBLISH, PUBACK)

`m1` — 패킷 ID 1번. PUBACK이 같은 ID로 돌아온다.

PUBACK이 안 오면 발행자는 도착 실패인지 PUBACK 유실인지 구분할 수 없다.
그래서 그냥 재전송한다. DUP 플래그(`d1`)를 세워서.
결과적으로 **최소 한 번은 도착하지만 중복이 생길 수 있다.**

---

## QoS 2 — exactly once

```
Received PUBLISH from pub (d0, q2, r0, m1, 'home/temp', ... (4 bytes))
Sending  PUBREC  to   pub (m1, rc0)
Received PUBREL  from pub (Mid: 1)
Sending  PUBLISH to   sub (d0, q0, r0, m0, 'home/temp', ... (4 bytes))   ← 여기서야 배달
Sending  PUBCOMP to   pub (m1)
```

발행자 ↔ 브로커 패킷: **4개** (PUBLISH, PUBREC, PUBREL, PUBCOMP)

### 배달 시점을 보라

QoS 0/1 에서는 `Received PUBLISH` 바로 다음 줄이 `Sending PUBLISH` 였다.
QoS 2 에서는 **`Received PUBREL` 다음에야** 구독자에게 나간다.

브로커는 첫 PUBLISH를 받은 시점에 그게 재전송된 중복인지 확신할 수 없다.
그래서 패킷 ID만 기억해두고 배달을 보류한다.
PUBREL이 오면 "이 ID는 처음 보는 게 맞다"고 확정하고 내보낸다.

exactly once 의 대가는 **왕복 4회 + 지연 + 브로커 메모리에 남는 상태**다.
배터리로 도는 무선 센서에는 사치다. 실무에서 QoS 2를 거의 안 쓰는 이유.

---

## 핵심 관찰 — QoS는 종단 간 보장이 아니다

세 경우 모두 구독자에게 나가는 줄은 동일하다.

```
Sending PUBLISH to sub (d0, q0, r0, m0, ...)
```

발행자가 QoS 2로 왕복 4번을 하며 애썼는데, 구독자는 **셋 다 `q0` 로 받았다.**

발행자→브로커 구간과 브로커→구독자 구간의 QoS는 **완전히 별개**다.
구독자 쪽 QoS는 다음 중 **낮은 쪽**으로 결정된다.

- SUBSCRIBE 할 때 요청한 QoS
- 원본 메시지의 QoS

구독자가 `-q 0` 으로 걸려 있었으니 무조건 0으로 다운그레이드된 것이다.

### 확인 실험

구독자를 QoS 2로 다시 걸면 브로커 ↔ 구독자 사이에서도 4회 왕복이 일어난다.

```bash
mosquitto_sub -h 127.0.0.1 -t 'home/temp' -q 2 -v -i sub
mosquitto_pub -h 127.0.0.1 -t 'home/temp' -m '23.5' -q 2 -i pub
```

한 메시지 배달에 총 8개의 패킷이 오간다.

---

## 요약

| QoS | 발행자↔브로커 | 보장 | 중복 | 브로커 상태 |
|---|---|---|---|---|
| 0 | 1 | at most once | 없음 (유실 가능) | 없음 |
| 1 | 2 | at least once | **가능** | 없음 |
| 2 | 4 | exactly once | 없음 | **패킷 ID 보관** |

애플리케이션 설계 관점:

- QoS 1을 쓴다면 **수신 측이 멱등(idempotent)해야 한다.** 같은 메시지가 두 번 와도 안전하게.
- 그게 가능하다면 QoS 2는 거의 항상 과잉이다.
- 센서 텔레메트리처럼 다음 값이 곧 오는 데이터는 QoS 0으로 충분하다.
