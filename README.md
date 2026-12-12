# CampusAlert

Terraform 기반 고가용성 캠퍼스 공지 서비스 인프라 설계 및 구축

2026학년도 2학기 인프라 설계 및 구축 최종 과제

## 1. 프로젝트 소개

CampusAlert는 폭설, 수업 운영 변경, 시설 점검, 캠퍼스 안전사고 등 긴급 공지사항을 학생과 교직원에게 안정적으로 전달하기 위한 웹 기반 서비스이다.

긴급 공지 발생 시 집중되는 조회 요청과 서버 장애에 대응하기 위해 로드밸런서 및 애플리케이션 서버 이중화, HTTP 캐시, Terraform 기반 인프라 구축을 적용하였다.

### 설계 우선순위

- 1순위: 가용성(Availability)
- 2순위: 성능 및 확장성(Performance & Scalability)
- 보조 요구사항: 보안 및 비용 효율

## 2. 인프라 아키텍처

```text
                Client
                   |
               VIP :80
                   |
       +-----------+-----------+
       |                       |
   LB01 (MASTER)           LB02 (BACKUP)
   Nginx / Keepalived      Nginx / Keepalived
       |<------- VRRP -------->|
       +-----------+-----------+
                   |
          Nginx Round Robin
       +-----------+-----------+
       |                       |
     WEB01                   WEB02
   Flask/Gunicorn          Flask/Gunicorn
     TCP 8000                TCP 8000
```

- 로드밸런서 계층: Active-Standby
- 애플리케이션 계층: Active-Active
- 부하 분산: Round Robin
- HTTP 캐시: Nginx Proxy Cache, TTL 10초
- 장애 전환: Keepalived 및 VRRP
- 접근 제어: UFW, SSH 공개키 인증

## 3. 구축 환경

| 항목 | 내용 |
|---|---|
| 클라우드 | SOLID Cloud 2.0 (Apache CloudStack) |
| 운영체제 | Ubuntu 24.04 LTS |
| IaC | Terraform |
| 로드밸런서 | Nginx |
| 고가용성 | Keepalived |
| 애플리케이션 | Flask, Gunicorn |
| 서비스 관리 | systemd |
| 성능 측정 | ApacheBench, curl |
| 보안 | UFW, Gitleaks |
| 정적 분석 | TFLint |
| CI | GitHub Actions |

### 서버 구성

| 서버 | vCPU | 메모리 | 역할 |
|---|---:|---:|---|
| LB01 | 1 | 2GiB | MASTER LB |
| LB02 | 1 | 2GiB | BACKUP LB |
| WEB01 | 2 | 4GiB | 애플리케이션 |
| WEB02 | 2 | 4GiB | 애플리케이션 |
| 합계 | 6 | 12GiB | VM 4대 |

## 4. 주요 API

| 경로 | 기능 |
|---|---|
| `/health` | 서비스 상태 확인 |
| `/api/server` | 요청 처리 서버 확인 |
| `/api/notices` | 공지사항 목록 조회 |
| `/api/notices/<id>` | 공지사항 상세 조회 |

## 5. 주요 구축 및 검증 결과

| 검증 항목 | 결과 |
|---|---|
| Terraform | 초기 VM 3대 Apply 성공, 최종 VM 4대 State 확인 |
| 로드밸런싱 | 20회 요청, WEB01·WEB02 각각 10회 처리 |
| HTTP 캐시 | 초기 5회 요청 중 HIT 4회, 적중률 80% |
| 캐시 만료 | 11초 대기 후 EXPIRED 확인 |
| 대량 부하 테스트 | 250,000회 완료, 실패 0건 |
| 처리량 | 10,648.50 RPS |
| p95 응답시간 | 4ms |
| p99 응답시간 | 4ms |
| WEB01 최대 CPU 사용률 | 92.42% |
| 정상 상태 요청 성공률 | 100% (100회 요청) |
| 장애 중 요청 성공률 | 99.67% (299/300회) |
| VIP 장애 대응 | Failover 및 Failback 확인 |
| 백엔드 장애 대응 | WEB01에서 20회 모두 HTTP 200 |
| 서비스 복원 시간 | 1.834초 |
| 시크릿 노출 모의 사고 | 탐지 1건 → 0건 |
| Terraform 코드 검사 | fmt, validate, TFLint 통과 |
| CI | GitHub Actions 검사 성공 |

위 성능 수치는 내부 실습 환경에서 수행한 단기 시험의 결과이며 장기간 운영 성능을 의미하지 않는다.

## 6. 서비스 실행 화면

![CampusAlert 서비스 화면](evidence/02-application-lb-cache/image%203.png)

## 7. 실행 및 재현 방법

### 사전 준비

- Terraform 설치
- CloudStack API 접근 권한
- 학교 VPN 연결
- SSH 공개키
- 실습 환경의 Zone 및 네트워크 정보

### 저장소 복제

```bash
git clone https://github.com/bk379831/campusalert.git
cd campusalert/terraform
```

CloudStack API 인증정보를 환경변수에 설정하고 `terraform.tfvars.example`을 참고하여 환경별 변수 파일을 작성한다.

실제 API 인증정보 및 변수 파일은 Git에 포함하지 않는다.

### Terraform 실행

```bash
terraform init
terraform fmt -check
terraform validate
tflint
terraform plan
terraform apply
terraform output
terraform state list
```

Plan의 변경 사항을 확인한 후 Apply를 실행한다.

### 애플리케이션 및 운영 설정

VM 생성 이후 `app/`, `config/`, `scripts/`의 코드 및 설정을 참고하여 다음 순서로 구성한다.

1. WEB01 및 WEB02의 Flask·Gunicorn 실행 환경 구성
2. systemd 서비스 등록 및 기동
3. LB01 및 LB02의 Nginx 설정
4. Keepalived 및 VIP 구성
5. UFW 접근 정책 적용
6. 서비스 정상 동작 검증

현재 Terraform은 VM 생성 및 기본 초기화에 적용되어 있으며 서버 운영 설정 전체를 자동 배포하지는 않는다.

### 서비스 검증

실습 환경의 VIP 주소를 설정한 후 다음 명령을 실행한다.

```bash
curl -i "http://${VIP}/health"
curl -s "http://${VIP}/api/server"
curl -i "http://${VIP}/api/notices"
```

### 부하 테스트

```bash
ab -n 250000 -c 20 -k "http://${VIP}/api/server"
```

부하 테스트는 본인이 관리하는 실습 환경에서만 수행한다.

## 8. 장애 대응 시나리오

### S1. 서버 장애 및 고가용성 대응

- LB01 Keepalived 중단
- LB02의 VIP 인수 확인
- 동일 VIP를 통한 HTTP 정상 응답 확인
- LB01 복구 후 Failback 확인
- 장애 중 300회 요청 측정
- 백엔드 장애 대응 및 복구 검증

### S4. 시크릿 노출 모의 사고 대응

- 실제 인증정보가 아닌 더미 토큰 삽입
- Gitleaks를 통한 시크릿 탐지
- 더미 시크릿 제거
- 동일 범위 재검사
- 주요 소스 및 Git 이력 검사
- 재발 방지 방안 검토

## 9. 프로젝트 구조

```text
campusalert/
├── README.md
├── docs/
│   ├── REPORT.md
│   └── REPORT.pdf
├── terraform/
├── app/
├── config/
├── scripts/
├── tests/
├── scenarios/
├── evidence/
├── ai-log.md
└── THIRD_PARTY.md
```

## 10. 비용 및 확장 계획

초기 사용자 1,000명, 월간 요청 300,000회를 가정하였다.

| 항목 | 추정 비용 |
|---|---:|
| 월간 인프라 운영비 | $124.83 |
| 사용자당 월 비용 | 약 $0.125 |
| 요청당 비용 | 약 $0.000416 |

비용은 AWS 유사 인스턴스의 가정 단가를 이용한 비교 모델이며 실제 SOLID Cloud 청구 금액은 아니다.

향후 WEB 서버 수평 확장, 공통 데이터 저장소, 모니터링 자동화, 외부 백업 저장소 및 HTTPS 적용을 고려한다.

## 11. 프로젝트 한계

- Terraform destroy 후 전체 환경 재생성 미검증
- 정확한 VIP 전환 완료 시간 미측정
- 성능 개선 전후 동일 조건의 비교 시험 미수행
- 장기 운영 SLO 미검증
- 로컬 파일 백업 방식의 한계

## 12. 관련 문서

- [최종 보고서 (Markdown)](docs/REPORT.md)
- [최종 보고서 (PDF)](docs/REPORT.pdf)
- [실습 증빙 자료](evidence/)
- [시나리오 대응 기록](scenarios/)
- [AI 활용 기록](ai-log.md)
- [외부 소프트웨어 및 라이선스](THIRD_PARTY.md)

## 13. GitHub 저장소

https://github.com/bk379831/campusalert