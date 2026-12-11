
$ErrorActionPreference = "Stop"

# 스크립트를 어느 폴더에서 실행하든 프로젝트 경로를 찾는다.
$projectDir = Split-Path -Parent $PSScriptRoot
$terraformDir = Join-Path $projectDir "terraform"
$templatePath = Join-Path $projectDir "config\campusalert.nginx.tftpl"
$outputPath = Join-Path $projectDir "config\campusalert.nginx.generated"

# Terraform 상태에서 실제 웹 서버 IP 조회
Push-Location $terraformDir
try {
    $ipsJson = terraform output -json server_ips

    if ($LASTEXITCODE -ne 0 -or -not $ipsJson) {
        throw "Terraform 서버 IP 조회 실패"
    }

    $ips = $ipsJson | ConvertFrom-Json
}
finally {
    Pop-Location
}

if (-not $ips.web01 -or -not $ips.web02) {
    throw "web01 또는 web02 IP가 없습니다."
}

# Nginx 템플릿에 IP 반영
$template = [System.IO.File]::ReadAllText($templatePath)

$config = $template.Replace('${web01_ip}', $ips.web01).
                    Replace('${web02_ip}', $ips.web02)

if ($config.Contains('${web01_ip}') -or
    $config.Contains('${web02_ip}')) {
    throw "Nginx 템플릿 변수 치환 실패"
}

# Linux용 LF 줄바꿈 및 UTF-8 BOM 없는 형식으로 저장
$utf8 = [System.Text.UTF8Encoding]::new($false)
$config = $config.Replace("`r`n", "`n")

[System.IO.File]::WriteAllText($outputPath, $config, $utf8)

Write-Host "Nginx 설정 자동 생성 완료"
Write-Host "web01: $($ips.web01):8000"
Write-Host "web02: $($ips.web02):8000"
Write-Host "파일: $outputPath"
