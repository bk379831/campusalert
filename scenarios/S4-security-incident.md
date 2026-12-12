\# S4. 보안 사고 모의 재현 및 대응



\## 1. 시나리오 개요



\### 상황

CampusAlert 프로젝트에서 GitHub 인증정보가 소스 코드에 노출될 가능성이 있는 상황을 가정한다.



실제 인증정보 대신 무작위로 생성한 더미 GitHub 토큰을 사용하여 모의 사고를 재현했다.



\### 대응 목표

\- Gitleaks를 이용한 시크릿 탐지

\- 노출 파일 확인 및 제거

\- 제거 후 재검사

\- 소스 코드의 시크릿 관리 개선



\## 2. 사고 재현



임시 파일 `tests/S4/exposed-config-demo.py`를 생성하고 가짜 GitHub 토큰을 삽입했다.



실제 GitHub 인증정보는 사용하지 않았다.



\## 3. 사고 탐지



Gitleaks 8.30.1을 사용하여 임시 파일을 검사했다.



```powershell

gitleaks dir --redact .\\tests\\S4\\exposed-config-demo.py

```



확인 결과:



```text

scanned \~59 bytes

WRN leaks found: 1

```



Gitleaks가 가짜 인증정보 패턴 1건을 탐지했다.



\## 4. 대응 및 복구



탐지된 임시 파일을 제거했다.



```powershell

Remove-Item .\\tests\\S4\\exposed-config-demo.py

```



파일 존재 여부를 확인했다.



```powershell

Test-Path .\\tests\\S4\\exposed-config-demo.py

```



결과: `False`



\## 5. 사후 검증



테스트 디렉터리를 다시 검사했다.



```powershell

gitleaks dir --redact .\\tests\\S4

```



확인 결과:



```text

scanned \~411 bytes

no leaks found

ExitCode=0

```



\## 6. 프로젝트 전체 보안 검사



프로젝트 소스 11개 대상에서 Gitleaks 검사를 수행했다.



확인한 대상:

\- app

\- config

\- scripts

\- scenarios

\- tests

\- README.md

\- terraform/main.tf

\- terraform/provider.tf

\- terraform/variables.tf

\- terraform/outputs.tf

\- terraform/cloud-init.yaml.tftpl



확인 결과 모든 대상에서 `no leaks found`가 출력되었다.



Git 이력 검사에서도 탐지 결과는 0건이었다.



단, Terraform Provider 내부 README에서 발견된 2건은 별도로 확인된 오탐 가능 항목이며 프로젝트 소스 검사와 구분한다.



\## 7. 결과 분석



\### 확인된 사항

1\. Gitleaks가 의도적으로 삽입한 가짜 토큰을 탐지했다.

2\. 노출된 것으로 가정한 파일을 제거했다.

3\. 제거 후 재검사에서 시크릿이 탐지되지 않았다.

4\. 프로젝트 소스 검사와 Git 이력 검사에서 탐지 결과가 없었다.



\### 개선 방향

\- 인증정보를 소스 코드에 직접 저장하지 않는다.

\- 환경변수 또는 안전한 시크릿 관리 수단을 사용한다.

\- Terraform 인증정보 파일을 Git 추적 대상에서 제외한다.

\- Git 커밋 전 Gitleaks 검사를 수행한다.

\- 정기적으로 소스 코드와 Git 이력을 검사한다.



\## 8. 한계



이번 실험은 더미 토큰을 이용한 모의 보안 사고다.



실제 GitHub 토큰 발급, 외부 유출, 토큰 폐기 및 계정 침해는 발생시키지 않았다.



따라서 실제 인증정보 유출 사고의 대응 완료를 의미하지 않는다.



\## 9. 증빙 자료



| 증빙 | 내용 |

|---|---|

| S4-01 | 가짜 토큰 탐지 결과 |

| S4-02 | 임시 파일 제거 확인 |

| S4-03 | 제거 후 Gitleaks 검사 통과 |

| S4-04 | 프로젝트 소스 검사 결과 |

| S4-05 | Git 이력 검사 결과 |

