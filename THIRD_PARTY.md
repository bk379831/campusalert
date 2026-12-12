\# CampusAlert — Third-Party Software and Attributions



\## 1. 문서 목적



본 문서는 CampusAlert 프로젝트의 구축, 실행 및 검증에 활용한 외부 소프트웨어, Python 패키지, 개발 도구의 출처와 라이선스를 정리한 문서이다.



CampusAlert의 애플리케이션 및 인프라 설정은 아래 외부 기술을 활용하여 구성하였다.



외부 소프트웨어의 저작권은 각 원저작자에게 있으며, 본 프로젝트는 해당 소프트웨어의 소유권을 주장하지 않는다.



\## 2. 인프라 및 운영 소프트웨어



| 소프트웨어 | 프로젝트 내 용도 | 라이선스 | 공식 출처 |

|---|---|---|---|

| Apache CloudStack | 가상 서버 및 클라우드 인프라 | Apache License 2.0 | https://cloudstack.apache.org/ |

| Terraform | Infrastructure as Code | Business Source License 1.1 | https://github.com/hashicorp/terraform |

| Ubuntu 24.04 LTS | 서버 운영체제 | 구성 패키지별 상이 | https://ubuntu.com/ |

| Nginx Open Source | 리버스 프록시, 로드밸런싱, 캐시 | BSD-2-Clause | https://nginx.org/ |

| Keepalived | VIP 기반 고가용성 구성 | GPL-2.0-or-later | https://www.keepalived.org/ |

| Python | 애플리케이션 실행 환경 | PSF License | https://www.python.org/ |

| Git | 버전 관리 | GPL-2.0-only | https://git-scm.com/ |



\*\*참고:\*\* Terraform은 사용한 1.16.2 버전 기준 Business Source License 1.1을 적용받는다. Ubuntu는 여러 소프트웨어 패키지로 구성되므로 단일 라이선스로 분류하지 않는다.



\## 3. Python 패키지



아래 버전은 프로젝트의 `app/requirements.txt`를 기준으로 작성하였다.



| 패키지 | 버전 | 용도 | 라이선스 | 출처 |

|---|---|---|---|---|

| blinker | 1.9.0 | Flask 신호 처리 지원 | MIT | https://pypi.org/project/blinker/1.9.0/ |

| click | 8.5.1 | 명령줄 인터페이스 지원 | BSD-3-Clause | https://pypi.org/project/click/8.5.1/ |

| Flask | 3.1.3 | 웹 애플리케이션 프레임워크 | BSD-3-Clause | https://pypi.org/project/Flask/3.1.3/ |

| gunicorn | 27.0.1 | Python WSGI 애플리케이션 서버 | MIT | https://pypi.org/project/gunicorn/27.0.1/ |

| itsdangerous | 2.2.0 | 데이터 서명 및 무결성 관련 기능 | BSD License | https://pypi.org/project/itsdangerous/2.2.0/ |

| Jinja2 | 3.1.6 | 템플릿 엔진 | BSD License | https://pypi.org/project/Jinja2/3.1.6/ |

| MarkupSafe | 3.0.4 | 문자열 이스케이프 처리 | BSD-3-Clause | https://pypi.org/project/MarkupSafe/3.0.4/ |

| Werkzeug | 3.1.9 | WSGI 및 HTTP 유틸리티 | BSD-3-Clause | https://pypi.org/project/Werkzeug/3.1.9/ |



표의 라이선스 명칭은 공식 프로젝트 및 PyPI 메타데이터를 참고하였다. 실제 재배포 시에는 해당 버전의 배포 패키지에 포함된 라이선스 원문을 우선 확인한다.



\## 4. 개발 및 검증 도구



다음 도구는 소스 코드 관리와 검증을 위해 활용하였다.



| 도구 | 사용 목적 | 공식 출처 |

|---|---|---|

| GitHub | 프로젝트 저장소 및 코드 관리 | https://github.com/ |

| GitHub Actions | Terraform CI 검사 | https://github.com/features/actions |

| TFLint | Terraform 정적 분석 | https://github.com/terraform-linters/tflint |

| Checkov | Infrastructure as Code 보안 점검 | https://www.checkov.io/ |

| Gitleaks | 비밀정보 노출 탐지 | https://github.com/gitleaks/gitleaks |

| ApacheBench | HTTP 요청 성능 측정 | https://httpd.apache.org/docs/2.4/programs/ab.html |



해당 도구는 개발 및 검증 과정에서 사용한 것으로, 모두 CampusAlert 애플리케이션에 포함하여 배포한 것은 아니다.



각 도구의 실제 배포·재사용 조건은 해당 버전의 공식 라이선스를 따른다.



\## 5. 외부 자료 및 참고 문서



프로젝트에서 활용한 주요 기술의 공식 문서는 다음과 같다.



\- Apache CloudStack: https://docs.cloudstack.apache.org/

\- Terraform: https://developer.hashicorp.com/terraform/docs

\- Nginx: https://nginx.org/en/docs/

\- Keepalived: https://www.keepalived.org/

\- Flask: https://flask.palletsprojects.com/

\- Gunicorn: https://docs.gunicorn.org/

\- Ubuntu: https://documentation.ubuntu.com/

\- GitHub Actions: https://docs.github.com/en/actions



외부 자료를 그대로 복제하는 대신, 프로젝트 환경에 맞게 구성 및 설정을 작성하고 테스트하였다.



\## 6. 라이선스 및 보안 관리 원칙



1\. 외부 소프트웨어의 저작권 및 라이선스 조건을 존중한다.

2\. 외부 코드나 자료를 재배포할 때 필요한 저작권 표시와 라이선스 고지 의무를 확인한다.

3\. 프로젝트 자체 소스와 외부 소프트웨어의 소유권을 구분한다.

4\. API Key, Secret Key, SSH 개인키 및 Terraform 상태 파일은 공개 저장소에 포함하지 않는다.

5\. 보안 검사 도구의 탐지 결과를 전체 보안성에 대한 보증으로 해석하지 않는다.

6\. 외부 프로그램의 버전 변경 시 해당 버전의 라이선스와 의존성을 다시 확인한다.



\## 7. 프로젝트 정보



\- 프로젝트: CampusAlert

\- 저장소: https://github.com/bk379831/campusalert

\- 주요 구성: CloudStack, Terraform, Nginx, Keepalived, Flask, Gunicorn

\- Python 의존성 기준 파일: `app/requirements.txt`



본 문서는 프로젝트의 외부 소프트웨어 사용 내역과 출처를 기록하기 위한 것으로, 각 라이선스 전문을 대체하지 않는다.

