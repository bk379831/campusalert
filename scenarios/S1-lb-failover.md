# S1. 로드밸런서 장애 및 VIP Failover

## 1. 시나리오 개요

### 상황
CampusAlert 서비스의 Active 로드밸런서인 lb01에서 Keepalived 프로세스가 중단되는 장애가 발생한 상황을 가정한다.

### 대응 목표
- Standby 로드밸런서 lb02가 VIP를 인수한다.
- 기존 서비스 주소(VIP)를 유지하면서 서비스 요청을 처리한다.
- 장애가 발생한 lb01의 Keepalived를 복구한다.
- 우선순위가 높은 lb01이 VIP를 다시 인수하는 Failback을 확인한다.

## 2. 장애 발생 전 인프라 구성

| 구분 | lb01 | lb02 |
|---|---|---|
| 역할 | Primary | Backup |
| 관리 IP | 10.0.12.190 | 10.0.13.106 |
| VRRP 인터페이스 | ens8 | ens8 |
| VRRP IP | 192.168.0.191 | 192.168.0.232 |
| Priority | 110 | 100 |
| Virtual Router ID | 51 | 51 |
| 공통 VIP | 192.168.0.200 | 192.168.0.200 |

VIP는 정상 상태에서 lb01이 소유한다.

Keepalived는 VRRP를 이용해 두 로드밸런서의 우선순위를 비교하고 VIP 소유권을 결정한다.

## 3. 장애 재현 및 대응 과정

### 3-1. 장애 발생 전 상태 확인

lb01에서 다음 명령어로 VIP 할당 상태를 확인했다.

```bash
ip -4 addr show ens8
```

확인 결과:
- lb01: 192.168.0.191/24
- lb01: 192.168.0.200/24 (VIP)
- lb02: 192.168.0.232/24
- lb02: VIP 미할당

### 3-2. 장애 주입

lb01에서 Keepalived를 중단했다.

```bash
sudo systemctl stop keepalived
```

이 명령은 lb01의 VRRP 참여를 중단시켜 VIP 소유권 이전을 유도한다.

### 3-3. Failover 확인

lb02에서 다음 명령어로 VIP 할당 여부를 확인했다.

```bash
ip -4 addr show ens8
```

확인 결과:
- lb02에 192.168.0.200/24 VIP가 추가되었다.
- lb02가 VIP를 인수한 것을 확인했다.

이후 서비스 요청을 실행했다.

```bash
curl -i --max-time 5 http://192.168.0.200/health
```

확인 결과:

```text
HTTP/1.1 200 OK
Server: nginx/1.24.0 (Ubuntu)

{"server":"campusalert-web01","status":"ok"}
```

VIP를 통한 HTTP 요청이 성공했으며 서비스가 정상 응답했다.

### 3-4. Failback 확인

lb01에서 Keepalived를 다시 시작했다.

```bash
sudo systemctl start keepalived
```

이후 VIP 할당 상태를 확인했다.

```bash
ip -4 addr show ens8
```

확인 결과:
- lb01이 VIP 192.168.0.200을 다시 소유했다.
- lb02에서는 VIP가 제거되었다.

lb01에서 다시 서비스 요청을 실행했다.

```bash
curl -i --max-time 5 http://192.168.0.200/health
```

확인 결과:

```text
HTTP/1.1 200 OK
Server: nginx/1.24.0 (Ubuntu)

{"server":"campusalert-web01","status":"ok"}
```

서비스가 정상 응답하는 것을 확인했다.

## 4. 장애 대응 타임라인

| 순서 | 작업 | 관찰 결과 |
|---|---|---|
| 1 | 장애 발생 전 상태 확인 | lb01이 VIP 소유 |
| 2 | lb01 Keepalived 중단 | Primary VRRP 참여 중단 |
| 3 | lb02 상태 확인 | lb02가 VIP 인수 |
| 4 | VIP로 Health Check | HTTP 200 OK |
| 5 | lb01 Keepalived 재시작 | Primary 복귀 |
| 6 | VIP 재확인 | lb01이 VIP 재인수 |
| 7 | VIP로 Health Check | HTTP 200 OK |

※ 정확한 장애 감지 시간과 Failover 소요시간은 별도 측정하지 않았다. 위 기록은 확인된 작업 순서이며 초 단위 복구 시간으로 해석하지 않는다.

## 5. 결과 분석

### 정상적으로 확인된 사항

1. Keepalived 중단 시 Backup 로드밸런서가 VIP를 인수했다.
2. VIP를 이용한 HTTP 요청이 성공했다.
3. Primary 복구 후 우선순위에 따라 VIP가 다시 이동했다.
4. Failback 이후에도 Health Check가 HTTP 200 OK를 반환했다.

### 설계상 한계

현재 Keepalived 설정은 VRRP 우선순위 기반으로 동작한다.

Nginx 프로세스 상태를 직접 감시하는 track_script 설정은 확인되지 않았다.

따라서 Nginx만 장애가 발생하고 Keepalived는 정상인 경우, VIP가 장애 서버에 남을 가능성이 있다.

### 개선 방향

- Keepalived track_script를 이용해 Nginx 상태 감시 추가
- Nginx 장애 시 Priority 조정 또는 VIP 이전
- Failover 감지 시간과 복구 시간을 정량적으로 측정
- 장애 전후 요청 성공률과 응답시간 비교

※ 위 개선 사항은 향후 개선 계획이며 현재 적용 완료된 사항이 아니다.

## 6. 포스트모템

### 근본 원인
Primary 로드밸런서의 Keepalived 프로세스가 중단되면 해당 서버가 VRRP를 통한 VIP 소유권을 유지할 수 없다.

### 영향
클라이언트가 기존 VIP로 접속하더라도 기존 Primary를 통한 서비스 처리가 어려워진다.

### 대응
Backup 로드밸런서가 VRRP를 통해 VIP를 인수하고 Nginx를 통해 Backend API에 요청을 전달한다.

### 재발 방지
- VRRP 상태 및 Keepalived 로그 모니터링
- Nginx 상태 감시 추가
- Failover 및 Failback 자동 검증
- 장애 복구 시간 측정 및 목표 설정

## 7. 증빙 자료

| 증빙 | 내용 |
|---|---|
| S1-01 | 장애 발생 전 lb01 VIP 소유 상태 |
| S1-02 | lb01 Keepalived 중단 후 lb02 VIP 인수 |
| S1-03 | lb02 VIP를 통한 HTTP 200 응답 |
| S1-04 | lb01 복구 후 VIP 재인수 |
| S1-05 | lb01 복구 후 HTTP 200 응답 |
| S1-06 | 양쪽 로드밸런서의 VIP 상태 및 Keepalived 로그 |

