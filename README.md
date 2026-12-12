# CampusAlert

**CloudStack 기반 고가용성 웹 서비스 인프라 설계 및 구축**

GitHub Repository: https://github.com/bk379831/campusalert

## 1. 프로젝트 개요

CampusAlert는 CloudStack 환경에서 공지사항을 제공하는 웹 서비스의 인프라를 구축하고 운영하는 프로젝트입니다.

Terraform을 통한 인프라 관리, Nginx 기반 로드밸런싱 및 캐시, Keepalived를 이용한 VIP 이중화, 백업·복원, 보안 및 성능 검증을 구현했습니다.

주요 목표는 다음과 같습니다.

- 인프라 구성의 코드화 및 변경 관리
- 로드밸런서 장애 시 서비스 접근 경로 유지
- 두 웹 서버로 요청 분산
- 캐시를 활용한 반복 요청 처리
- 성능·가용성·보안 상태의 정량적 검증

## 2. 인프라 구성

| 서버 | 역할 | 인스턴스 사양 |
|---|---|---|
| LB01 | Nginx 로드밸런서, Keepalived Primary | Small |
| LB02 | Nginx 로드밸런서, Keepalived Backup | Small |
| WEB01 | Flask/Gunicorn 애플리케이션 | Medium |
| WEB02 | Flask/Gunicorn 애플리케이션 | Medium |

운영체제: Ubuntu 24.04 LTS

### 요청 처리 흐름

```text
클라이언트
    |
    v
Virtual IP (VIP: HTTP 80)
    |
    +-----------------------+
    |                       |
   LB01                    LB02
 Nginx + Keepalived     Nginx + Keepalived
 Primary                Backup
    |
    v
Nginx Round Robin
    |
    +-----------------------+
    |                       |
   WEB01                   WEB02
 Flask/Gunicorn          Flask/Gunicorn
 TCP 8000                TCP 8000
```

정상 상태에서는 LB01이 VIP를 소유합니다. LB01의 Keepalived가 중지되면 LB02가 VIP를 인수하며, LB01 복구 후 VIP가 다시 이동하는 Failback도 검증했습니다.

## 3. 주요 기술

| 기술 | 사용 목적 |
|---|---|
| Apache CloudStack | 가상 인프라 제공 |
| Terraform | 인프라 구성 관리 |
| Ubuntu 24.04 | 서버 운영체제 |
| Nginx | HTTP 리버스 프록시, 로드밸런싱, 캐시 |
| Keepalived | VIP 및 LB 장애 전환 |
| Flask / Gunicorn | 웹 애플리케이션 및 WSGI 서버 |
| UFW | 네트워크 접근 제어 |
| ApacheBench | HTTP 부하 테스트 |
| Gitleaks | 비밀정보 노출 검사 |
| GitHub Actions | Terraform 정적 검증 자동화 |

## 4. 애플리케이션 및 네트워크

- `/health`: 서비스 상태 확인
- `/api/server`: 요청을 처리한 웹 서버 식별
- `/api/notices`: 공지사항 API, Nginx 캐시 적용

Nginx는 WEB01과 WEB02에 Round Robin 방식으로 요청을 분산합니다.

`/api/notices`에는 10초 캐시 설정을 적용하여 반복 요청의 백엔드 처리 부담을 줄이도록 구성했습니다.

웹 서버의 애플리케이션 포트는 TCP 8000이며, UFW를 이용해 로드밸런서의 관리 네트워크 주소에서 접근하도록 제한했습니다.

## 5. 프로젝트 구조

```text
campusalert-terraform/
├── .github/
│   └── workflows/
│       └── terraform-check.yml
├── app/
├── config/
├── scripts/
├── terraform/
│   ├── main.tf
│   ├── provider.tf
│   ├── variables.tf
│   ├── outputs.tf
│   ├── cloud-init.yaml.tftpl
│   └── terraform.tfvars.example
├── tests/
├── scenarios/
│   ├── S1-lb-failover.md
│   └── S4-security-incident.md
├── evidence/
└── README.md
```

## 6. Terraform 사용 방법

Terraform 코드는 프로젝트 루트의 `terraform/` 디렉터리에 있습니다.

### 준비 사항

- Terraform 및 CloudStack Provider
- CloudStack API 접근 권한
- 기존 구성에서 요구하는 SSH 공개키 및 변수
- 실제 환경에 맞게 설정한 로컬 `terraform.tfvars`

CloudStack API 인증 정보는 환경변수 등 외부 설정으로 제공하며 Git에 저장하지 않습니다.

### 검증 명령어

```powershell
cd terraform

terraform init
terraform fmt -check
terraform validate
terraform plan
```

`terraform plan`은 유효한 CloudStack API 인증 정보와 접근 권한이 있어야 실행할 수 있습니다.

실제 환경에서 `terraform plan`을 실행하여 다음 결과를 확인했습니다.

```text
No changes. Your infrastructure matches the configuration.
```

**주의:** `terraform apply`는 실제 리소스를 변경할 수 있고, `terraform destroy`는 관리 중인 인프라를 삭제할 수 있습니다. 운영 중인 인프라에 사용하기 전에 변경 계획과 백업을 확인해야 합니다.

전체 인프라의 삭제 후 재생성은 별도 검증이 필요합니다.

## 7. 검증 결과

| 검증 항목 | 결과 |
|---|---|
| Keepalived Failover | LB02 VIP 인수 확인 |
| Keepalived Failback | LB01 VIP 재인수 확인 |
| S1 HTTP 연속 요청 | 300건 중 299건 성공, 99.67% |
| Round Robin | WEB01 10건, WEB02 10건 |
| ApacheBench | 250,000건 완료, 실패 0건 |
| ApacheBench 처리량 | 10,648.50 RPS |
| ApacheBench p95 응답시간 | 4ms |
| WEB01 60초 CPU 평균 사용률 | 33.25% |
| WEB01 CPU 상승 구간 평균 | 82.16% |
| WEB01 최대 1초 CPU 사용률 | 92.42% |
| 부하 시험 후 `/health` | HTTP 200 |
| Terraform Plan | No changes |
| GitHub Actions CI | 성공 |
| S4 모의 비밀정보 사고 | 탐지·정리·재검사 수행 |

S1의 정확한 Failover 소요시간은 측정하지 않았습니다. S1의 99.67%는 해당 실험의 300회 요청 구간에서 관찰된 성공률이며 장기 가용성 SLO 수치가 아닙니다.

CPU 상승 구간은 사용률을 기준으로 선정한 구간으로, ApacheBench의 정확한 시작·종료 시각과 일치한다고 확정할 수 없습니다.

ApacheBench 성능 수치는 내부 네트워크 실험 결과이며 외부 사용자 환경의 성능을 보장하지 않습니다.

## 8. 보안 및 복구

- SSH 키 기반 서버 접근
- UFW를 통한 웹 서버 포트 접근 제한
- Terraform 상태 파일 및 API 인증 정보의 Git 제외
- Gitleaks를 통한 비밀정보 노출 검사
- S4 모의 사고 재현 및 정리
- 백업 파일 생성과 복원 시험 수행

보안 검사의 탐지 결과가 0건이더라도 모든 취약점이나 민감정보 노출 위험이 없음을 보장하지는 않습니다.

## 9. CI 검증

GitHub Actions 워크플로:

`.github/workflows/terraform-check.yml`

주요 검증 내용:

- Terraform 형식 검사
- Terraform 초기화 및 구성 검증
- TFLint 정적 분석

CI 통과는 코드 검사 성공을 의미하며, 실제 CloudStack 인프라의 재생성 성공을 의미하지 않습니다.

## 10. 검증 증빙

검증 자료는 `evidence/`에 보관합니다.

| 경로 | 내용 |
|---|---|
| `01-infrastructure/` | VM 및 인프라 구성 |
| `02-application-lb-cache/` | 애플리케이션, 로드밸런싱 및 캐시 |
| `03-ha-failover/S1/` | 장애 전환 및 복귀 |
| `04-performance/` | 성능 및 자원 측정 |
| `05-backup-restore/` | 백업 및 복원 |
| `06-monitoring-sli-slo/` | 서비스 상태 측정 |
| `S4/` | 보안 사고 시나리오 |
| `security/` | 비밀정보 검사 및 보안 증빙 |

사고 시뮬레이션 기록은 `scenarios/`에서 확인할 수 있습니다.

## 11. 프로젝트 저장소

https://github.com/bk379831/campusalert