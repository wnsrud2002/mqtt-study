---
title: "Day 1 — 브로커와 pub/sub"
nav_order: 2
has_children: true
---

# Day 1 — 브로커를 띄우고 첫 메시지를 주고받는다

목표는 MQTT의 **구조**를 손으로 확인하는 것이다. 문법은 나중 일이다.

---

## 왜 pub/sub 인가

HTTP였다면 센서가 서버 주소를 알아야 하고, 서버가 죽으면 센서 코드가 에러를 처리해야 한다.

MQTT에서 센서는 `home/temp` 라는 토픽에 던질 뿐이다.
받는 사람이 0명이든 100명이든 센서 코드는 똑같다.

```
발행자 ──home/temp──▶ 브로커 ──▶ 구독자 A (home/#)
                          └────▶ 구독자 B (home/temp)
```

이것이 **디커플링**이고, 오늘 로그로 증명한다.

---

## 1. 설치

```bash
xcode-select --install    # Xcode.app 이 아니라 Command Line Tools (clang, git)
brew install mosquitto
```

`mosquitto -h` 로 버전이 뜨면 성공.

`command not found` 라면 Homebrew는 브로커 본체를 `bin` 이 아니라 **`sbin`** 에 설치한다.

```bash
ls "$(brew --prefix)/sbin/mosquitto"
```

`~/.zshrc` 에 `eval "$(/opt/homebrew/bin/brew shellenv)"` 가 있는지 확인할 것.

---

## 2. 브로커 실행

시스템 `mosquitto.conf` 를 건드리지 않는다. 프로젝트 안의 설정을 쓴다.

```bash
./scripts/broker.sh
```

`brew services start mosquitto` 는 쓰지 않는다. 백그라운드로 돌면 로그가 안 보이고,
배우는 동안 그 로그가 교재다.

### 브로커가 안 뜰 때

```bash
which mosquitto                       # 비었으면 PATH 문제 (sbin)
pgrep -al mosquitto                   # 뭔가 나오면 이미 떠 있음
lsof -nP -iTCP:1883 -sTCP:LISTEN      # 포트를 누가 잡고 있는지
```

이미 떠 있다면 `Address already in use` 로 즉시 죽는데, 에러가 스크롤 위로 지나가 못 볼 수 있다.

```bash
brew services stop mosquitto
pkill mosquitto
```

살아있는지 최종 확인:

```bash
nc -vz 127.0.0.1 1883
mosquitto_sub -h 127.0.0.1 -t '$SYS/broker/version' -v -C 1
```

`$SYS` 는 반드시 작은따옴표로 감쌀 것. zsh가 변수로 해석해버린다.

---

## 3. 로그 읽는 법

```
New client connected from 127.0.0.1:53528 as auto-6753ED8D-... (p4, c1, k60)
```

| 표기 | 의미 |
|:---|:---|
| `p4` | 프로토콜 레벨 4 = MQTT 3.1.1 (5.0이면 `p5`) |
| `c1` | clean session 켜짐 — 끊기면 이 클라이언트의 흔적을 지운다 |
| `k60` | keepalive 60초 |

```
Sending CONNACK to auto-6753ED8D-... (0, 0)
```

괄호의 두 숫자가 CONNACK 패킷 본체 **2바이트 그 자체**다.

- 첫 번째 — session present 플래그
- 두 번째 — 리턴 코드. **0이 성공**, 5면 not authorized

Day 8에 CONNECT를 손으로 조립할 때, 성공 여부를 이 두 번째 바이트로 판정하게 된다.

```
Received PUBLISH from ... (d0, q0, r0, m0, 'home/temp', ... (4 bytes))
```

| 표기 | 의미 |
|:---|:---|
| `d0` | DUP 플래그. 재전송이면 1 |
| `q0` | QoS 0 |
| `r0` | retain 아님 |
| `m0` | 패킷 ID. **QoS 0은 ID 자체가 없다** (0번이 아니라 "없음") |

---

## 4. 디커플링의 증거

```
Received PUBLISH from auto-6753ED8D-...   ← 발행자
Sending  PUBLISH to   auto-631DD682-...   ← 구독자
```

**받은 ID와 보낸 ID가 다르다.**
브로커가 발행자의 패킷을 받아, 구독자에게 **새 패킷을 만들어** 보낸 것이다.
둘 사이엔 직선이 없다. 발행자는 구독자가 존재하는지조차 모른다.

---

## 5. 와일드카드

```bash
./scripts/02-wildcards.sh
```

| 구독 필터 | `home/temp` | `home/livingroom/humidity` | `office/temp` |
|:---|:---:|:---:|:---:|
| `home/temp` | ✅ | ❌ | ❌ |
| `home/+` | ✅ | ❌ | ❌ |
| `home/#` | ✅ | ✅ | ❌ |

- `+` 는 **한 계층**만
- `#` 은 **그 아래 전부**, 그리고 토픽 **맨 끝**에만 올 수 있다 (`home/#/temp` 는 에러)

---

## 6. retain

```bash
./scripts/03-retain.sh
```

구독을 걸자마자 **과거의 메시지**가 온다.

브로커가 그 토픽의 마지막 메시지 하나를 붙들고 있다가 새 구독자에게 즉시 던져준다.
온도 센서가 5분에 한 번 쏘는데 대시보드를 방금 켰다면, retain 없이는 5분을 기다려야 한다.

지우는 법 — 빈 메시지를 retain 으로 발행한다.

```bash
mosquitto_pub -h 127.0.0.1 -t 'home/temp' -r -n
```

---

## 7. LWT (Last Will and Testament)

```bash
./scripts/04-lwt.sh
```

임베디드 장치는 **예고 없이 죽는다.** 전원이 뽑히고, 배터리가 나가고, 무선이 끊긴다.
정중하게 DISCONNECT를 보낼 틈이 없다.

그래서 접속할 때 유언장을 미리 맡겨둔다.

| 종료 방식 | 브로커 동작 |
|:---|:---|
| `Ctrl+C` → 정상 DISCONNECT | 유언장을 **폐기**한다 |
| `kill -9` → 즉사 | keepalive × 1.5 후 유언을 **대신 발행**한다 |

LWT 없이 장치 생존을 확인하려면 애플리케이션이 직접 heartbeat 토픽을 주기 발행하고
모든 구독자가 각자 타임아웃을 관리해야 한다. 같은 로직이 여기저기 중복된다.

---

## 8. QoS

```bash
./scripts/05-qos.sh
```

관찰 결과는 하위 페이지 [QoS 0/1/2 로그 비교](qos)에 정리했다.

---

## 체크리스트

- [ ] 브로커가 포그라운드에서 로그를 뿌리며 돈다
- [ ] `Received PUBLISH` → `Sending PUBLISH` 가 **다른 클라이언트 ID**로 짝지어 찍히는 걸 봤다
- [ ] `+` 와 `#` 이 각각 무엇을 잡고 놓치는지 확인했다
- [ ] retain 켠 것과 안 켠 것의 차이를 봤다
- [ ] `kill -9` 로는 유언이 오고 `Ctrl+C` 로는 안 오는 걸 봤다
- [ ] QoS 0/1/2 의 왕복 횟수가 1 / 2 / 4 인 걸 로그로 셌다
- [ ] 구독자 QoS 를 낮추면 다운그레이드되는 걸 봤다

## 스스로 답해보기

1. 발행자가 `home/temp` 에 쏠 때 구독자가 0명이면 메시지는 어디로 가나?
2. retain된 토픽에 구독자 3명이 순서대로 붙으면 각각 몇 개를 받나?
3. keepalive 5초면 클라이언트는 얼마마다 무엇을 보내야 하나? 브로커는 얼마나 기다렸다 죽었다고 판단하나?
4. QoS 2로 발행했는데 구독자가 QoS 0으로 받는 게 왜 "버그가 아닌가"?
5. TCP가 신뢰성 있는 전송인데 MQTT는 왜 자체 재전송(QoS)을 또 하나?

5번이 가장 중요하다. Day 2에서 Wireshark로 답을 찾는다.
