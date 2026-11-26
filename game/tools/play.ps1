# 빌드 + 휴대폰 테스트 서버 + HTTPS 터널 (이미 켜져 있으면 그대로 둔다)
# 휴대폰 브라우저는 HTTPS 에서만 Godot 웹 게임을 실행하므로 터널 주소로 접속한다.
# 터널은 build\web 폴더(게임 파일)만 외부에 공개한다. 주소를 아는 사람은 접속 가능.
param([int]$Port = 8080, [switch]$NoBuild)
. "$PSScriptRoot\godot.ps1"
if (-not $NoBuild) {
    & "$PSScriptRoot\build_web.ps1"
    if ($LASTEXITCODE -ne 0) { exit 1 }
}

# 1) 로컬 서버
if (-not (Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue)) {
    Start-Process python -ArgumentList "`"$PSScriptRoot\serve.py`"", $Port -WindowStyle Hidden
    Start-Sleep 2
}

# 2) HTTPS 터널 (무료 Cloudflare 임시 터널: 터널을 새로 켤 때마다 주소가 바뀐다)
$cf = "D:\gamedev\_tools\cloudflared.exe"
$log = "D:\gamedev\_tools\tunnel.log"
if (-not (Get-Process cloudflared -ErrorAction SilentlyContinue)) {
    Remove-Item $log -ErrorAction SilentlyContinue
    Start-Process $cf -ArgumentList "tunnel", "--no-autoupdate", "--url", "http://localhost:$Port", "--logfile", $log -WindowStyle Hidden
}
$url = $null
for ($i = 0; $i -lt 30 -and -not $url; $i++) {
    $m = Select-String -Path $log -Pattern 'https://[a-z0-9-]+\.trycloudflare\.com' -ErrorAction SilentlyContinue | Select-Object -Last 1
    if ($m) { $url = $m.Matches[0].Value } else { Start-Sleep 1 }
}
if ($url) { Write-Output "PHONE URL: $url" } else { Write-Output "TUNNEL FAILED: see $log" }

# Same Wi-Fi: use this one, no tunnel, no mobile data at all
$lan = (Get-NetIPConfiguration | Where-Object { $_.IPv4DefaultGateway } |
    Select-Object -First 1).IPv4Address.IPAddress
if ($lan) { Write-Output "WIFI URL (no mobile data): http://${lan}:$Port" }
