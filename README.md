\# CampusAlert



\*\*CampusAlert Infrastructure Design and Implementation\*\*



\- GitHub Repository: https://github.com/bk379831/campusalert



\## 1. 프로젝트 소개



CampusAlert는 CloudStack 클라우드 환경에서 웹 서비스를 구축하고 운영하기 위한 프로젝트입니다.



Terraform을 활용한 인프라 자동화와 Nginx 기반 로드밸런싱 및 캐시 구성을 통해 서비스의 가용성과 운영 효율성을 확보하는 것을 목표로 합니다.



\## 2. 서버 구성



| 서버 | 역할 | 사양 |

|---|---|---|

| lb01 | Load Balancer 1 | Small |

| lb02 | Load Balancer 2 | Small |

| web01 | Web Server 1 | Medium |

| web02 | Web Server 2 | Medium |



\## 3. 사용 기술



\- CloudStack: 클라우드 인프라

\- Terraform: 인프라 자동화

\- Ubuntu 24.04: 서버 운영체제

\- Nginx: 웹 서버 및 로드밸런싱

\- Python: 애플리케이션 구현

\- Git / GitHub: 버전 관리



\## 4. 프로젝트 디렉터리 구조



```text

campusalert/

├── app/

│   ├── app.py

│   ├── index.html

│   └── requirements.txt

├── config/

│   ├── campusalert-cache.conf

│   ├── campusalert.nginx

│   ├── campusalert.nginx.generated

│   ├── campusalert.nginx.tftpl

│   └── campusalert.service

├── scripts/

│   ├── deploy-lb-safe.sh

│   ├── deploy-lb.sh

│   ├── deploy-web.sh

│   └── generate-nginx.ps1

└── terraform/

&#x20;   ├── main.tf

&#x20;   ├── provider.tf

&#x20;   ├── variables.tf

&#x20;   ├── outputs.tf

&#x20;   ├── cloud-init.yaml.tftpl

&#x20;   └── terraform.tfvars.example

```



\## 5. Terraform



Terraform을 사용하여 CloudStack 환경의 가상 서버를 선언적으로 관리합니다.



주요 명령어:



```powershell

terraform init

terraform validate

terraform plan

terraform apply

terraform output

```



\## 6. 보안 관리



\- API 인증정보는 환경변수로 관리합니다.

\- Terraform State 및 인증정보 파일은 Git 업로드 대상에서 제외합니다.

\- `.gitignore`를 이용해 민감정보와 로컬 캐시를 보호합니다.

\- Gitleaks를 이용해 소스 파일과 Git 커밋 이력을 검사합니다.



\## 7. GitHub Repository



프로젝트 소스 코드와 인프라 구성 파일은 아래 공개 저장소에서 확인할 수 있습니다.



\*\*https://github.com/bk379831/campusalert\*\*



